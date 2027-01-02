import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';

import 'report.dart';

const quranMorphologyEdition = 'Quranic Arabic Corpus (morphology, version 0.4)';
const _columns = 'LOCATION\tFORM\tTAG\tFEATURES';

bool isQuranMorphology(String text) =>
    text.substring(0, text.length.clamp(0, 4096)).contains(quranMorphologyEdition);

// Extended Buckwalter, https://corpus.quran.com/java/buckwalter.jsp
// Keep the source's homograph suffix 2 distinct from the unnumbered lemma.
const _ascii = "'>&<}AbptvjHxd*rzs\$SDTZEg_fqklmnhwYyFNKaiu~o^#`{:@\"[;,.!-+%] 2";
const _arabic =
    'ءأؤإئابةتثجحخدذرزسشصضطظعغـفقكلمنهوىيًٌٍَُِّْٰٓٔٱ'
    '\u06dc\u06df\u06e0\u06e2\u06e3\u06e5\u06e6\u06e8\u06ea\u06eb\u06ec\u06ed 2';
final _characters = {for (var i = 0; i < _ascii.length; i++) _ascii[i]: _arabic[i]};

final _address = RegExp(r'^\(([1-9]\d{0,2}):([1-9]\d{0,2}):([1-9]\d{0,2}):([1-9]\d?)\)$');
final _agreement = RegExp(r'^([123]?)([MF]?)([SDP]?)$');

/// Preserve the original feature string and tag as well as searchable features
/// shared with the other editions. A particle named ACC is not accusative case.
Map<String, String> _layers(String tag, String features, String Function(String) arabic) {
  final fields = features.split('|');
  final layers = <String, String>{
    'tag': tag,
    'segment': fields.first,
    'analysis': features,
    'pos': switch (tag) {
      'V' => 'verb',
      'N' || 'IMPN' => 'noun',
      'PN' => 'name',
      'ADJ' => 'adj',
      'PRON' || 'DEM' || 'REL' => 'pron',
      'LOC' || 'T' => 'adv',
      'P' => 'prep',
      'DET' => 'det',
      'CONJ' => 'conj',
      _ => 'ptcl',
    },
  };
  final morph = <String>[if (tag == 'DEM') 'PronType=Dem', if (tag == 'REL') 'PronType=Rel'];
  for (final field in fields.skip(1)) {
    if (field.startsWith('LEM:') || field.startsWith('ROOT:')) {
      layers[field.startsWith('LEM:') ? 'lemma' : 'root'] = arabic(
        field.substring(field.indexOf(':') + 1),
      );
      continue;
    }
    final feature = switch (field) {
      'NOM' => 'Case=Nom',
      'GEN' => 'Case=Gen',
      'ACC' => 'Case=Acc',
      'IMPF' => 'Aspect=Imp',
      'PERF' => 'Aspect=Perf',
      'IMPV' => 'Mood=Imp',
      'ACT' => 'Voice=Act',
      'PASS' => 'Voice=Pass',
      'PCPL' => 'VerbForm=Part',
      'VN' => 'VerbForm=Vnoun',
      'DEF' => 'Definite=Def',
      'MOOD:IND' => 'Mood=Ind',
      'INDEF' => 'Definite=Ind',
      'MOOD:SUBJ' => 'Mood=Sub',
      'MOOD:JUS' => 'Mood=Jus',
      _ => null,
    };
    if (feature != null) morph.add(feature);
    if (_agreement.firstMatch(field.startsWith('PRON:') ? field.substring(5) : field)
        case final match?) {
      if (match[1]!.isNotEmpty) morph.add('Person=${match[1]}');
      if (match[2]!.isNotEmpty) morph.add(match[2] == 'M' ? 'Gender=Masc' : 'Gender=Fem');
      if (match[3]!.isNotEmpty) {
        morph.add(switch (match[3]) {
          'S' => 'Number=Sing',
          'P' => 'Number=Plur',
          _ => 'Number=Dual',
        });
      }
    }
  }
  if (morph.isNotEmpty) layers['morph'] = morph.join('|');
  return layers;
}

