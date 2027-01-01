part of '../commands.dart';

/// A hit is an occurrence of the written form, not a count of the parses
/// attached to it. Keep case ambiguity in the candidate rows.
typedef ArabicFormMatch = ({StudySample sample, List<Json> readings});

/// Search a stored CAMeL layer without substituting a stem or an estimated
/// root. A saved vocalization takes precedence over the unmarked spelling.
Future<List<ArabicFormMatch>> arabicFormMatches(
  Pack pack, {
  required String root,
  String? lemma,
  String? pos,
}) async {
  final layer = pack.layer('camelCandidates');
  if (layer == null || root.isEmpty) return const [];
  final words = pack.layer('text')!;
  final matches = <ArabicFormMatch>[];
  final cache = <int, List<Json>>{};
  for (var t = 0; t < pack.tokenCount; t++) {
    if (t > 0 && t % 256 == 0) await Future<void>.delayed(Duration.zero);
    final id = layer.id(t);
    final candidates = cache.putIfAbsent(
      id,
      () => [
        for (final c in decodeArabicCandidates(layer.terms[id]))
          if (camelRoot(c['root']) == root &&
              (lemma == null || c['lex'] == lemma) &&
              (pos == null || c['pos'] == pos))
            c,
      ],
    );
    if (candidates.isEmpty) continue;
    final form = words.value(t);
    final chosen = AddedMarks.of(pack, t)?.chosen == true ? shownWholeWord(pack, t) : null;
    final readings = [
      for (final c in candidates)
        if (c['diac'] case final String diac
            when chosen == null ? compatibleArabicReading(form, diac) : diac == chosen)
          c,
    ];
    if (readings.isEmpty) continue;
    matches.add((
      sample: (
        token: t,
        form: form,
        ref: pack.refs[pack.passageOf(t)],
        pos: pack.layer('pos')?.value(t) ?? '',
        morph: pack.layer('morph')?.value(t) ?? '',
      ),
      readings: readings,
    ));
  }
  return matches;
}

/// Merge only *identical* surface forms with identical features. A syncretic
/// form still occupies separate cells when case, person or voice differs.
List<Json> distinctArabicForms(Iterable<Json> readings) {
  final seen = <String>{};
  const keys = [
    'diac',
    'lex',
    'root',
    'pos',
    'asp',
    'per',
    'gen',
    'num',
    'cas',
    'mod',
    'vox',
    'stt',
    'enc0',
  ];
  return [
    for (final c in readings)
      if (seen.add(jsonEncode([for (final k in keys) c[k]]))) c,
  ];
}

/// Unattached indefinite triptotes. Enter BOTH stems explicitly. A root
/// cannot predict a broken plural, a diptote or a defective ending.
/// Lane, s.v. حول, حيلة (https://www.laneslexicon.com/word/حيلة/n9590).
List<List<String>> arabicReferenceNoun(String root, String lemma, String? pos) {
  if (pos != 'noun') return const [];
  final stems = const {('حول', 'حِيلَة'): ('حِيلَة', 'حِيلَت', 'حِيَل')}[(root, lemma)];
  if (stems == null) return const [];
  final (s, d, p) = stems;
  return [
    ['${s}ٌ', '${d}َانِ', '${p}ٌ'],
    ['${s}ً', '${d}َيْنِ', '${p}ًا'],
    ['${s}ٍ', '${d}َيْنِ', '${p}ٍ'],
  ];
}
