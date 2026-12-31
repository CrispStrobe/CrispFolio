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
  final rawText = (a['text'] as String).trim();
  ResolvedSearchScope? resolvedScope;
  final readable = _readable(library).toSet();
  final languages = {for (final p in library.packs) p.id: p.language.split('-').first};
  final Set<String> ids;
  if (rawText.startsWith('scope:')) {
    resolvedScope = _resolveScopeSpec(library, rawText);
    ids = resolvedScope.matchedIds.toSet();
  } else {
    final requested = rawText.split(',').map((s) => s.trim()).toSet();
    if (requested.contains('') || (requested.contains('all') && requested.length > 1)) {
      throw UserError('Choose text ids or all');
    }
    ids = requested.contains('all') ? readable : requested;
  }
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
    final foldedLemma = mode == 'lemma' ? pack.layer('lemma~') : null;
    var count = 0, places = 0, covered = 0, tokens = 0;

    // Indexed fast path when scanning the whole pack without a morph filter.
    final matchLayer = mode == 'lemma' ? (foldedLemma ?? keys) : keys;
    if (section == null && morph == null && keys.indexed && matchLayer.indexed) {
      tokens = pack.passageCount == 0 ? 0 : pack.tokenCount;
      final emptyCount = keys.terms.length > 0 && keys.terms[0].isEmpty ? keys.count(0) : 0;
      covered = tokens - emptyCount;
      Uint32List? positions;
      if (strong != null) {
        final matchedIds = <int>[];
        var matchedCount = 0;
        final terms = keys.terms;
        for (var i = 0; i < terms.length; i++) {
          final raw = terms[i];
          if (raw.isNotEmpty && strong(raw)) {
            matchedIds.add(i);
            matchedCount += keys.count(i);
          }
        }
        if (matchedCount > 0) {
          positions = Uint32List(matchedCount);
          var at = 0;
          for (final termId in matchedIds) {
            at = keys.positions(termId, positions, at);
          }
          if (matchedIds.length > 1) positions.sort();
          count = at;
        }
      } else if (mode == 'lemma' && foldedLemma == null) {
        final matchedIds = <int>[];
        var matchedCount = 0;
        final terms = keys.terms;
        for (var i = 0; i < terms.length; i++) {
          final raw = terms[i];
          if (raw.isNotEmpty && fold(raw, info.language) == target) {
            matchedIds.add(i);
            matchedCount += keys.count(i);
          }
        }
        if (matchedCount > 0) {
          positions = Uint32List(matchedCount);
          var at = 0;
          for (final termId in matchedIds) {
            at = keys.positions(termId, positions, at);
          }
          if (matchedIds.length > 1) positions.sort();
          count = at;
        }
      } else {
        final at = matchLayer.terms.lowerBound(target);
        if (at < matchLayer.terms.length && matchLayer.terms[at] == target) {
          count = matchLayer.count(at);
          if (count > 0) {
            positions = Uint32List(count);
            matchLayer.positions(at, positions, 0);
          }
        }
      }
      if (positions != null && count > 0) {
        var lastPassage = -1, lastPassageEnd = 0;
        for (var i = 0; i < count; i++) {
          if (i % 4096 == 0 && isRequestCancelled()) throw UserError('Concordance cancelled');
          final t = positions[i];
          if (t >= lastPassageEnd) {
            lastPassage = pack.passageOf(t);
            lastPassageEnd = pack.end(lastPassage);
            places++;
          }
          if (i >= offset && hits.length < limit) {
            hits.add(
              studyContext(pack, (
                ref: pack.refs[lastPassage],
                token: t,
                form: surface.value(t),
                pos: pos?.value(t) ?? '',
                morph: tags?.value(t) ?? '',
              )),
            );
          }
        }
      }
    } else {
      final emptyKeyId = keys.terms.length > 0 && keys.terms[0].isEmpty ? 0 : -1;
      final emptyMorphId = tags != null && tags.terms.length > 0 && tags.terms[0].isEmpty ? 0 : -1;
      final int morphId;
      if (morph != null) {
        final mAt = tags!.terms.lowerBound(morph);
        morphId = mAt < tags.terms.length && tags.terms[mAt] == morph ? mAt : -1;
      } else {
        morphId = -1;
      }
      final int? targetId;
      if (strong == null && (mode != 'lemma' || foldedLemma != null)) {
        final tAt = matchLayer.terms.lowerBound(target);
        targetId = tAt < matchLayer.terms.length && matchLayer.terms[tAt] == target ? tAt : -1;
      } else {
        targetId = null;
      }
      for (var p = 0; p < pack.passageCount; p++) {
        if (p % 1024 == 0 && isRequestCancelled()) throw UserError('Concordance cancelled');
        final ref = pack.refs[p];
        if (section != null && studySection(ref) != section) continue;
        final before = count;
        for (var t = pack.start(p); t < pack.end(p); t++) {
          tokens++;
          if (keys.id(t) == emptyKeyId || (morph != null && tags!.id(t) == emptyMorphId)) continue;
          covered++;
          if (morph != null && tags!.id(t) != morphId) continue;
          if (targetId != null) {
            if (matchLayer.id(t) != targetId) continue;
          } else {
            final key = keys.value(t);
            if (strong != null ? !strong(key) : fold(key, info.language) != target) continue;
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
    'scope': ?resolvedScope?.toJson(),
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
