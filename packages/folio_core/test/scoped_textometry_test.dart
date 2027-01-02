import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack() {
  final b = PackBuilder(
    PackInfo(
      id: 'scope.gaps',
      title: 'Scoped test',
      language: 'en',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Generated test',
      source: 'none',
    ),
  )..passage('1.1');
  for (final word in ['left', 'anchor', 'hidden', 'bridge', 'anchor', 'right', 'outside']) {
    b.token(word);
  }
  b.annotations
    ..add(Annotation(teiStructureType, 0, 2, {'tag': 'quote'}))
    ..add(Annotation(teiStructureType, 3, 6, {'tag': 'quote'}));
  return Pack.open(b.build());
}

void main() {
  final pack = _pack();
  final allowed = Subcorpus.ofPacks('quote', [
    pack,
  ], structure: 'quote').slices.single.tokens().toSet();
  final scope = {pack: allowed};
  final query = Query.parse('anchor');

  test('collocation windows stop at original excluded positions', () {
    expect(allowed, {0, 1, 3, 4, 5});
    final result = collocationsFor([pack], query, window: 4, minFreq: 1, tokenScope: scope);
    final counts = {for (final row in result) row.word: row.cooccurrence};
    expect(counts, {'left': 1, 'bridge': 1, 'right': 1});
    expect(result.every((row) => row.corpusFreq == 1), isTrue);
    expect(collocationsFor([pack], query, tokenScope: {}), isEmpty);
    final network = collocationNetwork([pack], 'anchor', tokenScope: scope);
    expect(network.nodes, unorderedEquals(['anchor', 'left', 'bridge', 'right']));
  });

  test('unique context counts and scope are disjoint', () {
    final result = collocationContextAnalysis(
      [pack],
      query,
      window: 4,
      minFreq: 1,
      tokenScope: scope,
    );
    expect(result.queryMatches, 2);
    expect(result.excludedNodeTokens, 2);
    expect(result.eligibleTokens, 3);
    expect(result.contextTokens, 3);
    expect(result.rows.map((r) => r.score.word), unorderedEquals(['left', 'bridge', 'right']));
    for (final row in result.rows) {
      expect(row.table.toJson(), {'near_term': 1, 'near_other': 2, 'far_term': 0, 'far_other': 0});
      expect(row.score.logLikelihood, 0);
    }
    final filtered = collocationContextAnalysis(
      [pack],
      query,
      minFreq: 1,
      tokenScope: scope,
      excludeTerms: ['left'],
    );
    expect(filtered.eligibleTokens, result.eligibleTokens);
    expect(filtered.contextTokens, result.contextTokens);
    expect(filtered.rows.map((r) => r.score.word), unorderedEquals(['bridge', 'right']));
    expect(collocationContextAnalysis([pack], query, tokenScope: {}).eligibleTokens, 0);
  });

  test('supplied hits are not replaced with a fresh query', () {
    final hits = query.run(pack);
    final full = collocationContextFromHits({pack: hits}, minFreq: 1, tokenScope: scope);
    expect(
      collocationContextJson(full),
      collocationContextJson(
        collocationContextAnalysis([pack], query, minFreq: 1, tokenScope: scope),
      ),
    );
    final selected = <Hit>[
      (passage: hits.single.passage, spans: [hits.single.spans.first]),
    ];
    final subset = collocationContextFromHits({pack: selected}, minFreq: 1, tokenScope: scope);
    expect(subset.queryMatches, 1);
    expect(subset.excludedNodeTokens, 1);
    expect(subset.eligibleTokens, 4);
    expect(subset.contextTokens, 1);
    expect(subset.rows.single.score.word, 'left');
    expect(subset.rows.single.table.toJson(), {
      'near_term': 1,
      'near_other': 0,
      'far_term': 0,
      'far_other': 3,
    });
    final disp = dispersionJson(computeDispersion(pack, selected, allowedTokens: allowed));
    expect(disp['matches'], 1);
    expect(disp['eligible_tokens'], 5);
    expect(disp['part_rows'], [
      {
        'part': pack.partOf(hits.single.passage),
        'matches': 1,
        'eligible_tokens': 5,
        'per10k': 2000.0,
      },
    ]);
    final none = hitsInTokenScope(selected, {3, 4, 5});
    expect(none, isEmpty);
    final empty = collocationContextFromHits({pack: none}, minFreq: 1, tokenScope: scope);
    expect(empty.queryMatches, 0);
    expect(empty.contextTokens, 0);
    expect(empty.eligibleTokens, 5);
    expect(empty.rows, isEmpty);
  });

  test('overlapping windows count repeated occurrences and shared positions once', () {
    final builder = PackBuilder(pack.info)..passage('1');
    for (final word in ['anchor', 'x', 'anchor', 'x', 'the', 'z', 'z', 'z', 'x', 'x', 'x']) {
      builder.token(word);
    }
    builder.passage('2');
    builder.token('adjacent');
    final p = Pack.open(builder.build());
    final result = collocationContextAnalysis(
      [p],
      query,
      window: 2,
      minFreq: 1,
      sortBy: AssociationMetric.logLikelihood,
    );
    expect(result.queryMatches, 2);
    expect(result.excludedNodeTokens, 2);
    expect(result.eligibleTokens, 10);
    expect(result.contextTokens, 3);
    final rows = {for (final row in result.rows) row.score.word: row};
    expect(rows['x']!.table.toJson(), {
      'near_term': 2,
      'near_other': 1,
      'far_term': 3,
      'far_other': 4,
    });
    expect(rows['the']!.table.toJson(), {
      'near_term': 1,
      'near_other': 2,
      'far_term': 0,
      'far_other': 7,
    });
    expect(rows.keys, unorderedEquals(['x', 'the']));
    final filtered = collocationContextAnalysis(
      [p],
      query,
      window: 2,
      minFreq: 1,
      excludeTerms: ['the'],
    );
    expect(filtered.eligibleTokens, 10);
    expect(filtered.contextTokens, 3);
    expect(filtered.rows.single.table.toJson(), rows['x']!.table.toJson());
    expect(filtered.rows.single.score, rows['x']!.score);
    expect(
      collocationsFor(
        [p],
        query,
        window: 2,
        minFreq: 1,
        opportunity: CollocationOpportunity.uniqueTokenContext,
      ),
      unorderedEquals(result.rows.map((row) => row.score)),
    );
  });

  test('unique contexts never bridge excluded positions or passage boundaries', () {
    final builder = PackBuilder(pack.info)..passage('1');
    for (final word in ['far', 'gap', 'anchor', 'near']) {
      builder.token(word);
    }
    builder.passage('2');
    builder.token('adjacent');
    final p = Pack.open(builder.build());
    final result = collocationContextAnalysis(
      [p],
      query,
      window: 4,
      minFreq: 1,
      tokenScope: {
        p: {0, 2, 3, 4},
      },
    );
    expect(result.eligibleTokens, 3);
    expect(result.contextTokens, 1);
    expect(result.rows.single.score.word, 'near');
    expect(result.rows.single.table.toJson(), {
      'near_term': 1,
      'near_other': 0,
      'far_term': 0,
      'far_other': 2,
    });
  });

  test('signed G² distinguishes attraction and repulsion, handles zero cells', () {
    final positive = CollocationContingency(8, 2, 2, 8);
    final negative = CollocationContingency(2, 8, 8, 2);
    expect(positive.signedG2, closeTo(7.7097902808703, 1e-12));
    expect(negative.signedG2, closeTo(-positive.signedG2, 1e-12));
    expect(CollocationContingency(0, 5, 5, 0).signedG2, closeTo(-20 * 0.6931471805599453, 1e-12));
    expect(CollocationContingency(0, 0, 5, 9).signedG2, 0);
    expect(() => CollocationContingency(-1, 2, 2, 2), throwsArgumentError);
  });

  test('scoped dispersion excludes partial spans and uses scoped denominator', () {
    final hits = <Hit>[
      (passage: 0, spans: [(start: 1, end: 3), (start: 4, end: 5)]),
    ];
    final result = computeDispersion(pack, hits, allowedTokens: allowed);
    expect(result.totalMatches, 1);
    expect(result.totalWords, 5);
    expect(result.partsCount, 1);
    expect(result.parts.single.per10k, 2000);
    final empty = computeDispersion(pack, hits, allowedTokens: {});
    expect(empty.totalMatches, 0);
    expect(empty.totalWords, 0);
    expect(empty.partsCount, 0);

    final kwic = kwicFromHits(pack, hits, allowedTokens: allowed);
    expect(kwic.lines.single.start, 4);
    expect(kwic.lines.single.end, 5);
    expect(kwic.dispersion.single.tokenCount, 7);
    expect(kwic.dispersion.single.eligibleTokenCount, 5);
    expect(kwic.dispersion.single.positions.single, closeTo(4 / 6, 1e-10));
  });

  test('scoped word sketch keeps both lexical endpoints and supports negation', () {
    final result = wordSketch([pack], 'anchor', structure: 'quote');
    expect(result.totalOccurrences, 2);
    final words = result.relations.values.expand((rows) => rows).map((r) => r.word);
    expect(words, unorderedEquals(['left', 'bridge', 'right']));
    expect(wordSketch([pack], 'anchor', structure: '-quote').totalOccurrences, 0);
  });

  test('grammatical sketch excludes out-of-scope heads and dependents', () {
    final builder = PackBuilder(
      PackInfo(
        id: 'scope.syntax',
        title: 'Scoped syntax',
        language: 'en',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Generated test',
        source: 'none',
      ),
    )..passage('1');
    builder
      ..token('root', layers: {'lemma': 'root', 'pos': 'VERB', 'relation': 'root'})
      ..token('anchor', layers: {'lemma': 'anchor', 'pos': 'NOUN', 'head': '0', 'relation': 'obj'})
      ..token(
        'partner',
        layers: {'lemma': 'partner', 'pos': 'ADJ', 'head': '1', 'relation': 'amod'},
      )
      ..token(
        'hidden',
        layers: {'lemma': 'hidden', 'pos': 'NOUN', 'head': '1', 'relation': 'nmod'},
      );
    builder.annotations.add(Annotation(teiStructureType, 1, 3, {'tag': 'quote'}));
    final result = wordSketch([Pack.open(builder.build())], 'anchor', structure: 'quote');
    expect(result.hasSyntax, isTrue);
    expect(result.totalOccurrences, 1);
    expect(result.relations.values.expand((rows) => rows).map((r) => r.word), ['partner']);
  });
}
