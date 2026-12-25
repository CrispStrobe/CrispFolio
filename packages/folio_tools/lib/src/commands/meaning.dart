part of '../commands.dart';

const _glossary = Param(
  'glossary',
  'Words of the source and how to render them, one on each line: "deus = God". Alternatives '
      'with a slash',
  table: true,
);

const _meaningModel = Param(
  'model',
  'A certain model, as list_reading_aids gives it: "meaning-hebrew" compares Hebrew texts only',
);

Future<(MeaningLibrary, MeaningIndex)> _meaningOf(
  Library library,
  Pack pack,
  Json a, {
  bool begin = false,
}) async {
  if (library is! MeaningLibrary) throw UserError('Search by meaning is not available here');
  final model = a['model'] as String?;
  final index = await (begin ? beginMeaning : openMeaning)(library, pack, model: model);
  if (index != null) return (library, index);
  final small = meaningModel(model ?? 'meaning');
  throw UserError(
    'This needs a model. Try: folio get ${small.id} (${small.megabytes} MB, ${small.credit})',
  );
}

Future<Json> _prepare(Library library, Json a) async {
  final pack = await library.open(a['text'] as String), minutes = a['minutes'] as int;
  final (models, index) = await _meaningOf(library, pack, a, begin: true);
  if (!index.complete && !models.installedModels.contains(index.model)) {
    throw UserError('This needs the model again. Try: folio get ${index.model}');
  }
  final clock = Stopwatch()..start();
  await for (final done in prepareMeaning(models, index)) {
    reportProgress(done, total: index.pieces.length);
    if (isRequestCancelled() || clock.elapsed.inMinutes >= minutes) break;
  }
  return {'text': pack.info.id, 'done': index.done, 'of': index.pieces.length};
}

Future<Json> _meaning(Library library, Json a) async {
  final limit = a['limit'] as int;
  final Meaning what;
  Pack? own;
  final around = <int>{};
  if (a['query'] case final String words when words.trim().isNotEmpty) {
    what = Meaning.words(words);
  } else if ((a['from'], a['ref']) case (final String from, final String ref)) {
    own = await library.open(from);
    around.addAll(_find(own, ref));
    what = Meaning.place(own, own.start(around.first), own.end(around.last));
  } else {
    throw UserError('Give a query, or the example passage with from and ref');
  }
  final texts = <Json>[];
  for (final id in (a['text'] as String).split(',')) {
    final pack = await library.open(id.trim());
    final (models, index) = await _meaningOf(library, pack, a);
    if (index.done == 0) throw UserError('First prepare this text: folio prepare ${pack.info.id}');
    final hits = index.nearest(
      await what.directionIn(models, index),
      limit: limit,
      where: identical(pack, own) ? (p) => !around.contains(p) : null,
    );
    texts.add({
      'source': _source(pack.info),
      if (!index.complete) 'ready': '${index.done * 100 ~/ index.pieces.length} %',
      'hits': [
        for (final h in hits)
          {
            'ref': pack.refs[h.passage],
            'closeness': double.parse(h.score.toStringAsFixed(2)),
            'text': pack.text(h.start, h.end).trim(),
          },
      ],
    });
  }
  return {'texts': texts};
}

