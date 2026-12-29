import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('biblical and late Latin nouns use inflected dictionary headwords', () {
    for (final (word, lemma, grammar) in [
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
