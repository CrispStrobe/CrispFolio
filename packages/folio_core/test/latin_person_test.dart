import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(ensureLatinMorphologyLoaded);

  test('personal pronoun paradigms span cases, number and enclitics', () {
    for (final (word, lemma, person) in [
      ('ego', 'ego', 1),
      ('mecum', 'ego', 1),
      ('mihi', 'ego', 1),
      ('nobisque', 'nos', 1),
      ('te', 'tu', 2),
      ('tibi', 'tu', 2),
      ('vobis', 'vos', 2),
      ('uobis', 'vos', 2),
      ('eorum', 'is', 3),
      ('ea', 'is', 3),
      ('sibi', 'se', 3),
      ('secum', 'se', 3),
    ]) {
      final pronouns = latinReadings(word).where((r) => r.pos == 'pron' && r.lemma == lemma);
      expect(pronouns, isNotEmpty, reason: word);
      for (final reading in pronouns) {
        expect(reading.features.split('|').where((t) => t.startsWith('Person=')), [
          'Person=$person',
        ], reason: word);
      }
    }
  });
  test('postposed cum keeps its surface, ablative base and independent homographs', () {
    final readings = latinReadings('secum');
    expect(readings.any((r) => r.pos == 'noun'), isTrue);
    for (final word in ['secum', 'mecum', 'tecum', 'nobiscum', 'vobiscum', 'quibuscum']) {
      final pronouns = latinReadings(word).where((r) => r.pos == 'pron');
      expect(pronouns, isNotEmpty, reason: word);
      for (final r in pronouns) {
        expect(fold(r.form, 'la'), fold(word, 'la'));
        expect(r.features, contains('Case=Abl'));
      }
    }
  });

  test('derived demonstratives and relatives do not inherit personal tags', () {
    for (final word in ['idem', 'eadem', 'qui', 'ille']) {
      final pronouns = latinReadings(word).where((r) => r.pos == 'pron');
      expect(pronouns, isNotEmpty, reason: word);
      expect(pronouns.any((r) => r.features.contains('Person=')), isFalse, reason: word);
    }
  });
}
