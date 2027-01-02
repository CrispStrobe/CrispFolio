import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _syntaxPack() {
  final info = PackInfo(
    id: 'la.syntax',
    title: 'Latin Syntax Test',
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Test',
    source: 'none',
  );
  final b = PackBuilder(info);

  // Part 1: two sentences about "deus" creating light and world.
  b.passage('1.1');
  // 0:Deus 1:bonus 2:creavit 3:mundum
  b.token('Deus', layers: {'lemma': 'deus', 'pos': 'NOUN', 'head': '2', 'relation': 'nsubj'});
  b.token('bonus', layers: {'lemma': 'bonus', 'pos': 'ADJ', 'head': '0', 'relation': 'amod'});
  b.token('creavit', layers: {'lemma': 'creo', 'pos': 'VERB', 'relation': 'root'});
  b.token(
    'mundum',
    after: '.',
    layers: {'lemma': 'mundus', 'pos': 'NOUN', 'head': '2', 'relation': 'obj'},
  );

  b.passage('1.2');
  // 4:Deus 5:bonus 6:creavit 7:lucem
  b.token('Deus', layers: {'lemma': 'deus', 'pos': 'NOUN', 'head': '6', 'relation': 'nsubj'});
  b.token('bonus', layers: {'lemma': 'bonus', 'pos': 'ADJ', 'head': '4', 'relation': 'amod'});
  b.token('creavit', layers: {'lemma': 'creo', 'pos': 'VERB', 'relation': 'root'});
  b.token(
    'lucem',
    after: '.',
    layers: {'lemma': 'lux', 'pos': 'NOUN', 'head': '6', 'relation': 'obj'},
  );

  // Part 2: different vocabulary (rex / bellum) to test dispersion and CA.
  b.passage('2.1');
  // 8:Rex 9:gessit 10:bellum
  b.token('Rex', layers: {'lemma': 'rex', 'pos': 'NOUN', 'head': '9', 'relation': 'nsubj'});
  b.token('gessit', layers: {'lemma': 'gero', 'pos': 'VERB', 'relation': 'root'});
  b.token(
    'bellum',
    after: '.',
    layers: {'lemma': 'bellum', 'pos': 'NOUN', 'head': '9', 'relation': 'obj'},
  );

  b.passage('2.2');
  // 11:Rex 12:vicit 13:hostem
  b.token('Rex', layers: {'lemma': 'rex', 'pos': 'NOUN', 'head': '12', 'relation': 'nsubj'});
  b.token('vicit', layers: {'lemma': 'vinco', 'pos': 'VERB', 'relation': 'root'});
  b.token(
    'hostem',
    after: '.',
    layers: {'lemma': 'hostis', 'pos': 'NOUN', 'head': '12', 'relation': 'obj'},
  );

  b.annotations.add(Annotation(teiStructureType, 0, 4, {'tag': 'quote'}));
  return Pack.open(b.build());
}

