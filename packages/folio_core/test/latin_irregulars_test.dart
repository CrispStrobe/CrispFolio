import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(ensureLatinMorphologyLoaded);

  test('impersonal verbs share perfect endings and infinitive dictionary keys', () {
    for (final lemma in [
      'decet',
      'libet',
      'licet',
      'oportet',
      'piget',
      'pudet',
      'paenitet',
      'poenitet',
      'taedet',
      'miseret',
    ]) {
      final stem = lemma.substring(0, lemma.length - 2);
      final word = '${stem}uisset';
      expect(latinInfinitives(lemma, word: word), contains('${stem}ere'));
      expect(
        latinReadings(word).any(
          (r) =>
              r.lemma == lemma && r.features == 'Tense=Pqp|Mood=Sub|Voice=Act|Person=3|Number=Sing',
        ),
        isTrue,
        reason: word,
      );
      expect(
        latinReadings(
          '${stem}uisse',
        ).any((r) => r.lemma == lemma && r.features.contains('VerbForm=Inf')),
        isTrue,
      );
      expect(latinReadings('${stem}uimus').where((r) => r.lemma == lemma), isEmpty);
      for (final lang in ['de', 'en', 'fr']) {
        final hint = latinReadingHint([lemma], lang)!;
        expect(hint.gloss, isNotEmpty);
        expect(hint.article, isNotNull);
      }
    }
    expect(latinReadings('decuerit').where((r) => r.lemma == 'decet'), hasLength(2));
    expect(latinReadings('decent').first.features, contains('Person=3|Number=Plur'));
    expect(latinReadings('licet').any((r) => r.pos != 'verb'), isTrue);
  });

  test('Vulgate variant participles and neuter plurals reach the dictionary', () {
    for (final form in ['mistum', 'mista', 'mistis', 'misto']) {
      Set<String> readings(String spelling) =>
          latinReadings(spelling).where((r) => r.lemma == 'misceo').map((r) => r.features).toSet();
      expect(readings(form), isNotEmpty);
      expect(readings(form), readings(form.replaceFirst('mist', 'mixt')));
    }
    final plural = latinReadings('stercora').where((r) => r.lemma == 'stercus');
    expect(
      plural.map((r) => r.features),
      containsAll(['Case=Acc|Number=Plur|Gender=Neut', 'Case=Nom|Number=Plur|Gender=Neut']),
    );
    expect(latinReadings('stercores').where((r) => r.lemma == 'stercus'), isEmpty);
  });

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
