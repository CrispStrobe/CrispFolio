import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../data/corpus.dart';
import '../data/shelf.dart';
import '../parts/offers.dart';
import '../words/words.dart';
import 'authors_detail_page.dart' if (dart.library.js_interop) 'authors_detail_web.dart';

export 'authors_detail_page.dart'
    if (dart.library.js_interop) 'authors_detail_web.dart'
    show AuthorPage, WorkPage;

/// Opens the page of the work that [info] is a text of.
Future<void> openWork(BuildContext context, PackInfo info) async {
  final shelf = ShelfScope.read(context);
  final work = await workWith(shelf, info);
  if (!context.mounted) return;
  if (work == null) {
    shelf.notices.say(tr('No other texts of this work are known.'));
    return;
  }
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WorkPage(work)));
}

/// An author in a list, with what there is of them.
class AuthorTile extends StatelessWidget {
  const AuthorTile(this.author, {super.key, this.matchingEditions});

  final AuthorGroup<CorpusText> author;
  final int? matchingEditions;

  @override
  Widget build(BuildContext context) {
    final words = FolioWords.of(context), works = author.works;
    final languages = {
      for (final w in works)
        for (final l in w.languages) l.language,
    }.toList()..sort((a, b) => variantLanguageRank(a) - variantLanguageRank(b));
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(shownAuthor(author.author)),
      subtitle: Text(
        [
          works.length == 1
              ? works.single.shownTitle
              : words.plural(works.length, '1 work', '{0} works'),
          if (matchingEditions case final count?)
            words.plural(count, '1 matching edition', '{0} matching editions')
          else
            words.plural(author.variantCount, '1 text', '{0} texts'),
          _named(languages),
        ].join(' · '),
      ),
      trailing: const Icon(Icons.chevron_right),
      // A list of one work would be a step for nothing.
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => works.length == 1 ? WorkPage(works.single) : AuthorPage(author),
        ),
      ),
    );
  }
}

String _named(List<String> languages) => [
  for (final l in languages.take(8)) trLanguage(l),
  if (languages.length > 8) '+${languages.length - 8}',
].join(', ');

/// A work in a list, with the languages it can be read in. If it has one text only, that
/// stands there itself: a page for it would be a step for nothing.
class WorkTile extends StatelessWidget {
  const WorkTile(this.work, {super.key, this.author = false, this.matchingEditions});

  final CorpusWork work;
  final int? matchingEditions;

  /// Whether to name the author, among works of many.
  final bool author;

  @override
  Widget build(BuildContext context) {
    // A volume opens where the work begins in it, which its page knows.
    if (work.variants case [final only] when !work.holdsMore(only.id) && work.relatedIds.isEmpty) {
      return only.isScan
          ? only.facsimile?.tile(alone: true) ?? const SizedBox.shrink()
          : OfferTile(only.entry, language: true, from: only.shownSource);
    }
    final words = FolioWords.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(work.shownTitle),
      subtitle: Text(
        [
          if (author && work.author.isNotEmpty) shownAuthor(work.author),
          _named([for (final l in work.languages) l.language]),
          if (matchingEditions case final count?)
            words.plural(count, '1 matching edition', '{0} matching editions')
          else
            words.plural(work.variants.length, '1 text', '{0} texts'),
        ].join(' · '),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () =>
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WorkPage(work))),
    );
  }
}
