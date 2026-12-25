import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack pack(String id, String language, Map<String, String> passages) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
    ),
  );
  for (final MapEntry(key: ref, value: text) in passages.entries) {
    b.passage(ref);
    final words = text.split(' ');
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      final full = w.endsWith('.') ? w.substring(0, w.length - 1) : w;
      b.token(full, after: '${w.endsWith('.') ? '.' : ''}${i + 1 == words.length ? '' : ' '}');
    }
  }
  return Pack.open(b.build());
}

void main() {
  test('suggests numeric reference anchors and unique shared names', () {
    final source = pack('s', 'grc', {'226a': 'πρῶτον', '227a': 'λόγος Σωκράτης λέγει', '228a': 'ἄλλο'});
    final translation = pack('t', 'de', {
      'pre': 'Einleitung',
      'num': '227',
      'body': 'Sokrates sagt',
      'end': '228',
    });
    final found = suggestAnchors(source, translation);
    expect(found.any((a) => a.sourceToken == source.start(1) && a.translationToken == 1), isTrue);
    expect(
      found.any(
        (a) =>
            source.passageOf(a.sourceToken) == 1 && translation.passageOf(a.translationToken) == 2,
      ),
      isTrue,
    );
  });

  test('drops contradictory anchors and keeps only monotonic ones', () {
    final source = pack('s', 'en', {'1': 'one two', '2': 'three four', '3': 'five six'});
    final translation = pack('t', 'en', {'1': 'five six', '2': 'three four', '3': 'one two'});
    final found = suggestAnchors(source, translation);
    for (var i = 1; i < found.length; i++) {
      expect(found[i].sourceToken, greaterThan(found[i - 1].sourceToken));
      expect(found[i].translationToken, greaterThan(found[i - 1].translationToken));
    }
  });
}
