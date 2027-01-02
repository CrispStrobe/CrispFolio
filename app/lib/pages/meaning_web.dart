import 'package:folio_core/folio_core.dart' show Pack;
import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'meaning_page.dart' deferred as meaning_page;

/// Keep semantic similarity search out of the initial web bundle while keeping
/// native/VM navigation synchronous.
class MeaningPage extends StatelessWidget {
  const MeaningPage({super.key, this.pack, this.passage = 0, this.endPassage, this.model});

  final Pack? pack;
  final int passage;
  final int? endPassage;
  final String? model;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: meaning_page.loadLibrary,
    builder: (_) => meaning_page.MeaningPage(
      pack: pack,
      passage: passage,
      endPassage: endPassage,
      model: model,
    ),
  );
}
