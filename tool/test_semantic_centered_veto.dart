import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'semantic_centered_veto.dart';

const policy = (
  kind: 'fine',
  residualFloor: .1,
  margin: .01,
  minimumGroups: 2,
  minimumFraction: .5,
  minimumRawAnchors: 1,
  combine: 'replace',
);

void check(bool v, String message) {
  if (!v) throw StateError(message);
}

Map<String, Object> values(CenteredResult r) => {
  'passed': r.passed,
  'priorPassed': r.priorPassed,
  'rawAnchors': r.rawAnchors,
  'residualGroups': r.residualGroups,
  'residualFraction': r.residualFraction,
  'residualPairs': r.residualPairs,
  'rescued': r.rescued,
  'vetoedPrior': r.vetoedPrior,
};
List<List<double>> matrix(Object? value) =>
    (value as List).map((r) => (r as List).map((x) => (x as num).toDouble()).toList()).toList();
List<List<double>> trans(List<List<double>> x) =>
    List.generate(x.first.length, (j) => [for (final row in x) row[j]]);

void main(List<String> args) {
  final center = centeredResiduals(
    [
      [1, 0],
      [1, 0],
      [0, 1],
    ],
    [0, 0, 1],
    2,
  );
  check(
    (center[0][0] - sqrt(.5)).abs() < 1e-12 && (center[2][0] + sqrt(.5)).abs() < 1e-12,
    'parent-balanced residual',
  );
  final zero = centeredResiduals(
    [
      [1, 2],
      [1, 2],
    ],
    [0, 1],
    2,
  );
  check(zero.expand((x) => x).every((x) => x == 0), 'degenerate residual');
  var threw = false;
  try {
    centeredResiduals(
      [
        [1, 2],
        [1, 2],
      ],
      [0, 1],
      2,
      maxValues: 1,
    );
  } on StateError {
    threw = true;
  }
  check(threw, 'residual allocation budget');
  final a = [0, 0, 1, 1, 2, 2, 2], b = [0, 0, 0, 1, 1, 2, 2, 2, 2];
  final rng = Random(42);
  List<List<double>> random(int n, int m) =>
      List.generate(n, (_) => List.generate(m, (_) => rng.nextDouble() * 2 - 1));
  for (var test = 0; test < 80; test++) {
    final r = random(7, 9), c = random(3, 3), rr = random(7, 9), cc = random(3, 3);
    for (final kind in ['coarse', 'fine', 'corroborated']) {
      final p = (
        kind: kind,
        residualFloor: policy.residualFloor,
        margin: policy.margin,
        minimumGroups: policy.minimumGroups,
        minimumFraction: policy.minimumFraction,
        minimumRawAnchors: policy.minimumRawAnchors,
        combine: policy.combine,
      );
      CenteredResult run(
        List<List<double>> r,
        List<List<double>> c,
        List<List<double>> rr,
        List<List<double>> cc,
        List<int> a,
        List<int> b,
      ) => centeredVeto(
        3,
        3,
        a,
        b,
        (i, j) => c[i][j],
        (i, j) => r[i][j],
        (i, j) => cc[i][j],
        (i, j) => rr[i][j],
        p,
      );
      final v = run(r, c, rr, cc, a, b), t = run(trans(r), trans(c), trans(rr), trans(cc), b, a);
      check(jsonEncode(values(v)) == jsonEncode(values(t)), 'transpose');
      check(BigInt.from(v.comparisons) <= v.requiredComparisons, 'score budget');
    }
  }
  var calls = 0;
  double spy(int i, int j) {
    calls++;
    return 1;
  }

  for (final result in [
    centeredVeto(3, 3, a, b, spy, spy, spy, spy, policy, maxComparisons: 1),
    centeredVeto(3, 3, a, b, spy, spy, spy, spy, policy, maxSummaryCells: 1),
  ]) {
    check(result.budgetExceeded && !result.passed && calls == 0, 'all scales preflight');
  }
  final single = centeredVeto(1, 3, [0, 0], b, spy, spy, spy, spy, policy);
  check(!single.passed && calls == 0, 'singleton abstention');
  final tie = centeredVeto(3, 3, a, b, spy, spy, spy, spy, policy);
  check(!tie.passed && tie.residualPairs == 0, 'ties abstain');

  var total = 0, comparisons = 0, residualCount = 0;
  for (final path in args) {
    final fixture = jsonDecode(File(path).readAsStringSync()) as Map;
    for (final example in fixture['residualExamples'] as List) {
      final vectors = matrix(example['vectors']), expected = matrix(example['expected']);
      final parents = (example['parents'] as List).cast<int>();
      final result = centeredResiduals(vectors, parents, example['parentCount'] as int);
      for (var i = 0; i < result.length; i++) {
        for (var j = 0; j < result[i].length; j++) {
          check((result[i][j] - expected[i][j]).abs() < 1e-10, 'real residual parity');
        }
      }
      residualCount += vectors.length;
    }
    final p = fixture['policy'] as Map;
    final CenteredPolicy current = (
      kind: p['kind'] as String,
      residualFloor: (p['residualFloor'] as num).toDouble(),
      margin: (p['margin'] as num).toDouble(),
      minimumGroups: p['minimumGroups'] as int,
      minimumFraction: (p['minimumFraction'] as num).toDouble(),
      minimumRawAnchors: p['minimumRawAnchors'] as int,
      combine: p['combine'] as String,
    );
    for (final row in fixture['cases'] as List) {
      final r = matrix(row['raw']),
          c = matrix(row['rawCoarse']),
          rr = matrix(row['centered']),
          cc = matrix(row['centeredCoarse']);
      final ap = (row['a'] as List).cast<int>(), bp = (row['b'] as List).cast<int>();
      final result = centeredVeto(
        c.length,
        c.first.length,
        ap,
        bp,
        (i, j) => c[i][j],
        (i, j) => r[i][j],
        (i, j) => cc[i][j],
        (i, j) => rr[i][j],
        current,
      );
      final expected = row['expected'] as Map;
      check(!result.budgetExceeded, 'real case budget exceeded');
      for (final entry in values(result).entries) {
        check(
          expected[entry.key] == entry.value,
          'matrix $total ${entry.key}: ${entry.value} != ${expected[entry.key]}',
        );
      }
      check(BigInt.from(result.comparisons) <= result.requiredComparisons, 'real matrix budget');
      total++;
      comparisons += result.comparisons;
    }
  }
  print(
    'Centred-veto checks passed (240 transpose trials, residual balance and degeneracy, ties, budget).',
  );
  print(
    jsonEncode({
      'realMatrixComparisons': total,
      'scoreCalls': comparisons,
      'residualVectors': residualCount,
      'exactAgreement': true,
    }),
  );
}
