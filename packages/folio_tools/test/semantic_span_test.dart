import 'package:test/test.dart';

import '../../../tool/semantic_span_eval.dart';

void main() {
  test('exact and regrouped rectangles distinguish boundary errors and coverage', () {
    final gold = [(from: 0, to: 2, start: 0, end: 3), (from: 2, to: 4, start: 3, end: 6)];
    final exact = spanMetrics(gold, gold, 4, 6);
    expect(exact['regionF1'], 1);
    expect(exact['exactSpans'], 2);
    final merged = spanMetrics(gold, [(from: 0, to: 4, start: 0, end: 6)], 4, 6);
    expect(merged['regionPrecision'], .5);
    expect(merged['regionRecall'], 1);
    expect(merged['exactSpans'], 0);
    final split = spanMetrics(gold, [(from: 0, to: 1, start: 0, end: 2)], 4, 6);
    expect(split['intersectionArea'], 2);
    expect(split['regionPrecision'], 1);
    expect(split['regionRecall'], closeTo(1 / 6, 1e-10));
  });

  test('omission exposure is counted separately on both sides', () {
    final gold = [(from: 1, to: 3, start: 0, end: 2)];
    final report = spanMetrics(
      gold,
      [(from: 0, to: 3, start: 0, end: 4)],
      3,
      4,
      unmatchedSource: [(from: 0, to: 1)],
      unmatchedTarget: [(from: 2, to: 4)],
    );
    expect(report['sourceMissingWronglyLinked'], 1);
    expect(report['targetMissingWronglyLinked'], 2);
    expect(report['sourceMissingTokens'], 1);
    expect(report['targetMissingTokens'], 2);
    final abstain = spanMetrics(gold, [], 3, 4);
    expect(abstain['regionRecall'], 0);
    expect(abstain['regionPrecision'], 0);
    expect(abstain['exactSpans'], 0);
  });

  test('bad spans fail closed rather than double-counting region area', () {
    final good = [(from: 0, to: 2, start: 0, end: 3)];
    for (final bad in [
      [(from: 0, to: 3, start: 0, end: 1), (from: 2, to: 4, start: 1, end: 3)],
      [(from: 0, to: 2, start: 2, end: 3), (from: 2, to: 4, start: 0, end: 2)],
      [(from: 0, to: 0, start: 0, end: 3)],
      [(from: 0, to: 5, start: 0, end: 3)],
    ]) {
      expect(() => spanMetrics(good, bad, 4, 3), throwsArgumentError);
    }
    expect(
      () => spanMetrics(good, good, 4, 3, unmatchedSource: [(from: 1, to: 2)]),
      throwsArgumentError,
    );
  });
}