/// Read a contiguous sequence starting at 1:1, including all segments of a
/// written word. Multiple stems may belong to a single word.
Iterable<({String ref, int word, int segment, String form, Map<String, String> layers})>
quranSegments(Iterable<String> lines) sync* {
  var sura = 1, ayah = 1, word = 0, segment = 0;
  var hasStem = false;
  for (final (index, line) in lines.indexed) {
    if (line.trim().isEmpty) continue;
    Never invalid() => throw FormatException('Invalid Quran morphology row ${index + 1}');
    String arabic(String value) {
      if (value.trim().isEmpty) invalid();
      final out = StringBuffer();
      for (var i = 0; i < value.length; i++) {
        out.write(_characters[value[i]] ?? invalid());
      }
      return out.toString();
    }

    final fields = line.split('\t');
    if (fields.length != 4 || fields[2].isEmpty) invalid();
    final m = _address.firstMatch(fields[0]) ?? invalid();
    final s = int.parse(m[1]!), a = int.parse(m[2]!), w = int.parse(m[3]!), n = int.parse(m[4]!);
    if (s != sura || a != ayah) {
      if (!hasStem) invalid();
      if (ayah == suras[sura - 1].verses) {
        sura++;
        ayah = 1;
      } else {
        ayah++;
      }
      if (sura > suras.length || s != sura || a != ayah) invalid();
      word = segment = 0;
    }
    if (w != word) {
      if (w != word + 1 || word != 0 && !hasStem) invalid();
      word = w;
      segment = 0;
      hasStem = false;
    }
    if (n != ++segment) invalid();
    final layers = _layers(fields[2], fields[3], arabic);
    switch (layers['segment']) {
      case 'PREFIX':
        if (hasStem) invalid();
      case 'STEM':
        hasStem = true;
      case 'SUFFIX':
        if (!hasStem) invalid();
      default:
        invalid();
    }
    layers['location'] = fields[0].substring(1, fields[0].length - 1);
    // An elided pronominal suffix has grammatical evidence but no glyphs.
    final silent = fields[1].isEmpty && fields[2] == 'PRON' && layers['segment'] == 'SUFFIX';
    yield (
      ref: '$s.$a',
      word: w,
      segment: n,
      form: silent ? '' : arabic(fields[1]),
      layers: layers,
    );
  }
  if (!hasStem) throw const FormatException('Incomplete Quran morphology file');
}

/// An independent, local reading index. Never project these offsets onto a
/// different Arabic spelling or attach them to a translation.
ImportResult importQuranMorphology(String source, PackInfo info) {
  final start = source.indexOf(_columns);
  if (!isQuranMorphology(source) || start < 0) {
    throw const FormatException('Expected Quranic Arabic Corpus morphology version 0.4');
  }
  final header = source.substring(0, start);
  if (!header.contains('Kais Dukes') ||
      !header.contains('Tanzil Quran Text') ||
      !header.contains('GNU General Public License') ||
      !header.contains('Creative Commons BY-ND') ||
      'CHANGING IT IS NOT ALLOWED'.allMatches(header).length != 2 ||
      !header.contains('corpus.quran.com') ||
      !header.contains('tanzil.info')) {
    throw const FormatException('Missing source notices in Quran morphology file');
  }
  final pack = PackBuilder(
    PackInfo.fromJson({
      ...info.toJson(),
      'title': 'Quran · ${info.title}',
      'language': 'ar',
      'references': 'plain',
      'edition': quranMorphologyEdition,
      'licence': 'LicenseRef-Unknown',
      'attribution':
          'Quranic Arabic Corpus © 2011 Kais Dukes, https://corpus.quran.com · '
          'Tanzil.info © 2008–2009, https://tanzil.info · ${info.attribution}',
      'notes': [...info.notes, header],
    }),
  );
  var previous = '', words = 0;
  final lines = const LineSplitter().convert(source.substring(start)).skip(1);
  for (final row in quranSegments(lines)) {
    if (previous != row.ref) pack.passage(previous = row.ref);
    if (row.segment == 1) {
      words++;
    } else {
      pack.lastGap = '';
    }
    pack.token(row.form, layers: row.layers);
  }
  if (pack.passageCount != 6236 || words != 77429 || pack.tokenCount != 128219) {
    throw const FormatException('Incomplete Quran morphology file');
  }
  return ImportResult(pack);
}

/// One syntactic dependency edge from the Quranic Arabic Corpus treebank
/// (GNU GPL-3.0), linking a dependent token `(sura:ayah:word)` to its governor.
class QacDependencyEdge {
  const QacDependencyEdge({
    required this.ref,
    required this.dependentWord,
    required this.headWord,
    required this.relation,
    this.dependentSegment,
    this.headSegment,
  });

  final String ref;
  final int dependentWord;
  final int headWord;
  final String relation;
  final int? dependentSegment;
  final int? headSegment;
}

final _qacLoc = RegExp(r'^\(?([1-9]\d{0,2}):([1-9]\d{0,2}):([1-9]\d{0,2})(?::([1-9]\d?))?\)?$');

