import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('an object prefers accusative without changing the lexical candidates', () {
    final words = [
      {'text': 'creavit', 'pos': 'VERB', 'dep': 'root', 'head': 0},
      {'text': 'cælum', 'pos': 'NOUN', 'dep': 'obj', 'head': 0},
    ];
    final original = latinReadings('cælum');
    final ranked = rankLatinReadings(original, words, 1);
    expect(original.first.features, contains('Case=Nom'));
    expect(ranked.first.features, contains('Case=Acc'));
    expect(ranked.first.lemma, 'caelum');
    expect(ranked, unorderedEquals(original));
  });

  test('a modifier agrees with its head and a preposition supplies case', () {
    final words = [
      {'text': 'ex', 'pos': 'ADP', 'dep': 'case', 'head': 2},
      {'text': 'bona', 'pos': 'ADJ', 'dep': 'amod', 'head': 2},
      {'text': 'terra', 'pos': 'NOUN', 'dep': 'obl', 'head': 2},
    ];
    for (final i in [1, 2]) {
      final ranked = rankLatinReadings(latinReadings(words[i]['text'] as String), words, i);
      expect(ranked.first.features, contains('Case=Abl'));
      expect(ranked.first.features, contains('Gender=Fem'));
    }
  });

  test('missing context and tied scores leave lexical order intact', () {
    final original = latinReadings('terra');
    expect(rankLatinReadings(original, [], 0), original);
    expect(
      rankLatinReadings(original, [
        {'text': 'terra', 'pos': 'X', 'dep': 'dep', 'head': 0},
      ], 0),
      original,
    );
  });
}
