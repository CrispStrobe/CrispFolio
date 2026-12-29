import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('Vulgate noun and numeral variants follow specific paradigms', () {
    for (final (word, lemma, features) in [
      ('vigesimo', 'vicesimus', 'Case=Abl|Number=Sing|Gender=Masc|NumType=Ord'),
      ('vigesima', 'vicesimus', 'Case=Nom|Number=Sing|Gender=Fem|NumType=Ord'),
      ('boum', 'bos', 'Case=Gen|Number=Plur|Gender=Com'),
      ('bubus', 'bos', 'Case=Dat|Number=Plur|Gender=Com'),
      ('dæmonia', 'daemonium', 'Case=Acc|Number=Plur|Gender=Neut'),
      ('daemoniorum', 'daemonium', 'Case=Gen|Number=Plur|Gender=Neut'),
      ('bysso', 'byssus', 'Case=Abl|Number=Sing|Gender=Fem'),
      ('bysso', 'byssum', 'Case=Abl|Number=Sing|Gender=Neut'),
    ]) {
      expect(
        latinReadings(word).any((r) => r.lemma == lemma && r.features == features),
        isTrue,
        reason: '$word: ${latinReadings(word)}',
      );
    }
  });

  test('compound pronouns preserve gender, number and ambiguous cases', () {
    for (final (word, lemma, features) in [
      ('unicuique', 'unusquisque', 'Case=Dat|Number=Sing'),
      ('uniuscujusque', 'unusquisque', 'Case=Gen|Number=Sing'),
      ('teipsum', 'tu', 'Case=Acc|Number=Sing|Gender=Masc'),
      ('ejusdem', 'idem', 'Case=Gen|Number=Sing'),
      ('eandem', 'idem', 'Case=Acc|Number=Sing|Gender=Fem'),
      ('eadem', 'idem', 'Case=Nom|Number=Plur|Gender=Neut'),
      ('eadem', 'idem', 'Case=Abl|Number=Sing|Gender=Fem'),
    ]) {
      expect(
        latinReadings(
          word,
        ).any((r) => r.pos == 'pron' && r.lemma == lemma && r.features == features),
        isTrue,
        reason: word,
      );
    }
    expect(latinReadings('quidem').any((r) => r.lemma == 'idem'), isFalse);
    expect(latinReadings('xyzdem'), isEmpty);
  });
}
