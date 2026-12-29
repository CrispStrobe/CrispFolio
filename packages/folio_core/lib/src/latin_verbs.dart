import 'fold.dart';
import 'latin_verbs.g.dart';

/// A possible grammatical reading. Only the inflection has quantity marks.
/// Neither the marks nor the analysis should be written to the source edition.
typedef LatinVerbReading = ({String lemma, String form, String features});

typedef _Stem = ({String lemma, String conjugation, String stem});

Map<String, List<_Stem>> _index({required bool perfect}) {
  final index = <String, List<_Stem>>{};
  for (final row in latinVerbStems.trim().split('\n')) {
    final parts = row.substring(1).split(' ');
    if (perfect && parts.length < 2) continue;
    final conjugation = row[0];
    final base = parts.first;
    final lemma =
        base +
        switch (conjugation) {
          '2' => 'eo',
          '4' || 'i' => 'io',
          _ => 'o',
        };
    var stem = perfect ? parts.last : base;
    if (perfect) {
      if (conjugation == '1' && stem == '${base}av') stem = '$baseāv';
      if (conjugation == '4' && stem == '${base}iv') stem = '$baseīv';
    }
    final key = fold(stem, 'la');
    (index[key] ??= []).add((lemma: lemma, conjugation: conjugation, stem: stem));
  }
  return index;
}

final _present = _index(perfect: false);
final _perfect = _index(perfect: true);

// Six persons, singular before plural. The third conjugation in -io has
// separate endings. 'sum' has an irregular present system.
const _presentEndings = {
  '1': ['ō ās at āmus ātis ant', 'āb', 'ābō ābis ābit ābimus ābitis ābunt'],
  '2': ['eō ēs et ēmus ētis ent', 'ēb', 'ēbō ēbis ēbit ēbimus ēbitis ēbunt'],
  '3': ['ō is it imus itis unt', 'ēb', 'am ēs et ēmus ētis ent'],
  'i': ['iō is it imus itis iunt', 'iēb', 'iam iēs iet iēmus iētis ient'],
  '4': ['iō īs it īmus ītis iunt', 'iēb', 'iam iēs iet iēmus iētis ient'],
};

/// Returns dictionary-backed candidates for active indicatives, without
/// resolving homographs by context or treating arbitrary -avit as a verb.
List<LatinVerbReading> latinVerbReadings(String word) {
  final surface = fold(word, 'la');
  final readings = <LatinVerbReading>{};
  void add(String lemma, String form, String tense, int i) {
    readings.add((
      lemma: lemma,
      form: form,
      features:
          'Tense=$tense|Mood=Ind|Voice=Act|Person=${i % 3 + 1}|Number=${i < 3 ? 'Sing' : 'Plur'}',
    ));
  }

  void match(String tense, String endings, {String? conjugation, String prefix = ''}) {
    for (final (i, ending) in endings.split(' ').indexed) {
      final suffix = '$prefix$ending';
      if (!surface.endsWith(fold(suffix, 'la'))) continue;
      final key = surface.substring(0, surface.length - suffix.length);
      if (conjugation == 'sum') {
        if (key.isEmpty) add('sum', suffix, tense, i);
        continue;
      }
      final stems = conjugation == null ? _perfect : _present;
      for (final entry in stems[key] ?? const <_Stem>[]) {
        if (conjugation == null || entry.conjugation == conjugation) {
          add(entry.lemma, '${entry.stem}$suffix', tense, i);
        }
      }
    }
  }

  match('Pres', 'sum es est sumus estis sunt', conjugation: 'sum');
  match('Imp', 'eram erās erat erāmus erātis erant', conjugation: 'sum');
  match('Fut', 'erō eris erit erimus eritis erunt', conjugation: 'sum');
  for (final MapEntry(key: c, value: forms) in _presentEndings.entries) {
    match('Pres', forms[0], conjugation: c);
    match('Imp', 'am ās at āmus ātis ant', conjugation: c, prefix: forms[1]);
    match('Fut', forms[2], conjugation: c);
  }
  match('Perf', 'ī istī it imus istis ērunt');
  match('Pqp', 'eram erās erat erāmus erātis erant');
  match('FutPerf', 'erō eris erit erimus eritis erint');
  return readings.toList();
}
