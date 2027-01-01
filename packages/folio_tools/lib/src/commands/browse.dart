part of '../commands.dart';

typedef _CorpusItem = ({WorkFacts facts, CorpusText? offered, PackInfo? own});
typedef _CorpusWork = WorkGroup<_CorpusItem>;

/// The lists of the collections are long, and an assistant asks again and again.
List<CorpusText>? _offered;
(String, List<Work>, Corpus<_CorpusItem>)? _corpusMade;

Future<({Corpus<_CorpusItem> corpus, bool datasetUnavailable})> _corpusWith(Library library) async {
  final forStore = isMcpStoreMode();
  final own = [
    for (final p in library.packs)
      if (const {'bible', 'plain'}.contains(p.references) && (!forStore || p.licence.storeSafe)) p,
  ];
  final key = [forStore, for (final p in own) jsonEncode(p.toJson())].join('\n');
  List<Work> dataset;
  var datasetUnavailable = false;
  try {
    dataset = await datasetReaderWorks();
  } on Exception {
    dataset = const [];
    datasetUnavailable = true;
  }
  if (_corpusMade case (final made, final rows, final corpus) when made == key && rows == dataset) {
    return (corpus: corpus, datasetUnavailable: datasetUnavailable);
  }
  final offered = [
    ...(_offered ??= await corpusTexts(collections)),
    for (final work in dataset) CorpusText.of(datasetEtextCollection, work),
  ];
  final installed = {for (final p in own) p.id: p};
  final corpus = Corpus.of(
    [
      for (final t in offered)
        if (t.licence.availableInCorpus(forStore: forStore))
          (facts: t.facts, offered: t, own: installed.remove(t.id)),
      for (final p in installed.values) (facts: factsOf(p), offered: null, own: p),
    ],
    (_CorpusItem t) => t.facts,
    translatorOf: (t) => t.offered?.translator ?? (t.own == null ? null : translatorOfPack(t.own!)),
    within: volumeContents(offered),
  );
  _corpusMade = (key, dataset, corpus);
  return (corpus: corpus, datasetUnavailable: datasetUnavailable);
}

_CorpusWork? _workForEdition(Corpus<_CorpusItem> corpus, String id) =>
    corpus.workOf((id: id, author: null, title: '', language: '', references: 'plain', book: null));

Future<Json> _corpus(Library library, Json a) async {
  final (:corpus, :datasetUnavailable) = await _corpusWith(library);
  final availability = {if (datasetUnavailable) 'published_editions_unavailable': true};
  final language = a['language'] as String?, limit = a['limit'] as int;
  final words = plainName(a['query'] as String? ?? '').split(' ')..removeWhere((w) => w.isEmpty);

  List<_CorpusItem> texts(_CorpusWork w) => [
    for (final t in w.variants)
      if (language == null || t.facts.language.split('-').first == language) t,
  ];
  Json authors(List<AuthorGroup<_CorpusItem>> all) {
    final shown = [
      for (final author in all)
        if ([
              for (final w in author.works)
                if (texts(w).isNotEmpty) w,
            ]
            case final works when works.isNotEmpty)
          {
            'author': author.author,
            'works': works.length,
            'texts': works.fold(0, (n, w) => n + texts(w).length),
          },
    ];
    return {
      'authors': shown.take(limit).toList(),
      if (shown.length > limit) 'more': shown.length - limit,
    };
  }

  if (words.isEmpty) return {...authors(corpus.authors), ...availability};
  if (_workForEdition(corpus, (a['query'] as String).trim()) case final work?) {
    return {
      ..._listed(library, [work], texts, limit, open: true),
      ...availability,
    };
  }
  final found = _lookUp(corpus, words);
  if (found.titled) {
    return {..._listed(library, found.works, texts, limit, open: true), ...availability};
  }
  if (found.authors.length > 1) return {...authors(found.authors), ...availability};
  return {
    ..._listed(library, found.works, texts, limit),
    if (found.others.isNotEmpty) 'other_authors': found.others.take(limit).toList(),
    ...availability,
  };
}

