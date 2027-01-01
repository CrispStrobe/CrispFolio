part of '../commands.dart';

String _credit(Json result) {
  final s = result['source'] as Json;
  return '[${s['licence']}] ${s['attribution']}';
}

List<int> _find(Pack pack, String ref) {
  final found = pack.resolve(ref);
  if (found.isEmpty) throw UserError('${pack.info.id} has no passage "$ref"');
  return found;
}

/// A passage as printed, or without Arabic case endings.
String _passageText(Pack pack, int p, {required bool caseEndings}) {
  if (caseEndings || !hasCaseEndings(pack.info.language)) return pack.passageText(p);
  final words = markedText(pack, pack.start(p), pack.end(p), marks: false, caseEndings: false);
  return '${pack.lead(p)}$words'.trim();
}

Future<Json> _read(Library library, Json a) async {
  final pack = await library.open(a['text'] as String);
  final found = _find(pack, a['ref'] as String);
  final limit = a['limit'] as int, view = a['view'] as String;
  if (!const {'columns', 'lines'}.contains(view)) {
    throw UserError('Unknown view "$view": use columns or lines');
  }
  final marks = _wantsMarks(pack, a);
  final caseEndings = _wantsCaseEndings(a);
  final other = switch (a['with']) {
    final String id => await library.open(id),
    _ => null,
  };
  final standoff = other == null ? null : await hydrateStandoffAlignment(library, pack, other);
  if (other != null && found.every((p) => partBeside(pack, p, other).isEmpty)) {
    throw UserError(
      '"${other.info.id}" has nothing that corresponds to this place. If it is a translation that '
      'is divided differently, try: folio align ${pack.info.id} ${other.info.id}',
    );
  }
  List<Json> only(List<int> passages) => [
    for (final q in passages)
      {'ref': other!.refs[q], 'text': _passageText(other, q, caseEndings: caseEndings)},
  ];
  final notesFrom = noteSourceOf(pack.info.id);
  return {
    'source': _source(pack.info),
    if (notesFrom != null &&
        found.take(limit).any((p) => pack.annotationsOf(p).any((n) => n.type == 'note')))
      'notes_from': notesFrom,
    if (other != null) ...{
      'beside': _source(other.info),
      if (standoff != null)
        'beside_alignment': standoff.methodLabel
      else if (registeredEditorialAlignment(pack, other) != null)
        'beside_alignment': 'chapter-estimate',
      // Terminals do not agree on where a line from right to left begins.
      'view': pack.info.rightToLeft || other.info.rightToLeft ? 'lines' : view,
    },
    'passages': [
      for (final p in found.take(limit))
        {
          'ref': pack.refs[p],
          'page': ?_page(pack, p),
          'place': ?citedPlace(pack, pack.start(p), pack.end(p)),
          'text': _passageText(pack, p, caseEndings: caseEndings),
          if (marks) ...{
            'marked':
                '${pack.lead(p)}${markedText(pack, pack.start(p), pack.end(p), caseEndings: caseEndings)}'
                    .trim(),
            'doubtful': [
              for (var t = pack.start(p); t < pack.end(p); t++)
                if (AddedMarks.of(pack, t, caseEndings: caseEndings)?.doubtful ?? false)
                  shownWord(pack, t, caseEndings: caseEndings),
            ],
          },
          if (other != null) ...{
            'aligned': [
              for (final l in alignedLines(pack, p, other))
                {
                  if (l.source case final s?)
                    'text': stretchText(pack, s, marks: marks, caseEndings: caseEndings),
                  if (l.other.isNotEmpty)
                    'beside': [
                      for (final s in l.other) stretchText(other, s, caseEndings: caseEndings),
                    ].join(' '),
                },
            ],
            for (final (name, passages) in [
              ('only_beside_before', onlyBeside(pack, p, other).before),
              ('only_beside_after', onlyBeside(pack, p, other).after),
            ])
              if (passages.isNotEmpty) name: only(passages),
          },
          'annotations': [
            for (final n in pack.annotationsOf(p))
              {
                'type': n.type,
                if (n.end > n.start) 'on': pack.text(n.start, n.end),
                'data': n.data,
              },
          ],
        },
    ],
    if (found.length > limit) 'more': found.length - limit,
  };
}

/// The marks by which a text is cited, a line for each kind: `line · 402a1 – 402a20`.
List<String> _milestones(List<Json> annotations) {
  final units = <String, List<String>>{};
  for (final a in annotations) {
    if (a['type'] != 'milestone') continue;
    final data = a['data'] as Map;
    // The place says it better.
    if (const {'PL', 'PG', besideUnit, leafUnit}.contains(data['unit'])) continue;
    units.putIfAbsent('${data['unit'] ?? ''}', () => []).add('${data['n'] ?? ''}');
  }
  return [
    for (final MapEntry(key: unit, value: at) in units.entries)
      '    [milestone] $unit · ${at.length == 1 ? at.first : '${at.first} – ${at.last}'}',
  ];
}

