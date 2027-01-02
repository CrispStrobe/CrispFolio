import 'package:folio_tools/folio_tools.dart' show ArticlePlace;
import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'lookup_page.dart' deferred as lookup_page;

/// Keep dictionary lookup UI out of the initial web bundle while keeping
/// native/VM navigation synchronous.
class LookupPage extends StatelessWidget {
  const LookupPage({super.key, this.word, this.online = false, this.place, this.dictionary});

  final String? word;
  final String? dictionary;
  final bool online;
  final ArticlePlace? place;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: lookup_page.loadLibrary,
    builder: (_) =>
        lookup_page.LookupPage(word: word, online: online, place: place, dictionary: dictionary),
  );
}
