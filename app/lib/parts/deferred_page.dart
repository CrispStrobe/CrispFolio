import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

/// Loads a deferred page library on demand while showing a lightweight
/// placeholder scaffold on web so optional heavy routes stay out of the main
/// web bundle until opened.
class DeferredPage extends StatefulWidget {
  const DeferredPage({super.key, required this.load, required this.builder});

  final Future<void> Function() load;
  final WidgetBuilder builder;

  static final _loaded = <Future<void> Function(), bool>{};

  static bool isLoaded(Future<void> Function() load) => _loaded[load] ?? false;

  static void markLoaded(Future<void> Function() load) {
    _loaded[load] = true;
  }

  @override
  State<DeferredPage> createState() => _DeferredPageState();
}

/// Loads a deferred page library before pushing its route on native/VM
/// (where loading is instantaneous and in-memory) and uses [DeferredPage]
/// with a loading indicator on web while the deferred chunk downloads.
Future<T?> pushDeferredPage<T>(
  BuildContext context, {
  required Future<void> Function() load,
  required WidgetBuilder builder,
  NavigatorState? navigator,
}) async {
  final nav = navigator ?? Navigator.of(context);
  if (DeferredPage.isLoaded(load)) {
    return nav.push<T>(MaterialPageRoute<T>(builder: builder));
  }
  if (!kIsWeb) {
    await load();
    DeferredPage.markLoaded(load);
    if (!nav.mounted) return null;
    return nav.push<T>(MaterialPageRoute<T>(builder: builder));
  }
  return nav.push<T>(
    MaterialPageRoute<T>(
      builder: (_) => DeferredPage(load: load, builder: builder),
    ),
  );
}

/// Replacement variant of [pushDeferredPage].
Future<T?> pushReplacementDeferredPage<T, TO>(
  BuildContext context, {
  required Future<void> Function() load,
  required WidgetBuilder builder,
  NavigatorState? navigator,
}) async {
  final nav = navigator ?? Navigator.of(context);
  if (DeferredPage.isLoaded(load)) {
    return nav.pushReplacement<T, TO>(MaterialPageRoute<T>(builder: builder));
  }
  if (!kIsWeb) {
    await load();
    DeferredPage.markLoaded(load);
    if (!nav.mounted) return null;
    return nav.pushReplacement<T, TO>(MaterialPageRoute<T>(builder: builder));
  }
  return nav.pushReplacement<T, TO>(
    MaterialPageRoute<T>(
      builder: (_) => DeferredPage(load: load, builder: builder),
    ),
  );
}

class _DeferredPageState extends State<DeferredPage> {
  late Future<void> _ready;
  late bool _done;

  @override
  void initState() {
    super.initState();
    _done = DeferredPage.isLoaded(widget.load);
    _ready = _done ? Future<void>.value() : _load();
  }

  Future<void> _load() async {
    await widget.load();
    DeferredPage.markLoaded(widget.load);
    if (mounted) setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.builder(context);
    return FutureBuilder<void>(
      future: _ready,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done && !snapshot.hasError) {
          return widget.builder(context);
        }
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
              child: TextButton.icon(
                onPressed: () => setState(() => _ready = _load()),
                icon: const Icon(Icons.refresh),
                label: Text('${snapshot.error}'),
              ),
            ),
          );
        }
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      },
    );
  }
}
