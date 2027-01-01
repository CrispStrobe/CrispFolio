import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _makePack(String id, String title, String author, String date, List<String> texts) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: '$title ($date)',
      author: author,
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'test',
    ),
  );
  for (var i = 0; i < texts.length; i++) {
    b.passage('1.${i + 1}');
    final words = texts[i].split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    for (var j = 0; j < words.length; j++) {
      b.token(words[j], after: j == words.length - 1 ? '' : ' ');
    }
  }
  return Pack.open(b.build());
}

void main() {
  group('DH-55 Topic Modeling (LDA & NMF)', () {
    late Map<String, Pack> corpus;

    setUp(() {
      corpus = {
        'metaphysics_early':
            _makePack('metaphysics_early', 'De Ente et Essentia', 'Author A', '1250', [
              'essentia substantia forma materia actus potentia causa prima ens',
              'forma dat esse materiae substantia composita actus purus essentia',
              'potentia materia prima substantia forma essentia ens causa',
              'substantia forma actus essentia causa prima ens potentia',
            ]),
        'ethics_early': _makePack('ethics_early', 'De Virtutibus', 'Author B', '1260', [
          'virtus iustitia prudentia temperantia fortitudo habitus bonus civitas',
          'iustitia lex civitas virtus prudentia habitus bonus fortitudo',
          'prudentia temperantia virtus habitus iustitia civitas lex',
          'fortitudo virtus prudentia iustitia temperantia civitas lex',
        ]),
        'astronomy_late': _makePack('astronomy_late', 'De Sphaeris', 'Author C', '1450', [
          'stella planeta sphaera motus caelum orbis luna sol',
          'sphaera caelum planeta motus stella orbis sol luna',
          'orbis luna sol stella caelum planeta motus sphaera',
          'motus sphaera stella caelum planeta orbis luna sol',
        ]),
      };
    });

    test(
      'Collapsed Gibbs LDA recovers separated topics deterministically with FREX, coherence & diachronic bins',
      () {
        final r1 = fitTopicModel(
          corpus,
          algorithm: TopicAlgorithm.lda,
          topicCount: 3,
          unit: TopicUnit.passage,
          iterations: 90,
          seed: 7,
        );
        final r2 = fitTopicModel(
          corpus,
          algorithm: TopicAlgorithm.lda,
          topicCount: 3,
          unit: TopicUnit.passage,
          iterations: 90,
          seed: 7,
        );

        expect(r1.topics.length, 3);
        expect(r1.documentCount, 12);
        expect(r1.vocabularySize, greaterThanOrEqualTo(18));
        expect(r1.fitMetricName, 'perplexity');
        expect(r1.fitMetricValue, greaterThan(0));
        // Exact seed determinism
        expect(r1.topicsToCsv(), equals(r2.topicsToCsv()));
        expect(r1.documentsToCsv(), equals(r2.documentsToCsv()));

        // Each pack's passages should share a dominant topic distinct from the other two packs.
        final domMeta = r1.documents
            .where((d) => d.packId == 'metaphysics_early')
            .map((d) => d.dominantTopic)
            .toSet();
        final domEth = r1.documents
            .where((d) => d.packId == 'ethics_early')
            .map((d) => d.dominantTopic)
            .toSet();
        final domAstro = r1.documents
            .where((d) => d.packId == 'astronomy_late')
            .map((d) => d.dominantTopic)
            .toSet();
        expect(domMeta.length, 1);
        expect(domEth.length, 1);
        expect(domAstro.length, 1);
        expect({...domMeta, ...domEth, ...domAstro}.length, 3);

        // Diachronic bins cover 1200-1299 and 1400-1499.
        expect(r1.diachronicBins.length, 2);
        expect(r1.toMarkdown(), contains('Diachronic Topic Proportions'));
        expect(r1.toRScript(), contains('pivot_longer'));
        expect(r1.toPythonScript(), contains('pd.read_csv'));
      },
    );

    test('Multiplicative-Update NMF separates three domains cleanly and exports JSON/CSV', () {
      final nmf = fitTopicModel(
        corpus,
        algorithm: TopicAlgorithm.nmf,
        topicCount: 3,
        unit: TopicUnit.passage,
        iterations: 60,
        seed: 13,
      );
      expect(nmf.algorithm, TopicAlgorithm.nmf);
      expect(nmf.fitMetricName, 'frobenius_error');
      expect(nmf.topics.length, 3);
      for (final t in nmf.topics) {
        expect(t.topTerms, isNotEmpty);
        expect(t.frexTerms, isNotEmpty);
        expect(t.topDocuments, isNotEmpty);
      }
      final domMeta = nmf.documents
          .where((d) => d.packId == 'metaphysics_early')
          .map((d) => d.dominantTopic)
          .toSet();
      final domEth = nmf.documents
          .where((d) => d.packId == 'ethics_early')
          .map((d) => d.dominantTopic)
          .toSet();
      final domAstro = nmf.documents
          .where((d) => d.packId == 'astronomy_late')
          .map((d) => d.dominantTopic)
          .toSet();
      expect({...domMeta, ...domEth, ...domAstro}.length, 3);
      expect(nmf.toJson()['algorithm'], 'nmf');
    });
  });

  group('DH-56 Authorship Verification & Craig’s Zeta', () {
    Pack makeStyledPack(
      String id,
      String author,
      List<String> markers,
      List<String> neutral,
      int reps,
    ) {
      final passages = <String>[];
      for (var i = 0; i < reps; i++) {
        passages.add([...markers, ...neutral, ...markers].join(' '));
      }
      return _makePack(id, id, author, '1300', passages);
    }

    const common = ['rex', 'urbs', 'homo', 'dies', 'nox', 'via', 'lux', 'vox'];
    const styleA = [
      'igitur',
      'quoniam',
      'scilicet',
      'videlicet',
      'item',
      'praeterea',
      'ergo',
      'tamen',
    ];
    const styleB = [
      'namque',
      'quippe',
      'veluti',
      'atque',
      'etenim',
      'proinde',
      'denique',
      'quidem',
    ];
    const styleC = ['sane', 'porro', 'verum', 'nimirum', 'profecto', 'nempe', 'tandem', 'quodam'];
    const styleD = [
      'postremo',
      'interim',
      'rursus',
      'deinde',
      'statim',
      'protinus',
      'simul',
      'undique',
    ];

    test(
      'Craig’s Zeta identifies consistently distributed vocabulary and resists single-slice bursts',
      () {
        final primary = {
          'a1': _makePack('a1', 'Work A', 'Author A', '1270', [
            // "burstword" appears 10x in only slice 1, whereas "igitur" appears in every slice!
            'igitur scilicet burstword burstword burstword burstword burstword burstword rex urbs homo dies',
            'igitur scilicet quoniam videlicet rex urbs homo dies nox via',
            'igitur scilicet quoniam videlicet rex urbs homo dies nox via',
            'igitur scilicet quoniam videlicet rex urbs homo dies nox via',
          ]),
        };
        final secondary = {
          'b1': _makePack('b1', 'Work B', 'Author B', '1270', [
            'namque quippe veluti atque rex urbs homo dies nox via',
            'namque quippe veluti atque rex urbs homo dies nox via',
            'namque quippe veluti atque rex urbs homo dies nox via',
            'namque quippe veluti atque rex urbs homo dies nox via',
          ]),
        };

        final res = computeCraigsZeta(
          primaryPacks: primary,
          secondaryPacks: secondary,
          primaryLabel: 'Author A',
          secondaryLabel: 'Author B',
          sliceTokens: 10,
        );

        final igitur = res.preferred.firstWhere((t) => t.term == 'igitur');
        final burst = res.preferred.firstWhere((t) => t.term == 'burstword');
        expect(igitur.zeta, closeTo(1.0, 1e-6));
        expect(burst.zeta, lessThan(0.5));
        expect(res.avoided.first.zeta, closeTo(-1.0, 1e-6));
        expect(res.toCsv(), contains('preferred,igitur'));
        expect(res.toMarkdown(), contains('Craig’s Zeta'));
      },
    );

    test(
      'General Impostors verifies true author and rejects different author with abstention calibration',
      () {
        final candA1 = makeStyledPack('cand_a1', 'Author A', styleA, common, 6);
        final candA2 = makeStyledPack('cand_a2', 'Author A', styleA, common, 6);
        final impB = makeStyledPack('imp_b', 'Author B', styleB, common, 6);
        final impC = makeStyledPack('imp_c', 'Author C', styleC, common, 6);
        final impD = makeStyledPack('imp_d', 'Author D', styleD, common, 6);

        final disputedTrueA = makeStyledPack('disp_true', 'Unknown', styleA, common, 5);
        final disputedActuallyB = makeStyledPack('disp_false', 'Unknown', styleB, common, 5);

        final pos = verifyAuthorshipImpostors(
          disputedId: 'disp_true',
          disputedPack: disputedTrueA,
          candidatePacks: {'cand_a1': candA1, 'cand_a2': candA2},
          impostorPacks: {'imp_b': impB, 'imp_c': impC, 'imp_d': impD},
          iterations: 80,
          mfw: 40,
          seed: 42,
        );
        expect(pos.score, greaterThanOrEqualTo(0.8));
        expect(pos.verdict, AuthorshipVerdict.likelySameAuthor);
        expect(pos.discriminatingFeatures, isNotEmpty);
        expect(pos.toMarkdown(), contains('LIKELY SAME AUTHOR'));

        final neg = verifyAuthorshipImpostors(
          disputedId: 'disp_false',
          disputedPack: disputedActuallyB,
          candidatePacks: {'cand_a1': candA1, 'cand_a2': candA2},
          impostorPacks: {'imp_b': impB, 'imp_c': impC, 'imp_d': impD},
          iterations: 80,
          mfw: 40,
          seed: 42,
        );
        expect(neg.score, lessThanOrEqualTo(0.25));
        expect(neg.verdict, AuthorshipVerdict.likelyDifferentAuthor);
        expect(neg.topMatchingImpostors.first.id, 'imp_b');
      },
    );

    test('Bootstrap Consensus Stylometry attributes disputed text stably across MFW bands', () {
      final candA = makeStyledPack('a1', 'Author A', styleA, common, 6);
      final candB = makeStyledPack('b1', 'Author B', styleB, common, 6);
      final candC = makeStyledPack('c1', 'Author C', styleC, common, 6);
      final disputed = makeStyledPack('disp', 'Unknown', styleA, common, 5);

      final res = bootstrapConsensusStylometry(
        disputedId: 'disp',
        disputedPack: disputed,
        candidateAuthors: {
          'Author A': {'a1': candA},
          'Author B': {'b1': candB},
          'Author C': {'c1': candC},
        },
        mfwBands: const [15, 25, 40],
        bootstrapSamples: 30,
        seed: 11,
      );

      expect(res.candidates.first.author, 'Author A');
      expect(res.candidates.first.supportPercent, greaterThanOrEqualTo(80.0));
      expect(res.stableAcrossBands, isTrue);
      expect(res.toCsv(), contains('Author A'));
      expect(res.toMarkdown(), contains('STABLE'));
    });
  });
}
