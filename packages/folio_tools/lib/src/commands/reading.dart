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

Future<Json> _read(Library library, Json a) async {
  final pack = await library.open(a['text'] as String);
  final found = _find(pack, a['ref'] as String);
  final limit = a['limit'] as int;
  return {
    'source': _source(pack.info),
    'passages': [
      for (final p in found.take(limit))
        {
          'ref': pack.refs[p],
          'page': ?_page(pack, p),
          'text': pack.passageText(p),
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
  final wanted = (a['text'] as String).split(',').map((t) => t.trim()).toList();
  final Query query;
  try {
    query = Query.parse(a['query'] as String);
  } on FormatException catch (e) {
    throw UserError(e.message);
  }
  if (wanted.length == 1 && wanted.first != 'all') {
    return _searchOne(await library.open(wanted.first), query, a, 20);
  }
  final found = <Json>[], nothing = <String>[], skipped = <String, String>{};
  for (final id in wanted.contains('all') ? _readable(library) : wanted) {
    final pack = await library.open(id);
    try {
      final result = _searchOne(pack, query, a, 3);
      if (result['passages'] == 0) {
        nothing.add(id);
      } else {
        found.add({'heading': pack.info.title, ...result});
      }
    } on UserError catch (e) {
      skipped[id] = e.message;
    }
  }
  return {'texts': found, 'nothing': nothing, if (skipped.isNotEmpty) 'skipped': skipped};
}

/// Texts, without dictionaries and notes.
List<String> _readable(Library library) => [
  for (final p in library.packs)
    if (const {'bible', 'plain'}.contains(p.references)) p.id,
];

Json _searchOne(Pack pack, Query query, Json a, int limit) {
  try {
    query.checkLayers(pack);
  } on FormatException catch (e) {
    throw UserError(e.message);
  }
  var hits = query.run(pack);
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
  final forms = <String, int>{};
  for (final h in hits) {
    for (final s in h.spans) {
      final form = [
        for (final w in wordsOf(pack.text(s.start, s.end), language)) fold(w, language),
      ].join(' ');
      forms.update(form, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  final common = forms.entries.toList()..sort((x, y) => y.value.compareTo(x.value));
  final distribution = <String, int>{};
  for (final h in hits) {
    distribution.update(pack.refs[h.passage].split('.').first, (n) => n + 1, ifAbsent: () => 1);
  }
  return {
    'source': _source(pack.info),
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
