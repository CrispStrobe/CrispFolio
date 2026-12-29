import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('irregular present and imperative forms, including enclitics', () {
    for (final (word, lemma, grammar) in [
      ('vult', 'volo', 'present, indicative, active, 3rd person, singular'),
      ('vis', 'volo', 'present, indicative, active, 2nd person, singular'),
      ('VVLTIS', 'volo', 'present, indicative, active, 2nd person, plural'),
      ('mavult', 'malo', 'present, indicative, active, 3rd person, singular'),
      ('mavultis', 'malo', 'present, indicative, active, 2nd person, plural'),
      ('memento', 'memini', 'future, imperative, active, 2nd person, singular'),
      ('mementote', 'memini', 'future, imperative, active, 2nd person, plural'),
      ('mementoque', 'memini', 'future, imperative, active, 2nd person, singular'),
      ('oportebat', 'oportet', 'imperfect, indicative, active, 3rd person, singular'),
      ('pigeat', 'piget', 'present, subjunctive, active, 3rd person, singular'),
    ]) {
      expect(
        latinReadings(
          word,
        ).any((r) => r.lemma == lemma && r.pos == 'verb' && explainFeatures(r.features) == grammar),
        isTrue,
        reason: word,
      );
    }
  });

  test('perfect-only stems retain tense, ambiguity, and other dictionary readings', () {
    for (final (word, lemma, grammar) in [
      ('oderunt', 'odi', 'perfect, indicative, active, 3rd person, plural'),
      ('meminisse', 'memini', 'perfect, infinitive, active'),
      ('meminisset', 'memini', 'pluperfect, subjunctive, active, 3rd person, singular'),
      ('cœpit', 'coepi', 'perfect, indicative, active, 3rd person, singular'),
    ]) {
      expect(
        latinReadings(word).any((r) => r.lemma == lemma && explainFeatures(r.features) == grammar),
        isTrue,
        reason: word,
      );
    }
    expect(latinReadings('oderit').where((r) => r.lemma == 'odi'), hasLength(2));
    expect(latinReadings('vis').any((r) => r.pos == 'noun'), isTrue);
    for (final invalid in ['meminunt', 'odemus', 'meminitur', 'coepiunt', 'uultum']) {
      expect(
        latinReadings(
          invalid,
        ).where((r) => const {'memini', 'odi', 'coepi', 'volo'}.contains(r.lemma)),
        isEmpty,
        reason: invalid,
      );
    }
  });
}
