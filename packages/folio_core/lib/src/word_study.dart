/// Word study and concordance for a
/// lemma or Strong's number across an analysed [Pack].
///
/// Aggregates surface forms, parts of speech, grammatical feature distributions
/// (Case, Tense, Mood, Voice, Number, Person, Gender), and book/part spread so
/// scholars can inspect how a word behaves grammatically across a work.
library;

import 'dart:typed_data';

import 'fold.dart';
import 'latin_morphology.dart';
import 'latin_verbs.dart';
import 'pack.dart';
import 'strongs.dart';

final _foldedTermIds = Expando<Map<String, List<int>>>();

Map<String, List<int>> _foldedIndex(Layer layer, String language) => _foldedTermIds[layer] ??= () {
  final out = <String, List<int>>{};
  final terms = layer.terms;
  for (var i = 0; i < terms.length; i++) {
    final raw = terms[i].trim();
    if (raw.isEmpty) continue;
    (out[fold(raw, language)] ??= []).add(i);
  }
  return out;
}();

/// One sample occurrence of the studied word.
typedef StudySample = ({String ref, String form, String pos, String morph, int token});

/// Stored features of one spelling. Mixed Hebrew and Aramaic editions can
/// switch morphology scheme within a verse.
typedef FormReading = ({String language, String pos, String morph});

/// Grammatical and distributional profile of one lemma or Strong's number in a
/// single [Pack].
class WordStudy {
  const WordStudy({
    required this.target,
    required this.byStrong,
    required this.total,
    required this.forms,
    this.readings = const {},
    required this.pos,
    required this.features,
    required this.sections,
    required this.samples,
  });

  /// Canonical lemma or Strong's number that was matched.
  final String target;

  /// Whether matching ran against the `strong` layer instead of `lemma`.
  final bool byStrong;

  /// Total occurrences in the pack.
  final int total;

  /// Distinct written surface forms, ordered most frequent first.
  final Map<String, int> forms;

  /// Reading frequencies per form across all matches, independent of the
  /// limit on sample passages. Empty for unannotated words.
  final Map<String, Map<FormReading, int>> readings;

  /// Part-of-speech distribution, ordered most frequent first.
  final Map<String, int> pos;

  /// Morphological feature breakdown (e.g. `Case -> {Nom: 12, Gen: 5}`).
  final Map<String, Map<String, int>> features;

  /// Distribution by top-level book or section prefix (e.g. `JHN -> 40`).
  final Map<String, int> sections;

  /// Representative passages where the word occurs.
  final List<StudySample> samples;
}

// One entry per distinct spelling and candidate lemma, never per token.
// Built on demand and released with the edition, including in the web reader.
typedef _LatinIndex = ({Map<String, List<int>> forms, Uint8List ambiguous});
final _latinIndexes = Expando<Future<_LatinIndex>>();

Future<_LatinIndex> _indexLatin(Layer text) async {
  await ensureLatinMorphologyLoaded();
  final index = <String, List<int>>{};
  final slice = Stopwatch()..start();
  final terms = text.terms;
  final ambiguous = Uint8List(terms.length);
  for (var id = 0; id < terms.length; id++) {
    final form = terms[id];
    final lemmas = {for (final r in latinReadings(form)) fold(r.lemma, 'la')};
    if (lemmas.length > 1) ambiguous[id] = 1;
    for (final lemma in lemmas) {
      (index[lemma] ??= []).add(id);
    }
    if (slice.elapsedMilliseconds >= 8) {
      await Future<void>.delayed(Duration.zero);
      slice.reset();
    }
  }
  return (forms: index, ambiguous: ambiguous);
}

/// Ambiguity concerns distinct dictionary lemmas, not different parses of one verb.
enum LatinFormGroup { all, singleLemma, multipleLemmas }

/// Possible Latin forms in editions without supplied lemma data. Each token
/// counts once even when its spelling admits several parses of the same lemma.
Future<WordStudy> studyLatinForms(
  Pack pack,
  String lemma, {
  int maxSamples = 10,
  LatinFormGroup group = LatinFormGroup.all,
  bool guessedEdition = false,
}) async {
  final text = pack.layer('text')!;
  final index = await (_latinIndexes[text] ??= _indexLatin(text));
  return _studyWord(
    pack,
    lemma,
    byForm: true,
    maxSamples: maxSamples,
    candidates: index.forms[fold(lemma.trim(), 'la')] ?? const [],
    ambiguous: index.ambiguous,
    group: group,
    guessedEdition: guessedEdition,
  );
}

/// Grammatical breakdown for a supplied lemma, form or Strong's number.
/// [distinctPassages] samples one occurrence per passage while counting all.
WordStudy studyWord(
  Pack pack,
  String query, {
  bool? byStrong,
  bool byForm = false,
  int maxSamples = 10,
  bool distinctPassages = false,
}) => _studyWord(
  pack,
  query,
  byStrong: byStrong,
  byForm: byForm,
  maxSamples: maxSamples,
  distinctPassages: distinctPassages,
);

