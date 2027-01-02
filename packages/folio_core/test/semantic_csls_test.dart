import 'package:folio_core/src/semantic_csls.dart';
import 'package:test/test.dart';

void main() {
  test('reciprocal neighbors return strict margins and exact score census', () {
    final values = [
      [.9, .1, .2],
      [.3, .8, .4],
    ];
    final result = reciprocalCsls(2, 3, (i, j) => values[i][j], neighbors: 1);
    expect(result.links.map((e) => (e.source, e.target)), [(0, 0), (1, 1)]);
    expect(result.links.every((e) => e.sourceMargin > 0 && e.targetMargin > 0), isTrue);
    expect(result.comparisons, 12);
    expect(result.requiredComparisons, BigInt.from(12));
    expect(result.budgetExceeded, isFalse);
  });

  test('a tied first place abstains, including when k exceeds pool size', () {
    expect(reciprocalCsls(2, 3, (_, _) => 1, neighbors: 10).links, isEmpty);
  });

  test('either budget rejects before score callbacks', () {
    for (final (calls, cells) in [(7, 100), (100, 1)]) {
      final result = reciprocalCsls(
        2,
        2,
        (_, _) => throw StateError('unexpected'),
        maxComparisons: calls,
        maxSummaryCells: cells,
      );
      expect(result.budgetExceeded, isTrue);
      expect(result.comparisons, 0);
      expect(result.links, isEmpty);
    }
  });

  test('nonfinite scores are errors, never partial results', () {
    expect(() => reciprocalCsls(2, 2, (_, _) => double.nan), throwsArgumentError);
  });
}
