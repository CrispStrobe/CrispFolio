import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, List<(String ref, String text)> passages) {
  final info = PackInfo(
    id: id,
    title: id,
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Test',
    source: 'none',
  );
  final b = PackBuilder(info);
  for (final (ref, text) in passages) {
    b.passage(ref);
    final words = text.split(' ');
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 == words.length ? '' : ' ');
    }
  }
  return Pack.open(b.build());
}

void main() {
  test('smithWatermanTokens aligns verbatim and OCR-noisy Latin passages', () {
    final a = ['in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram'];
    final b = ['ut', 'ait', 'in', 'principio', 'creauit', 'deus', 'celum', 'et', 'terram', 'amen'];
    final aligned = smithWatermanTokens(a, b, ocrErrors: 1);
    expect(aligned, isNotNull);
    expect(aligned!.aStart, 0);
    expect(aligned.aEnd, 7);
    expect(aligned.bStart, 2);
    expect(aligned.bEnd, 9);
    expect(aligned.matched, 7);
  });

  test('ReuseIndex detects verbatim, OCR-noisy, and clustered multi-work reuse', () {
    final genesis = _pack('vul', [
      ('GEN.1.1', 'In principio creavit Deus caelum et terram terra autem erat inanis et vacua'),
      ('GEN.1.3', 'Dixitque Deus fiat lux et facta est lux'),
    ]);
    final augustine = _pack('aug', [
      ('1.1', 'Quaerimus quomodo in principio creavit Deus celum et terram cum nihil antea esset'),
      ('1.2', 'Aliud capitulum de tempore et aeternitate sine ulla similitudine'),
    ]);
    final aquinas = _pack('thom', [
      (
        'q1.a1',
        'Respondeo dicendum quod in principio creavit Deus caelum et terram sicut scriptura docet',
      ),
    ]);

    const recipe = ReuseRecipe(
      mode: ReuseMode.verbatim,
      feature: ReuseFeature.spelling,
      shingleSize: 3,
      winnowWindow: 2,
      minAlignedTokens: 4,
    );
    final index = ReuseIndex.build([genesis, augustine, aquinas], recipe: recipe);
    expect(index.indexedShingles, greaterThan(5));

    final matches = index.scanAll();
    expect(matches.length, greaterThanOrEqualTo(3));

    final clusters = clusterReuses(matches);
    expect(clusters, hasLength(1));
    expect(clusters.single.members.map((m) => m.packId).toSet(), {'vul', 'aug', 'thom'});
  });

  test('ReuseRecipe round-trips through JSON', () {
    const r = ReuseRecipe(
      mode: ReuseMode.hybrid,
      feature: ReuseFeature.lemma,
      shingleSize: 4,
      minAlignedTokens: 5,
    );
    final decoded = ReuseRecipe.fromJson(r.toJson());
    expect(decoded.mode, ReuseMode.hybrid);
    expect(decoded.feature, ReuseFeature.lemma);
    expect(decoded.shingleSize, 4);
    expect(decoded.minAlignedTokens, 5);
  });

  test(
    'semanticParaphraseMatches detects cosine parallels and exportReuseCsv formats CSV (DH-18)',
    () {
      final src = _pack('p.src', const [('1', 'initium sapientiae timor domini')]);
      final tgt = _pack('p.tgt', const [
        ('1', 'principium scientiae reverentia dei'),
        ('2', 'alia sententia prorsus'),
      ]);
      final matches = semanticParaphraseMatches(
        src,
        tgt,
        const [
          [1.0, 0.0, 0.0],
        ],
        const [
          [0.95, 0.31, 0.0],
          [0.0, 0.0, 1.0],
        ],
        minCosine: 0.80,
      );
      expect(matches, hasLength(1));
      expect(matches.single.tier, 'paraphrase');
      expect(matches.single.targetRef, '1');
      final csv = exportReuseCsv(matches);
      expect(csv, contains('source_id,source_ref,target_id,target_ref,tier'));
      expect(csv, contains('p.src,1,p.tgt,1,paraphrase'));
    },
  );

  test(
    'banded affine-gap Smith-Waterman handles gloss insertions and 350+ token quotes (DH-33)',
    () {
      // Gloss insertion inside a quotation.
      final a = ['in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram', 'omnia'];
      final b = [
        'in',
        'principio',
        'creavit',
        'scilicet',
        'ex',
        'nihilo',
        'deus',
        'caelum',
        'et',
        'terram',
        'omnia',
      ];
      final aligned = smithWatermanTokens(a, b, gapPenalty: -2, gapExtend: -1);
      expect(aligned, isNotNull);
      expect(aligned!.matched, 8);
      expect(aligned.ops.any((op) => op.kind == AlignmentKind.insertTarget), isTrue);

      // Long block quote > 350 tokens (previously silently dropped at 300).
      final block = [for (var i = 0; i < 360; i++) 'verbum$i'];
      final longAligned = smithWatermanTokens(block, block, bandWidth: 24);
      expect(longAligned, isNotNull);
      expect(longAligned!.matched, 360);
      expect(longAligned.ops, hasLength(360));
    },
  );

  test('character k-gram winnowing detects OCR word-split/merged reuse (DH-33)', () {
    final src = _pack('ocr.src', [
      ('1', 'in principio creavit deus caelum et terram terra autem erat inanis'),
    ]);
    final tgt = _pack('ocr.tgt', [
      ('1', 'inprincipio creavit deus caelum et terram terraautem erat inanis'),
    ]);
    final index = ReuseIndex.build(
      [src, tgt],
      recipe: const ReuseRecipe(
        mode: ReuseMode.verbatim,
        feature: ReuseFeature.char,
        charShingleSize: 5,
        minAlignedTokens: 4,
      ),
    );
    final matches = index.scanAll();
    expect(matches, isNotEmpty);
    expect(matches.first.alignment, isNotEmpty);
    expect(matches.first.significance, greaterThan(0));
  });

  test('unattributedOnly masks TEI <quote> and fontes annotations (DH-33)', () {
    final vul = _pack('vul', [
      ('GEN.1.1', 'In principio creavit Deus caelum et terram'),
      ('GEN.1.3', 'Dixitque Deus fiat lux et facta est lux'),
    ]);
    final info = PackInfo(
      id: 'comm',
      title: 'Commentary',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'none',
    );
    final b = PackBuilder(info);
    // Passage 1: explicitly marked inside TEI <quote>
    b.passage('1.1');
    final w1 = 'In principio creavit Deus caelum et terram'.split(' ');
    for (var i = 0; i < w1.length; i++) {
      b.token(w1[i], after: i + 1 == w1.length ? '' : ' ');
    }
    b.annotations.add(Annotation('tei', 0, w1.length, const {'tag': 'quote'}));
    // Intervening commentary so the two quotes are distinct spans.
    b.passage('1.1b');
    final filler =
        'Hic auctor exponit ordinem rerum naturalium per longam disputationem philosophicam sine ulla repetitione verborum antiquorum'
            .split(' ');
    for (var i = 0; i < filler.length; i++) {
      b.token(filler[i], after: i + 1 == filler.length ? '' : ' ');
    }
    // Passage 2: unattributed borrowing
    b.passage('1.2');
    final w2 = 'Dixitque Deus fiat lux et facta est lux'.split(' ');
    for (var i = 0; i < w2.length; i++) {
      b.token(w2[i], after: i + 1 == w2.length ? '' : ' ');
    }
    final comm = Pack.open(b.build());

    final allIdx = ReuseIndex.build([
      vul,
    ], recipe: const ReuseRecipe(mode: ReuseMode.verbatim, minAlignedTokens: 4));
    final allMatches = allIdx.scan(comm);
    expect(allMatches.length, 2);
    expect(allMatches.where((m) => m.isAttributed), hasLength(1));
    expect(allMatches.where((m) => !m.isAttributed), hasLength(1));

    final unattrIdx = ReuseIndex.build(
      [vul],
      recipe: const ReuseRecipe(
        mode: ReuseMode.verbatim,
        minAlignedTokens: 4,
        unattributedOnly: true,
      ),
    );
    final unattrMatches = unattrIdx.scan(comm);
    expect(unattrMatches, hasLength(1));
    expect(unattrMatches.single.targetRef, '1.2');
    expect(unattrMatches.single.isAttributed, isFalse);
  });

  test('commonSourceIds tags shared canonical source across secondary works (DH-33)', () {
    final vul = _pack('vul', [('GEN.1.1', 'In principio creavit Deus caelum et terram')]);
    final aug = _pack('aug', [
      ('1.1', 'Quaerimus quomodo in principio creavit Deus caelum et terram'),
    ]);
    final thom = _pack('thom', [
      ('q1', 'Respondeo quod in principio creavit Deus caelum et terram'),
    ]);
    final idx = ReuseIndex.build(
      [vul, aug, thom],
      recipe: const ReuseRecipe(
        mode: ReuseMode.verbatim,
        minAlignedTokens: 4,
        commonSourceIds: ['vul'],
      ),
    );
    final matches = idx.scanAll();
    final betweenSecondary = matches.where(
      (m) =>
          (m.sourceId == 'aug' && m.targetId == 'thom') ||
          (m.sourceId == 'thom' && m.targetId == 'aug'),
    );
    expect(betweenSecondary, isNotEmpty);
    expect(betweenSecondary.first.commonSource, contains('vul'));

    final clusters = clusterReuses(matches);
    expect(clusters.single.commonSource, contains('vul'));
  });

  test('ReuseTriageRecord JSONL round-trip and standoff annotation persistence (DH-33)', () {
    final rec = ReuseTriageRecord(
      sourceId: 'vul',
      sourceStart: 0,
      sourceEnd: 5,
      targetId: 'aug',
      targetStart: 2,
      targetEnd: 7,
      verdict: ReuseVerdict.sharedSource,
      commonSource: 'vul GEN.1.1',
      note: 'Both cite Genesis',
    );
    final parsed = ReuseTriageRecord.parseJsonl('${rec.toJsonLine()}\n');
    expect(parsed, hasLength(1));
    expect(parsed.single.verdict, ReuseVerdict.sharedSource);
    expect(parsed.single.commonSource, 'vul GEN.1.1');

    final aug = _pack('aug', [('1.1', 'in principio creavit deus caelum et terram')]);
    final b = PackBuilder.from(aug);
    const match = ReuseMatch(
      sourceId: 'vul',
      targetId: 'aug',
      sourceStart: 0,
      sourceEnd: 5,
      targetStart: 0,
      targetEnd: 5,
      sourceRef: 'GEN.1.1',
      targetRef: '1.1',
      sourceText: 'in principio creavit deus caelum',
      targetText: 'in principio creavit deus caelum',
      score: 10,
      identity: 1.0,
      tier: 'verbatim',
      alignedTokens: 5,
    );
    addReuseTriageAnnotation(b, match, ReuseVerdict.falsePositive, note: 'boilerplate');
    final saved = Pack.open(b.build());
    final triageAnns = saved.annotations.where((a) => a.type == 'reuse_triage').toList();
    expect(triageAnns, hasLength(1));
    expect(triageAnns.single.data['verdict'], 'falsePositive');
  });

  test('alignReuseMatch diffs spans and promoteReuseMatchesToFontium deduplicates (DH-48)', () {
    final sInfo = PackInfo(
      id: 'src.align',
      title: 'Source',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'none',
    );
    final tInfo = PackInfo(
      id: 'tgt.align',
      title: 'Target',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'none',
    );
    final sb = PackBuilder(sInfo)
      ..passage('1')
      ..token('In')
      ..token('principio')
      ..token('creavit')
      ..token('Deus')
      ..token('caelum');
    final tb = PackBuilder(tInfo)
      ..passage('1')
      ..token('In')
      ..token('pryncipio')
      ..token('fecit')
      ..token('Deus')
      ..token('caelum');
    final sPack = Pack.open(sb.build());
    final tPack = Pack.open(tb.build());

    const m = ReuseMatch(
      sourceId: 'src.align',
      targetId: 'tgt.align',
      sourceStart: 0,
      sourceEnd: 5,
      targetStart: 0,
      targetEnd: 5,
      sourceRef: '1',
      targetRef: '1',
      sourceText: 'In principio creavit Deus caelum',
      targetText: 'In pryncipio fecit Deus caelum',
      score: 8.5,
      identity: 0.8,
      tier: 'verbatim',
      alignedTokens: 4,
    );
    final aligned = alignReuseMatch(m, sPack, tPack);
    expect(aligned, hasLength(5));
    expect(aligned[0].kind, ReuseAlignmentKind.exact);
    expect(aligned[1].kind, ReuseAlignmentKind.normalized);
    expect(aligned[2].kind, ReuseAlignmentKind.substitution);
    expect(aligned[3].kind, ReuseAlignmentKind.exact);

    final promo1 = promoteReuseMatchesToFontium(tPack, [m, m], minScore: 5.0);
    expect(promo1.added, 1);
    final promotedPack = Pack.open(promo1.builder.build());
    final promo2 = promoteReuseMatchesToFontium(promotedPack, [m], minScore: 5.0);
    expect(promo2.added, 0);
    expect(CriticalEdition.fromPack(promotedPack).stream(ApparatusStream.fontium), hasLength(1));
  });

  test(
    'density community clustering splits weakly bridged cliques and alignReuseCluster builds chronological MSA (DH-42)',
    () {
      ReuseMatch edge(String a, String b, String ta, String tb, {double score = 10}) => ReuseMatch(
        sourceId: a,
        targetId: b,
        sourceStart: 0,
        sourceEnd: 5,
        targetStart: 0,
        targetEnd: 5,
        sourceRef: '1.1',
        targetRef: '1.1',
        sourceText: ta,
        targetText: tb,
        score: score,
        identity: 0.9,
        tier: 'verbatim',
        alignedTokens: 5,
      );

      // Clique 1: {a1, a2, a3}; Clique 2: {b1, b2, b3}; single weak bridge a3 <-> b1.
      const tA = 'in principio creavit deus caelum';
      const tB = 'dixitque deus fiat lux magna';
      final matches = [
        edge('a1', 'a2', tA, tA, score: 12),
        edge('a1', 'a3', tA, 'in principio scilicet creavit deus caelum', score: 11),
        edge('a2', 'a3', tA, 'in principio scilicet creavit deus caelum', score: 11),
        edge('b1', 'b2', tB, tB, score: 12),
        edge('b1', 'b3', tB, tB, score: 11),
        edge('b2', 'b3', tB, tB, score: 11),
        edge('a3', 'b1', 'in principio scilicet creavit deus caelum', tB, score: 2),
      ];

      final singleLink = clusterReuses(matches, mode: ReuseClusterMode.singleLinkage);
      expect(singleLink, hasLength(1));
      expect(singleLink.single.members, hasLength(6));

      final dense = clusterReuses(
        matches,
        mode: ReuseClusterMode.density,
        witnessYears: const {'a1': 382, 'a2': 400, 'a3': 1270, 'b1': 500, 'b2': 600, 'b3': 700},
      );
      expect(dense, hasLength(2));
      expect(dense[0].members, hasLength(3));
      expect(dense[1].members, hasLength(3));
      expect(dense[0].density, closeTo(1.0, 1e-6));

      final clusterA = dense.firstWhere((c) => c.members.any((m) => m.packId == 'a1'));
      expect(clusterA.members.map((m) => m.packId).toList(), ['a1', 'a2', 'a3']);
      expect(clusterA.origin?.packId, 'a1');
      expect(clusterA.origin?.kind, ClusterOriginKind.chronological);

      final msa = alignReuseCluster(
        clusterA,
        witnessYears: const {'a1': 382, 'a2': 400, 'a3': 1270},
      );
      expect(msa.rows.map((r) => r.packId).toList(), ['a1', 'a2', 'a3']);
      expect(msa.consensus, containsAllInOrder(['in', 'principio', 'creavit', 'deus', 'caelum']));
      // Insertion 'scilicet' in a3 occupies its own aligned column while a1/a2 have gaps.
      expect(msa.rows[2].cells, contains('scilicet'));
      expect(msa.toMarkdown(), contains('| **Consensus** |'));
    },
  );
}
