import 'dart:typed_data';

import 'package:folio_translate/folio_translate.dart';
import 'package:test/test.dart';

ReadSentence sample(List<double> values) {
  final n = values.length ~/ 4;
  return (
    vectors: Float32List.fromList(values),
    words: List.generate(n, (i) => i),
    done: n,
    count: n,
  );
}

void main() {
  final a = sample([4, 0, 0, 0, 0, 4, 0, 0]);
  final b = sample([0, 4, 0, 0, 4, 0, 0, 0, 3, 1, 0, 0]);
  Set<int> links(ReadSentence x, ReadSentence y, WordMatching method) {
    final scores = WordMatcher.compareWords(x, y, matching: method);
    return {
      for (final (i, score) in scores.indexed)
        if (score > 0.001) i,
    };
  }

  test('extraction modes distinguish mutual and directional links', () {
    for (final method in WordMatching.values) {
      expect(
        links(a, b, method),
        method == WordMatching.rev || method == WordMatching.softmax ? {1, 2, 3} : {1, 3},
        reason: method.name,
      );
    }
    expect(links(b, a, WordMatching.mwmf), {1, 2});
  });
  test('unread words are distinct from rejected links', () {
    final cut = (vectors: a.vectors, words: a.words, done: 2, count: 3);
    for (final method in WordMatching.values) {
      final scores = WordMatcher.compareWords(cut, b, matching: method);
      expect(scores.skip(6).every((v) => v.isNaN), isTrue);
    }
  });
}