/// A passage as [_read] gives it, alone or with the text beside it.
String _showPassage(Json p, {required bool columns}) {
  final notes = [
    for (final a in _list(p, 'annotations'))
      if (a['type'] != 'milestone')
        '    [${a['type']}] ${a['on'] == null ? '' : '${a['on']}: '}${_remark(a['data'] as Map)}',
    ..._milestones(_list(p, 'annotations')),
    if (p['place'] case final place?) '    [place] $place',
  ];
  final marked = p['marked'] as String?, doubtful = (p['doubtful'] as List?) ?? const [];
  if (doubtful.isNotEmpty) notes.insert(0, '    doubtful marks: ${doubtful.join(', ')}');
  if (p['aligned'] == null) {
    return ['${p['ref']}  ${marked ?? p['text']}', ...notes].join('\n');
  }
  List<String> pairs(List<(String, String)> of) => columns
      ? textColumns(of)
      : [
          for (final (text, beside) in of) ...[
            if (text.isNotEmpty) '  $text',
            if (beside.isNotEmpty) '      $beside',
          ],
        ];
  return [
    for (final when in ['only_beside_before', '', 'only_beside_after'])
      if (when.isEmpty) ...[
        '${p['ref']}',
        ...pairs([
          for (final l in _list(p, 'aligned')) ('${l['text'] ?? ''}', '${l['beside'] ?? ''}'),
        ]),
        ...notes,
        '',
      ] else if (p[when] != null)
        for (final o in _list(p, when)) ...[
          '(${o['ref']})',
          ...pairs([('', '${o['text']}')]),
          '',
        ],
  ].join('\n');
}

/// Whether the marks that were added to [pack] are to be shown.
bool _wantsMarks(Pack pack, Json a) {
  final marks = a['marks'] as String;
  if (!const {'yes', 'no'}.contains(marks)) {
    throw UserError('Unknown value "$marks" for marks: use yes or no');
  }
  if (marks == 'yes' && !hasAddedMarks(pack.info)) {
    throw UserError('No marks were added to this text. Try: folio add-marks ${pack.info.id}');
  }
  return marks == 'yes';
}

bool _wantsCaseEndings(Json a) {
  final value = a['case_endings'] as String;
  if (!const {'yes', 'no'}.contains(value)) {
    throw UserError('Unknown value "$value" for case_endings: use yes or no');
  }
  return value == 'yes';
}

String? _page(Pack pack, int passage) =>
    pack.start(passage) < pack.end(passage) ? pack.page(pack.start(passage)) : null;

String _showHits(Json r) => [
  if (r['heading'] != null) '${r['heading']}',
  'Passages: ${r['passages']}, matches: ${r['matches']}',
  (r['distribution'] as Map).entries.map((e) => '${e.key} ${e.value}').join(', '),
  if (r['forms'] case final Map<Object?, Object?> f when f.length > 1)
    'Found as: ${f.entries.map((e) => '${e.key} ${e.value}').join(', ')}',
  for (final h in _list(r, 'hits')) '${h['ref']}  ${h['text']}',
  _credit(r),
].join('\n');

Future<Json> _search(Library library, Json a) async {
  final rawText = (a['text'] as String).trim();
  final Query query;
  try {
    query = Query.parse(a['query'] as String);
  } on FormatException catch (e) {
    throw UserError(e.message);
  }
  ResolvedSearchScope? resolvedScope;
  final List<String> ids;
  var all = false;
  var singleExplicit = false;
  if (rawText.startsWith('scope:')) {
    resolvedScope = _resolveScopeSpec(library, rawText);
    ids = resolvedScope.matchedIds;
  } else {
    final wanted = rawText.split(',').map((t) => t.trim()).toList();
    all = wanted.contains('all');
    ids = all ? _readable(library) : [for (final w in wanted) ...await _installedTexts(library, w)];
    singleExplicit = !all && wanted.length == 1 && ids.length == 1;
  }
  if (singleExplicit) {
    final pack = await library.open(ids.single);
    final overlays = query.usesGraph
        ? await _overlaysOf(library, pack.info.id)
        : const <GraphOverlay>[];
    final graph = query.usesGraph ? CorpusGraph.of(pack, overlays: overlays) : null;
    final singleResult = _searchOne(pack, query, a, 20, graph: graph, overlays: overlays);
    if (library is SearchScopeLibrary) {
      library.searchScopes.recordQuery(
        query: a['query'] as String,
        layers: query.layers,
        lastMatchCount: singleResult['matches'] as int?,
      );
      await library.saveSearchScopes();
    }
    return singleResult;
  }
  final found = <Json>[], nothing = <String>[], skipped = <String, String>{};
  var totalMatches = 0;
  for (final id in ids) {
    final pack = await openOnce(library, id);
    final overlays = query.usesGraph
        ? await _overlaysOf(library, pack.info.id)
        : const <GraphOverlay>[];
    final graph = query.usesGraph ? CorpusGraph.of(pack, overlays: overlays) : null;
    try {
      final result = _searchOne(pack, query, a, 3, graph: graph, overlays: overlays);
      if (result['passages'] == 0) {
        nothing.add(id);
      } else {
        totalMatches += result['matches'] as int? ?? 0;
        found.add({'heading': pack.info.title, ...result});
      }
    } on UserError catch (e) {
      skipped[id] = e.message;
    }
  }
  if (library is SearchScopeLibrary) {
    library.searchScopes.recordQuery(
      query: a['query'] as String,
      scopeId: resolvedScope?.scope.id,
      scopeName: resolvedScope?.scope.name,
      layers: query.layers,
      lastMatchCount: totalMatches,
    );
    await library.saveSearchScopes();
  }
  return {
    'texts': found,
    'nothing': nothing,
    if (skipped.isNotEmpty) 'skipped': skipped,
    if (resolvedScope != null) 'scope': resolvedScope.toJson(),
  };
}

