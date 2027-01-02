import 'package:folio_core/folio_core.dart' show AuthorGroup;
import 'package:folio_import/folio_import.dart' show CorpusText;
import 'package:material_ui/material_ui.dart';

import '../data/corpus.dart' show CorpusWork;
import '../parts/deferred_page.dart';
import 'authors_detail_page.dart' deferred as authors_detail_page;

/// Keep author & work dossier pages (and their reception/commentary tables)
/// out of the initial web bundle while keeping native/VM navigation
/// synchronous.
class AuthorPage extends StatelessWidget {
  const AuthorPage(this.author, {super.key});

  final AuthorGroup<CorpusText> author;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: authors_detail_page.loadLibrary,
    builder: (_) => authors_detail_page.AuthorPage(author),
  );
}

class WorkPage extends StatelessWidget {
  const WorkPage(this.work, {super.key});

  final CorpusWork work;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: authors_detail_page.loadLibrary,
    builder: (_) => authors_detail_page.WorkPage(work),
  );
}
