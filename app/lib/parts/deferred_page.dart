import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

/// Loads a deferred page library on demand while showing a lightweight
/// placeholder scaffold so optional heavy routes stay out of the main
/// web bundle until opened.
class DeferredPage extends StatefulWidget {
  const DeferredPage({super.key, required this.load, required this.builder});

  final Future<void> Function() load;
  final WidgetBuilder builder;

  static final _loaded = <Future<void> Function(), bool>{};

  @override
  State<DeferredPage> createState() => _DeferredPageState();
}

class _DeferredPageState extends State<DeferredPage> {
  late Future<void> _ready;
  late bool _done;

  @override
  void initState() {
    super.initState();
    _done = DeferredPage._loaded[widget.load] ?? false;
    _ready = _done ? Future<void>.value() : _load();
  }

  Future<void> _load() async {
    await widget.load();
    DeferredPage._loaded[widget.load] = true;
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
        return Scaffold(body: kIsWeb ? const Center(child: CircularProgressIndicator()) : null);
      },
    );
  }
}
