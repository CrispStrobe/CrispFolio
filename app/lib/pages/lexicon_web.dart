import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'lexicon_page.dart' deferred as lexicon_page;

/// Keep corpus lexicon view out of the initial web bundle while keeping
/// native/VM navigation synchronous.
class LexiconPage extends StatelessWidget {
  const LexiconPage({super.key});

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: lexicon_page.loadLibrary,
    builder: (_) => const lexicon_page.LexiconPage(),
  );
}