WordStudy _studyWord(
  Pack pack,
  String query, {
  bool? byStrong,
  bool byForm = false,
  required int maxSamples,
  List<int>? candidates,
  Uint8List? ambiguous,
  LatinFormGroup group = LatinFormGroup.all,
  bool guessedEdition = false,
  bool distinctPassages = false,
}) {
  final trimmed = query.trim();
  final useStrong = !byForm && (byStrong ?? isStrongNumber(trimmed));
  final layerName = byForm
      ? 'text'
      : useStrong
      ? 'strong'
      : 'lemma';
  final keyLayer = pack.layer(layerName);
  if (keyLayer == null || trimmed.isEmpty || pack.passageCount == 0) {
    return WordStudy(
      target: trimmed,
      byStrong: useStrong,
      total: 0,
      forms: const {},
      pos: const {},
      features: const {},
      sections: const {},
      samples: const [],
    );
  }

  final wanted = useStrong ? trimmed.toUpperCase() : fold(trimmed, pack.info.language);
  final List<int> ids;
  if (candidates != null) {
    ids = candidates;
  } else if (useStrong) {
    final isWanted = strongMatcher(wanted);
    if (isWanted == null) {
      ids = const [];
    } else {
      final terms = keyLayer.terms;
      ids = [
        for (var i = 0; i < terms.length; i++)
          if (terms[i].trim() case final raw when raw.isNotEmpty && isWanted(raw)) i,
      ];
    }
  } else {
    ids = _foldedIndex(keyLayer, pack.info.language)[wanted] ?? const [];
  }
  if (ids.isEmpty) {
    return WordStudy(
      target: trimmed,
      byStrong: useStrong,
      total: 0,
      forms: const {},
      pos: const {},
      features: const {},
      sections: const {},
      samples: const [],
    );
  }

  final textLayer = pack.layer('text');
  final posLayer = pack.layer('pos');
  final morphLayer = pack.layer('morph');
  final languages = pack.layer('lang');
  final readings = <String, Map<FormReading, int>>{};

  var total = 0;
  String? canonical;
  final forms = <String, int>{};
  final posCounts = <String, int>{};
  final features = <String, Map<String, int>>{};
  final sections = <String, int>{};
  final samples = <StudySample>[];

  final passageCount = pack.passageCount;
  var p = -1;
  var pEnd = 0;
  var ref = '';
  var section = '';

  final supplied = candidates == null || guessedEdition ? null : pack.layer('lemma');
  final guesses = supplied == null ? null : pack.layer('guess');
  void visit(int t) {
    if (ambiguous != null) {
      final lemma = guesses?.value(t).isNotEmpty == true ? '' : supplied?.value(t).trim() ?? '';
      if (lemma.isNotEmpty && fold(lemma, 'la') != wanted) return;
      if (group != LatinFormGroup.all) {
        final unresolved = lemma.isEmpty && ambiguous[keyLayer.id(t)] != 0;
        if (unresolved != (group == LatinFormGroup.multipleLemmas)) return;
      }
    }
    if (t >= pEnd) {
      if (p >= 0 && p + 1 < passageCount && pack.start(p + 1) <= t && t < pack.end(p + 1)) {
        p++;
      } else {
        p = pack.passageOf(t);
      }
      pEnd = pack.end(p);
      ref = pack.refs[p];
      section = studySection(ref);
    }

    total++;
    canonical ??= candidates != null
        ? trimmed
        : useStrong
        ? wanted
        : keyLayer.value(t).trim();

    final form = textLayer?.value(t).trim() ?? '';
    if (form.isNotEmpty) forms.update(form, (n) => n + 1, ifAbsent: () => 1);

    final pos = posLayer?.value(t).trim() ?? '';
    if (pos.isNotEmpty) posCounts.update(pos, (n) => n + 1, ifAbsent: () => 1);

    final morph = morphLayer?.value(t).trim() ?? '';
    if (form.isNotEmpty && (pos.isNotEmpty || morph.isNotEmpty)) {
      final lang = languages?.value(t) ?? '';
      final reading = (language: lang.isEmpty ? pack.info.language : lang, pos: pos, morph: morph);
      readings.putIfAbsent(form, () => {}).update(reading, (n) => n + 1, ifAbsent: () => 1);
    }
    if (morph.isNotEmpty) {
      for (final part in morph.split('|')) {
        final eq = part.indexOf('=');
        if (eq <= 0 || eq + 1 >= part.length) continue;
        final k = part.substring(0, eq).trim();
        final v = part.substring(eq + 1).trim();
        if (k.isEmpty || v.isEmpty) continue;
        features.putIfAbsent(k, () => {}).update(v, (n) => n + 1, ifAbsent: () => 1);
      }
    }

    if (section.isNotEmpty) sections.update(section, (n) => n + 1, ifAbsent: () => 1);

    if (samples.length < maxSamples &&
        (!distinctPassages || samples.isEmpty || samples.last.ref != ref)) {
      samples.add((ref: ref, form: form, pos: pos, morph: morph, token: t));
    }
  }

  if (keyLayer.indexed) {
    var count = 0;
    for (final id in ids) {
      count += keyLayer.count(id);
    }
    if (count > 0) {
      final buf = Uint32List(count);
      var at = 0;
      for (final id in ids) {
        at = keyLayer.positions(id, buf, at);
      }
      if (ids.length > 1) buf.sort();
      for (var i = 0; i < at; i++) {
        visit(buf[i]);
      }
    }
  } else if (ids.length == 1) {
    final onlyId = ids.first;
    for (var t = 0; t < pack.tokenCount; t++) {
      if (keyLayer.id(t) == onlyId) visit(t);
    }
  } else {
    final idSet = ids.toSet();
    for (var t = 0; t < pack.tokenCount; t++) {
      if (idSet.contains(keyLayer.id(t))) visit(t);
    }
  }

  Map<String, int> sortedDesc(Map<String, int> map) {
    final entries = map.entries.toList()
      ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key));
    return {for (final e in entries) e.key: e.value};
  }

  final sortedFeatures = <String, Map<String, int>>{
    for (final k in features.keys.toList()..sort()) k: sortedDesc(features[k]!),
  };

  return WordStudy(
    target: canonical ?? trimmed,
    byStrong: useStrong,
    total: total,
    forms: sortedDesc(forms),
    readings: readings,
    pos: sortedDesc(posCounts),
    features: sortedFeatures,
    sections: sortedDesc(sections),
    samples: samples,
  );
}

