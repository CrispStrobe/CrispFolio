import 'package:folio_core/folio_core.dart' show Pack;
import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'phrases_page.dart' deferred as phrases_page;

/// Keep phrase statistics out of the initial web bundle while keeping
/// native/VM navigation synchronous.
class PhrasesPage extends StatelessWidget {
  const PhrasesPage({super.key, required this.pack});

  final Pack pack;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: phrases_page.loadLibrary,
    builder: (_) => phrases_page.PhrasesPage(pack: pack),
  );
}
