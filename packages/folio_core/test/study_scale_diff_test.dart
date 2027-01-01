import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test(
    'STUDY-14 generates distinct works, separates first-hit latency, and verifies cancellation parity',
    () {
      final report = runStudyScaleBenchmark(
        tokenScales: const [2000, 10000],
        sampleCount: 5,
        seed: 42,
        checkCancellation: true,
        readPeakRssBytes: () => 64 * 1024 * 1024,
      );

      expect(report.allChecksPassed, isTrue);
      expect(report.tiers.length, 2);
      final small = report.tiers[0];
      final medium = report.tiers[1];

      expect(small.distinctWorksVerified, isTrue);
      expect(medium.distinctWorksVerified, isTrue);
      expect(medium.actualTokens, greaterThanOrEqualTo(10000));
      expect(medium.workCount, greaterThanOrEqualTo(4));
      expect(medium.hitCount, greaterThan(0));
      expect(medium.firstHitP50Ms, isNotNull);
      expect(medium.firstHitP95Ms, isNotNull);
      expect(medium.firstHitP50Ms!, lessThanOrEqualTo(medium.fullQueryP50Ms + 0.5));
      expect(medium.indexBytes, greaterThan(0));
      expect(medium.peakRssBytes, 64 * 1024 * 1024);

      final cancel = medium.cancellationCheck!;
      expect(cancel.passed, isTrue);
      expect(cancel.cancelledMidflight, isTrue);
      expect(cancel.processedBeforeCancel, lessThan(cancel.totalCandidates));
      expect(cancel.tablesIdentical, isTrue);
      expect(cancel.reviewKeysIdentical, isTrue);
      expect(cancel.reviewKeyCount, greaterThan(0));

      final md = report.toMarkdown();
      expect(md, contains('First hit p50/p95'));
      expect(md, contains('Cancel parity'));
      expect(md, contains('PASS'));
      final csv = report.toCsv();
      expect(csv, contains('first_hit_p50_ms'));
      expect(csv, contains('cancel_parity_passed'));
    },
  );

  test(
    'STUDY-14 compareStudyRuns detects benchmark regressions, improvements, and strips private notes & text',
    () {
      final baseReport = runBuiltinStudyBenchmark(includeTimings: true, seed: 42);
      final baseMap = jsonDecode(jsonEncode(baseReport.toJson())) as Map<String, Object?>;
      final candMap = jsonDecode(jsonEncode(baseReport.toJson())) as Map<String, Object?>;

      // Inject a regression, a metric shift, a private note, and restricted text
      // into the candidate JSON to verify both diff detection and strict sanitization.
      final assertions = (candMap['assertions'] as List).cast<Map<String, Object?>>();
      assertions[0]['passed'] = false;
      assertions[0]['status'] = 'fail';
      assertions[0]['observed'] = 999;
      assertions[0]['note'] = 'SECRET_PRIVATE_REVIEWER_NOTE_DO_NOT_EXPORT';
      assertions[0]['sample_text'] = 'RESTRICTED_COPYRIGHTED_PASSAGE_TEXT';
      assertions[1]['observed'] = ((assertions[1]['observed'] as num) + 0.25);

      final diff = compareStudyRuns(
        jsonEncode(baseMap),
        jsonEncode(candMap),
        baselineName: 'release-1.0',
        candidateName: 'release-1.1',
        changedOnly: true,
      );

      expect(diff.reportKind, 'study_benchmark');
      expect(diff.hasRegressions, isTrue);
      expect(diff.regressedCount, 1);
      expect(diff.metricChangedCount, 1);
      expect(diff.visibleCases.length, 2);
      expect(diff.sanitization.privateNotesOmitted, isTrue);
      expect(diff.sanitization.restrictedTextOmitted, isTrue);
      expect(diff.sanitization.strippedNoteFields, greaterThanOrEqualTo(1));
      expect(diff.sanitization.strippedTextFields, greaterThanOrEqualTo(1));

      final serializedAll = [
        diff.toText(),
        diff.toMarkdown(),
        diff.toCsv(),
        jsonEncode(diff.toJson()),
      ].join('\n');
      expect(serializedAll, isNot(contains('SECRET_PRIVATE_REVIEWER_NOTE_DO_NOT_EXPORT')));
      expect(serializedAll, isNot(contains('RESTRICTED_COPYRIGHTED_PASSAGE_TEXT')));
      expect(diff.timings, isNotEmpty);
    },
  );

  test(
    'STUDY-14 compareStudyRuns compares research runs and strips reviewer notes and passage text',
    () {
      final baseRun = {
        'tables': {
          'checks': [
            {'id': 'c1', 'column': 'count', 'passed': true, 'actual': 5},
            {'id': 'c2', 'column': 'count', 'passed': false, 'actual': 0},
          ],
          'reuse': [
            {
              'review_key': 't:0-5:abc->s:0-5:def',
              'status': 'candidate',
              'note': 'PRIVATE_NOTE_BASE',
              'target_text': 'RESTRICTED_TARGET_PASSAGE',
              'source_text': 'RESTRICTED_SOURCE_PASSAGE',
            },
          ],
        },
      };
      final candRun = {
        'tables': {
          'checks': [
            {'id': 'c1', 'column': 'count', 'passed': true, 'actual': 5},
            {'id': 'c2', 'column': 'count', 'passed': true, 'actual': 1},
          ],
          'reuse': [
            {
              'review_key': 't:0-5:abc->s:0-5:def',
              'status': 'supported',
              'note': 'PRIVATE_NOTE_CANDIDATE',
              'target_text': 'RESTRICTED_TARGET_PASSAGE',
              'source_text': 'RESTRICTED_SOURCE_PASSAGE',
            },
          ],
        },
      };

      final diff = compareStudyRuns(jsonEncode(baseRun), jsonEncode(candRun), changedOnly: true);
      expect(diff.reportKind, 'research_run');
      expect(diff.hasRegressions, isFalse);
      expect(diff.improvedCount, 1);
      expect(diff.metricChangedCount, 1); // review_key status candidate -> supported
      expect(diff.sanitization.strippedNoteFields, 2);
      expect(diff.sanitization.strippedTextFields, 4);

      final out = '${diff.toMarkdown()}\n${diff.toCsv()}\n${jsonEncode(diff.toJson())}';
      expect(out, isNot(contains('PRIVATE_NOTE_BASE')));
      expect(out, isNot(contains('PRIVATE_NOTE_CANDIDATE')));
      expect(out, isNot(contains('RESTRICTED_TARGET_PASSAGE')));
      expect(out, isNot(contains('RESTRICTED_SOURCE_PASSAGE')));
      expect(out, contains('review_key:t:0-5:abc->s:0-5:def'));
    },
  );

  test('STUDY-14 compareStudyRuns diffs two study-scale reports', () {
    final s1 = runStudyScaleBenchmark(tokenScales: const [1500], sampleCount: 3, seed: 7);
    final s2 = runStudyScaleBenchmark(tokenScales: const [1500], sampleCount: 3, seed: 7);
    final diff = compareStudyRuns(jsonEncode(s1.toJson()), jsonEncode(s2.toJson()));
    expect(diff.reportKind, 'study_scale');
    expect(diff.hasRegressions, isFalse);
    expect(diff.unchangedCount, 1);
    expect(diff.timings.any((t) => t.metric == 'first_hit_p50_ms'), isTrue);
    expect(diff.timings.any((t) => t.metric == 'full_query_p95_ms'), isTrue);
  });
}
