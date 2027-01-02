import 'package:folio_core/folio_core.dart' show Pack;
import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'translate_page.dart' deferred as translate_page;

/// Keep the machine translation screen out of the initial web bundle.
class TranslatePage extends StatelessWidget {
  const TranslatePage({super.key, required this.pack, required this.passage});

  final Pack pack;
  final int passage;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: translate_page.loadLibrary,
    builder: (_) => translate_page.TranslatePage(pack: pack, passage: passage),
  );
}
