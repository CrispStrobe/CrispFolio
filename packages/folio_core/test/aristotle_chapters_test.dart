import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack make(
  String id,
  List<String> refs, {
  String language = 'grc',
  String source = 'https://aristotle.johnhboyer.com',
  List<Annotation> annotations = const [],
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: 'Aristotle',
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: source,
    ),
  );
  for (final ref in refs) {
    b.passage(ref);
    b.token('word');
    if (language != 'grc') b.token('another');
  }
  b.annotations.addAll(annotations);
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
    expect(aristotleChapterLabel(greek, g[1]), '2');
  });

  test('multi-book works keep chapter labels distinct; German variants supported', () {
    final greek = make('tlg0086.tlg010.reader-grc', ['1094a', '1103a']);
    final starts = aristotleChapters(greek);
    expect(starts, hasLength(116));
    expect(starts.map((c) => c.book).toSet(), hasLength(10));
    final firstOfTwo = starts.firstWhere((c) => c.book == 2);
    expect(aristotleChapterLabel(greek, firstOfTwo), '2.1');
    expect(firstOfTwo.line, '1103a14');
    expect(firstOfTwo.passage, 1);
    expect(
      aristotleChapters(make('tlg0086.tlg001.apr.gutenberg-deu', ['24a'], language: 'de')),
      hasLength(73),
    );
    expect(aristotleChapters(make('tlg0086.tlg036.reader-grc', ['859a'])), hasLength(889));
  });

  test('only admitted coordinate system and specific work', () {
    expect(aristotleChapters(make('tlg0086.tlg017.reader-grc', ['16a'])), hasLength(14));
    expect(
      aristotleChapters(make('tlg0086.tlg006.reader-grc', ['1a'], source: 'https://example.com')),
      isEmpty,
    );
    expect(aristotleChapters(make('tlg2034.tlg006.reader-grc', ['1a'])), isEmpty);
    expect(aristotleChapters(make('tlg0547.tlg001.reader-grc', ['1420a'])), isEmpty);
    expect(
      aristotleChapters(make('tlg0086.tlg010.peters-eng', ['1094a'], language: 'en')),
      isEmpty,
    );
  });

  test('chapter marks keep attested and approximate positions distinct', () {
    final greek = make(
      'tlg0086.tlg006.reader-grc',
      ['1a'],
      annotations: [
        Annotation('milestone', 0, 0, {'unit': 'line', 'n': '1a1', 'placement': 'source'}),
      ],
    );
    final source = aristotleChapterAnchors(greek, 0);
    expect(source, hasLength(1));
    expect(source.single.evidence, 'source');
    expect(source.single.token, 0);
    final english = make(
      'tlg0086.tlg006.reader-eng',
      ['1a'],
      language: 'en',
      annotations: [
        Annotation('milestone', 0, 0, {'unit': 'line', 'n': '1a1', 'placement': 'approximate'}),
      ],
    );
    final evidence = aristotleChapterAnchors(
      english,
      0,
      projections: [
        (
          ref: '1a1',
          sourceToken: 0,
          targetToken: 1,
          beforeLinks: 1,
          afterLinks: 1,
          crossingWeight: 0,
        ),
        (
          ref: '1a16',
          sourceToken: 1,
          targetToken: 1,
          beforeLinks: 1,
          afterLinks: 1,
          crossingWeight: 0,
        ),
      ],
    );
    expect(evidence.map((a) => a.evidence), ['approximate', 'projected']);
    expect(evidence.map((a) => a.token), [0, 1]);
    expect(aristotleChapterAnchors(english, 0), hasLength(1));
  });
}