void main() {
  final pack = _syntaxPack();

  test('lexicalRichness computes TTR, MATTR, hapax and structural subcorpora', () {
    final whole = lexicalRichness(Subcorpus.ofPacks('all', [pack]), mattrWindow: 4);
    expect(whole.tokens, 14);
    expect(whole.types, 10);
    expect(whole.ttr, closeTo(10 / 14, 1e-6));
    expect(whole.mattr, inInclusiveRange(0.7, 1.0));

    final quotesOnly = lexicalRichness(Subcorpus.ofPacks('quotes', [pack], structure: 'quote'));
    expect(quotesOnly.tokens, 4);
    expect(quotesOnly.types, 4);

    final nonQuotes = lexicalRichness(Subcorpus.ofPacks('prose', [pack], structure: '-quote'));
    expect(nonQuotes.tokens, 10);
  });

  test('computeDispersion calculates Juilland D and Gries DP', () {
    // "deus" appears ONLY in part 1 -> concentrated (low Juilland D, high Gries DP).
    final concentrated = computeDispersion(pack, Query.parse('lemma:deus').run(pack));
    expect(concentrated.totalMatches, 2);
    expect(concentrated.partsWithHits, 1);
    expect(concentrated.juillandD, closeTo(0.0, 1e-6));
    expect(concentrated.griesDP, greaterThan(0.3));

    // "pos:NOUN" appears across both parts -> high Juilland D, low Gries DP.
    final even = computeDispersion(pack, Query.parse('pos:NOUN').run(pack));
    expect(even.partsWithHits, 2);
    expect(even.juillandD, greaterThan(0.8));
    expect(even.griesDP, lessThan(0.2));
  });

  test('collocationsFor ranks collocates by LogDice, MI, t-score and G2', () {
    final colls = collocationsFor(
      [pack],
      Query.parse('lemma:deus').run(pack).isEmpty ? Query.parse('deus') : Query.parse('lemma:deus'),
      window: 2,
      minFreq: 2,
    );
    expect(colls.map((c) => c.word), containsAll(['bonus', 'creo']));
    expect(colls.first.logDice, greaterThan(10.0));
    expect(colls.first.mi, greaterThan(0.0));
    expect(colls.first.logLikelihood, greaterThan(0.0));
  });

  test('wordSketch groups collocates by dependency relation with LogDice', () {
    final sketch = wordSketch([pack], 'deus');
    expect(sketch.hasSyntax, isTrue);
    expect(sketch.totalOccurrences, 2);
    expect(sketch.relations['amod']?.first.word, 'bonus');
    expect(sketch.relations['amod']?.first.count, 2);
    expect(sketch.relations['nsubj_of']?.first.word, 'creo');
    expect(sketch.relations['nsubj_of']?.first.count, 2);

    final verbSketch = wordSketch([pack], 'creo');
    expect(verbSketch.relations['nsubj']?.first.word, 'deus');
    expect(verbSketch.relations['obj']?.map((p) => p.word), containsAll(['mundus', 'lux']));
  });

  test('correspondenceAnalysis separates distinct lexical profiles in 2D', () {
    final ca = correspondenceAnalysis({
      'part1': {'deus': 8, 'lux': 6, 'mundus': 5, 'rex': 0, 'bellum': 0},
      'part2': {'deus': 7, 'lux': 5, 'mundus': 6, 'rex': 1, 'bellum': 0},
      'part3': {'deus': 0, 'lux': 0, 'mundus': 1, 'rex': 9, 'bellum': 7},
    });
    expect(ca.eigenvalues, isNotEmpty);
    expect(ca.explainedInertia.first, greaterThan(70.0));
    // part1 & part2 should sit on the same side of axis 1, opposite part3.
    final x1 = ca.rowCoords['part1']!.first;
    final x2 = ca.rowCoords['part2']!.first;
    final x3 = ca.rowCoords['part3']!.first;
    expect(x1 * x2, greaterThan(0));
    expect(x1 * x3, lessThan(0));
  });

  test('correspondence analysis excludes zero-mass rows after feature selection', () {
    final ca = correspondenceAnalysis({
      'a': {'alpha': 10, 'beta': 5},
      'b': {'alpha': 5, 'beta': 10},
      'rare': {'rare': 1},
      'empty': {},
    }, maxColumns: 2);
    expect(ca.retainedRows, ['a', 'b']);
    expect(ca.retainedColumns, ['alpha', 'beta']);
    expect(ca.excludedRows, ['rare', 'empty']);
    expect(ca.rowCoords.keys, ['a', 'b']);
    expect(ca.inputTokens, 31);
    expect(ca.retainedTokens, 30);
    expect(ca.totalInertia, closeTo(1 / 9, 1e-12));
    expect(ca.eigenvalues.single, closeTo(1 / 9, 1e-12));
    expect(ca.explainedInertia.single, closeTo(100, 1e-10));
  });

  test('correspondence analysis rejects invalid counts and reports degenerate input', () {
    final ca = correspondenceAnalysis({
      'a': {'a': 1, 'b': 2},
      'b': {'a': 2, 'b': 4},
    });
    expect(ca.eigenvalues, isEmpty);
    expect(ca.rowCoords, isEmpty);
    expect(ca.retainedRows, ['a', 'b']);
    expect(ca.totalInertia, closeTo(0, 1e-12));
    final narrow = correspondenceAnalysis({
      'a': {'alpha': 10},
      'b': {'rare': 1},
    }, maxColumns: 1);
    expect(narrow.retainedRows, ['a']);
    expect(narrow.excludedRows, ['b']);
    expect(narrow.rowCoords, isEmpty);
    expect(narrow.retainedTokens, 10);
    expect(
      () => correspondenceAnalysis({
        'a': {'bad': -1},
      }),
      throwsArgumentError,
    );
  });

  test('correspondence input shares scoped original-token and row-cap semantics', () {
    final input = correspondenceInput(
      [pack],
      tokenScope: {
        pack: {0, 1, 8, 10},
      },
    );
    expect(input.sourceRows, 2);
    expect(input.table, {
      '1': {'deus': 1, 'bonus': 1},
      '2': {'rex': 1, 'bellum': 1},
    });
    final limited = correspondenceInput(
      [pack],
      tokenScope: {
        pack: {0, 1, 8, 10},
      },
      maxRows: 1,
    );
    expect(limited.sourceRows, 2);
    expect(limited.table, {
      '1': {'deus': 1, 'bonus': 1},
    });
    expect(correspondenceInput([pack], tokenScope: {}).table, isEmpty);
  });

  test('sketchDiff compares grammatical partners and computes deltaLogDice (DH-17)', () {
    final diff = sketchDiff([pack], 'deus', 'creo');
    expect(diff.wordA, 'deus');
    expect(diff.wordB, 'creo');
    expect(diff.relations.containsKey('amod'), isTrue);
    expect(diff.relations['amod']!.first.word, 'bonus');
    expect(diff.relations['amod']!.first.deltaLogDice, greaterThan(0));
    expect(diff.relations.containsKey('obj'), isTrue);
    expect(diff.relations['obj']!.first.deltaLogDice, lessThan(0));
  });

  test('collocationNetwork builds 2-hop graph and exports GraphML and DOT (DH-17)', () {
    final net = collocationNetwork([pack], 'deus', depth: 2, window: 2, minFreq: 1);
    expect(net.nodes, contains('deus'));
    expect(net.edges, isNotEmpty);
    expect(net.toGraphMl(), contains('<graphml'));
    expect(net.toDot(), contains('graph CollocationNetwork'));
  });

  test('corpusKeyness computes signed G², Log Ratio, and BIC (DH-21)', () {
    final infoA = PackInfo(
      id: 'k.target',
      title: 'Target',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'none',
    );
    final infoB = PackInfo(
      id: 'k.ref',
      title: 'Reference',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'none',
    );
    final bA = PackBuilder(infoA)..passage('1');
    for (final w in ['gratia', 'gratia', 'gratia', 'gratia', 'fides', 'fides', 'et', 'in']) {
      bA.token(w);
    }
    final bB = PackBuilder(infoB)..passage('1');
    for (final w in ['bellum', 'bellum', 'bellum', 'bellum', 'gladius', 'gladius', 'et', 'in']) {
      bB.token(w);
    }
    final res = corpusKeyness(
      Subcorpus.ofPacks('target', [Pack.open(bA.build())]),
      Subcorpus.ofPacks('ref', [Pack.open(bB.build())]),
    );
    expect(res.positive.map((i) => i.term), contains('gratia'));
    expect(res.negative.map((i) => i.term), contains('bellum'));
    final gratia = res.items.firstWhere((i) => i.term == 'gratia');
    expect(gratia.logLikelihood, greaterThan(0));
    expect(gratia.logRatio, greaterThan(0));
  });

  test('STUDY-12: signed full 2×2 G² uses all four cells and reverses with corpora', () {
    Pack fixture(String id, int occurrences) {
      final builder = PackBuilder(
        PackInfo(
          id: id,
          title: id,
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'none',
        ),
      )..passage('1');
      for (var i = 0; i < 10; i++) {
        builder.token(i < occurrences ? 'in' : 'et');
      }
      return Pack.open(builder.build());
    }

    final a = Subcorpus.ofPacks('target', [fixture('g2.target', 3)]);
    final b = Subcorpus.ofPacks('reference', [fixture('g2.reference', 1)]);
    final forward = corpusKeyness(a, b, unit: FeatureUnit.word);
    final reverse = corpusKeyness(b, a, unit: FeatureUnit.word);
    final f = forward.items.singleWhere((r) => r.term == 'in');
    final r = reverse.items.singleWhere((r) => r.term == 'in');
    expect(forward.targetTokens, 10);
    expect(forward.referenceTokens, 10);
    expect(f.targetCount, 3);
    expect(f.referenceCount, 1);
    // Exact 2×2 table [3,7; 1,9], no Williams/Yates correction.
    expect(f.logLikelihood, closeTo(1.297151432600681, 1e-10));
    expect(r.logLikelihood, closeTo(-1.297151432600681, 1e-10));
    expect(f.logRatio, closeTo(1.584962500721156, 1e-10));
    expect(r.logRatio, closeTo(-1.584962500721156, 1e-10));
    expect(forward.items.length, reverse.items.length);
  });

  test('distributionalThesaurus ranks words sharing dependency partners (DH-21)', () {
    final infoT = PackInfo(
      id: 'thes.test',
      title: 'Thesaurus Test',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'none',
    );
    // "mundus" and "caelum" both appear as obj of "creo" and modified by "bonus".
    final b = PackBuilder(infoT)
      ..passage('1')
      ..token('creavit')
      ..token('mundum')
      ..token('bonum')
      ..passage('2')
      ..token('creavit')
      ..token('caelum')
      ..token('bonum')
      ..passage('3')
      ..token('dixit')
      ..token('verbum')
      ..token('novum');
    b.layer('lemma', [
      'creo',
      'mundus',
      'bonus',
      'creo',
      'caelum',
      'bonus',
      'dico',
      'verbum',
      'novus',
    ]);
    b.layer('head', ['', '0', '1', '', '3', '4', '', '6', '7']);
    b.layer('relation', ['root', 'obj', 'amod', 'root', 'obj', 'amod', 'root', 'obj', 'amod']);
    final p = Pack.open(b.build());

    final thes = distributionalThesaurus([p], 'mundus');
    expect(thes.usedSyntax, isTrue);
    expect(thes.entries, isNotEmpty);
    expect(thes.entries.first.word, 'caelum');
    expect(thes.entries.first.similarity, closeTo(1.0, 0.01));
    expect(thes.entries.first.sharedFeatures, contains('obj_of:creo'));
  });

  test('wordTrends computes relative frequencies across sequential bins and parts (DH-21)', () {
    final tr = wordTrends([pack], ['deus', 'creo'], segments: 3);
    expect(tr.segmentLabels, ['S1', 'S2', 'S3']);
    expect(tr.series, hasLength(2));
    expect(tr.series.first.query, 'deus');
    expect(tr.series.first.totalCount, greaterThan(0));
    expect(tr.series.first.relativePer10k, hasLength(3));

    final byPart = wordTrends([pack], ['deus'], byPart: true);
    expect(byPart.segmentLabels, isNotEmpty);
  });

  test('corpusNgrams extracts contiguous and skip-gram lexical bundles with PMI (DH-25)', () {
    final ng = corpusNgrams([pack], n: 2, minFreq: 2);
    expect(ng.entries, isNotEmpty);
    expect(ng.entries.first.count, greaterThanOrEqualTo(2));
    expect(ng.toCsv(), contains('ngram,count,range,per_10k,pmi'));

    // 1-skip bigram captures discontinuous pairs within a passage.
    final skip = corpusNgrams([pack], n: 2, maxSkip: 1, contains: 'deus', minFreq: 1);
    expect(skip.entries.any((e) => e.tokens.contains('deus')), isTrue);
  });

  test('burrowsDelta ranks stylistically closest authors and emits Newick (DH-26)', () {
    final samples = {
      'authA_1': ['et', 'in', 'de', 'et', 'in', 'quod', 'et', 'non', 'est', 'in'],
      'authA_2': ['et', 'in', 'de', 'et', 'in', 'quod', 'et', 'non', 'est', 'de'],
      'authB_1': ['sed', 'autem', 'enim', 'sed', 'autem', 'vero', 'nam', 'sed', 'autem', 'vero'],
      'authB_2': ['sed', 'autem', 'enim', 'sed', 'autem', 'vero', 'nam', 'sed', 'enim', 'vero'],
    };
    final res = burrowsDelta(samples, mfw: 20, metric: DeltaMetric.cosine);
    expect(res.nearestFor('authA_1').first.sample, 'authA_2');
    expect(res.nearestFor('authB_1').first.sample, 'authB_2');
    expect(res.newick, endsWith(';'));
    expect(res.toCsv(), contains('"authA_1"'));

    final classic = burrowsDelta(samples, mfw: 20, metric: DeltaMetric.classic);
    expect(classic.nearestFor('authA_1').first.sample, 'authA_2');
  });

  test('kwicConcordance sorts by L1/R1/node and emits dispersion barcode & CSV (DH-29)', () {
    final kwic = kwicConcordance(
      [pack],
      Query.parse('deus'),
      window: 3,
      sortBy: KwicSortKey.right1,
    );
    expect(kwic.totalHits, greaterThanOrEqualTo(2));
    expect(kwic.lines, hasLength(kwic.totalHits));
    expect(kwic.dispersion, hasLength(1));
    expect(kwic.dispersion.first.positions, hasLength(kwic.totalHits));
    expect(kwic.dispersion.first.asciiBarcode(width: 16), startsWith('['));
    expect(kwic.toCsv(), contains('pack_id,ref,position,left,node,right'));
    expect(kwic.toTsv(), contains('pack_id\tref\tposition\tleft\tnode\tright'));

    // Re-sorting by L1 vs R1 preserves all hits and orders by context keys.
    final byL1 = kwic.sortedBy(KwicSortKey.left1);
    expect(byL1.lines, hasLength(kwic.lines.length));
    for (var i = 1; i < byL1.lines.length; i++) {
      final prev = byL1.lines[i - 1].leftSortKeys.firstOrNull ?? '';
      final curr = byL1.lines[i].leftSortKeys.firstOrNull ?? '';
      expect(prev.compareTo(curr), lessThanOrEqualTo(0));
    }
  });

  test('vocabularyGrowth computes V(N), V1(N), Heaps beta, Zipf alpha and CSV (DH-31)', () {
    final vg = vocabularyGrowth(Subcorpus.ofPacks('all', [pack]), steps: 5);
    expect(vg.totalTokens, greaterThan(5));
    expect(vg.totalTypes, greaterThan(2));
    expect(vg.points, isNotEmpty);
    expect(vg.points.last.tokens, vg.totalTokens);
    expect(vg.points.last.types, vg.totalTypes);
    expect(vg.heapsK, greaterThan(0));
    expect(vg.heapsBeta, greaterThanOrEqualTo(0));
    expect(vg.zipfAlpha, greaterThanOrEqualTo(0));
    expect(vg.toCsv(), contains('tokens,types,hapax'));
  });

  test('SubcorpusSlice slices CorpusGraph packs by node type and feature predicates (DH-32)', () {
    final gInfo = PackInfo(
      id: 'graph.dh',
      title: 'Graph Subcorpus Test',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'none',
    );
    final gb = PackBuilder(gInfo)
      ..passage('1.1')
      ..token('deus')
      ..token('creavit')
      ..token('caelum')
      ..passage('1.2')
      ..token('rex')
      ..token('dixit')
      ..token('verbum');
    final graphBuilder = CorpusGraphBuilder(slotCount: 6);
    final c1 = graphBuilder.addContiguousNode('clause', 0, 3);
    final c2 = graphBuilder.addContiguousNode('clause', 3, 6);
    graphBuilder.setNodeFeature('typ', c1, 'narrative');
    graphBuilder.setNodeFeature('typ', c2, 'speech');
    graphBuilder.writeTo(gb);
    final gPack = Pack.open(gb.build());

    final narrative = Subcorpus.ofPacks('narr', [gPack], graphNode: 'clause[typ=narrative]');
    expect(narrative.slices.single.tokens(), [0, 1, 2]);
    final nonNarrative = Subcorpus.ofPacks('non', [gPack], graphNode: '-clause[typ=narrative]');
    expect(nonNarrative.slices.single.tokens(), [3, 4, 5]);

    final rich = lexicalRichness(narrative);
    expect(rich.tokens, 3);
    expect(rich.types, 3);

    final ng = corpusNgrams([gPack], n: 2, minFreq: 1, graphNode: 'clause[typ=speech]');
    expect(ng.entries.any((e) => e.ngram.contains('rex')), isTrue);
    expect(ng.entries.any((e) => e.ngram.contains('deus')), isFalse);

    final kwicSpeech = kwicConcordance(
      [gPack],
      Query.parse('deus'),
      graphNode: 'clause[typ=speech]',
    );
    expect(kwicSpeech.totalHits, 0);
    final kwicNarr = kwicConcordance(
      [gPack],
      Query.parse('deus'),
      graphNode: 'clause[typ=narrative]',
    );
    expect(kwicNarr.totalHits, 1);
  });

  test('statistical tests: welchTTest, contingency2x2 (Fisher), and mannKendallTrend (DH-36)', () {
    final wt = welchTTest(const [10.0, 12.0, 11.0, 13.0], const [1.0, 2.0, 1.5, 2.5]);
    expect(wt.tStat, greaterThan(10.0));
    expect(wt.pValue, lessThan(0.01));

    final ct = contingency2x2(18, 2, 3, 17);
    expect(ct.chiSquare, greaterThan(15.0));
    expect(ct.cramersV, greaterThan(0.6));
    expect(ct.fisherPValue, lessThan(0.001));
    expect(ct.oddsRatio, greaterThan(10.0));

    final rising = mannKendallTrend(const [1.0, 2.0, 3.0, 4.0, 5.0, 6.0]);
    expect(rising.tau, closeTo(1.0, 1e-6));
    expect(rising.spearmanRho, closeTo(1.0, 1e-6));
    expect(rising.pValue, lessThan(0.02));

    final flat = mannKendallTrend(const [3.0, 3.0, 3.0, 3.0]);
    expect(flat.tau, 0.0);
  });

  test(
    'corpusKeyness computes dispersion Range %, Gries DP, Welch t, and POS/morph units (DH-36)',
    () {
      Pack makeMorphPack(String id, List<(String w, String pos, String morph)> toks) {
        final b = PackBuilder(
          PackInfo(
            id: id,
            title: id,
            language: 'la',
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Test',
            source: 'none',
          ),
        );
        b.passage('1.1');
        for (final t in toks) {
          b.token(t.$1, layers: {'lemma': t.$1, 'pos': t.$2, 'morph': t.$3});
        }
        return Pack.open(b.build());
      }

      final t1 = makeMorphPack('t1', [
        for (var i = 0; i < 6; i++) ('creatur', 'VERB', 'Voice=Pass|Tense=Pres'),
        ('deus', 'NOUN', 'Case=Nom'),
      ]);
      final t2 = makeMorphPack('t2', [
        for (var i = 0; i < 5; i++) ('dicitur', 'VERB', 'Voice=Pass|Tense=Pres'),
        ('deus', 'NOUN', 'Case=Nom'),
      ]);
      final r1 = makeMorphPack('r1', [
        for (var i = 0; i < 6; i++) ('deus', 'NOUN', 'Case=Nom'),
        ('fecit', 'VERB', 'Voice=Act|Tense=Past'),
      ]);
      final r2 = makeMorphPack('r2', [
        for (var i = 0; i < 6; i++) ('rex', 'NOUN', 'Case=Nom'),
        ('dixit', 'VERB', 'Voice=Act|Tense=Past'),
      ]);

      final morphKw = corpusKeyness(
        Subcorpus.ofPacks('target', [t1, t2]),
        Subcorpus.ofPacks('ref', [r1, r2]),
        unit: FeatureUnit.morph,
        sortBy: KeynessSort.welchT,
      );
      expect(morphKw.unit, FeatureUnit.morph);
      expect(morphKw.targetSegments, 2);
      final pass = morphKw.items.firstWhere((i) => i.term == 'Voice=Pass');
      expect(pass.targetRangePct, 100.0);
      expect(pass.welchT, greaterThan(5.0));
      expect(pass.griesDp, lessThan(0.2));
    },
  );

  test(
    'buildDocumentFeatureMatrix exports CSV, MTX, tidy TSV, docvars, R, Python, and CQL columns (DH-35)',
    () {
      Pack makeDfmPack(String id, List<(String w, Map<String, String> layers)> toks) {
        final b = PackBuilder(
          PackInfo(
            id: id,
            title: id,
            language: 'la',
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Test',
            source: 'none',
          ),
        );
        b.passage('1.1');
        for (final t in toks) {
          b.token(t.$1, layers: t.$2);
        }
        return Pack.open(b.build());
      }

      final p1 = makeDfmPack('doc1', const [
        ('Deus', {'lemma': 'deus', 'pos': 'NOUN'}),
        ('creavit', {'lemma': 'creo', 'pos': 'VERB'}),
        ('caelum', {'lemma': 'caelum', 'pos': 'NOUN'}),
      ]);
      final p2 = makeDfmPack('doc2', const [
        ('Rex', {'lemma': 'rex', 'pos': 'NOUN'}),
        ('dixit', {'lemma': 'dico', 'pos': 'VERB'}),
        ('verbum', {'lemma': 'verbum', 'pos': 'NOUN'}),
      ]);

      final dfm = buildDocumentFeatureMatrix(
        [p1, p2],
        unit: FeatureUnit.pos,
        weighting: DfmWeighting.tfidf,
      );
      expect(dfm.documents, hasLength(2));
      expect(dfm.features, containsAll(['NOUN', 'VERB']));
      expect(dfm.toCsv(), contains('doc_id,tokens,'));
      expect(dfm.toDocvarsCsv(), contains('doc1,doc1,doc1,la,CC0-1.0,3,1'));
      expect(dfm.toMatrixMarket(), startsWith('%%MatrixMarket matrix coordinate real general'));
      expect(dfm.toTidyTsv(), contains('doc1\tNOUN\t2\t'));
      expect(dfm.toRScript(), contains('library(quanteda)'));
      expect(dfm.toPythonScript(), contains('import pandas as pd'));

      final cqlDfm = buildDocumentFeatureMatrix(
        [p1, p2],
        customQueries: const ['[pos="VERB"] [pos="NOUN"]'],
      );
      expect(cqlDfm.features, ['Q:[pos="VERB"] [pos="NOUN"]']);
      expect(cqlDfm.rows[0][0], 1);
      expect(cqlDfm.rows[1][0], 1);
    },
  );

  test(
    'DH-39: declarative SketchGrammar (2-hop obl+case, passive split, symmetric conj), GDEX, and diachronicWordSketch',
    () {
      final pb = PackBuilder(
        PackInfo(
          id: 'sketch-dh39',
          title: 'Latin Sketch Grammar Fixture',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'local',
        ),
      );

      // Passage 1 (noisy short fragment — low GDEX):
      // 0: rex (NOUN, nsubj->1)  1: regit (VERB, Act, root)  2: in (ADP, case->3)  3: urbe (NOUN, obl->1)
      pb.passage('1.1');
      pb.token(
        'rex',
        after: ' ',
        layers: {'lemma': 'rex', 'pos': 'NOUN', 'head': '1', 'relation': 'nsubj'},
      );
      pb.token(
        'regit',
        after: ' ',
        layers: {
          'lemma': 'rego',
          'pos': 'VERB',
          'morph': 'Voice=Act',
          'head': '',
          'relation': 'root',
        },
      );
      pb.token(
        'in',
        after: ' ',
        layers: {'lemma': 'in', 'pos': 'ADP', 'head': '3', 'relation': 'case'},
      );
      pb.token(
        'urbe',
        after: ' [123]',
        layers: {'lemma': 'urbs', 'pos': 'NOUN', 'head': '1', 'relation': 'obl'},
      );

      // Passage 2 (clean complete 9-word sentence — high GDEX, same active nsubj + passive + conj):
      // 4: Rex  5: bonus  6: regit  7: populum  8: et  9: regina  10: amatur  11: in  12: urbe.
      pb.passage('1.2');
      pb.token(
        'Rex',
        after: ' ',
        layers: {'lemma': 'rex', 'pos': 'NOUN', 'head': '6', 'relation': 'nsubj'},
      );
      pb.token(
        'bonus',
        after: ' ',
        layers: {'lemma': 'bonus', 'pos': 'ADJ', 'head': '4', 'relation': 'amod'},
      );
      pb.token(
        'regit',
        after: ' ',
        layers: {
          'lemma': 'rego',
          'pos': 'VERB',
          'morph': 'Voice=Act',
          'head': '',
          'relation': 'root',
        },
      );
      pb.token(
        'populum',
        after: ' ',
        layers: {'lemma': 'populus', 'pos': 'NOUN', 'head': '6', 'relation': 'obj'},
      );
      pb.token(
        'et',
        after: ' ',
        layers: {'lemma': 'et', 'pos': 'CCONJ', 'head': '9', 'relation': 'cc'},
      );
      pb.token(
        'regina',
        after: ' ',
        layers: {'lemma': 'regina', 'pos': 'NOUN', 'head': '4', 'relation': 'conj'},
      );
      pb.token(
        'regitur',
        after: ' ',
        layers: {
          'lemma': 'rego',
          'pos': 'VERB',
          'morph': 'Voice=Pass',
          'head': '',
          'relation': 'root',
        },
      );
      pb.token(
        'populus',
        after: ' ',
        layers: {'lemma': 'populus', 'pos': 'NOUN', 'head': '10', 'relation': 'nsubj'},
      );
      pb.token(
        'prudenter',
        after: '.',
        layers: {'lemma': 'prudenter', 'pos': 'ADV', 'head': '10', 'relation': 'advmod'},
      );

      final pack = Pack.open(pb.build());

      // Default UD grammar: 2-hop `obl_with:in`, active `nsubj` vs passive `nsubj_pass`, and GDEX picks 1.2!
      final regoSketch = wordSketch([pack], 'rego', pos: 'VERB', useGdex: true);
      expect(regoSketch.grammarName, 'ud-default');
      expect(regoSketch.usedGdex, isTrue);
      expect(regoSketch.relations['obl_with:in']?.map((p) => p.word), contains('urbs'));
      expect(regoSketch.relations['nsubj']?.map((p) => p.word), contains('rex'));
      expect(regoSketch.relations['nsubj_pass']?.map((p) => p.word), contains('populus'));
      // GDEX prefers passage 1.2 (complete sentence, ideal length, no `[123]`) over 1.1!
      final rexPartner = regoSketch.relations['nsubj']!.firstWhere((p) => p.word == 'rex');
      expect(rexPartner.sampleRef, '1.2');

      // Symmetric `conj_and`: both `rex` -> `regina` and `regina` -> `rex`!
      expect(
        wordSketch([pack], 'rex').relations['conj_and']?.map((p) => p.word),
        contains('regina'),
      );
      expect(
        wordSketch([pack], 'regina').relations['conj_and']?.map((p) => p.word),
        contains('rex'),
      );

      // Quote the directive so the browser suite builder does not mistake
      // the grammar's @strict for Dart test metadata.
      const grammar =
          '\n        # Only track adposition-bridged obliques\n'
          '        @strict\n'
          '        by_prep = dep:obl dir:two_hop_case bridge:case\n      ';
      final custom = parseSketchGrammar(grammar, name: 'prep-only');
      final customRes = wordSketch([pack], 'rego', grammar: custom);
      expect(customRes.relations.keys, ['by_prep:in']);

      // GDEX sentence scoring directly favors well-formed sentences over noisy fragments.
      expect(
        scoreGdexSentence('Rex bonus regit populum et regina regitur populus prudenter.'),
        greaterThan(scoreGdexSentence('rex regit [123] 999')),
      );
      final ranked = rankGdexExamples(pack, [0, 1]);
      expect(ranked.first.ref, '1.2');

      // Diachronic Word Sketch across sequential slices tracks rising/falling collocates.
      final dia = diachronicWordSketch([pack], 'rego', bins: 2);
      expect(dia.eras, hasLength(2));
      expect(dia.shifts, isNotEmpty);
      expect(dia.shifts.any((s) => s.relation == 'obl_with:in' && s.deltaLogDice < 0), isTrue);
      expect(dia.shifts.any((s) => s.relation == 'nsubj_pass' && s.deltaLogDice > 0), isTrue);
    },
  );

  test(
    'DH-41: KWIC GDEX sort, deterministic thinning, L3..R3 contextual breakdown, and ConcordanceCode',
    () {
      final pb = PackBuilder(
        PackInfo(
          id: 'kwic-dh41',
          title: 'KWIC DH-41 Fixture',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'local',
        ),
      );
      // 6 passages containing `deus`, with different R1 POS & varying GDEX quality.
      final sents = [
        ('1.1', [('deus', 'NOUN'), ('[99]', 'X')]), // noisy short -> low GDEX
        (
          '1.2',
          [
            ('In', 'ADP'),
            ('principio', 'NOUN'),
            ('creavit', 'VERB'),
            ('deus', 'NOUN'),
            ('caelum', 'NOUN'),
            ('et', 'CCONJ'),
            ('terram', 'NOUN'),
            ('magnam', 'ADJ'),
            ('hodie', 'ADV'),
          ],
        ),
        ('1.3', [('Et', 'CCONJ'), ('dixit', 'VERB'), ('deus', 'NOUN'), ('fiat', 'VERB')]),
        ('1.4', [('Videbat', 'VERB'), ('deus', 'NOUN'), ('lucem', 'NOUN'), ('bonam', 'ADJ')]),
        ('1.5', [('Vocavit', 'VERB'), ('deus', 'NOUN'), ('diem', 'NOUN'), ('clarum', 'ADJ')]),
        ('1.6', [('Fecit', 'VERB'), ('deus', 'NOUN'), ('caelum', 'NOUN'), ('altum', 'ADJ')]),
      ];
      for (final (ref, toks) in sents) {
        pb.passage(ref);
        for (var i = 0; i < toks.length; i++) {
          final (w, p) = toks[i];
          pb.token(
            w,
            after: i + 1 == toks.length ? (ref == '1.1' ? '' : '.') : ' ',
            layers: {'lemma': w.toLowerCase(), 'pos': p},
          );
        }
      }
      final pack = Pack.open(pb.build());

      // GDEX sort puts the clean 9-token sentence `1.2` ahead of noisy fragment `1.1`.
      final byGdex = kwicConcordance([pack], Query.parse('deus'), sortBy: KwicSortKey.gdex);
      expect(byGdex.totalHits, 6);
      expect(byGdex.lines.first.ref, '1.2');
      expect(byGdex.lines.last.ref, '1.1');
      expect(byGdex.lines.first.gdexScore, greaterThan(byGdex.lines.last.gdexScore));

      // Deterministic random thinning produces identical subsets for identical seeds.
      final thinA = kwicConcordance([pack], Query.parse('deus'), sampleSize: 3, seed: 77);
      final thinB = kwicConcordance([pack], Query.parse('deus'), sampleSize: 3, seed: 77);
      expect(thinA.lines, hasLength(3));
      expect(thinA.sampledFrom, 6);
      expect(thinA.sampleSeed, 77);
      expect([for (final l in thinA.lines) l.ref], [for (final l in thinB.lines) l.ref]);

      // Contextual L1 / R1 POS breakdown.
      final r1Pos = kwicBreakdown([pack], byGdex, position: 'R1', attribute: 'pos');
      expect(r1Pos.position, 'R1');
      expect(r1Pos.rows.first.value, 'NOUN');
      expect(r1Pos.rows.first.count, 4); // caelum, lucem, diem, caelum
      expect(r1Pos.toTsv(), contains('NOUN\t4\t'));

      // Scholarly concordance coding JSONL round-trip & stand-off PackBuilder annotation.
      final code = ConcordanceCode(
        packId: pack.info.id,
        ref: '1.2',
        start: byGdex.lines.first.start,
        end: byGdex.lines.first.end,
        category: 'quotation',
        note: 'Genesis opening',
        coder: 'editor-1',
      );
      final jsonl = encodeConcordanceCodesJsonl([code]);
      final parsedCodes = parseConcordanceCodesJsonl(jsonl);
      expect(parsedCodes, hasLength(1));
      expect(parsedCodes.single.category, 'quotation');
      expect(parsedCodes.single.note, 'Genesis opening');

      final annotatedBuilder = PackBuilder.from(pack);
      addConcordanceCodeAnnotation(annotatedBuilder, code);
      final annotatedPack = Pack.open(annotatedBuilder.build());
      expect(
        annotatedPack.annotations.any(
          (a) => a.type == 'kwic_code' && a.data['category'] == 'quotation',
        ),
        isTrue,
      );
    },
  );
}
