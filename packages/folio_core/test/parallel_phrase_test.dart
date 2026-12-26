import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _book(
  String id, {
  int split = -1,
  bool tagged = false,
  List<String> words = const ['et', 'de', 'cognatione', 'tua', 'et'],
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'la',
      source: 'test',
      attribution: 'test',
      licence: Licence.parse('CC0-1.0'),
    ),
  );
  b.passage('1');
  for (final (i, word) in words.indexed) {
    if (i == split) b.passage('2');
    b.token(word, layers: {if (tagged) 'lemma': word == 'cognatione' ? 'cognatio' : word});
  }
  b.passage('3');
  const common = {'et', 'de', 'tua', 'ad', 'te', 'nunc'};
  for (final word in words.toSet().intersection(common)) {
    for (var i = 0; i < 30; i++) {
      b.token(word, layers: {if (tagged) 'lemma': word});
    }
  }
  for (var i = 0; i < 7000; i++) {
    b.token('aliud', layers: {if (tagged) 'lemma': 'alius'});
  }
  return Pack.open(b.build());
}

List<Parallel> _find(Pack a, Pack b, {int end = 5, ParallelMode mode = ParallelMode.auto}) {
  final finder = ParallelFinder(a, b, from: 0, to: end, mode: mode);
  finder.run().toList();
  return finder.found;
}

void main() {
  for (final tagged in [false, true]) {
    test('one uncommon word can anchor a five-token phrase, tagged=$tagged', () {
      final a = _book('a', tagged: tagged), b = _book('b', tagged: tagged);
      final hit = _find(a, b).single;
      final pairs = parallelMatches(a, b, hit);
      expect(pairs.map((m) => m.otherToken), [0, 1, 2, 3, 4]);
      expect(pairs.map((m) => m.basis), everyElement(tagged ? 'lemma' : 'form'));
      expect(_find(a, b, end: 4), isEmpty);
      expect(_find(a, a), isEmpty);
      for (final mode in [ParallelMode.lemma, ParallelMode.spelling, ParallelMode.exact]) {
        expect(_find(a, b, mode: mode), isEmpty);
      }
    });
  }
  test('short tagged quotations may reorder words but cannot reuse a token', () {
    Pack passage(String id, String text, {bool tagged = true}) =>
        _book(id, tagged: tagged, words: text.split(' '));
    final a = passage('a', 'et de cognatione tua ad te et nunc');
    const changed = 'nunc ad te de tua et cognatione';
    final b = passage('b', changed);
    final hit = _find(a, b, end: 8).single;
    expect(parallelMatches(a, b, hit).map((m) => m.otherToken).toSet(), {0, 1, 2, 3, 4, 5, 6});
    expect(_find(a, b, end: 8, mode: ParallelMode.lemma), isEmpty);
    expect(_find(a, passage('c', changed, tagged: false), end: 8), isEmpty);
    // Six tokens cannot meet the 80% threshold even though 'et' occurs twice in a.
    expect(_find(a, passage('d', 'ad te de tua et cognatione'), end: 8), isEmpty);
  });

  test('a tagged introduction does not hide a second one-anchor quotation', () {
    final words = [
      'arma',
      'virum',
      'cano',
      ...List.filled(10, 'et'),
      'de',
      'cognatione',
      'tua',
      'et',
      'ad',
    ];
    for (final tagged in [true, false]) {
      final a = _book('a', words: words, tagged: tagged);
      final b = _book('b', words: words, tagged: tagged, split: 13);
      final hits = _find(a, b, end: words.length);
      expect(hits.map((hit) => hit.otherStart), unorderedEquals([0, if (tagged) 13]));
    }
  });

  test('Latin ending candidates preserve the paired words in either direction', () {
    Pack text(String id, String word, {bool tagged = false, int split = -1}) =>
        _book(id, words: ['et', 'de', word, 'cano', 'tua'], tagged: tagged, split: split);
    for (final (a, b) in [
      ('speluncam', 'spelunca'),
      ('vivit', 'vivet'),
      ('bovi', 'bovis'),
      ('iustus', 'iustum'),
    ]) {
      final left = text('a', a), right = text('b', b);
      for (final (source, target) in [(left, right), (right, left)]) {
        final hit = _find(source, target).single;
        final pairs = parallelMatches(source, target, hit);
        expect(pairs.map((m) => m.basis), ['ending', 'form']);
        expect(pairs.first.otherToken, 2);
        expect(_find(source, target, mode: ParallelMode.spelling), isEmpty);
        expect(_find(source, target, mode: ParallelMode.exact), isEmpty);
      }
      expect(_find(left, text('b', b, split: 3)), isEmpty);
      expect(_find(text('a', a, tagged: true), text('b', b, tagged: true)), isEmpty);
    }
    expect(_find(text('a', 'terra'), text('b', 'terris')), isEmpty);
  });

  test('repeated introductions leave room for a different source phrase', () {
    final builder = PackBuilder(
      PackInfo(
        id: 'text',
        title: 'test',
        language: 'la',
        source: 'test',
        attribution: 'test',
        licence: Licence.parse('CC0-1.0'),
      ),
    );
    void row(String ref, String words) {
      builder.passage(ref);
      for (final word in words.split(' ')) {
        builder.token(word);
      }
    }

    const intro = 'scriptum est in lege';
    row('1', '$intro arma cano');
    row('2', List.filled(24000, 'et').join(' '));
    for (var i = 0; i < 10; i++) {
      row('i$i', intro);
      row('g$i', List.filled(10, 'et').join(' '));
    }
    row('target', 'arma cano');
    final pack = Pack.open(builder.build());
    final auto = _find(pack, pack, end: 6);
    final exact = _find(pack, pack, end: 6, mode: ParallelMode.exact);
    int target(List<Parallel> hits) => hits.indexWhere((p) => p.start == 4);
    expect(exact, hasLength(11));
    expect(target(exact), 10);
    expect(auto, hasLength(exact.length));
    expect(target(auto), inInclusiveRange(3, 9));
    expect(auto.first.score, exact.first.score);
    expect(auto.map((p) => p.otherStart), unorderedEquals(exact.map((p) => p.otherStart)));
  });

  test('a phrase does not bridge either passage boundary', () {
    expect(_find(_book('a'), _book('b', split: 3)), isEmpty);
    expect(_find(_book('a', split: 2), _book('b')), isEmpty);
  });
}
