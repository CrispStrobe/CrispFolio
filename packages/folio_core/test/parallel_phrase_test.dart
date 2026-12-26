import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _book(String id, {int split = -1, bool tagged = false}) {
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
  for (final (i, word) in ['et', 'de', 'cognatione', 'tua', 'et'].indexed) {
    if (i == split) b.passage('2');
    b.token(word, layers: {if (tagged) 'lemma': word == 'cognatione' ? 'cognatio' : word});
  }
  b.passage('3');
  for (final word in ['et', 'de', 'tua']) {
    for (var i = 0; i < 30; i++) {
      b.token(word, layers: {if (tagged) 'lemma': word});
    }
  }
  for (var i = 0; i < 3000; i++) {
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
  test('a phrase does not bridge either passage boundary', () {
    expect(_find(_book('a'), _book('b', split: 3)), isEmpty);
    expect(_find(_book('a', split: 2), _book('b')), isEmpty);
  });
}