/// Parses QAC syntactic dependency treebank TSV rows:
/// `(s:a:w[:seg])\t(head_s:a:w[:seg])\tREL` or `s:a:w\thead_w\tREL`.
List<QacDependencyEdge> parseQacTreebank(String tsv) {
  final edges = <QacDependencyEdge>[];
  for (final raw in const LineSplitter().convert(tsv)) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#') || line.startsWith('DEPENDENT')) continue;
    final parts = line.split('\t');
    if (parts.length < 3) continue;
    final dep = _qacLoc.firstMatch(parts[0].trim());
    if (dep == null) continue;
    final s = int.parse(dep[1]!);
    final a = int.parse(dep[2]!);
    final w = int.parse(dep[3]!);
    final depSeg = dep[4] == null ? null : int.parse(dep[4]!);
    final rel = parts[2].trim();
    if (rel.isEmpty) continue;

    final headRaw = parts[1].trim();
    final headMatch = _qacLoc.firstMatch(headRaw);
    int? headWord;
    int? headSeg;
    if (headMatch != null) {
      if (int.parse(headMatch[1]!) != s || int.parse(headMatch[2]!) != a) continue;
      headWord = int.parse(headMatch[3]!);
      headSeg = headMatch[4] == null ? null : int.parse(headMatch[4]!);
    } else {
      headWord = int.tryParse(headRaw);
    }
    if (headWord == null || headWord < 1) continue;
    edges.add(
      QacDependencyEdge(
        ref: '$s.$a',
        dependentWord: w,
        headWord: headWord,
        relation: rel,
        dependentSegment: depSeg,
        headSegment: headSeg,
      ),
    );
  }
  return List.unmodifiable(edges);
}

/// Aggregated Quranic root entry extracted from QAC morphology lines.
class QacRootSummary {
  const QacRootSummary({
    required this.root,
    required this.occurrences,
    required this.lemmas,
    required this.suraCount,
    required this.sampleRefs,
  });

  final String root;
  final int occurrences;
  final List<String> lemmas;
  final int suraCount;
  final List<String> sampleRefs;
}

/// Extracts a frequency-ranked root & lemma lexicon from QAC morphology lines
/// (either a full QAC 0.4 file or a subset of `LOCATION\tFORM\tTAG\tFEATURES` rows).
List<QacRootSummary> extractQacLexicon(String source, {int maxSamples = 5}) {
  final start = source.indexOf(_columns);
  final body = start >= 0 ? source.substring(start) : source;
  final lines = const LineSplitter().convert(body);
  final iter = start >= 0 ? lines.skip(1) : lines;

  final counts = <String, int>{};
  final lemmas = <String, Set<String>>{};
  final suraSet = <String, Set<int>>{};
  final samples = <String, List<String>>{};

  for (final line in iter) {
    if (line.trim().isEmpty || line.startsWith('#')) continue;
    final fields = line.split('\t');
    if (fields.length != 4) continue;
    final m = _address.firstMatch(fields[0]);
    if (m == null) continue;
    final s = int.parse(m[1]!);
    final ref = '$s.${int.parse(m[2]!)}';
    String decode(String value) {
      final out = StringBuffer();
      for (var i = 0; i < value.length; i++) {
        out.write(_characters[value[i]] ?? value[i]);
      }
      return out.toString();
    }

    final layers = _layers(fields[2], fields[3], decode);
    final root = layers['root'];
    if (root == null || root.isEmpty) continue;
    counts[root] = (counts[root] ?? 0) + 1;
    if (layers['lemma'] case final lem? when lem.isNotEmpty) {
      (lemmas[root] ??= {}).add(lem);
    }
    (suraSet[root] ??= {}).add(s);
    final list = samples[root] ??= [];
    if (list.length < maxSamples && !list.contains(ref)) list.add(ref);
  }

  final out = [
    for (final e in counts.entries)
      QacRootSummary(
        root: e.key,
        occurrences: e.value,
        lemmas: (lemmas[e.key]?.toList() ?? const <String>[])..sort(),
        suraCount: suraSet[e.key]?.length ?? 0,
        sampleRefs: List.unmodifiable(samples[e.key] ?? const []),
      ),
  ];
  out.sort((a, b) {
    final c = b.occurrences.compareTo(a.occurrences);
    return c != 0 ? c : a.root.compareTo(b.root);
  });
  return List.unmodifiable(out);
}