Future<Json> _wordStatistics(Library library, Json a) async {
  final pack = await library.open(a['text'] as String), limit = a['limit'] as int;
  final within = a['within'] as String?, against = a['against'] as String?;
  final passages = within == null ? null : _find(pack, within);
  final statistics = WordStatistics(pack);
  List<Json> words(List<WordCount> list, {bool compared = true}) => [
    for (final w in list)
      {
        'word': w.word,
        'count': w.count,
        if (compared) ...{
          'expected': double.parse(w.expected.toStringAsFixed(1)),
          'weight': w.weight.round(),
        },
      },
  ];
  final source = {'source': _source(pack.info)};
  if (a['query'] case final String text) {
    final List<Hit> hits;
    try {
      final query = Query.parse(text)..checkLayers(pack);
      final inside = passages?.toSet();
      hits = [
        for (final h in query.run(pack))
          if (inside?.contains(h.passage) ?? true) h,
      ];
    } on FormatException catch (e) {
      throw UserError(e.message);
    }
    final parts = spread(pack, hits);
    return {
      ...source,
      'matches': hits.fold<int>(0, (n, h) => n + h.spans.length),
      // Every paragraph can be a part of its own; then the list says nothing.
      if (parts.length <= 100)
        'spread': [
          for (final p in parts)
            {
              'part': p.part,
              'matches': p.matches,
              'per_10000': double.parse(p.rate.toStringAsFixed(1)),
            },
        ],
      'near': words(statistics.near(hits, limit: limit)),
    };
  }
  final others = against?.split(',').map((t) => t.trim());
  return {
    ...source,
    'characteristic': passages != null
        ? words(statistics.characteristicOf(passages, limit: limit))
        : others == null
        ? const <Json>[]
        : words(
            WordStatistics.characteristic(pack, [
              for (final id in others) await library.open(id),
            ], limit: limit),
          ),
    'frequent': words(statistics.frequent(passages: passages, limit: limit), compared: false),
  };
}

Future<Json> _lemmas(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final pack = await library.open(a['text'] as String), info = pack.info;
  if (pack.layerNames.contains('lemma') && !info.notes.contains(lemmaNote)) {
    throw UserError('${info.id} has dictionary forms already');
  }
  final sources = await lemmaSources(library, info);
  if (sources.isEmpty) {
    final lists = [formsFor(info), inflectionFor(info)].nonNulls;
    throw UserError(
      'Nothing to learn dictionary forms from. '
      '${lists.isEmpty ? 'There is no list for "${info.language}" yet' : 'Try: folio get ${lists.map((e) => e.info().id).join(' ')} (${lists.fold<num>(0, (n, e) => n + e.megabytes)} MB)'}',
    );
  }
  final bytes = addLemmas(pack, [for (final s in sources) await library.open(s)]);
  await library.store(bytes);
  final lemmas = Pack.open(bytes).layer('lemma')!;
  return {
    'text': info.id,
    'words': pack.tokenCount,
    'known': [
      for (var t = 0; t < pack.tokenCount; t++)
        if (lemmas.value(t).isNotEmpty) t,
    ].length,
    'learnt_from': sources,
    if (inflectionFor(info)?.info().id case final id? when !sources.contains(id)) 'better_with': id,
  };
}

Future<Json> _analyse(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final pack = await library.open(a['text'] as String), info = pack.info;
  if (a['from'] case final String from) {
    if (pack.layerNames.contains('morph') && !isGuessed(info) && !isAnalysisTakenOver(info)) {
      throw UserError('People have analysed the words of "${info.id}" already');
    }
    final (:bytes, :same) = addAnalysisOf(pack, await library.open(from));
    await library.store(bytes);
    return {'text': info.id, 'from': from, 'words': pack.tokenCount, 'same': same};
  }
  final wanted = a['model'] as String?;
  // What people have found out about the words stays; only names are added.
  final isDone = pack.layerNames.contains('morph') && !isGuessed(info);
  final fitting = [
    for (final m in analysisFor(info))
      if (wanted == null || m.id == wanted) isDone && m.knowsNames ? m.forNames : m,
    if (nameModelFor(info) case final m? when m.id == wanted) m,
  ];
  if (fitting.isEmpty) {
    throw UserError(
      'There is no such model for the language "${info.language}". Models: '
      '${[...analysisModels, ...nameModels].map((m) => '${m.id} (${m.language})').join(', ')}',
    );
  }
  final models = library is ModelLibrary ? library as ModelLibrary : null;
  final model = fitting.where((m) => models?.installedModels.contains(m.id) ?? false).firstOrNull;
  if (models == null || model == null) {
    throw UserError('Try first: folio get ${fitting.first.id} (${fitting.first.megabytes} MB)');
  }
  if (!model.names && isDone) {
    throw UserError('People have analysed the words of "${info.id}" already');
  }
  final bytes = await models.analyse(PackBuilder.from(pack).build(), model);
  await library.store(bytes);
  return {
    'text': info.id,
    'words': pack.tokenCount,
    if (model.names) 'only_names': true,
    if (model.names || model.knowsNames)
      'names': namesIn(Pack.open(bytes)).fold<int>(0, (n, f) => n + f.tokens.length),
    if (model.names && isDone) 'note': 'Only the names are new: people have analysed the words.',
    'credit': model.credit,
  };
}

