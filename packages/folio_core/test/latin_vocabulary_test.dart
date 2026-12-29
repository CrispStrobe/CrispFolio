import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('biblical and late Latin nouns use inflected dictionary headwords', () {
    for (final (word, lemma, grammar) in [
      ('afflictionem', 'afflictio', 'Case=Acc|Number=Sing|Gender=Fem'),
      ('adflictionis', 'adflictio', 'Case=Gen|Number=Sing|Gender=Fem'),
      ('habitaculum', 'habitaculum', 'Case=Nom|Number=Sing|Gender=Neut'),
      ('habitacula', 'habitaculum', 'Case=Acc|Number=Plur|Gender=Neut'),
      ('contritione', 'contritio', 'Case=Abl|Number=Sing|Gender=Fem'),
      ('dilectionis', 'dilectio', 'Case=Gen|Number=Sing|Gender=Fem'),
      ('hebdomadarum', 'hebdomada', 'Case=Gen|Number=Plur|Gender=Fem'),
      ('holocausta', 'holocaustum', 'Case=Acc|Number=Plur|Gender=Neut'),
      ('peccatores', 'peccator', 'Case=Nom|Number=Plur|Gender=Masc'),
      ('tribulatione', 'tribulatio', 'Case=Abl|Number=Sing|Gender=Fem'),
      ('pretium', 'pretium', 'Case=Acc|Number=Sing|Gender=Neut'),
      ('pharisæi', 'pharisaeus', 'Case=Nom|Number=Plur|Gender=Masc'),
      ('tribubus', 'tribus', 'Case=Dat|Number=Plur|Gender=Fem'),
      ('tribubus', 'tribus', 'Case=Abl|Number=Plur|Gender=Fem'),
      ('bases', 'basis', 'Case=Acc|Number=Plur|Gender=Fem'),
    ]) {
      expect(
        latinReadings(word).any((r) => r.lemma == lemma && r.features == grammar),
        isTrue,
        reason: '$word ${latinReadings(word)}',
      );
    }
    expect(latinReadings('manubus').where((r) => r.lemma == 'manus'), isEmpty);
  });

  test('assimilated adsumo keeps the spelling and dictionary key in all three stems', () {
    for (final (word, feature) in [
      ('assumpsit', 'Tense=Perf|Mood=Ind|Voice=Act|Person=3|Number=Sing'),
      ('assumens', 'VerbForm=Part|Tense=Pres|Voice=Act'),
      ('assumptis', 'VerbForm=Part|Tense=Perf|Voice=Pass'),
      ('assumetur', 'Tense=Fut|Mood=Ind|Voice=Pass'),
    ]) {
      final original = latinReadings('ad${word.substring(2)}').where((r) => r.lemma == 'adsumo');
      final readings = latinReadings(word).where((r) => r.lemma == 'adsumo');
      expect(readings.map((r) => r.features), unorderedEquals(original.map((r) => r.features)));
      expect(readings.any((r) => r.features.contains(feature)), isTrue, reason: word);
      expect(readings.map((r) => r.form), everyElement(startsWith('assum')));
    }
    expect(latinReadings('assueri').where((r) => r.lemma == 'adsumo'), isEmpty);
  });

  test('ordinal, adverb and pronominal adjective readings retain their own lemmas', () {
    for (final (word, lemma, grammar) in [
      ('tertia', 'tertius', 'Case=Nom|Number=Sing|Gender=Fem|NumType=Ord'),
      ('septimo', 'septimus', 'Case=Abl|Number=Sing|Gender=Masc|NumType=Ord'),
      ('alterius', 'alter', 'Case=Gen|Number=Sing'),
      ('utraque', 'uterque', 'Case=Nom|Number=Sing|Gender=Fem'),
      ('sexcenti', 'sexcenti', 'Case=Nom|Number=Plur|Gender=Masc'),
    ]) {
      expect(
        latinReadings(word).any((r) => r.lemma == lemma && r.features == grammar),
        isTrue,
        reason: '$word ${latinReadings(word)}',
      );
    }
    expect(latinReadings('semel').any((r) => r.lemma == 'semel' && r.pos == 'adv'), isTrue);
    expect(latinReadings('nequam').any((r) => r.pos == 'adj' && r.features.isEmpty), isTrue);
    expect(latinReadings('tertia').any((r) => r.lemma == 'tres'), isFalse);
  });
}
