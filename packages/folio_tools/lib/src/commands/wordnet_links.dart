part of '../commands.dart';

const _ciliSource =
    'https://raw.githubusercontent.com/globalwordnet/cili/a895d7ecb18019dda3443f98901e59d81ce8722b/ili-map-pwn30.tab';

final _pwn30SynsetPattern = RegExp(r'^[0-9]{8}-[anrsv]$');

Future<void>? _wordnetIliLoad;
Uint32List? _pwn30OffsetsCache;

// Keys use one 200M block per POS file, one bit for adjective satellites.
// Row 1 denotes i1. The generator verifies the complete monotonic sequence.
Uint32List _decodePwn30Offsets(int count, String delta) {
  final offsets = Uint32List(count);
  var offset = 0, shift = 0, row = 0;
  for (final byte in base64Decode(delta)) {
    offset += (byte & 127) << shift;
    if (byte < 128) {
      offsets[row++] = offset;
      shift = 0;
    } else {
      shift += 7;
    }
  }
  return offsets;
}

Future<void> _ensureWordnetIli() async {
  if (_pwn30OffsetsCache != null) return;
  await (_wordnetIliLoad ??= wordnet_ili_lib.loadLibrary());
  _pwn30OffsetsCache ??= _decodePwn30Offsets(wordnet_ili_lib.ciliCount, wordnet_ili_lib.ciliDelta);
}

const _ciliCredit =
    'Collaborative Interlingual Index © 2015–2016 Francis Bond · '
    'CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ · PWN30, delta encoding';

String? _pwn30Ili(String synset) {
  final offsets = _pwn30OffsetsCache;
  if (offsets == null || !_pwn30SynsetPattern.hasMatch(synset)) return null;
  final pos = synset[9];
  final key =
      'arvn'.indexOf(pos == 's' ? 'a' : pos) * 200000000 +
      int.parse(synset.substring(0, 8)) * 2 +
      (pos == 's' ? 1 : 0);
  var lo = 0, hi = offsets.length;
  while (lo < hi) {
    final mid = (lo + hi) >> 1;
    if (offsets[mid] < key) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  return lo < offsets.length && offsets[lo] == key ? 'i${lo + 1}' : null;
}

String? _omwSynset(Pack pack, int start, String text) {
  if (pack.layer('approximateMapping')?.value(start) == '1') return null;
  final id = pack.layer('synset')?.value(start) ?? '';
  // Earlier Arabic packs only had this importer-generated final line.
  const prefix = 'Princeton WordNet 3.0 synset: ';
  final line = text.trimRight().split('\n').last;
  if (!line.startsWith(prefix)) return id.isEmpty ? null : id;
  final printed = line.substring(prefix.length);
  if (id.isNotEmpty && id != printed) return null;
  return printed;
}

// A headword may have unrelated senses. Only follow the exact ILI and
// return lemmas from a single target synset at a time, never its article.
Iterable<Json> _matchingWordnetSenses(Pack pack, String ili) sync* {
  final index = pack.layer('ili');
  final lemma = pack.layer('lemma');
  if (index == null || !index.indexed || lemma == null) return;
  final term = index.terms.lowerBound(ili);
  if (term == index.terms.length || index.terms[term] != ili) return;
  final groups = <String, Map<String, String>>{};
  for (final token in index.firstPositions(term, index.count(term))) {
    final passage = pack.passageOf(token);
    final word = lemma.value(pack.start(passage));
    if (word.isEmpty) continue;
    for (final ann in pack.annotationsInRange(token, token + 1, type: 'wordnet')) {
      final synset = ann.data['synset'] ?? '';
      if (synset.isEmpty || ann.start != token || ann.data['ili'] != ili) continue;
      (groups[synset] ??= {})[pack.refs[passage]] = word;
    }
  }
  for (final MapEntry(key: synset, value: matches) in groups.entries) {
    yield {
      'dictionary': pack.info.id,
      'language': pack.info.language,
      'synset': synset,
      'ili': ili,
      'lemmas': matches.values.toSet().toList(),
      'refs': matches.keys.toList(),
      'licence': pack.info.licence.id,
      'attribution': pack.info.attribution,
      'source': pack.info.source,
    };
  }
}

Future<void> _linkWordnetEntries(Library library, Map<String, List<Json>> pending) async {
  if (pending.isEmpty) return;
  for (final info in library.packs) {
    if (info.references != 'lexicon' ||
        !const {('odenet', 'de'), ('oewn', 'en')}.contains((info.id, info.language))) {
      continue;
    }
    final target = await library.open(info.id);
    for (final MapEntry(key: ili, value: rows) in pending.entries) {
      final links = _matchingWordnetSenses(target, ili).toList();
      if (links.isEmpty) continue;
      for (final row in rows) {
        row['wordnetLinks'] = [...?row['wordnetLinks'] as List<Json>?, ...links];
      }
    }
  }
}

String _showWordnetLinks(Json entry) {
  final links = entry['wordnetLinks'];
  if (links is! List || links.isEmpty) return '';
  return [
    for (final link in links.cast<Json>())
      '${(link['language'] as String).toUpperCase()} · ${(link['lemmas'] as List).join(', ')} '
          '(${link['dictionary']} ${link['synset']}, ${link['ili']})\n'
          '[${link['licence']}] ${link['attribution']}',
    '$_ciliCredit · $_ciliSource\n',
  ].join('\n');
}