Future<Json> _findEditions(Library library, Json a) async {
  final query = (a['text'] as String).trim();
  if (query.isEmpty) throw UserError('Enter an edition ID or a work title.');
  final (:corpus, :datasetUnavailable) = await _corpusWith(library);
  final language = (a['language'] as String?)?.trim().toLowerCase();
  final installedOnly = a['installed'] == 'yes';
  final work = _workForEdition(corpus, query);
  final editionId = work?.variants.any((t) => t.facts.id == query) == true ? query : null;
  final authority = query.startsWith('work:') ? lookupScholarlyWork(query) : null;
  final words = plainName(authority?.preferredTitle ?? query).split(' ')
    ..removeWhere((w) => w.isEmpty);
  final works = work != null ? [work] : _lookUp(corpus, words).works;
  final listed = _listed(
    library,
    works,
    (work) => [
      for (final t in work.variants)
        if ((!installedOnly || t.own != null) &&
            (language == null || t.facts.language.split('-').first == language) &&
            (editionId == null || !work.areApart(editionId, t.facts.id)))
          t,
    ],
    works.length,
    open: true,
  );
  if (datasetUnavailable) listed['published_editions_unavailable'] = true;
  if (editionId == null) return listed;
  final docs = library is StandoffAlignmentLibrary
      ? await library.standoffAlignmentStore.listAlignments(editionId: editionId)
      : const <AlignmentExchangeDocument>[];
  final visible = {
    editionId,
    for (final group in _list(listed, 'languages'))
      for (final item in _list(group, 'texts')) item['id'],
  };
  RemoteStandoffAlignmentIndex? published;
  final requestPublished = a['published'] == 'yes';
  if (requestPublished) {
    try {
      published = await fetchRemoteStandoffIndex(
        client: standoffRemoteClientOverride,
        baseUri: standoffRemoteBaseUriOverride,
      ).timeout(const Duration(seconds: 8));
    } on Exception {
      // Catalogue edition discovery is still available offline.
    }
  }
  return {
    ...listed,
    'edition_id': editionId,
    'stored_alignments': [
      for (final doc in docs)
        if (visible.contains(doc.provenance.sourceEditionId) &&
            visible.contains(doc.provenance.targetEditionId))
          summarizeStandoffAlignment(doc).toJson(),
    ],
    if (requestPublished)
      'published_alignments': [
        for (final entry
            in published?.forEdition(editionId) ?? const <RemoteStandoffAlignmentEntry>[])
          if (visible.contains(entry.sourceEditionId) && visible.contains(entry.targetEditionId))
            entry.toJson(),
      ],
    if (requestPublished && published == null) 'published_alignments_unavailable': true,
  };
}

/// Whom and what [words] name: authors, or works if they say more than an author
/// ([titled]). [others] are authors who are called like that, too.
({
  bool titled,
  List<AuthorGroup<_CorpusItem>> authors,
  List<_CorpusWork> works,
  List<String> others,
})
_lookUp(Corpus<_CorpusItem> corpus, List<String> words) {
  // As many words as possible are the author: `john of damascus homiliae`.
  for (var n = words.length; n > 0; n--) {
    final name = words.take(n).join(' '), title = words.skip(n).toList();
    final named = [
      for (final author in corpus.authors)
        if (author.matchesName(name)) author,
    ];
    if (named.isEmpty) continue;
    // `plato` / `platon` is Plato, though there is a Plato Comicus or
    // John Smith (Cambridge Platonist).
    final exact = [
      for (final author in named)
        if (plainName(author.author) == name || author.spellings.contains(name)) author,
    ];
    if (title.isEmpty) {
      final these = exact.isEmpty ? named : exact;
      return (
        titled: false,
        authors: these,
        works: [for (final author in these) ...author.works],
        others: [
          for (final author in named)
            if (!these.contains(author)) author.author,
        ],
      );
    }
    for (final some in [exact, named]) {
      final works = _worksTitled([for (final author in some) ...author.works], title);
      if (works.isNotEmpty) {
        return (titled: true, authors: const [], works: works, others: const []);
      }
    }
  }
  final works = [for (final author in corpus.authors) ...author.works];
  final called = _worksTitled(works, words);
  return (
    titled: true,
    authors: const [],
    works: called.isNotEmpty
        ? called
        : [
            for (final w in works)
              if (w.translators.any((t) => words.every(' ${plainName(t)}'.contains))) w,
          ],
    others: const [],
  );
}

/// The ids of the installed texts that [wanted] means: one with this id, or those of a work or an
/// author: `varro de lingua latina`. If there is none, [wanted] itself, which nothing can open.
Future<List<String>> _installedTexts(Library library, String wanted) async {
  if (library.packs.any((p) => p.id == wanted)) return [wanted];
  final words = plainName(wanted).split(' ')..removeWhere((w) => w.isEmpty);
  if (words.isEmpty) return [wanted];
  final found = <String>{}, volumes = <String>{};
  for (final w in _lookUp((await _corpusWith(library)).corpus, words).works) {
    for (final t in w.variants) {
      if (t.own case final own?) (w.holdsMore(own.id) ? volumes : found).add(own.id);
    }
  }
  // A volume with other works in it only if there is nothing else.
  return found.isNotEmpty
      ? found.toList()
      : volumes.isNotEmpty
      ? volumes.toList()
      : [wanted];
}

