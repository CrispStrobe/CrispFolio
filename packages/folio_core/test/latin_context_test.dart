import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('dependent adjective agrees in one case, gender and number bundle', () {
    final readings = latinReadings('populus');
    List<LatinReading> ranked(List<String> modifiers) => rankLatinReadings(readings, [
      {'text': 'populus', 'pos': 'NOUN', 'dep': 'nsubj', 'head': 0},
      for (final text in modifiers) {'text': text, 'pos': 'ADJ', 'dep': 'amod', 'head': 0},
    ], 0);
    expect(ranked(['alta']).first.features, contains('Gender=Fem'));
    expect(ranked(['altus']).first.features, contains('Gender=Masc'));
    expect(ranked(['alta', 'altus']), readings);
    expect(ranked(['alta']), unorderedEquals(readings));
    expect(latinSenseForReading('populus', ranked(['alta']).first, 'en'), 'poplar tree');
  });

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

  test('tentative roles require contextual evidence and never overwrite model labels', () {
    for (final (word, pos, governor, expected) in [
      ('haec', 'DET', 'NOUN', 'det'),
      ('duo', 'NUM', 'NOUN', 'nummod'),
      ('est', 'AUX', 'ADJ', 'cop'),
      ('enim', 'PART', 'VERB', 'discourse'),
      ('cum', 'SCONJ', 'VERB', 'mark'),
      ('cum', 'ADP', 'NOUN', null),
      ('est', 'AUX', 'VERB', null),
      ('ne', 'SCONJ', 'VERB', null),
      ('quod', 'SCONJ', 'VERB', null),
      ('haec', 'DET', 'VERB', null),
    ]) {
      final tokens = [
        {'text': word, 'pos': pos, 'dep': 'other', 'head': 1},
        {'text': 'x', 'pos': governor, 'dep': 'root', 'head': 1},
      ];
      expect(latinRelationHint(tokens, 0), expected, reason: word);
      expect(tokens[0]['dep'], 'other');
      tokens[0]['dep'] = 'nmod';
      expect(latinRelationHint(tokens, 0), isNull);
      tokens[0]['dep'] = 'other';
      tokens[0]['head'] = 2;
      expect(latinRelationHint(tokens, 0), isNull);
    }
  });
}
