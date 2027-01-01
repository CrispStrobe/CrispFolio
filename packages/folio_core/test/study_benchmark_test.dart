import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('STUDY-01 builtin benchmark suite passes all parity checks with synthetic disclosure', () {
    final report = runBuiltinStudyBenchmark(
      environment: const BenchmarkEnvironment(surface: 'test', platform: 'dart-vm', cpuCount: 2),
      includeTimings: true,
      seed: 42,
    );

    expect(report.provenance.evidenceKind, BenchmarkEvidenceKind.syntheticRegression);
    expect(report.provenance.disclosure, contains('NOT an empirical accuracy'));
    expect(report.allPassed, isTrue, reason: report.failuresJson());
    expect(report.failedAssertions, 0);
    expect(report.totalAssertions, greaterThanOrEqualTo(15));
    expect(report.udReport, isNotNull);
    expect(report.udReport!.uposAccuracy, closeTo(0.80, 1e-4));
    expect(report.udReport!.uas, closeTo(1.00, 1e-4));
    expect(report.reuseReport, isNotNull);
    expect(report.reuseReport!.recallAtK[5], closeTo(1.0, 1e-4));
    expect(report.reuseReport!.hardNegatives.falsePositiveRate, 0.0);
    expect(report.splitAudit, isNotNull);
    expect(report.splitAudit!.clean, isTrue);
    expect(report.splitAudit!.excludedRecords, 1);
    expect(report.timings, hasLength(2));
    expect(report.timings.first.indexBytes, greaterThan(0));

    // Exports: CSV, Markdown, JSON, and machine-readable failures JSON.
    expect(report.toCsv(), contains('case_id,category,reference_tool,metric,expected,observed'));
    expect(report.toMarkdown(), contains('# Study Benchmark Report'));
    expect(report.toMarkdown(), contains('Expected vs. Observed Parity'));
    expect(report.toMarkdown(), contains('Stratified Text Reuse & Hard Negatives'));
    final failJson = jsonDecode(report.failuresJson()) as Map<String, Object?>;
    expect(failJson['failed'], 0);
    expect(failJson['failures'], isEmpty);
  });

  test('auditBenchmarkSplits detects work, author, edition, and near-duplicate leakage', () {
    final audit = auditBenchmarkSplits(const [
      BenchmarkSplitRecord(
        id: 'dev_a',
        split: 'dev',
        workId: 'work:shared',
        author: 'Thomas Aquinas',
        editionId: 'ed:1',
        language: 'la',
        period: '13c',
        genre: 'theology',
        ocrQuality: 'proofread',
        sampleText: 'Utrum sacra doctrina sit scientia et quomodo se habeat ad alias.',
      ),
      BenchmarkSplitRecord(
        id: 'test_a',
        split: 'held_out',
        workId: 'work:shared',
        author: 'Thomas Aquinas',
        editionId: 'ed:1',
        language: 'la',
        period: '13c',
        genre: 'theology',
        ocrQuality: 'proofread',
        sampleText: 'Utrum sacra doctrina sit scientia et quomodo se habeat ad alias!',
      ),
    ]);

    expect(audit.clean, isFalse);
    final kinds = audit.leakages.map((l) => l.kind).toSet();
    expect(kinds, containsAll(['work', 'author', 'edition', 'near_duplicate']));
  });

  test('evaluateStratifiedReuse computes Recall@K, span IoU, Wilson CI & hard-negative FP', () {
    final preds = const [
      ReuseMatch(
        sourceId: 's',
        targetId: 't',
        sourceStart: 0,
        sourceEnd: 10,
        targetStart: 0,
        targetEnd: 10,
        sourceRef: '1.1',
        targetRef: '2.1',
        sourceText: 'a b c d',
        targetText: 'a b c d',
        score: 10.0,
        identity: 1.0,
        tier: 'verbatim',
        alignedTokens: 10,
      ),
      ReuseMatch(
        sourceId: 's',
        targetId: 't',
        sourceStart: 20,
        sourceEnd: 24,
        targetStart: 20,
        targetEnd: 24,
        sourceRef: '1.3',
        targetRef: '2.3',
        sourceText: 'x y z w',
        targetText: 'x y z w',
        score: 5.0,
        identity: 0.9,
        tier: 'verbatim',
        alignedTokens: 4,
      ),
    ];
    final gold = const [
      StratifiedReuseGoldPair(
        sourceId: 's',
        sourceRef: '1.1',
        targetId: 't',
        targetRef: '2.1',
        stratum: 'verbatim',
        sourceStart: 0,
        sourceEnd: 10,
        targetStart: 0,
        targetEnd: 10,
      ),
      StratifiedReuseGoldPair(
        sourceId: 's',
        sourceRef: '1.2',
        targetId: 't',
        targetRef: '2.2',
        stratum: 'allusion',
      ),
      StratifiedReuseGoldPair(
        sourceId: 's',
        sourceRef: '1.3',
        targetId: 't',
        targetRef: '2.3',
        stratum: 'hard_negative',
        isHardNegative: true,
        negativeKind: 'shared_source',
      ),
    ];
    final rep = evaluateStratifiedReuse(preds, gold, reviewDepths: const [1, 5]);
    expect(rep.recallAtK[1], closeTo(0.5, 1e-4));
    expect(rep.meanSpanIou, closeTo(1.0, 1e-4));
    expect(rep.hardNegatives.triggeredCount, 1);
    expect(rep.hardNegatives.falsePositiveRate, closeTo(1.0, 1e-4));
    expect(rep.recallCi.low, lessThan(rep.recallCi.high));
  });

  test('parseStudyBenchmarkManifest & runManifestStudyBenchmark export failing assertions', () {
    final b =
        PackBuilder(
            PackInfo(
              id: 'p1',
              title: 'P1',
              language: 'la',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'Test',
              source: 'none',
            ),
          )
          ..passage('1')
          ..token('Deus', after: ' ', layers: {'pos': 'NOUN'})
          ..token('creavit', after: '.', layers: {'pos': 'VERB'});
    final pack = Pack.open(b.build());

    final manifest = parseStudyBenchmarkManifest(
      jsonEncode({
        'suite_id': 'custom-check',
        'version': '1.0.0',
        'evidence_kind': 'syntheticRegression',
        'seed': 7,
        'query_checks': [
          {'case_id': 'pass_verb', 'pack_id': 'p1', 'query': '[pos="VERB"]', 'expected_hits': 1},
          {'case_id': 'fail_noun', 'pack_id': 'p1', 'query': '[pos="NOUN"]', 'expected_hits': 3},
        ],
      }),
    );

    final rep = runManifestStudyBenchmark(manifest, {'p1': pack});
    expect(rep.passedAssertions, 1);
    expect(rep.failedAssertions, 1);
    expect(rep.allPassed, isFalse);
    final failPayload = jsonDecode(rep.failuresJson()) as Map<String, Object?>;
    expect(failPayload['failed'], 1);
    final fails = (failPayload['failures'] as List).cast<Map<String, Object?>>();
    expect(fails.single['case_id'], 'fail_noun');
    expect(fails.single['expected'], 3.0);
    expect(fails.single['observed'], 1.0);
  });
  test('STUDY-09: invalid suites and absent annotations cannot pass as zero results', () {
    final builder =
        PackBuilder(
            PackInfo(
              id: 'plain',
              title: 'Plain',
              language: 'la',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'Test',
              source: 'none',
            ),
          )
          ..passage('1')
          ..token('Deus');
    final pack = Pack.open(builder.build());
    final check = {
      'case_id': 'zero',
      'pack_id': 'plain',
      'query': '[pos="VERB"]',
      'expected_hits': 0,
    };
    StudyBenchmarkReport run(Map<String, Object?> manifest) => runManifestStudyBenchmark(
      parseStudyBenchmarkManifest(jsonEncode(manifest)),
      {'plain': pack},
    );
    expect(() => run({}), throwsFormatException);
    expect(
      () => run({
        'query_checks': [check, check],
      }),
      throwsFormatException,
    );
    expect(
      () => run({
        'evidence_kind': 'realEvaluation',
        'query_checks': [check],
      }),
      throwsFormatException,
    );
    final invalid = run({
      'query_checks': [check],
    });
    expect(invalid.allPassed, isFalse);
    expect(invalid.failures.single.note, contains('no "pos"'));
    expect(invalid.failures.single.observed, -1);
  });
}