/// The works that have [words] in the title of one of their texts. If one is
/// called exactly so, only that.
List<_CorpusWork> _worksTitled(List<_CorpusWork> works, List<String> words) {
  final title = words.join(' ');
  final found = <_CorpusWork>[], exact = <_CorpusWork>[], shown = <_CorpusWork>[];
  for (final w in works) {
    final titles = {plainName(w.title), for (final t in w.variants) plainName(t.facts.title)};
    if (plainName(w.title) == title) shown.add(w);
    if (titles.contains(title)) exact.add(w);
    if (titles.any((t) => words.every(' $t'.contains))) found.add(w);
  }
  if (shown.length == 1) return shown;
  return exact.isNotEmpty ? exact : found;
}

/// A list of [works], or all texts of the only one if it is to be [open].
Json _listed(
  Library library,
  List<_CorpusWork> works,
  List<_CorpusItem> Function(_CorpusWork) texts,
  int limit, {
  bool open = false,
}) {
  final some = [
    for (final w in works)
      if (texts(w).isNotEmpty) w,
  ];
  if (some.isEmpty && works.isNotEmpty) {
    // There are texts, but none in the language asked for.
    final languages = {
      for (final w in works)
        for (final l in w.languages) l.language,
    };
    return {'works': <Json>[], 'only_in': languages.toList()};
  }
  if (some case [final work] when open || some.length == 1) {
    final languages = <String, List<Json>>{}, wanted = texts(work).toSet();
    for (final l in work.languages) {
      for (final by in l.translators) {
        for (final t in by.variants) {
          if (!wanted.contains(t)) continue;
          (languages[t.facts.language] ??= []).add(
            _offer(
              t,
              translator: by.translator,
              part: work.partOf(t.facts.id),
              volume: work.holdsMore(t.facts.id),
              begins: work.placeIn(t.facts.id),
            ),
          );
        }
      }
    }
    return {
      'author': work.author,
      'title': work.title,
      'languages': [
        for (final MapEntry(:key, :value) in languages.entries) {'language': key, 'texts': value},
      ],
    };
  }
  return {
    'works': [
      for (final w in some.take(limit))
        {
          'author': w.author,
          'title': w.title,
          'languages': _countOf([for (final t in texts(w)) t.facts.language]),
        },
    ],
    if (some.length > limit) 'more': some.length - limit,
  };
}

Map<String, int> _countOf(List<String> languages) {
  final count = <String, int>{};
  for (final l in languages) {
    count.update(l, (n) => n + 1, ifAbsent: () => 1);
  }
  return count;
}

String _countText(Object? n, String what) => '$n $what${n == 1 ? '' : 's'}';

Json _offer(
  _CorpusItem t, {
  String? translator,
  List<int>? part,
  bool volume = false,
  String? begins,
}) {
  final info = t.own ?? t.offered!.info;
  return {
    'id': info.id,
    'title': info.title,
    'part': ?part?.join('.'),
    if (volume) 'holds_other_works': true,
    'begins_at': ?begins,
    'edition': ?info.edition,
    'translator': ?translator,
    'licence': info.licence.id,
    'collection': ?t.offered?.collection?.id,
    'installed': t.own != null,
    'downloadable': t.offered != null,
  };
}

/// What [_corpus] found, for the terminal.
String showCorpus(Json r) => [
  if (r['authors'] case final List<Object?> authors)
    for (final a in authors.cast<Json>())
      '${a['author'] == '' ? '(without an author)' : a['author']}  '
          '(${_countText(a['works'], 'work')}, ${_countText(a['texts'], 'text')})',
  if (r['works'] case final List<Object?> works) ...[
    for (final w in works.cast<Json>())
      '${[if (w['author'] != '') w['author'], w['title']].join(', ')}  '
          '(${(w['languages'] as Map).entries.map((l) => '${l.key} ${l.value}').join(', ')})',
    if (works.isEmpty)
      r['only_in'] == null
          ? 'Nothing found'
          : 'Nothing in this language, only in: ${(r['only_in'] as List).join(', ')}',
  ],
  if (r['languages'] case final List<Object?> languages) ...[
    [if (r['author'] != '') r['author'], r['title']].join(', '),
    for (final l in languages.cast<Json>()) ...[
      '\n${l['language']}',
      for (final (i, t) in _list(l, 'texts').indexed) ...[
        if (t['translator'] != null &&
            (i == 0 || t['translator'] != _list(l, 'texts')[i - 1]['translator']))
          ' translated by ${t['translator']}',
        '  ${t['id']}  '
            '${t['part'] == null && t['holds_other_works'] != true ? t['edition'] ?? t['title'] : t['title']} '
            '(${[t['licence'], if (t['holds_other_works'] == true) 'with other works', if (t['begins_at'] != null) 'from ${t['begins_at']}', if (t['installed'] == true) 'installed'].join('; ')})',
      ],
    ],
  ],
  if (r['more'] != null) '… ${r['more']} more',
  if (r['other_authors'] case final List<Object?> others) 'Also: ${others.join('; ')}',
  if (r['published_editions_unavailable'] == true) 'Published reader catalogue unavailable.',
].join('\n');
