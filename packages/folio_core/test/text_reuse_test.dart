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

  test('alignReuseMatch diffs spans and promoteReuseMatchesToFontium deduplicates (DH-36)', () {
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
}