/// Builds a Tier B (`GPL-3.0-or-later`) stand-off `.folio-layer` ([GraphOverlay])
/// from QAC morphology (and optional syntactic dependency treebank), strictly
/// decoupled from ND-restricted Tanzil text bytes and anchored to [basePack]
/// by canonical `(sura.ayah, word)` coordinates.
({
  Uint8List bytes,
  GraphOverlay overlay,
  int matchedWords,
  int unmatchedWords,
  List<String> warnings,
})
buildQacStandOffOverlay(
  String morphologySource, {
  required Pack basePack,
  String? baseSha256,
  String? treebankSource,
  String overlayId = 'qac-morphology-overlay',
}) {
  final start = morphologySource.indexOf(_columns);
  final body = start >= 0 ? morphologySource.substring(start) : morphologySource;
  final lines = const LineSplitter().convert(body);
  final iter = start >= 0 ? lines.skip(1) : lines;

  // Group QAC segments by (ref, wordOrdinal).
  final byWord = <String, Map<int, List<Map<String, String>>>>{};
  for (final line in iter) {
    if (line.trim().isEmpty || line.startsWith('#')) continue;
    final fields = line.split('\t');
    if (fields.length != 4) continue;
    final m = _address.firstMatch(fields[0]);
    if (m == null) continue;
    final ref = '${int.parse(m[1]!)}.${int.parse(m[2]!)}';
    final w = int.parse(m[3]!);
    String decode(String value) {
      final out = StringBuffer();
      for (var i = 0; i < value.length; i++) {
        out.write(_characters[value[i]] ?? value[i]);
      }
      return out.toString();
    }

    final layers = _layers(fields[2], fields[3], decode);
    layers['location'] = fields[0].substring(1, fields[0].length - 1);
    ((byWord[ref] ??= {})[w] ??= []).add(layers);
  }

  final info = PackInfo(
    id: overlayId,
    title: 'Quranic Arabic Corpus · Stand-Off Morphology & Syntax Overlay',
    author: 'Kais Dukes (University of Leeds)',
    edition: quranMorphologyEdition,
    language: 'ar',
    licence: Licence.parse('GPL-3.0-or-later'),
    attribution:
        'Quranic Arabic Corpus © 2011 Kais Dukes, GNU GPL-3.0 (Tier B stand-off overlay, '
        'decoupled from base text bytes), https://corpus.quran.com',
    source: 'https://corpus.quran.com/download/',
    references: 'plain',
  );

  final builder = GraphOverlayBuilder(
    info: info,
    baseId: basePack.info.id,
    tokenCount: basePack.tokenCount,
    baseSha256: baseSha256,
    config: const {'source': 'qac-0.4', 'tier': 'B', 'standoff': 'true'},
  );
  final g = builder.graph;
  final warnings = <String>[];
  final slotByRefWord = <String, int>{};
  var matched = 0, unmatched = 0;

  final suraSlots = <int, List<int>>{};
  for (var p = 0; p < basePack.passageCount; p++) {
    final ref = basePack.refs[p];
    final wordMap = byWord[ref];
    final pStart = basePack.start(p), pEnd = basePack.end(p);
    if (pEnd <= pStart) continue;

    final span = ayahSpan(ref);
    if (span != null) {
      final ayahNode = g.addContiguousNode('ayah', pStart, pEnd);
      g.setNodeFeature('ref', ayahNode, ref, description: 'Canonical sura.ayah reference');
      g.setIntNodeFeature('sura', ayahNode, span.sura);
      g.setIntNodeFeature('ayah', ayahNode, span.first);
      final sMeta = suras[span.sura - 1];
      g.setNodeFeature('revelation', ayahNode, sMeta.meccan ? 'meccan' : 'medinan');
      (suraSlots[span.sura] ??= []).addAll([for (var s = pStart; s < pEnd; s++) s]);
    }

    if (wordMap == null) continue;
    final tokenCountInAyah = pEnd - pStart;
    for (final entry in wordMap.entries) {
      final wIdx = entry.key - 1;
      if (wIdx < 0 || wIdx >= tokenCountInAyah) {
        unmatched++;
        if (warnings.length < 25) {
          warnings.add(
            'Unaligned QAC word $ref:${entry.key} (base ayah has $tokenCountInAyah tokens)',
          );
        }
        continue;
      }
      final slot = pStart + wIdx;
      slotByRefWord['$ref:${entry.key}'] = slot;
      matched++;
      final segs = entry.value;
      final stem = segs.firstWhere((s) => s['segment'] == 'STEM', orElse: () => segs.first);
      if (stem['pos'] case final v?) g.setNodeFeature('pos', slot, v);
      if (stem['tag'] case final v?) g.setNodeFeature('qac_tag', slot, v);
      if (stem['lemma'] case final v?) g.setNodeFeature('lemma', slot, v);
      if (stem['root'] case final v?) g.setNodeFeature('root', slot, v);
      if (stem['morph'] case final v?) g.setNodeFeature('morph', slot, v);
      g.setIntNodeFeature('segment_count', slot, segs.length);
      g.setNodeFeature(
        'qac_analysis',
        slot,
        [for (final s in segs) '${s['tag']}:${s['analysis']}'].join(' + '),
      );
    }
  }

  for (final e in suraSlots.entries) {
    final sMeta = suras[e.key - 1];
    final node = g.addNode('sura', e.value);
    g.setIntNodeFeature('number', node, sMeta.number);
    g.setNodeFeature('name', node, sMeta.name);
    g.setNodeFeature('arabic_name', node, sMeta.arabic);
    g.setNodeFeature('revelation', node, sMeta.meccan ? 'meccan' : 'medinan');
    g.setIntNodeFeature('revelation_order', node, sMeta.revealed);
  }

  if (treebankSource != null && treebankSource.trim().isNotEmpty) {
    for (final edge in parseQacTreebank(treebankSource)) {
      final fromSlot = slotByRefWord['${edge.ref}:${edge.dependentWord}'];
      final toSlot = slotByRefWord['${edge.ref}:${edge.headWord}'];
      if (fromSlot != null && toSlot != null) {
        g.addEdge(
          'dep',
          fromSlot,
          toSlot,
          value: edge.relation,
          description: 'QAC syntactic dependency edge (dependent -> governor)',
        );
      }
    }
  }

  final bytes = builder.build();
  final overlay = GraphOverlay.open(bytes);
  return (
    bytes: bytes,
    overlay: overlay,
    matchedWords: matched,
    unmatchedWords: unmatched,
    warnings: List.unmodifiable(warnings),
  );
}

