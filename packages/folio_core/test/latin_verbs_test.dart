import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(ensureLatinMorphologyLoaded);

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

  test('Genesis 1:1–3 includes nominals, enclitics, irregulars and participles', () {
    const passage =
        'In principio creavit Deus cælum et terram Terra autem erat inanis et vacua '
        'et tenebræ erant super faciem abyssi et spiritus Dei ferebatur super aquas '
        'Dixitque Deus Fiat lux Et facta est lux';
    final missing = passage.split(' ').where((word) => latinReadings(word).isEmpty);
    expect(missing, isEmpty);
    for (final (word, lemma, features) in [
      ('principio', 'principium', 'Case=Abl|Number=Sing|Gender=Neut'),
      ('cælum', 'caelum', 'Case=Acc|Number=Sing|Gender=Neut'),
      ('Deus', 'deus', 'Case=Nom|Number=Sing|Gender=Masc'),
      ('terram', 'terra', 'Case=Acc|Number=Sing|Gender=Fem'),
      ('ferebatur', 'fero', 'Tense=Imp|Mood=Ind|Voice=Pass'),
      ('Dixitque', 'dico', 'Tense=Perf|Mood=Ind|Voice=Act'),
      ('Fiat', 'fio', 'Tense=Pres|Mood=Sub'),
      ('facta', 'facio', 'Gender=Fem|VerbForm=Part|Tense=Perf|Voice=Pass'),
      ('legentes', 'lego', 'VerbForm=Part|Tense=Pres|Voice=Act'),
      ('crearetur', 'creo', 'Tense=Imp|Mood=Sub|Voice=Pass'),
      ('melior', 'bonus', 'Degree=Cmp'),
      ('optimus', 'bonus', 'Degree=Sup'),
      ('unus', 'unus', 'Case=Nom|Number=Sing'),
      ('duos', 'duo', 'Case=Acc|Number=Plur'),
      ('abiit', 'abeo', 'Tense=Perf'),
      ('tecum', 'tu', 'Case=Abl'),
      ('quidam', 'quidam', 'Case=Nom'),
      ('possumus', 'possum', 'Mood=Ind|Voice=Act|Person=1|Number=Plur'),
    ]) {
      expect(
        latinReadings(word).any((r) => r.lemma == lemma && r.features.contains(features)),
        isTrue,
        reason: '$word: ${latinReadings(word)}',
      );
    }
    expect(latinReadings('xyzdam'), isEmpty);
    expect(latinReadings('dam'), isEmpty);
    expect(latinReadings('amamus').first.form, 'amāmus');
    expect(latinReadings('tecum').every((r) => r.features.contains('Case=Abl')), isTrue);
    expect(latinReadings('septem').first.pos, 'num');
    expect(latinReadings('unusquisque').first.pos, 'pron');
  });
}
