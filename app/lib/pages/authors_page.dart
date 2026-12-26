import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../data/corpus.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/status_bar.dart';
import '../parts/work_texts.dart';
import '../words/words.dart';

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
  const AuthorTile(this.author, {super.key});

  final CorpusAuthorGroup<CorpusText> author;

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
  for (final l in languages.take(4)) trLanguage(l),
  if (languages.length > 4) '+${languages.length - 4}',
].join(', ');

/// A work in a list, with the languages it can be read in.
class WorkTile extends StatelessWidget {
  const WorkTile(this.work, {super.key, this.author = false});

  final CorpusWork work;

  /// Whether to name the author, among works of many.
  final bool author;

  @override
  Widget build(BuildContext context) {
    final words = FolioWords.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(work.shownTitle),
      subtitle: Text(
        [
          if (author && work.author.isNotEmpty) shownAuthor(work.author),
          _named([for (final l in work.languages) l.language]),
          words.plural(work.variants.length, '1 text', '{0} texts'),
        ].join(' · '),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () =>
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WorkPage(work))),
    );
  }
}

/// The works of an author.
class AuthorPage extends StatefulWidget {
  const AuthorPage(this.author, {super.key});

  final CorpusAuthorGroup<CorpusText> author;

  @override
  State<AuthorPage> createState() => _AuthorPageState();
}

class _AuthorPageState extends State<AuthorPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final words = FolioWords.of(context), works = widget.author.works;
    final query = plainName(_query);
    final found = [
      for (final w in works)
        if (query.isEmpty ||
            plainName(w.shownTitle).contains(query) ||
            w.variants.any((t) => plainName(t.facts.title).contains(query)))
          w,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(shownAuthor(widget.author.author))),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
            itemCount: found.length + 1,
            itemBuilder: (context, i) => i > 0
                ? WorkTile(found[i - 1], key: ValueKey(found[i - 1].key))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (works.length > 12)
                        TextField(
                          onChanged: (text) => setState(() => _query = text),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            labelText: tr('Title of the work'),
                            prefixIcon: const Icon(Icons.search),
                          ),
                        ),
                      if (found.isEmpty)
                        Message(tr('Nothing found'), icon: Icons.search_off)
                      else
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            words.plural(found.length, '1 work', '{0} works'),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// A work in all its languages, editions and translations.
class WorkPage extends StatelessWidget {
  const WorkPage(this.work, {super.key});

  final CorpusWork work;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    return PageFrame(
      title: work.shownTitle,
      children: [
        // The title of a Bible is its author already.
        if (work.author != work.title && work.author.isNotEmpty)
          Text(shownAuthor(work.author), style: Theme.of(context).textTheme.titleMedium),
        WorkTexts(work),
        // Whoever looks for a translation of Genesis finds it in a Bible.
        if (work.book != null)
          FutureBuilder(
            future: corpusFor(shelf),
            builder: (context, corpus) =>
                switch (corpus.data?.authors.firstOrNull?.works.firstOrNull) {
                  final bible? when bible.title == bibleAuthor => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionTitle(tr('Whole Bibles, which contain this book too')),
                      WorkTile(bible),
                    ],
                  ),
                  _ => const SizedBox.shrink(),
                },
          ),
      ],
    );
  }
}

/// Cross-collection index of downloadable texts. The source browser also
/// lists manuscript witnesses that have no downloadable text.
class AuthorIndex extends StatefulWidget {
  const AuthorIndex({super.key});
  @override
  State<AuthorIndex> createState() => _AuthorIndexState();
}

class _AuthorIndexState extends State<AuthorIndex> {
  String _query = '';
  String _letter = '';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('All authors'))),
    body: KeyedSubtree(
      key: ValueKey(ShelfScope.of(context).forStore),
      child: Later<Corpus<CorpusText>>(corpusFor(ShelfScope.of(context)), (corpus) {
        final names = corpus.authors;
        String initial(String name) => plainName(name).characters.take(1).toString().toUpperCase();
        final letters = {
          for (final a in names)
            if (a.author.isNotEmpty) initial(a.author),
        }..remove('');
        final results = [
          for (final a in names)
            if ((_letter.isEmpty || initial(a.author) == _letter) &&
                a.matchesName(_query, localized: shownAuthor(a.author)))
              a,
        ];
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      labelText: tr('Search'),
                      prefixIcon: const Icon(Icons.search),
                    ),
                    onChanged: (value) => setState(() => _query = plainName(value)),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: tr('First letter'),
                  onSelected: (letter) => setState(() => _letter = letter),
                  itemBuilder: (_) => [
                    PopupMenuItem(value: '', child: Text(tr('All authors'))),
                    for (final letter in letters.toList()..sort())
                      PopupMenuItem(value: letter, child: Text(letter)),
                  ],
                  icon: _letter.isEmpty ? const Icon(Icons.sort_by_alpha) : Text(_letter),
                ),
              ],
            ),
            Text(FolioWords.of(context).plural(results.length, '1 author', '{0} authors')),
            if (results.isEmpty)
              Message(tr('Nothing found'), icon: Icons.search_off)
            else
              Expanded(
                child: ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (_, i) => AuthorTile(results[i]),
                ),
              ),
          ],
        );
      }, explain: explain),
    ),
  );
}
