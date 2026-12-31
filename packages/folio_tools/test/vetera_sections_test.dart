import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/src/parallel_navigation.dart';
import 'package:folio_tools/src/parallel_refinement.dart';
import 'package:folio_tools/src/translation.dart';
import 'package:test/test.dart';

Pack _witness(
  String language,
  List<String> refs, {
  String slug = 'de-visione-dei',
  String series = 'library-a',
  String? sourceSlug,
  bool original = false,
  String? revision = '52eae6068369245d9cabd7db4c1f30bf5e4bfa2b',
  int words = 3,
  String? heading,
}) {
  final info = PackInfo(
    id: 'vetera-$series.$slug-$language${original ? '-section-view' : ''}',
    title: 'The same title',
    author: 'The same author',
    language: language,
    licence: Licence.parse('CC0-1.0'),
    source: 'https://veteranovis.org/works/${sourceSlug ?? slug}',
    attribution: 'synthetic fixture',
    revision: revision,
  );
  final builder = PackBuilder(info);
  for (final ref in refs) {
    builder.passage(ref);
    if (ref == heading) {
      builder.annotations.add(Annotation('head', builder.tokenCount, builder.tokenCount + words));
    }
    for (var i = 0; i < words; i++) {
      builder.token('word$i');
    }
  }
  return Pack.open(builder.build());
}

void main() {
  test('translations navigate directly and reversibly by source ID across tiers and pins', () {
    final en = _witness('en', ['section-20', 'section-40', 'section-50']);
    final es = _witness(
      'es',
      ['section-50', 'section-20'],
      series: 'library-b',
      revision: 'a0661b23e0a4e301b41e8e18dff07d590e34b2db',
      words: 220,
    );
    expect(isParallelCandidate(en.info, es.info), isTrue);
    expect(sameWork(en.info, es.info), isTrue);
    expect(standTogether(en, es), isTrue);
    expect(TranslationLinks(en, es).matcher, isNull);
    expect(hasLinks(en, es), isFalse);
    for (final (p, q) in [(0, 1), (2, 0)]) {
      expect(alongside(en, p, es), [q]);
      expect(alongside(es, q, en), [p]);
      final result = compareWithMap(en, p, es, null);
      expect(result.replacement, isNull);
      expect(result.result.method, 'address');
      expect(result.result.choices.single.token, es.start(q));
      expect(
        result.result.choices.every((h) => h.passage == q && es.passageOf(h.token) == q),
        isTrue,
      );
      expect(ParallelIndex(es, en).atToken(es.start(q)).choices.single.passage, p);
      expect(refinementWindow(en, p, es), (
        from: en.start(p),
        to: en.end(p),
        start: es.start(q),
        end: es.end(q),
      ));
    }
  });

  test(
    'omitted sections cannot be filled by interpolation, whole-book refinement or redivision',
    () async {
      final la = _witness('la', ['section-20', 'section-22', 'section-41'], original: true);
      final pt = _witness('pt', ['section-20', 'section-36', 'section-41']);
      final index = ParallelIndex(la, pt);
      expect(index.at(1).method, 'none');
      expect(index.atToken(la.start(1)).choices, isEmpty);
      expect(index.betweenLinks(1, (0, 0), (2, 2)), isNull);
      expect(refinementWindow(la, 1, pt), isNull);
      expect(alongside(la, 1, pt), isEmpty);
      expect(alongside(pt, 1, la), isEmpty);
      await expectLater(
        ParallelRefinement.build(la, pt, (
          from: 0,
          to: la.tokenCount,
          start: 0,
          end: pt.tokenCount,
        )),
        throwsArgumentError,
      );
      final disjoint = _witness('en', ['section-3']);
      expect(standTogether(la, disjoint), isFalse);
      expect(() => TranslationLinks(la, disjoint).run().toList(), throwsFormatException);
    },
  );

  test('a heading-only anchor navigates but supplies no sentence or word evidence', () {
    final la = _witness('la', ['section-7127', 'section-7128'], original: true);
    final en = _witness('en', ['section-7127', 'section-7128'], heading: 'section-7127');
    expect(suggestParallel(la, 0, en).method, 'address');
    expect(refinementWindow(la, 0, en), isNull);
    expect(refinementWindow(en, 0, la), isNull);
    expect(refinementWindow(la, 1, en), isNotNull);
    final aligner = TextAligner(la, en);
    aligner.run().toList();
    expect(aligner.sentences, hasLength(1));
    expect(aligner.links.take(en.end(0)), everyElement(isEmpty));
  });

  test('partial or mixed Latin sections remain navigable without inferred text links', () {
    const pin = '22b86619d938f76a9a00659d67c31ba400098999';
    for (final (slug, blocked) in [
      ('aristotelis-meteorologica', ['section-72296']),
      ('on-the-divine-names', ['section-11055', 'section-11107', 'section-11159']),
    ]) {
      final refs = [...blocked, 'section-11160'];
      final la = _witness('la', refs, slug: slug, revision: pin);
      final grc = _witness('grc', refs, slug: slug, original: true);
      final other = _witness('la', refs, slug: slug);
      for (final (a, b) in [(la, grc), (grc, la)]) {
        for (var p = 0; p < blocked.length; p++) {
          expect(alongside(a, p, b), [p]);
          expect(refinementWindow(a, p, b), isNull);
          expect(veteraReadingSpan(a, a.start(p), a.end(p), b, b.start(p), b.end(p)), isFalse);
          expect(refinementWindow(grc, p, other), isNotNull);
        }
        expect(refinementWindow(a, blocked.length, b), isNotNull);
        final aligner = TextAligner(a, b);
        aligner.run().toList();
        expect(aligner.sentences, hasLength(1));
        expect(aligner.links.take(b.start(blocked.length)), everyElement(isEmpty));
      }
    }
  });

  test('Greek commentary addresses require the same work, independent of title', () {
    final grc = _witness(
      'grc',
      ['section-50'],
      series: 'commentaries-b',
      slug: 'alexander-de-anima',
    );
    final en = _witness('en', ['section-50'], series: 'commentaries-a', slug: 'alexander-de-anima');
    final other = _witness(
      'grc',
      ['section-50'],
      series: 'commentaries-b',
      slug: 'themistius-in-de-anima',
    );
    expect(sameWork(grc.info, en.info), isTrue);
    expect(suggestParallel(grc, 0, en).method, 'address');
    expect(sameWork(grc.info, other.info), isFalse);
    expect(isParallelCandidate(grc.info, other.info), isFalse);
    expect(suggestParallel(grc, 0, other).choices, isEmpty);
    expect(standTogether(grc, other), isFalse);
    expect(refinementWindow(grc, 0, other), isNull);
  });

  test('missing pins, conflicting URLs, duplicates, prefixes and empty sections abstain', () {
    final source = _witness('en', ['section-7']);
    for (final target in [
      _witness('es', ['section-7'], revision: null),
      _witness('es', ['section-7'], revision: 'main'),
      _witness('es', ['section-7'], sourceSlug: 'other'),
      _witness('es', ['section-7', 'section-7']),
      _witness('es', ['section-7.1']),
      _witness('es', ['section-7'], words: 0),
    ]) {
      for (final (a, b) in [(source, target), (target, source)]) {
        expect(compareWithMap(a, 0, b, null).result.choices, isEmpty);
        expect(refinementWindow(a, 0, b), isNull);
        expect(alongside(a, 0, b), isEmpty);
      }
    }
  });
}
