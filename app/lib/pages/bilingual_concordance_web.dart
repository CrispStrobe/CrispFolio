import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'bilingual_concordance_page.dart' deferred as bilingual_concordance_page;

/// Keep the cross-edition concordance page out of the initial web bundle.
class LibraryConcordancePage extends StatelessWidget {
  const LibraryConcordancePage({
    super.key,
    this.sourceLanguage,
    this.targetLanguage,
    this.initialQuery,
    this.autoSearch = false,
  });

  final String? sourceLanguage, targetLanguage, initialQuery;
  final bool autoSearch;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: bilingual_concordance_page.loadLibrary,
    builder: (_) => bilingual_concordance_page.LibraryConcordancePage(
      sourceLanguage: sourceLanguage,
      targetLanguage: targetLanguage,
      initialQuery: initialQuery,
      autoSearch: autoSearch,
    ),
  );
}
