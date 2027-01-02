import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String lang, List<(String ref, String text)> passages) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id.toUpperCase(),
      language: lang,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'test',
    ),
  );
  for (final (ref, text) in passages) {
    b.passage(ref);
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i == words.length - 1 ? '' : ' ');
    }
  }
  return Pack.open(b.build());
}

void main() {
  group('DH-52: Multivariate Modeling, Rolling Stylometry & Change-Points', () {
    final docA1 = _pack('a1', 'la', [
      ('1.1', 'deus gratia fides spiritus caritas deus gratia fides spiritus'),
      ('1.2', 'gratia fides deus pax spiritus caritas fides gratia deus'),
    ]);
    final docA2 = _pack('a2', 'la', [
      ('1.1', 'deus fides gratia caritas spiritus deus fides gratia pax'),
      ('1.2', 'spiritus gratia deus caritas fides pax deus gratia fides'),
    ]);
    final docB1 = _pack('b1', 'la', [
      ('1.1', 'bellum gladius miles castra legio bellum gladius miles hostis'),
      ('1.2', 'miles castra bellum legio gladius hostis castra bellum miles'),
    ]);
    final docB2 = _pack('b2', 'la', [
      ('1.1', 'legio castra bellum miles hostis gladius bellum miles castra'),
      ('1.2', 'hostis gladius bellum legio miles castra bellum gladius legio'),
    ]);

    test(
      'computeDfmPca separates thematic clusters with positive explained variance and loadings',
      () {
        final dfm = buildDocumentFeatureMatrix([
          docA1,
          docA2,
          docB1,
          docB2,
        ], unit: FeatureUnit.word);
        final pca = computeDfmPca(dfm, components: 2);
        expect(pca.documents.length, 4);
        expect(pca.explainedVarianceRatio.first, greaterThan(0.5));
        expect(pca.topPositiveLoadings.first, isNotEmpty);
        expect(pca.topNegativeLoadings.first, isNotEmpty);
        // Group A and Group B must fall on opposite signs of PC1.
        final aSign = pca.documents[0].pc1.sign;
        expect(pca.documents[1].pc1.sign, aSign);
        expect(pca.documents[2].pc1.sign, -aSign);
        expect(pca.documents[3].pc1.sign, -aSign);
        expect(pca.toCsv(), contains('doc_id,label,tokens,PC1,PC2'));
      },
    );

    test('clusterDfm separates two clean groups via Ward and K-Means++ with high silhouette', () {
      final dfm = buildDocumentFeatureMatrix([docA1, docA2, docB1, docB2], unit: FeatureUnit.word);
      final ward = clusterDfm(dfm, method: DfmClusterMethod.ward, k: 2);
      expect(ward.k, 2);
      expect(ward.silhouetteScore, greaterThan(0.5));
      expect(ward.members[0].clusterId, ward.members[1].clusterId);
      expect(ward.members[2].clusterId, ward.members[3].clusterId);
      expect(ward.members[0].clusterId, isNot(ward.members[2].clusterId));
      expect(ward.newick, endsWith(';'));
      expect(ward.toCsv(), contains('silhouette'));

      final km = clusterDfm(dfm, method: DfmClusterMethod.kmeans, k: 2, seed: 7);
      expect(km.k, 2);
      expect(km.members[0].clusterId, km.members[1].clusterId);
      expect(km.members[2].clusterId, km.members[3].clusterId);
      expect(km.members[0].clusterId, isNot(km.members[2].clusterId));
    });

    test('rollingStylometry fits one window to a short excerpt', () {
      final excerpt = _pack('short', 'la', [('1.1', 'deus gratia fides')]);
      final roll = rollingStylometry(excerpt, [docA1, docB1]);
      expect(roll.windowTokens, 3);
      expect(roll.stepTokens, 3);
      expect(roll.windows.single.startToken, 0);
      expect(roll.windows.single.endToken, 3);
      expect(roll.shifts, isEmpty);
    });

    test('rollingStylometry detects authorship shift across composite target text', () {
      final composite = _pack('composite', 'la', [
        ('1.1', List.filled(6, 'deus gratia fides spiritus caritas pax').join(' ')),
        ('1.2', List.filled(6, 'deus fides gratia caritas spiritus pax').join(' ')),
        ('2.1', List.filled(6, 'bellum gladius miles castra legio hostis').join(' ')),
        ('2.2', List.filled(6, 'legio castra bellum miles hostis gladius').join(' ')),
      ]);
      final roll = rollingStylometry(
        composite,
        [docA1, docB1],
        windowTokens: 30,
        stepTokens: 15,
        mfw: 20,
      );
      expect(roll.windows.length, greaterThanOrEqualTo(4));
      expect(roll.windows.first.winnerId, 'a1');
      expect(roll.windows.last.winnerId, 'b1');
      expect(roll.shifts, isNotEmpty);
      expect(roll.shifts.first.fromId, 'a1');
      expect(roll.shifts.first.toId, 'b1');
      expect(roll.toCsv(), contains('winner_id'));
    });

    test('analyzeTrajectoryChangePoint detects OLS upward trend and Pettitt step shift', () {
      final stepSeries = [1.0, 1.2, 0.9, 1.1, 1.0, 1.1, 9.5, 10.2, 9.8, 10.1, 9.9, 10.0];
      final res = analyzeTrajectoryChangePoint(
        stepSeries,
        labels: [for (var i = 1; i <= 12; i++) 'S$i'],
      );
      expect(res.slope, greaterThan(0.8));
      expect(res.rSquared, greaterThan(0.6));
      expect(res.changePointIndex, 6);
      expect(res.changePointLabel, 'S7');
      expect(res.direction, 'increase');
      expect(res.afterMean, greaterThan(res.beforeMean * 5));
      expect(res.pettittPValue, lessThan(0.05));
    });
  });

  group('DH-53: Tesserae v5 Allusions, Intertextual Heatmaps & eval-reuse', () {
    setUpAll(ensureTerminologyLoaded);
    setUpAll(ensureLatinMorphologyLoaded);

    test(
      'scanTesseraeAllusions scores tight rare echoes and cross-lingual philosophical concepts',
      () {
        final greek = _pack('aristotle', 'grc', [
          ('1.1', 'καὶ ὁ νοῦς καὶ ἡ ψυχὴ θεωροῦσι τὴν οὐσίαν'),
          ('1.2', 'πόλις νόμος δίκη καὶ ἀρετή'),
        ]);
        final latin = _pack('aquinas', 'la', [
          ('2.1', 'intellectus humanus et anima cognoscunt substantiam'),
          ('2.2', 'bellum gladius miles castra'),
        ]);
        final hits = scanTesseraeAllusions(
          greek,
          latin,
          config: const TesseraeConfig(minSharedTerms: 2, useConceptBridge: true),
        );
        expect(hits, isNotEmpty);
        expect(hits.first.match.sourceRef, '1.1');
        expect(hits.first.match.targetRef, '2.1');
        expect(hits.first.sharedConcepts, isNotEmpty);
        expect(hits.first.tesseraeScore, greaterThan(0));
      },
    );

    test(
      'ReuseIndex supports ReuseMode.tesserae, heatmap SVG/CSV, and evaluateReusePredictions',
      () {
        final virgil = _pack('virgil', 'la', [
          ('AEN.1.1', 'arma virumque cano troiae qui primus ab oris'),
          ('AEN.1.2', 'fata profugus laviniaque venit litora multum'),
        ]);
        final lucan = _pack('lucan', 'la', [
          ('PHAR.1.1', 'bella per emathios plus quam civilia campos'),
          ('PHAR.1.2', 'troiae primus litora cano fata profugus'),
        ]);
        final idx = ReuseIndex.build([
          virgil,
          lucan,
        ], recipe: const ReuseRecipe(mode: ReuseMode.tesserae));
        final matches = idx.scan(lucan, excludeSelf: true);
        expect(matches, isNotEmpty);
        expect(matches.first.tier, 'tesserae');

        final heatmap = buildReuseHeatmap(matches);
        expect(heatmap.rows, isNotEmpty);
        expect(heatmap.columns, isNotEmpty);
        expect(heatmap.toCsv(), contains('source_section'));
        expect(heatmap.toSvg(), contains('<svg'));

        final gold = parseReuseGoldPairs(
          'virgil,AEN.1.1,lucan,PHAR.1.2\nvirgil,AEN.1.2,lucan,PHAR.1.2',
        );
        final report = evaluateReusePredictions(matches, gold);
        expect(report.goldCount, 2);
        expect(report.truePositives, greaterThanOrEqualTo(1));
        expect(report.recall, greaterThan(0));
        expect(report.toMarkdown(), contains('# Text Reuse Evaluation Report'));
      },
    );
  });
}
