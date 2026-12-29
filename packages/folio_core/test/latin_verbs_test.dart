import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('active indicatives require a compatible dictionary stem', () {
    for (final form in ['creavit', 'CREAVIT', 'creauit', 'creāvit', 'crea\u0304vit']) {
      final reading = latinVerbReadings(form).single;
      expect(reading.lemma, 'creo');
      expect(reading.form, 'creāvit');
      expect(
        explainFeatures(reading.features),
        'perfect, indicative, active, 3rd person, singular',
      );
    }
    for (final form in ['xyzavit', 'principio', 'Deus', 'terram', '']) {
      expect(latinVerbReadings(form), isEmpty, reason: form);
    }
  });

  test('handles other conjugations, stems, numbers and tenses and preserves ambiguity', () {
    for (final (word, lemma, tense) in [
      ('vidit', 'video', 'Perf'),
      ('dixit', 'dico', 'Perf'),
      ('divisit', 'divido', 'Perf'),
      ('fecit', 'facio', 'Perf'),
      ('erat', 'sum', 'Imp'),
      ('audiunt', 'audio', 'Pres'),
      ('videbit', 'video', 'Fut'),
      ('ceperat', 'capio', 'Pqp'),
      ('creaverint', 'creo', 'FutPerf'),
    ]) {
      expect(
        latinVerbReadings(
          word,
        ).any((r) => r.lemma == lemma && r.features.startsWith('Tense=$tense|')),
        isTrue,
        reason: word,
      );
    }
    final readings = latinVerbReadings('legimus');
    expect(
      readings.map((r) => r.features),
      containsAll([
        'Tense=Pres|Mood=Ind|Voice=Act|Person=1|Number=Plur',
        'Tense=Perf|Mood=Ind|Voice=Act|Person=1|Number=Plur',
      ]),
    );
  });
}
