import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

import '../../../tool/semantic_mutual_eval.dart';

GoldSentence pair(String a, String b) =>
    GoldSentence(ref: '$a-$b', source: a, target: b, sure: const {});

void main() {
  test('local scaling lowers attraction to dense cross-domain hubs', () {
    final raw = [
      [.9, .8],
      [.95, .4],
    ];
    final scaled = localScaling(raw, 2);
    // Raw top choice for a is X, which is an even better match for b.
    // Local density correction changes a to Y.
    expect(scaled[0][1], greaterThan(scaled[0][0]));
    expect(scaled[1][0], greaterThan(scaled[1][1]));
    expect(
      () => localScaling([
        [.1, .2],
        [.4],
      ], 2),
      throwsArgumentError,
    );
    expect(
      () => localScaling([
        [.1, .2],
        [.3, double.nan],
      ], 2),
      throwsArgumentError,
    );
  });

  test('mutual evidence rejects collisions, ties and incorrect top scores', () {
    final gold = [pair('a', 'y'), pair('b', 'x')];
    final scores = {'ay': .8, 'ax': .9, 'by': .4, 'bx': .95};
    final raw = mutualRetrieval(gold, (a, b) => scores[a + b]!);
    expect(raw.forward.map((r) => r.correct), [false, true]);
    expect(raw.forward.map((r) => r.mutual), [false, true]);
    final normalized = mutualRetrieval(
      gold,
      (a, b) => scores[a + b]!,
      mode: SemanticScoreMode.csls,
    );
    expect(normalized.forward.every((r) => r.correct && r.mutual), isTrue);
    expect(normalized.reverse.every((r) => r.correct && r.mutual), isTrue);
    final tied = mutualRetrieval(gold, (_, _) => .5);
    expect(
      tied.forward.every((r) => !r.correct && !r.mutual && r.margin == 0 && r.rank == 2),
      isTrue,
    );
  });

  test(
    'multiple correct references do not become false negatives, but tied destination abstains',
    () {
      final rows = [pair('a', 'x'), pair('a', 'y'), pair('b', 'z')];
      final result = mutualRetrieval(
        rows,
        (a, b) => a == 'a' ? (b == 'z' ? 0 : 1) : (b == 'z' ? 1 : 0),
      );
      expect(result.forward.first.correct, isTrue);
      expect(result.forward.first.mutual, isFalse);
      expect(result.forward.first.rank, 1);
      expect(mutualMetrics(result.forward, margin: 0, requireMutual: true)['accepted'], 1);
    },
  );

  test('missing destination stays a false acceptance, not a dropped query', () {
    final rows = [pair('a', 'x'), pair('b', 'y'), pair('c', 'z')];
    final result = mutualRetrieval(
      rows,
      (a, b) => a.codeUnitAt(0) + 23 == b.codeUnitAt(0) ? 1 : .1,
      omitTarget: {'x'},
    );
    expect(result.forward.length, 3);
    expect(result.forward.first.correct, isFalse);
    expect(result.forward.first.rank, 0);
    expect(result.forward.first.mutual, isFalse);
    expect(mutualMetrics(result.forward)['unmatchedQueries'], 1);
    expect(mutualMetrics(result.forward)['unmatchedAccepted'], 1);
    expect(mutualMetrics(result.forward, margin: 0, requireMutual: true)['unmatchedAccepted'], 0);
    expect(() => mutualRetrieval(rows, (_, _) => 1, omitTarget: {'absent'}), throwsArgumentError);
  });

  test('development alone selects coverage and abstains without support', () {
    const good = (correct: true, rank: 1, margin: .05, mutual: true);
    const bad = (correct: false, rank: 2, margin: .01, mutual: false);
    final dev = {
      SemanticScoreMode.cosine: [...List.filled(30, good), ...List.filled(8, bad)],
      SemanticScoreMode.csls: [...List.filled(32, good), ...List.filled(6, bad)],
    };
    final chosen = chooseMutualGate(dev)!;
    expect(chosen.mode, SemanticScoreMode.csls);
    expect(gateMetrics(dev, chosen)['accepted'], 32);
    expect(gateMetrics(dev, chosen)['precision'], 1);
    expect(chooseMutualGate(dev, minimum: 39), isNull);
    final test = {for (final m in SemanticScoreMode.values) m: List.filled(38, bad)};
    expect(gateMetrics(test, chosen)['correct'], 0);
    expect(chooseMutualGate(dev), chosen);
  });
  test('omission risk gate prefers correct links over false coverage', () {
    const good = (correct: true, rank: 1, margin: .05, mutual: true);
    const missing = (correct: false, rank: 0, margin: .01, mutual: false);
    const closeMissing = (correct: false, rank: 0, margin: .09, mutual: false);
    final dev = {
      SemanticScoreMode.cosine: [...List.filled(48, good), ...List.filled(12, missing)],
      SemanticScoreMode.csls: [
        ...List.filled(48, good),
        ...List.filled(1, closeMissing),
        ...List.filled(11, missing),
      ],
    };
    final risk = chooseOmissionRiskGate(dev)!;
    expect(risk.reciprocal, isTrue);
    expect(gateMetrics(dev, risk)['correct'], 48);
    expect(gateMetrics(dev, risk)['unmatchedAccepted'], 0);
    // A gate with no omission evidence cannot establish omission risk.
    expect(
      () => chooseOmissionRiskGate({
        for (final m in SemanticScoreMode.values) m: List.filled(60, good),
      }),
      throwsArgumentError,
    );
    expect(chooseOmissionRiskGate(dev, minimum: 49), isNull);
    expect(
      () => chooseOmissionRiskGate(dev, maximumMissingAcceptance: double.nan),
      throwsArgumentError,
    );
    // All missing queries now have strong reciprocal evidence. They must be
    // held even at the cost of returning no usable operating point.
    const misleading = (correct: false, rank: 0, margin: .3, mutual: true);
    expect(
      chooseOmissionRiskGate({
        for (final m in SemanticScoreMode.values)
          m: [...List.filled(48, good), ...List.filled(12, misleading)],
      }),
      isNull,
    );
  });
}
