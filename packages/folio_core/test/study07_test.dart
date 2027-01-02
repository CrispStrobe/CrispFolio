import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(
  String id,
  String text, {
  String? edition,
  String licence = 'CC0-1.0',
  String notes = '',
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id.toUpperCase(),
      language: 'la',
      edition: edition,
      licence: Licence.parse(licence),
      attribution: 'Test',
      source: 'test',
      notes: notes.isEmpty ? const [] : [notes],
    ),
  );
  b.passage('1.1');
  final ws = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  for (var i = 0; i < ws.length; i++) {
    b.token(ws[i], after: i == ws.length - 1 ? '' : ' ');
  }
  return Pack.open(b.build());
}

void main() {
  group('STUDY-07: Assisted Research Hypotheses', () {
    test(
      'ranks unusual constructions, shifts & allusions with BH-FDR, alternative explanations & strict human-review gate',
      () {
        final target = _pack(
          'schol1320',
          'ratio ratio ratio ratio ratio intellectus essentia gratia fides spiritus caritas pax',
          edition: '1320',
        );
        final ref1 = _pack(
          'patr410',
          'deus deus deus deus gratia fides spiritus caritas pax bellum gladius',
          edition: '410',
        );
        final ref2 = _pack(
          'patr450',
          'deus deus deus pax caritas fides bellum castra legio',
          edition: '450',
        );

        final report = suggestResearchHypotheses(
          [target],
          [ref1, ref2],
          fdrAlpha: 0.10,
          commonSourceIds: const {'patr410'},
          assistantModelVersion: 'local-audit-v1',
        );

        expect(report.totalTestsRun, greaterThan(0));
        expect(report.hypotheses, isNotEmpty);
        expect(report.hypotheses.any((h) => h.kind == HypothesisKind.unusualConstruction), isTrue);
        expect(report.hypotheses.any((h) => h.kind == HypothesisKind.possibleAllusion), isTrue);

        // Every generated suggestion must require human review (never auto-promoted)
        for (final h in report.hypotheses) {
          expect(h.reviewStatus, HypothesisReviewStatus.unreviewedSuggestion);
          expect(h.humanReviewRequired, isTrue);
          expect(h.alternativeExplanations, isNotEmpty);
          expect(h.fdrQValue, greaterThanOrEqualTo(h.pValue - 1e-9));
          expect(h.bonferroniPValue, greaterThanOrEqualTo(h.fdrQValue - 1e-9));
        }

        // Permitted corpus model assistance records version & disclaimer
        expect(report.modelAssistanceSummary?.permitted, isTrue);
        expect(report.modelAssistanceSummary?.modelVersion, 'local-audit-v1');

        // Explicit human review transitions status cleanly & rejects empty reviewer
        final first = report.hypotheses.first;
        expect(
          () => first.reviewedBy(reviewer: '   ', status: HypothesisReviewStatus.confirmedByHuman),
          throwsArgumentError,
        );
        final confirmed = first.reviewedBy(
          reviewer: 'scholar-a',
          status: HypothesisReviewStatus.confirmedByHuman,
          note: 'Verified in MS Vat. lat. 123',
        );
        expect(confirmed.humanReviewRequired, isFalse);
        expect(confirmed.reviewer, 'scholar-a');

        // Precision@K evaluation on unseen gold keys
        final eval = evaluateHypothesesAtBudget(
          report.hypotheses,
          {report.hypotheses.first.key, 'construction:auto:nonexistent'},
          budgets: const [1, 5, 10],
        );
        expect(eval.points.first.precisionAtK, 1.0);
        expect(eval.points.first.recallAtK, 0.5);
        expect(eval.meanAveragePrecision, closeTo(0.5, 1e-6));
        expect(eval.toMarkdown(), contains('# Hypothesis Review-Budget Evaluation'));
        expect(report.toMarkdown(), contains('Human Review Required'));
        expect(report.toCsv(), contains('fdr_q_value'));
      },
    );

    test('blocks optional model assistance fail-closed on ND / NC / restricted corpora', () {
      final target = _pack('open1', 'ratio ratio ratio ratio intellectus', edition: '1300');
      final restrictedRef = _pack(
        'nc_ref',
        'deus deus deus deus gratia',
        edition: '410',
        licence: 'CC-BY-NC-4.0',
      );

      final report = suggestResearchHypotheses(
        [target],
        [restrictedRef],
        assistantModelVersion: 'local-audit-v1',
      );

      expect(report.modelAssistanceSummary?.permitted, isFalse);
      expect(report.modelAssistanceSummary?.blockedPacks, contains('nc_ref (CC-BY-NC-4.0)'));
      expect(report.modelAssistanceSummary?.verificationPrompt, isEmpty);
      expect(report.toMarkdown(), contains('BLOCKED'));
    });
  });
}
