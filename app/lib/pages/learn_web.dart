import 'package:folio_core/folio_core.dart' show LearningKey, Pack;
import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'learn_page.dart' deferred as learn_page;

/// Keep the vocabulary & exercise trainer out of the initial web bundle while
/// keeping native/VM navigation synchronous.
class LearnPage extends StatelessWidget {
  const LearnPage({super.key, this.initialPack, this.initialPassage, this.initialKey});

  final Pack? initialPack;
  final int? initialPassage;
  final LearningKey? initialKey;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: learn_page.loadLibrary,
    builder: (_) => learn_page.LearnPage(
      initialPack: initialPack,
      initialPassage: initialPassage,
      initialKey: initialKey,
    ),
  );
}