/// Builds a stand-off `.folio-layer` ([GraphOverlay]) from QUL word-by-word
/// JSON (`"1:1:1": {"translation": ..., "transliteration": ..., "lemma": ..., "root": ...}`)
/// anchored to [basePack].
({Uint8List bytes, GraphOverlay overlay, int matchedWords, int unmatchedWords}) buildQulWordOverlay(
  String qulWbwJson, {
  required Pack basePack,
  required PackInfo overlayInfo,
  String? baseSha256,
}) {
  final decoded = jsonDecode(qulWbwJson);
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Expected QUL word-by-word JSON object');
  }
  final wordKey = RegExp(r'^([1-9]\d{0,2}):([1-9]\d{0,2}):([1-9]\d{0,2})$');
  final builder = GraphOverlayBuilder(
    info: overlayInfo,
    baseId: basePack.info.id,
    tokenCount: basePack.tokenCount,
    baseSha256: baseSha256,
    config: const {'source': 'qul-wbw', 'standoff': 'true'},
  );
  final g = builder.graph;
  var matched = 0, unmatched = 0;

  for (final e in decoded.entries) {
    final m = wordKey.firstMatch(e.key);
    if (m == null || e.value is! Map<String, Object?>) continue;
    final ref = '${int.parse(m[1]!)}.${int.parse(m[2]!)}';
    final wIdx = int.parse(m[3]!) - 1;
    final found = basePack.find(ref);
    if (found.length != 1) {
      unmatched++;
      continue;
    }
    final p = found.single;
    final slot = basePack.start(p) + wIdx;
    if (slot < basePack.start(p) || slot >= basePack.end(p)) {
      unmatched++;
      continue;
    }
    matched++;
    final d = e.value! as Map<String, Object?>;
    if (d['translation'] case final String v when v.trim().isNotEmpty) {
      g.setNodeFeature('gloss', slot, v.trim());
    }
    if (d['gloss'] case final String v when v.trim().isNotEmpty) {
      g.setNodeFeature('gloss', slot, v.trim());
    }
    if (d['transliteration'] case final String v when v.trim().isNotEmpty) {
      g.setNodeFeature('translit', slot, v.trim());
    }
    if (d['lemma'] case final String v when v.trim().isNotEmpty) {
      g.setNodeFeature('lemma', slot, v.trim());
    }
    if (d['root'] case final String v when v.trim().isNotEmpty) {
      g.setNodeFeature('root', slot, v.trim());
    }
  }

  final bytes = builder.build();
  return (
    bytes: bytes,
    overlay: GraphOverlay.open(bytes),
    matchedWords: matched,
    unmatchedWords: unmatched,
  );
}
