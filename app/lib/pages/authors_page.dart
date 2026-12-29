import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../data/corpus.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/offers.dart';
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

  final AuthorGroup<CorpusText> author;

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

/// A work in a list, with the languages it can be read in. If it has one text only, that
/// stands there itself: a page for it would be a step for nothing.
class WorkTile extends StatelessWidget {
  const WorkTile(this.work, {super.key, this.author = false});

  final CorpusWork work;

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

  final AuthorGroup<CorpusText> author;

  @override
  State<AuthorPage> createState() => _AuthorPageState();
}

typedef _IndexedWork = ({CorpusWork work, List<String> names});

class _AuthorPageState extends State<AuthorPage> {
  String _query = '';
  (AuthorGroup<CorpusText>, String, List<_IndexedWork>)? _indexCache;

  List<_IndexedWork> _indexedWorks() {
    final author = widget.author, language = appLanguage;
    if (_indexCache case (final cachedAuthor, final cachedLanguage, final indexed)
        when identical(cachedAuthor, author) && cachedLanguage == language) {
      return indexed;
    }
    final indexed = [
      for (final w in author.works)
        (
          work: w,
          names: [
            plainName(w.shownTitle),
            for (final t in w.translators) plainName(t),
            for (final t in w.variants) plainName(t.facts.title),
          ],
        ),
    ];
    _indexCache = (author, language, indexed);
    return indexed;
  }

  @override
  Widget build(BuildContext context) {
    final words = FolioWords.of(context), works = widget.author.works;
    final query = plainName(_query);
    final found = query.isEmpty
        ? works
        : [
            for (final entry in _indexedWorks())
              if (entry.names.any((n) => n.contains(query))) entry.work,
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
                            labelText: tr('Title or translator'),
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
class WorkPage extends StatefulWidget {
  const WorkPage(this.work, {super.key});

  final CorpusWork work;

  @override
  State<WorkPage> createState() => _WorkPageState();
}

class _WorkPageState extends State<WorkPage> {
  Shelf? _shelf;
  CorpusWork? _work;
  Future<List<(CorpusWork, CorpusText?)?>>? _related;
  Future<Corpus<CorpusText>>? _corpus;

  void _syncFutures(Shelf shelf) {
    final work = widget.work;
    if (identical(_shelf, shelf) && identical(_work, work)) return;
    _shelf = shelf;
    _work = work;
    _related = work.relatedIds.isNotEmpty
        ? Future.wait<(CorpusWork, CorpusText?)?>([
            for (final id in work.relatedIds) knownText(shelf, id),
          ])
        : null;
    _corpus = work.book != null ? corpusFor(shelf) : null;
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final work = widget.work;
    _syncFutures(shelf);
    return PageFrame(
      title: work.shownTitle,
      children: [
        // The title of a Bible is its author already.
        if (work.author != work.title && work.author.isNotEmpty)
          Text(shownAuthor(work.author), style: Theme.of(context).textTheme.titleMedium),
        WorkTexts(work),
        if (_related case final related?)
          FutureBuilder<List<(CorpusWork, CorpusText?)?>>(
            future: related,
            builder: (context, snapshot) {
              final texts = snapshot.data?.map((row) => row?.$2).whereType<CorpusText>().toList();
              if (texts == null || texts.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionTitle(tr('Related works')),
                  for (final t in texts) OfferTile(t.entry, language: true, from: t.shownSource),
                ],
              );
            },
          ),
        // Whoever looks for a translation of Genesis finds it in a Bible.
        if (_corpus case final corpusFuture?)
          FutureBuilder<Corpus<CorpusText>>(
            future: corpusFuture,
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
