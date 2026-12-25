import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo info(String language) => PackInfo(
  id: 'p',
  title: 'Test',
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'none',
  source: 'none',
);

Pack packOf(String language, List<String> passages) {
  final b = PackBuilder(info(language));
  for (var i = 0; i < passages.length; i++) {
    b.passage('${i + 1}');
    for (final m in RegExp(r'[\p{L}\p{M}]+', unicode: true).allMatches(passages[i])) {
      b.token(m[0]!, after: ' ');
    }
  }
  return Pack.open(b.build());
}

void main() {
  test('recurrent phrases are ranked above chance and keep their written form', () {
    final p = packOf('en', [
      'The cat sat on the mat. The cat saw the dog.',
      'A dog and the cat ran.',
    ]);
    final stats = PhraseStatistics(p);
    final phrases = stats.phrases(length: 2, minCount: 2);
    expect(phrases, isNotEmpty);
    expect(phrases.first.phrase, 'the cat');
    expect(phrases.first.count, 3);
    expect(phrases.first.key, 'the cat');
    expect(phrases.first.score, greaterThan(0));
  });

  test('a phrase does not cross a passage boundary', () {
    final p = packOf('en', ['one two', 'three four']);
    final phrases = PhraseStatistics(p).phrases(length: 2, minCount: 1);
    expect(phrases.any((p) => p.phrase == 'two three'), isFalse);
  });

  test('characteristic phrases are those used more here than in another text', () {
    final here = packOf('en', [List.filled(10, 'alpha beta').join(' ')]);
    final there = packOf('en', [List.filled(10, 'gamma delta').join(' ')]);
    final found = PhraseStatistics.characteristic(here, there, lengths: const {2});
    expect(found.first.phrase, 'alpha beta');
    expect(found.first.count, 10);
    expect(found.first.score, greaterThan(6.6));
  });

  test('a corpus counts phrases across works and scores against all tokens', () {
    final a = packOf('en', ['the cat sat on the mat', 'the dog saw the cat']);
    final b = packOf('en', ['the cat sat']);
    final corpus = PhraseCorpus([a, b]);
    expect(corpus.packCount, 2);
    final phrases = corpus.phrases(length: 2, minCount: 2);
    expect(phrases.first.phrase, 'the cat');
    expect(phrases.first.count, 3);
    expect(phrases.first.score, greaterThan(0));
  });
}