/// Texts, without dictionaries and notes.
List<String> _readable(Library library) => [
  for (final p in library.packs)
    if (const {'bible', 'plain'}.contains(p.references)) p.id,
];

Json _searchOne(
  Pack pack,
  Query query,
  Json a,
  int limit, {
  CorpusGraph? graph,
  List<GraphOverlay> overlays = const [],
}) {
  try {
    query.checkLayers(pack, graph: graph);
  } on FormatException catch (e) {
    throw UserError(e.message);
  }
  var hits = query.run(pack, graph: graph);
  if (a['within'] case final String within) {
    final inside = _find(pack, within).toSet();
    hits = [
      for (final h in hits)
        if (inside.contains(h.passage)) h,
    ];
  }
  switch (a['order']) {
    case 'relevance':
      hits = byRelevance(pack, hits);
    case 'text' || null:
      break;
    case final other:
      throw UserError('Unknown order "$other": use text or relevance');
  }
  final language = pack.info.language;
  final textLayer = pack.layer('text')!, afterLayer = pack.layer('after')!;
  final singleForm = <int, String>{};
  final plainGap = <int, bool>{};
  bool isPlainGap(String s) {
    for (var i = 0; i < s.length; i++) {
      final c = s.codeUnitAt(i);
      if (c >= 0x80 ||
          (c >= 0x30 && c <= 0x39) ||
          (c >= 0x41 && c <= 0x5A) ||
          (c >= 0x61 && c <= 0x7A)) {
        return false;
      }
    }
    return true;
  }

  final forms = <String, int>{};
  for (final h in hits) {
    for (final s in h.spans) {
      final String form;
      if (s.end == s.start + 1 &&
          (plainGap[afterLayer.id(s.start)] ??= isPlainGap(afterLayer.value(s.start)))) {
        final tid = textLayer.id(s.start);
        form = singleForm[tid] ??= () {
          final words = wordsOf(textLayer.value(s.start), language);
          if (words.length == 1) return fold(words.first, language);
          return [for (final w in words) fold(w, language)].join(' ');
        }();
      } else {
        final words = wordsOf(pack.text(s.start, s.end), language);
        form = words.length == 1
            ? fold(words.first, language)
            : [for (final w in words) fold(w, language)].join(' ');
      }
      forms.update(form, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  final common = forms.entries.toList()..sort((x, y) => y.value.compareTo(x.value));
  final distribution = <String, int>{};
  for (final h in hits) {
    distribution.update(pack.partOf(h.passage), (n) => n + 1, ifAbsent: () => 1);
  }
  return {
    'source': _source(pack.info),
    if (overlays.isNotEmpty) 'overlays': _overlaySources(overlays),
    'passages': hits.length,
    'matches': hits.fold<int>(0, (n, h) => n + h.spans.length),
    'distribution': distribution,
    'forms': Map.fromEntries(common.take(12)),
    'hits': [
      for (final h in hits.skip(a['offset'] as int).take(a['limit'] as int? ?? limit))
        {
          'ref': pack.refs[h.passage],
          ..._excerpt(pack, h),
          'matches': [for (final s in h.spans) pack.text(s.start, s.end)],
        },
    ],
  };
}

/// The passage, or the part around the first match if it is long.
Json _excerpt(Pack pack, Hit hit) {
  const around = 20;
  final start = pack.start(hit.passage), end = pack.end(hit.passage);
  if (end - start <= 80) return {'text': pack.passageText(hit.passage)};
  final span = hit.spans.first;
  final from = span.start - around <= start ? start : span.start - around;
  final to = span.end + around >= end ? end : span.end + around;
  return {
    'text': '${from > start ? '… ' : ''}${pack.text(from, to)}${to < end ? ' …' : ''}',
    'shortened': true,
  };
}