Future<Json> _names(Library library, Json a) async {
  final pack = await library.open(a['text'] as String), info = pack.info;
  final kind = a['kind'] as String?, within = a['within'] as String?, limit = a['limit'] as int;
  if (kind != null && !nameKinds.contains(kind)) {
    throw UserError('Unknown kind "$kind": use ${nameKinds.join(', ')}');
  }
  if (pack.layer(nameLayer) == null) {
    final model = nameModelFor(info);
    final here = library is ModelLibrary && library.installedModels.contains(model?.id);
    throw UserError(
      model == null
          ? 'There is no program yet that finds names in the language "${info.language}"'
          : 'The names in "${info.id}" have not been looked for. Try: '
                '${here ? '' : 'folio get ${model.id} (${model.megabytes} MB), then '}'
                'folio analyse ${info.id} --model=${model.id}',
    );
  }
  final found = namesIn(pack, kind: kind, passages: within == null ? null : _find(pack, within));
  return {
    'source': _source(info),
    'note': 'A program found the names. Some are missing or of the wrong kind.',
    if (!pack.layerNames.contains('lemma'))
      'advice':
          'The forms of a name stand apart, since the text has no dictionary forms. '
          'Try: folio lemmas ${info.id}',
    'names': [
      for (final n in found.take(limit))
        () {
          final places = {for (final t in n.tokens) pack.refs[pack.passageOf(t)]};
          return {
            'name': n.name,
            'kind': n.kind,
            'count': n.tokens.length,
            'places': places.take(3).toList(),
            if (places.length > 3) 'more_places': true,
          };
        }(),
    ],
    if (found.length > limit) 'more': found.length - limit,
  };
}

Future<Json> _meanings(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final pack = await library.open(a['text'] as String), info = pack.info;
  final entry = meaningsFor(info, readers: [a['for'] as String]);
  if (entry == null) {
    throw UserError('Meanings by place exist for the Greek New Testament and the Hebrew Bible');
  }
  final dictionary = entry.info();
  if (!library.packs.any((p) => p.id == dictionary.id)) {
    throw UserError('Try first: folio get ${dictionary.id} (${entry.megabytes} MB)');
  }
  final bytes = addMeanings(pack, await library.open(dictionary.id));
  await library.store(bytes);
  final senses = Pack.open(bytes).layer('sense')!;
  return {
    'text': info.id,
    'words': pack.tokenCount,
    'known': [
      for (var t = 0; t < pack.tokenCount; t++)
        if (senses.value(t).isNotEmpty) t,
    ].length,
    'from': dictionary.title,
  };
}

// ParallelFinder sorts the two lists independently. Pair occurrences of each
// key in reading order, even when the words change order between texts.
List<Json> _parallelMatches(Pack pack, Pack other, Parallel p) {
  final lemmas = pack.layer('lemma~') != null && other.layer('lemma~') != null;
  (String, String) key(Pack book, int t) {
    final lemma = lemmas ? book.layer('lemma~')!.value(t) : '';
    final form = book.layer('word') ?? book.layer('form')!;
    final term = lemma.isEmpty ? form.value(t) : lemma;
    return (lemma.isEmpty ? 'form' : 'lemma', spellingKey(term, book.info.language));
  }

  final positions = <(String, String), List<int>>{};
  for (final t in p.otherShared.reversed) {
    (positions[key(other, t)] ??= []).add(t);
  }
  final matches = <Json>[];
  for (final t in p.shared) {
    final k = key(pack, t);
    final u = positions[k]!.removeLast();
    matches.add({
      'token': t,
      'other_token': u,
      'word': pack.layer('text')!.value(t),
      'other_word': other.layer('text')!.value(u),
      'basis': k.$1,
      'key': k.$2,
    });
  }
  return matches;
}

