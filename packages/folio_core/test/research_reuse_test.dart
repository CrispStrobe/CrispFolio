import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String text, {List<Annotation> notes = const [], String? revision}) {
  final info = PackInfo(
    id: id,
    title: id,
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Test',
    source: 'none',
    revision: revision,
  );
  final builder = PackBuilder(info)..passage('1');
  for (final word in text.split(' ')) {
    builder.token(word);
  }
  builder.annotations.addAll(notes);
  return Pack.open(builder.build());
}

const _first = 'in principio creavit deus caelum et terram';
const _second = 'nova verba nunc audite';
const _top = ReuseRecipe(
  mode: ReuseMode.verbatim,
  feature: ReuseFeature.surface,
  winnowWindow: 1,
  ocrTolerance: 0,
  maxResults: 1,
);

void main() {
  test('native and web winnowing use the same integer fingerprint arithmetic', () {
    final source = _pack('source', '$_first $_second');
    const recipe = ReuseRecipe(mode: ReuseMode.verbatim, feature: ReuseFeature.surface);
    expect(ReuseIndex.build([source], recipe: recipe).indexedShingles, 5);
  });

  test('one banded alignment preserves a quotation longer than 300 tokens', () {
    final text = List.generate(360, (i) => 'word$i').join(' ');
    const recipe = ReuseRecipe(
      mode: ReuseMode.verbatim,
      feature: ReuseFeature.surface,
      winnowWindow: 1,
      ocrTolerance: 0,
    );
    final rows = researchReuse(
      [_pack('t', text)],
      [_pack('s', text)],
      recipe: recipe,
      marking: 'all',
    );
    expect(rows.single['target_start'], 0);
    expect(rows.single['target_end'], 360);
    expect(rows.single['aligned_tokens'], 360);
    expect(rows.single['idf_distinctiveness'], greaterThan(0));
    expect(rows.single['is_attributed'], isNull);
  });

  test('direction, overlapping target marks, and filtering before the result limit', () {
    final target = _pack(
      'z',
      'primum $_first finis $_second',
      notes: [
        Annotation('tei', 2, 4, {'tag': 'cit', 'corresp': '#other'}),
        Annotation('tei', 8, 9, {'tag': 'quote'}),
      ],
    );
    final sources = [_pack('a', _first), _pack('b', _second)];
    final first = researchReuse([target], sources, recipe: _top, marking: 'all').single;
    expect(first['target_id'], 'z');
    expect(first['source_id'], 'a');
    expect(first['target_start'], 1);
    expect(first['target_end'], 8);
    expect(first['source_start'], 0);
    expect(first['source_end'], 7);
    expect(first['target_text'], _first);
    expect(first['status'], 'candidate');
    expect(first['marking'], 'marked');
    expect(first['is_attributed'], isFalse); // Only two of seven tokens covered.
    expect(first['evidence'], contains('TEI <cit> corresp=#other'));
    expect(first['evidence'], isNot(contains('quote')));
    expect(researchReuse([target], sources, recipe: _top, marking: 'marked').single, first);

    final second = researchReuse([target], sources, recipe: _top, marking: 'unmarked').single;
    expect(second['source_id'], 'b');
    expect(second['target_text'], _second);
    expect(second['marking'], 'unmarked');
    expect(second['target_start'], 9);
    expect(second['target_end'], 13);
    expect(second['review_key'], isNot(first['review_key']));
    expect(researchReuse([target], sources, recipe: _top, marking: 'unknown'), isEmpty);
  });

  test('a common-source hint and an explicit quote leave the verdict to the reviewer', () {
    final target = _pack(
      't',
      _first,
      notes: [
        Annotation('tei', 0, 7, {'tag': 'quote'}),
      ],
    );
    final source = _pack('s', _first);
    final match = ReuseIndex.build([source], recipe: _top).scan(target).single;
    final rows = researchReuseRows(
      [target],
      [source],
      [match.copyWith(commonSource: 'vul GEN.1.1')],
      marking: 'marked',
      limit: 1,
    );
    expect(rows.single['is_attributed'], isTrue);
    expect(rows.single['common_source'], 'vul GEN.1.1');
    expect(rows.single['cluster_common_source'], 'vul GEN.1.1');
    expect(rows.single['status'], 'candidate');
  });

  test('unrelated TEI, rejected hits and a marked source give unknown target coverage', () {
    final target = _pack(
      'a',
      _first,
      notes: [
        Annotation('tei', 2, 3, {'tag': 'persName'}),
        Annotation('tei', 2, 3, {'tag': 'ref', 'type': 'navigation'}),
        Annotation('quote', 0, 7, {'status': 'rejected'}),
        Annotation('quote', 0, 7, {'status': 'candidate'}),
      ],
    );
    final source = _pack(
      'b',
      _first,
      notes: [
        Annotation('fontes', 1, 2, {'source': 'c'}),
      ],
    );
    List<Map<String, Object?>> scan(String filter) =>
        researchReuse([target], [source], recipe: _top, marking: filter);
    expect(scan('unknown').single['marking'], 'unknown');
    expect(scan('unmarked_or_unknown'), scan('unknown'));
    expect(scan('unmarked'), isEmpty);
    expect(scan('marked'), isEmpty);
    expect(() => scan('uncited'), throwsFormatException);
    final reverse = researchReuse([source], [target], recipe: _top, marking: 'marked').single;
    expect(reverse['evidence'], contains('fontes source=c'));
    expect(reverse['review_key'], isNot(scan('all').single['review_key']));
    expect(researchReuse([target], [target], recipe: _top, marking: 'all'), isEmpty);
  });

  test('explicit feature requests fail when the required layer is unavailable', () {
    for (final feature in [ReuseFeature.lemma, ReuseFeature.domain]) {
      expect(
        () => researchReuse(
          [_pack('t', _first)],
          [_pack('s', _first)],
          recipe: ReuseRecipe(feature: feature),
          marking: 'all',
        ),
        throwsFormatException,
      );
    }
  });

  test('lexical retrieval rejects modes that would silently omit embeddings', () {
    for (final mode in [ReuseMode.all, ReuseMode.paraphrase]) {
      expect(
        () => researchReuse(
          [_pack('t', _first)],
          [_pack('s', _first)],
          recipe: ReuseRecipe(mode: mode),
          marking: 'all',
        ),
        throwsFormatException,
      );
    }
  });

  test('ties and review keys are stable across order, limits and cluster changes', () {
    final target = _pack('z', _first);
    final a = _pack('a', _first), b = _pack('b', _first);
    final one = researchReuse([target], [b, a], recipe: _top, marking: 'all').single;
    expect(one['source_id'], 'a');
    expect(one['cluster_size'], 2);
    const recipe = ReuseRecipe(mode: ReuseMode.verbatim, feature: ReuseFeature.surface);
    final both = researchReuse([target], [a, b], recipe: recipe, marking: 'all');
    expect(both, hasLength(2));
    expect(both.first['review_key'], one['review_key']);
    expect(both.first['cluster'], both.last['cluster']);
    expect(both.first['cluster_size'], 3);
    final revised = _pack('a', _first, revision: 'v2');
    final newer = researchReuse([target], [revised], recipe: _top, marking: 'all');
    expect(newer.single['review_key'], isNot(one['review_key']));
  });

  test('a bridge between communities is still available for review', () {
    final a = _pack('a', _first), b = _pack('b', _first);
    final sources = [
      for (final id in ['w', 'x', 'y', 'z']) _pack(id, _first),
    ];
    ReuseMatch pair(Pack target, int index, double score) {
      final scan = ReuseIndex.build([sources[index]], recipe: _top);
      return scan.scan(target).single.copyWith(score: score);
    }

    final pairs = [pair(a, 0, 10), pair(a, 1, 10), pair(b, 2, 10), pair(b, 3, 10), pair(a, 2, 1)];
    final rows = researchReuseRows([a, b], sources, pairs, marking: 'all', limit: 10);
    expect(rows, hasLength(5));
    expect(rows.first['cluster_density'], closeTo(2 / 3, 1e-8));
    expect(rows.last['cluster'], isNull);
    expect(rows.last['status'], 'candidate');
  });

  test('an OCR substitution is not reported as an exact quotation', () {
    final target = _pack('a', _first.replaceFirst('caelum', 'celum'));
    const recipe = ReuseRecipe(mode: ReuseMode.verbatim, feature: ReuseFeature.surface);
    final rows = researchReuse([target], [_pack('b', _first)], recipe: recipe, marking: 'all');
    expect(rows.single['tier'], 'fuzzy');
    expect(rows.single['aligned_tokens'], 7);
  });

  test('semantic candidates share the evidence filter without pretending to align tokens', () {
    final target = _pack(
      't',
      _first,
      notes: [
        Annotation('tei', 0, 3, {'tag': 'quote'}),
      ],
    );
    final source = _pack('s', _second);
    ReuseMatch hit(int start, int end, double score) => ReuseMatch(
      sourceId: 's',
      targetId: 't',
      sourceStart: 0,
      sourceEnd: 4,
      targetStart: start,
      targetEnd: end,
      sourceRef: '1',
      targetRef: '1',
      sourceText: _second,
      targetText: target.text(start, end).trim(),
      score: score,
      identity: 0,
      alignedTokens: 0,
      tier: 'paraphrase',
    );
    final rows = researchReuseRows(
      [target],
      [source],
      [hit(0, 3, 0.96), hit(3, 7, 0.72), hit(3, 7, 0.88)],
      marking: 'unmarked',
      limit: 2,
    );
    expect(rows.single['score'], 0.88);
    expect(rows.single['idf_distinctiveness'], isNull);
    expect(rows.single['identity'], isNull);
    expect(rows.single['aligned_tokens'], isNull);
    expect(rows.single['status'], 'candidate');
    final quoted = researchReuseRows(
      [target],
      [source],
      [hit(0, 3, 0.96)],
      marking: 'marked',
      limit: 1,
    );
    expect(quoted.single['is_attributed'], isTrue);
  });
}
