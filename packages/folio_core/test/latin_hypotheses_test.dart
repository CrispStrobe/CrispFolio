import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(ensureLatinMorphologyLoaded);

  test('medieval spellings can restore one attested lemma and its inflection', () {
    for (final (word, variant, lemma, feature) in const [
      ('querebat', 'quaerebat', 'quaero', 'Tense=Imp'),
      ('federato', 'foederato', 'foederatus', 'Case=Abl'),
      ('dyabolicus', 'diabolicus', 'diabolicus', 'Gender=Masc'),
      ('hinertiam', 'inertiam', 'inertia', 'Case=Acc'),
    ]) {
      expect(latinReadings(word), isEmpty, reason: word);
      final guesses = latinHypotheses(word);
      expect(guesses, isNotEmpty, reason: word);
      expect(guesses.map((g) => g.variant).toSet(), {variant}, reason: word);
      expect(guesses.map((g) => g.reading.lemma).toSet(), {lemma}, reason: word);
      expect(guesses.any((g) => g.reading.features.split('|').contains(feature)), isTrue);
      expect(guesses.every((g) => g.support == null), isTrue);
    }
  });

  test('medieval restoration skips ambiguity and requires a single change', () {
    expect(latinReadings('inertia').map((r) => r.lemma).toSet().length, greaterThan(1));
    expect(latinHypotheses('hinertia').where((g) => g.variant != null), isEmpty);
    expect(latinHypotheses('hynertiam').where((g) => g.variant != null), isEmpty);
  });

  test('charter spelling variants preserve the reader’s dictionary boundary', () {
    for (final (word, variant, lemma) in const [
      ('abere', 'habere', 'habeo'),
      ('presbitero', 'presbytero', 'presbyter'),
      ('inperandi', 'imperandi', 'impero'),
      ('subcessoribus', 'successoribus', 'successor'),
      ('suscripsi', 'subscripsi', 'subscribo'),
      ('comutationem', 'commutationem', 'commutatio'),
    ]) {
      expect(latinReadings(word), isEmpty, reason: word);
      final hypotheses = latinHypotheses(word);
      expect(hypotheses.map((h) => (h.variant, h.reading.lemma)).toSet(), {(variant, lemma)});
    }
    for (final word in ['Charram', 'eclesia']) {
      expect(latinHypotheses(word).where((h) => h.variant != null), isEmpty);
    }
  });

  test('attested readings take precedence over spelling hypotheses', () {
    expect(latinReadings('quaerebat'), isNotEmpty);
    expect(latinHypotheses('quaerebat'), isEmpty);
    expect(latinHypotheses('tristiciam').single.variant, 'tristitiam');
  });
}