Iterable<String> _parallelCredits(Json result) sync* {
  final places = _list(result, 'places');
  if (places.isEmpty) return;
  final seen = <String>{};
  final source = result['source'] as Json;
  for (final s in [source, for (final p in places) p['other_source'] as Json]) {
    if (!seen.add(s['id'] as String)) continue;
    final edition = s['edition'] ?? s['title'];
    yield '${s['id']} · $edition [${s['licence']}] ${s['attribution']}';
  }
}

String _showParallel(Json p) {
  final pairs = [
    for (final m in _list(p, 'matches'))
      '${m['word']} ↔ ${m['other_word']} (${m['basis']} ${m['key']})',
  ];
  String range(String prefix) {
    final start = p['${prefix}ref'], end = p['${prefix}end_ref'];
    return start == end ? '$start' : '$start–$end';
  }

  return '${range('')}  ${p['text']}\n'
      '  = ${p['in']} ${range('other_')}  ${p['other_text']}\n'
      '    ${p['score']}: ${pairs.join(' · ')}\n';
}

Future<Json> _parallels(Library library, Json a) async {
  final pack = await library.open(a['text'] as String), limit = a['limit'] as int;
  final ref = a['ref'] as String?;
  final passages = ref == null ? null : _find(pack, ref);
  final found = await similarPlaces(
    library,
    pack,
    from: passages == null ? null : pack.start(passages.first),
    to: passages == null ? null : pack.end(passages.last),
    texts: (a['with'] as String?)?.split(',').map((t) => t.trim()).toList(),
  );
  String text(Pack p, int from, int to) => p.text(from, to).replaceAll(RegExp(r'\s+'), ' ').trim();
  return {
    'source': _source(pack.info),
    'places': [
      for (final (pack: other, parallel: p) in found.take(limit))
        {
          'ref': pack.refs[pack.passageOf(p.start)],
          'text': text(pack, p.start, p.end),
          'end_ref': pack.refs[pack.passageOf(p.end - 1)],
          'in': other.info.id,
          'other_source': _source(other.info),
          'other_end_ref': other.refs[other.passageOf(p.otherEnd - 1)],
          'other_ref': other.refs[other.passageOf(p.otherStart)],
          'other_text': text(other, p.otherStart, p.otherEnd),
          'shared': [for (final t in p.shared) pack.layer('text')!.value(t)],
          'matches': _parallelMatches(pack, other, p),
          'score': p.score.round(),
        },
    ],
    if (found.length > limit) 'more': found.length - limit,
  };
}

Future<Json> _aids(Library library, Json a) async {
  final id = a['text'] as String;
  final info =
      library.packs.where((p) => p.id == id).firstOrNull ??
      (throw UserError('The text "$id" is not installed'));
  final pack = await library.open(id), packs = {for (final p in library.packs) p.id};
  final models = library is ModelLibrary ? library.installedModels : const <String>{};
  final readers = [for (final l in (a['for'] as String).split(',')) l.trim()];
  final edition = await analysedEdition(info);
  return {
    'text': id,
    'language': info.language,
    'aids': [
      for (final aid in aidsFor(info, readers: readers, edition: edition))
        if (isOffered(aid, pack))
          {
            'kind': aid.kind.title,
            'id': aid.id,
            'title': aid.title,
            if (aid.targets.isNotEmpty) 'into': aid.targets,
            'megabytes': aid.megabytes,
            'licence': aid.licence,
            'installed': aid.entry != null ? packs.contains(aid.id) : models.contains(aid.id),
          },
    ],
  };
}
