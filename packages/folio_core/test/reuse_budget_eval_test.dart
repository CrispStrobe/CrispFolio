import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(ensureTerminologyLoaded);

  test(
    'STUDY-13 evaluates lexical, exact cosine, HNSW, hybrid, and external Passim baseline across all strata',
    () {
      final dataset = builtinStudy13Dataset();
      final passim = builtinStudy13PassimBaseline();

      final report = evaluateReuseAtBudget(
        dataset,
        externalBaseline: passim,
        reviewBudget: 10,
        seed: 42,
      );

      expect(report.channels.length, 5);
      final byId = {for (final c in report.channels) c.channelId: c};
      final lexical = byId['lexical']!;
      final semExact = byId['semantic_exact']!;
      final semHnsw = byId['semantic_hnsw']!;
      final hybrid = byId['hybrid']!;
      final external = byId['external']!;

      // Human-attribution invariant is always explicitly enforced.
      final jsonMap = report.toJson();
      expect(jsonMap['human_review_required'], isTrue);
      expect(jsonMap['automated_attribution_allowed'], isFalse);

      // Lexical recovers verbatim Latin + OCR-noisy Latin, misses translated_pair & paraphrase.
      expect(lexical.recallAt5.successes, greaterThanOrEqualTo(1));
      expect(lexical.recallAt5.point, lessThan(hybrid.recallAt5.point));

      // Hybrid combines lexical + semantic to achieve full recall across all 5 positive strata
      // (verbatim, ocr_noise, paraphrase, and both translated_pair cases).
      expect(hybrid.recallAt1.point, 1.0);
      expect(hybrid.recallAt5.point, 1.0);
      expect(hybrid.recallAt10.point, 1.0);
      expect(hybrid.meanSpanIou, isNotNull);
      expect(hybrid.meanSpanIou!, greaterThan(0.4));
      final verbatimStratum = hybrid.strata.firstWhere((s) => s.stratum == 'verbatim');
      expect(verbatimStratum.meanSpanIou, isNotNull);
      expect(verbatimStratum.meanSpanIou!, greaterThanOrEqualTo(0.8));

      // External Passim-format baseline is scored on the exact same eligible cases.
      expect(external.positivesCount, hybrid.positivesCount);
      expect(external.hardNegativesCount, hybrid.hardNegativesCount);
      expect(external.sharedSourcesCount, hybrid.sharedSourcesCount);
      expect(external.recallAt5.successes, 2); // verbatim + partial OCR

      // Exact cosine vs. indexed HNSW comparison on the exact same vectors.
      expect(report.annVsExact.available, isTrue);
      expect(report.annVsExact.vectorDims, 8);
      expect(report.annVsExact.queryCount, greaterThanOrEqualTo(5));
      expect(report.annVsExact.top1Agreement.point, greaterThanOrEqualTo(0.8));
      expect(semHnsw.recallAt5.point, closeTo(semExact.recallAt5.point, 0.2));

      // Per-stratum metrics cover all required strata cleanly.
      final strataNames = {for (final s in hybrid.strata) s.stratum};
      expect(
        strataNames,
        containsAll([
          'verbatim',
          'ocr_noise',
          'paraphrase',
          'translated_pair',
          'boilerplate',
          'topical_overlap',
          'shared_source',
        ]),
      );

      // Side-by-side misses & competing sources surface lexical cross-lingual / paraphrase misses
      // and boilerplate/shared-source triggers across channels.
      expect(report.missesAndCompetitors, isNotEmpty);
      final tags = {for (final m in report.missesAndCompetitors) m.diagnosticTag};
      expect(tags, contains('cross_lingual_lexical_gap'));
      expect(tags, contains('paraphrase_lexical_gap'));

      // Markdown, Misses Markdown, and CSV exports are well-formed.
      final md = report.toMarkdown();
      expect(md, contains('Fixed-Review-Budget Reuse Evaluation'));
      expect(md, contains('Indexed HNSW vs. Exact Cosine'));
      expect(md, contains('Side-by-Side Misses & Competing Sources'));
      expect(report.toCsv(), contains('recall_at_5_ci_low'));
    },
  );

  test('large review budgets are not silently truncated to ten semantic candidates', () {
    final dataset = ReuseBudgetDataset(
      datasetId: 'constructed-budget-depth',
      version: '1',
      evidenceKind: BenchmarkEvidenceKind.syntheticRegression,
      licence: 'CC0-1.0',
      attribution: 'Constructed regression fixture',
      split: 'fixture',
      vectorModel: 'deterministic-2d',
      passages: [
        const ReuseBudgetPassage(
          packId: 'target',
          ref: '1',
          language: 'la',
          role: 'target',
          text: 'Nauta iter parat.',
          vector: [1, 0],
        ),
        for (var i = 0; i < 15; i++)
          ReuseBudgetPassage(
            packId: 'source',
            ref: 's$i',
            language: 'la',
            text: 'Agricola agrum curat $i.',
            vector: [1, i / 20],
          ),
      ],
      cases: const [
        ReuseBudgetCase(
          caseId: 'rank-twelve',
          targetPack: 'target',
          targetRef: '1',
          sourcePack: 'source',
          sourceRef: 's11',
          stratum: 'constructed',
          judgment: ReuseBudgetJudgment.positive,
        ),
      ],
    );
    final report = evaluateReuseAtBudget(dataset, reviewBudget: 15);
    final byId = {for (final channel in report.channels) channel.channelId: channel};
    for (final id in ['semantic_exact', 'semantic_hnsw']) {
      final channel = byId[id]!;
      expect(channel.reviewedCount, 15, reason: id);
      expect(channel.positivesAtBudget, 1, reason: id);
      expect(channel.recallAt10.successes, 0, reason: id);
    }
    final small = evaluateReuseAtBudget(dataset, reviewBudget: 5);
    final exact = small.channels.firstWhere((c) => c.channelId == 'semantic_exact');
    expect(exact.reviewedCount, 5);
  });

  test('STUDY-13 dataset JSON round-trips cleanly and rejects invalid judgments', () {
    final ds = builtinStudy13Dataset();
    final roundTripped = ReuseBudgetDataset.fromJson(
      jsonDecode(jsonEncode(ds.toJson())) as Map<String, Object?>,
    );
    expect(roundTripped.datasetId, ds.datasetId);
    expect(roundTripped.passages.length, ds.passages.length);
    expect(roundTripped.cases.length, ds.cases.length);

    expect(
      () => ReuseBudgetCase.fromJson({
        'case_id': 'bad',
        'target_pack': 't',
        'target_ref': '1',
        'source_pack': 's',
        'source_ref': '1',
        'stratum': 'verbatim',
        'judgment': 'confirmed_auto_dependence',
      }),
      throwsFormatException,
    );
  });
}
