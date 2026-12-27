part of '../commands.dart';

const _kwicCommand = Command(
  'kwic',
  'corpus_concordance',
  'Compare token and passage counts across installed editions. Each sample has five '
      'words of context on either side within the passage. Counts include parallel editions '
      'separately. Missing lexical layers are reported. Only base tokens are counted.',
  [
    Param('text', 'Comma-separated installed text IDs or all', required: true),
    Param('word', 'One written word, lemma or Strong number', required: true),
    Param('mode', 'form (folded), exact, lemma or strong', fallback: 'form'),
    Param('language', 'Optional primary language code such as grc'),
    Param('morph', 'Optional exact morphological tag'),
    Param('section', 'Optional top-level section such as JHN'),
    Param('limit', 'Samples per edition, up to 100', type: 'integer', fallback: 5),
    Param('offset', 'Matching tokens to skip per edition', type: 'integer', fallback: 0),
  ],
  _kwic,
  _showKwic,
);

Future<Json> _kwic(Library library, Json a) async {
  final mode = a['mode'] as String;
  final word = (a['word'] as String).trim();
  final limit = a['limit'] as int, offset = a['offset'] as int;
  final lang = a['language'] as String?, morph = a['morph'] as String?;
  final section = a['section'] as String?;
  if (word.isEmpty || RegExp(r'\s').hasMatch(word)) throw UserError('Expected one word');
  if (limit > 100) throw UserError('At most 100 samples per edition');
  final layer = switch (mode) {
    'form' => 'form',
    'exact' => 'text',
    'lemma' => 'lemma',
    'strong' when isStrongNumber(word) => 'strong',
    'strong' => throw UserError('Include H or G in the Strong number'),
    _ => throw UserError('Unknown concordance mode "$mode"'),
  };
  final requested = (a['text'] as String).split(',').map((s) => s.trim()).toSet();
  if (requested.contains('') || (requested.contains('all') && requested.length > 1)) {
    throw UserError('Choose text ids or all');
  }
  final readable = _readable(library).toSet();
  final languages = {for (final p in library.packs) p.id: p.language.split('-').first};
  final ids = requested.contains('all') ? readable : requested;
  final skipped = <String, String>{}, editions = <Json>[];
  final strong = mode == 'strong' ? strongMatcher(word) : null;
  var total = 0, passages = 0;
  for (final id in ids) {
    if (isRequestCancelled()) throw UserError('Concordance cancelled');
    if (!readable.contains(id)) {
      skipped[id] = 'No installed base text';
      continue;
    }
    if (lang != null && languages[id] != lang) {
      skipped[id] = 'Language filter';
      continue;
    }
    final pack = await openOnce(library, id);
    final info = pack.info;
    final keys = pack.layer(layer), tags = pack.layer('morph');
    if (keys == null || (morph != null && tags == null)) {
      skipped[id] = keys == null ? 'Missing $layer' : 'Missing morph';
      continue;
    }
    final target = mode == 'exact' ? word : fold(word, info.language);
    if (target.isEmpty) throw UserError('The search word has no searchable characters');
    final hits = <Json>[];
    final surface = pack.layer('text')!, pos = pack.layer('pos');
    var count = 0, places = 0, covered = 0, tokens = 0;
    for (var p = 0; p < pack.passageCount; p++) {
      if (p % 1024 == 0 && isRequestCancelled()) throw UserError('Concordance cancelled');
      final ref = pack.refs[p];
      if (section != null && studySection(ref) != section) continue;
      final before = count;
      for (var t = pack.start(p); t < pack.end(p); t++) {
        tokens++;
        final key = keys.value(t);
        if (key.isEmpty || (morph != null && tags!.value(t).isEmpty)) continue;
        covered++;
        if (morph != null && tags!.value(t) != morph) continue;
        if (strong != null
            ? !strong(key)
            : (mode == 'lemma' ? fold(key, info.language) : key) != target) {
          continue;
        }
        count++;
        if (count <= offset || hits.length >= limit) continue;
        hits.add(
          studyContext(pack, (
            ref: ref,
            token: t,
            form: surface.value(t),
            pos: pos?.value(t) ?? '',
            morph: tags?.value(t) ?? '',
          )),
        );
      }
      if (count > before) places++;
    }
    total += count;
    passages += places;
    editions.add({
      'source': {
        ..._source(info),
        'language': info.language,
        'revision': ?info.revision,
        'url': info.source,
      },
      'tokens': tokens,
      'covered_tokens': covered,
      'occurrences': count,
      'passages': places,
      'per_10000_covered_tokens': covered == 0 ? null : count * 10000 / covered,
      'samples': hits,
    });
  }
  return {
    'query': a,
    'occurrences': total,
    'passages': passages,
    'editions': editions,
    'skipped': skipped,
  };
}

String _showKwic(Json result) => [
  '${result['occurrences']} occurrences in ${result['passages']} edition passages',
  for (final e in _list(result, 'editions')) ...[
    "${(e['source'] as Json)['id']} · ${e['occurrences']} occurrences · ${e['covered_tokens']}/${e['tokens']} tokens covered",
    if (e['per_10000_covered_tokens'] case final double rate)
      "${e['passages']} passages · ${rate.toStringAsFixed(2)} per 10,000 covered tokens",
    for (final h in _list(e, 'samples'))
      "${h['ref']} #${h['position']}  ${h['left']}  [${h['form']}]  ${h['right']}",
    _credit(e),
  ],
  for (final item in (result['skipped'] as Map).entries) 'Skipped ${item.key} · ${item.value}',
].join('\n');
