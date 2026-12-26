/// Perseus / BibleWorks / Logos style Word-Study & Concordance breakdown for a
/// lemma or Strong's number across an analysed [Pack].
///
/// Aggregates surface forms, parts of speech, grammatical feature distributions
/// (Case, Tense, Mood, Voice, Number, Person, Gender), and book/part spread so
/// scholars can inspect how a word behaves grammatically across a work.
library;

import 'fold.dart';
import 'pack.dart';

/// One sample occurrence of the studied word.
typedef StudySample = ({String ref, String form, String pos, String morph, int token});

/// Grammatical and distributional profile of one lemma or Strong's number in a
/// single [Pack].
class WordStudy {
  const WordStudy({
    required this.target,
    required this.byStrong,
    required this.total,
    required this.forms,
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

  /// Part-of-speech distribution, ordered most frequent first.
  final Map<String, int> pos;

  /// Morphological feature breakdown (e.g. `Case -> {Nom: 12, Gen: 5}`).
  final Map<String, Map<String, int>> features;

  /// Distribution by top-level book or section prefix (e.g. `JHN -> 40`).
  final Map<String, int> sections;

  /// Representative passages where the word occurs.
  final List<StudySample> samples;
}

final _strongPattern = RegExp(r'^[GH]\d+[a-z]?$', caseSensitive: false);
final _strongParts = RegExp(r'[\s,;+/]+');
final _zeros = RegExp(r'(?<=^[GH])0+(?=\d)');

/// Whether [query] looks like a Strong’s number: `G3056`, `h7225`.
bool isStrongNumber(String query) => _strongPattern.hasMatch(query);

/// Whether one of the numbers in [value] is [number]. Some texts write `H0559`
/// for `H559`.
bool hasStrongNumber(String value, String number) {
  String plain(String s) => s.toUpperCase().replaceFirst(_zeros, '');
  final wanted = plain(number);
  return value.split(_strongParts).any((s) => plain(s) == wanted);
}

/// Computes a Perseus / BibleWorks-style grammatical breakdown for [query] in
/// [pack]. Automatically switches to the `strong` layer when [byStrong] is true
/// or [query] looks like a Strong's number (`G3056`, `H7225`).
/// [distinctPassages] samples one occurrence per passage while counting all.
WordStudy studyWord(
  Pack pack,
  String query, {
  bool? byStrong,
  bool byForm = false,
  int maxSamples = 10,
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
  if (keyLayer == null || trimmed.isEmpty) {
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
  final textLayer = pack.layer('text');
  final posLayer = pack.layer('pos');
  final morphLayer = pack.layer('morph');

  var total = 0;
  String? canonical;
  final forms = <String, int>{};
  final posCounts = <String, int>{};
  final features = <String, Map<String, int>>{};
  final sections = <String, int>{};
  final samples = <StudySample>[];

  for (var p = 0; p < pack.passageCount; p++) {
    final ref = pack.refs[p];
    final section = _sectionOf(ref);
    for (var t = pack.start(p); t < pack.end(p); t++) {
      final raw = keyLayer.value(t).trim();
      if (raw.isEmpty) continue;
      final matched = useStrong
          ? hasStrongNumber(raw, wanted)
          : fold(raw, pack.info.language) == wanted;
      if (!matched) continue;

      total++;
      canonical ??= useStrong ? wanted : raw;

      final form = textLayer?.value(t).trim() ?? '';
      if (form.isNotEmpty) forms.update(form, (n) => n + 1, ifAbsent: () => 1);

      final pos = posLayer?.value(t).trim() ?? '';
      if (pos.isNotEmpty) posCounts.update(pos, (n) => n + 1, ifAbsent: () => 1);

      final morph = morphLayer?.value(t).trim() ?? '';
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
    pos: sortedDesc(posCounts),
    features: sortedFeatures,
    sections: sortedDesc(sections),
    samples: samples,
  );
}

String _sectionOf(String ref) {
  final dot = ref.indexOf('.');
  if (dot > 0) return ref.substring(0, dot);
  final space = ref.indexOf(' ');
  if (space > 0) return ref.substring(0, space);
  return ref;
}
