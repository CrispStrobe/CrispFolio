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

  test('a phrase does not go beyond a passage', () {
    final p = packOf('en', ['one two', 'three four', 'two three', 'one two']);
    expect([for (final x in PhraseStatistics(p).phrases()) x.phrase], ['one two']);
  });

  test('phrases of up to five words are counted, and found by any of their words', () {
    final p = packOf('grc', [
      for (var i = 0; i < 3; i++) 'Ἐν ἀρχῇ ἦν ὁ λόγος',
      'ἐν ἀρχῇ ἐποίησεν ὁ θεός',
    ]);
    final all = PhraseStatistics(p);
    // The others are always a part of the longer one.
    expect(
      {for (final x in all.phrases()) x.key: x.count},
      {'εν αρχη ην ο λογοσ': 3, 'εν αρχη': 4},
    );
    expect(
      {for (final x in all.phrases(length: 2)) x.key: x.count},
      {'εν αρχη': 4, 'αρχη ην': 3, 'ην ο': 3, 'ο λογοσ': 3},
    );
    expect(all.phrases(find: 'Ὁ λό', length: 2).single.phrase, 'ὁ λόγος');
    expect(all.phrases(find: 'γος'), isEmpty);
    expect(all.phrases(minCount: 4).single.key, 'εν αρχη');
    expect(all.phrases(order: PhraseOrder.length).first.length, 5);
    expect(all.phrases(order: PhraseOrder.alphabet, length: 2).first.key, 'αρχη ην');
    expect(all.phrases(order: PhraseOrder.frequency).first.key, 'εν αρχη');
  });

  test('characteristic phrases are those used more here than in another text', () {
    final here = packOf('en', ['${List.filled(10, 'alpha beta').join(' ')} so it is', 'so it is']);
    final there = packOf('en', [
      '${List.filled(10, 'gamma delta').join(' ')} so it was',
      'alpha beta',
    ]);
    final found = PhraseStatistics(here, other: there).phrases(length: 2);
    expect([for (final x in found) x.phrase], ['beta alpha', 'alpha beta']);
    expect((found.last.count, found.last.there), (10, 1));
    expect(found.last.score, greaterThan(6.6));
  });

  test('longer characteristic phrases are found even when shorter ones match both texts', () {
    final here = packOf('en', [for (var i = 0; i < 10; i++) 'in the garden']);
    final there = packOf('en', [
      for (var i = 0; i < 10; i++) 'in the house',
      for (var i = 0; i < 10; i++) 'the garden gate',
    ]);
    final stats = PhraseStatistics(here, other: there);
    expect(stats.phrases(length: 2), isEmpty);
    final three = stats.phrases(length: 3);
    expect([for (final x in three) x.phrase], contains('in the garden'));
    expect(three.firstWhere((x) => x.phrase == 'in the garden').there, 0);
  });

  test('an apostrophe belongs to the word before it', () {
    final b = PackBuilder(info('grc'))..passage('1');
    for (var i = 0; i < 2; i++) {
      b
        ..token('ἦν', after: ' ')
        ..token('δ', after: '’ ')
        ..token('ἐγώ', after: ', ');
    }
    final p = Pack.open(b.build());
    final found = PhraseStatistics(p).phrases(length: 3).first;
    expect(found.phrase, 'ἦν δ’ ἐγώ');
    expect(Query.parse('"${found.phrase}"').run(p).single.spans, hasLength(2));
  });

  test('a text without words has no phrases', () {
    expect(PhraseStatistics(packOf('en', ['1 2', ''])).phrases(), isEmpty);
  });

  test('several texts are counted as one', () {
    final a = packOf('en', ['the cat sat on the mat', 'the dog saw the cat']);
    final b = packOf('en', ['the cat sat', 'the mat sat', 'a Dog, a Dog']);
    final all = PhraseStatistics.of([a, b]);
    final cat = all.phrases(length: 2).singleWhere((x) => x.key == 'the cat');
    expect((cat.phrase, cat.count, cat.there), ('the cat', 3, 0));
    // Among 21 words the comes 6 times and cat 3 times.
    expect(cat.expected, closeTo(21 * 6 / 21 * 3 / 21, 1e-9));
    expect(all.phrases(find: 'cat sat', length: 2).single.count, 2);
    expect(all.phrases(find: 'a dog').single.phrase, 'a Dog');
    expect(all.phrases(order: PhraseOrder.length).first.length, 3);
    // It makes no difference which text comes first.
    final back = PhraseStatistics.of([b, a]).phrases();
    expect(
      {for (final x in back) (x.key, x.count)},
      {for (final x in all.phrases()) (x.key, x.count)},
    );
    expect(PhraseStatistics.of(const []).phrases(), isEmpty);
  });
}