String studySection(String ref) {
  final dot = ref.indexOf('.');
  if (dot > 0) return ref.substring(0, dot);
  final space = ref.indexOf(' ');
  if (space > 0) return ref.substring(0, space);
  return ref;
}

/// Rank by similarity to the selected occurrence. Empty morphology is unknown,
/// never a match. Pack order breaks ties, including repeated words in a verse.
List<StudySample> concordance(
  Iterable<StudySample> occurrences, {
  String? section,
  String? form,
  String? morph,
  StudySample? anchor,
}) {
  final groups = List.generate(4, (_) => <StudySample>[]);
  for (final hit in occurrences) {
    if (section != null && studySection(hit.ref) != section) continue;
    if (form != null && hit.form != form) continue;
    if (morph != null && hit.morph != morph) continue;
    final sameForm = anchor != null && hit.form.isNotEmpty && hit.form == anchor.form;
    final sameParse = anchor != null && hit.morph.isNotEmpty && hit.morph == anchor.morph;
    groups[(sameParse ? 0 : 2) + (sameForm ? 0 : 1)].add(hit);
  }
  return [for (final group in groups) ...group];
}

/// A reproducible token address within this edition and a bounded context
/// that never borrows words from a neighbouring passage.
Map<String, Object?> studyContext(Pack pack, StudySample hit) {
  final t = hit.token, p = pack.passageOf(t);
  final start = pack.start(p), end = pack.end(p);
  return {
    'ref': hit.ref,
    'token': t,
    'position': t - start + 1,
    'left': pack.text((t - 5).clamp(start, t), t),
    'form': hit.form,
    'right': pack.text(t + 1, (t + 6).clamp(t + 1, end)),
    'pos': hit.pos,
    'morph': hit.morph,
    for (final key in [
      'lemma',
      'root',
      'strong',
      'gloss',
      'location',
      'segment',
      'tag',
      'analysis',
    ])
      if (pack.layer(key)?.value(t) case final value? when value.isNotEmpty) key: value,
  };
}

/// Exact analysis across lemmas, scoped to the anchor's language and POS.
/// Match column IDs, so long UD bundles are not decoded per occurrence.
Future<List<StudySample>> sameParseOccurrences(Pack pack, int anchor) async {
  final morph = pack.layer('morph');
  if (morph == null || anchor < 0 || anchor >= pack.tokenCount) return const [];
  final code = morph.value(anchor);
  if (code.trim().isEmpty || code == '_') return const [];
  final pos = pack.layer('pos'), lang = pack.layer('lang'), text = pack.layer('text')!;
  final type = pos?.id(anchor), parse = morph.id(anchor);
  String language(int t) {
    final l = lang?.value(t) ?? '';
    return l.isEmpty ? pack.info.language : l;
  }

  final target = language(anchor);
  final hits = <StudySample>[];
  final list = morph.indexed ? Uint32List(morph.count(parse)) : null;
  if (list != null) morph.positions(parse, list, 0);
  for (var i = 0; i < (list?.length ?? pack.tokenCount); i++) {
    if (i > 0 && i % 4096 == 0) await Future<void>.delayed(Duration.zero);
    final t = list?[i] ?? i;
    if (morph.id(t) != parse ||
        pos?.id(t) != type ||
        language(t) != target ||
        text.value(t).isEmpty) {
      continue;
    }
    hits.add((
      token: t,
      ref: pack.refs[pack.passageOf(t)],
      form: text.value(t),
      pos: pos?.value(t) ?? '',
      morph: code,
    ));
  }
  return hits;
}
