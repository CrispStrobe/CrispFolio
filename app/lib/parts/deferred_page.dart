import 'package:material_ui/material_ui.dart';

/// Loads a deferred page library on demand while showing a lightweight
/// placeholder scaffold so optional heavy routes stay out of the main
/// web bundle until opened.
class DeferredPage extends StatefulWidget {
  const DeferredPage({super.key, required this.load, required this.builder});

  final Future<void> Function() load;
  final WidgetBuilder builder;

  @override
  State<DeferredPage> createState() => _DeferredPageState();
}

class _DeferredPageState extends State<DeferredPage> {
  late Future<void> _ready;

  @override
  void initState() {
    super.initState();
    _ready = widget.load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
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
              onPressed: () => setState(() => _ready = widget.load()),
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
