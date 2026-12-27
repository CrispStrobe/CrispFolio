import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack make(
  String id,
  List<String> refs, {
  String language = 'grc',
  String source = 'https://aristotle.johnhboyer.com',
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: 'Categories',
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: source,
    ),
  );
  for (final ref in refs) {
    b.passage(ref);
    b.token('word');
    if (language == 'en') b.token('another');
  }
  return Pack.open(b.build());
}

void main() {
  test('chapter starts reconcile by explicit columns despite unequal content', () {
    final greek = make('tlg0086.tlg006.reader-grc', ['1a', '1b', '2a']);
    final english = make('tlg0086.tlg006.reader-eng', ['1a', '2a'], language: 'en');
    final g = aristotleChapters(greek), e = aristotleChapters(english);
    expect(g, hasLength(15));
    expect(e.map((c) => c.line), g.map((c) => c.line));
    expect(g.take(5).map((c) => c.passage), [0, 0, 1, 1, 2]);
    expect(e.take(5).map((c) => c.passage), [0, 0, null, null, 1]);
  });
  test('only admitted coordinate system and specific work', () {
    expect(aristotleChapters(make('tlg0086.tlg017.reader-grc', ['16a'])), hasLength(14));
    expect(
      aristotleChapters(make('tlg0086.tlg006.reader-grc', ['1a'], source: 'https://example.com')),
      isEmpty,
    );
    expect(aristotleChapters(make('tlg0086.tlg010.reader-grc', ['1a'])), isEmpty);
  });
}
