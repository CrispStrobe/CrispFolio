import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'semantic_multiscale_veto.dart';

const policy = (
  fineRawFloor: .8,
  fineMargin: .005,
  minimumFineGroups: 2,
  minimumFineFraction: .5,
  minimumCoarseAnchors: 1,
  legacyRequiresFine: false,
);

void check(bool v, String message) {
  if (!v) throw StateError(message);
}

Map<String, Object> values(MultiscaleResult d) => {
  'passed': d.passed,
  'legacyPassed': d.legacyPassed,
  'coarseAnchors': d.coarseAnchors,
  'fineGroups': d.fineGroups,
  'fineFraction': d.fineFraction,
  'finePairs': d.finePairs,
  'rescueAccepted': d.rescueAccepted,
};

List<List<double>> matrix(Object? value) => (value as List)
    .map((r) => (r as List).map((x) => (x as num).toDouble()).toList())
    .toList();

List<List<double>> transpose(List<List<double>> x) =>
    List.generate(x.first.length, (j) => [for (final row in x) row[j]]);

void main(List<String> args) {
  final rng = Random(42);
  final a = [0, 0, 0, 1, 1, 2, 2], b = [0, 0, 0, 0, 1, 1, 2, 2, 2];
  for (var trial = 0; trial < 80; trial++) {
    final raw = List.generate(
      7,
      (_) => List.generate(9, (_) => .65 + rng.nextDouble() * .32),
    );
    final coarse = List.generate(
      3,
      (_) => List.generate(3, (_) => .65 + rng.nextDouble() * .32),
    );
    MultiscaleResult run(
      List<List<double>> x,
      List<List<double>> y,
      List<int> ap,
      List<int> bp,
    ) => multiscaleVeto(
      3,
      3,
      ap,
      bp,
      (i, j) => y[i][j],
      (i, j) => x[i][j],
      policy,
    );
    final d = run(raw, coarse, a, b);
    final t = run(transpose(raw), transpose(coarse), b, a);
    check(
      jsonEncode(values(d)) == jsonEncode(values(t)),
      'transpose invariant',
    );
    final p = List<int>.generate(7, (i) => i)..shuffle(rng);
    final q = List<int>.generate(9, (i) => i)..shuffle(rng);
    final perm = run(
      [
        for (final i in p) [for (final j in q) raw[i][j]],
      ],
      coarse,
      [for (final i in p) a[i]],
      [for (final j in q) b[j]],
    );
    check(
      jsonEncode(values(d)) == jsonEncode(values(perm)),
      'fine permutation invariant',
    );
    check(BigInt.from(d.comparisons) <= d.requiredComparisons, 'call budget');
    check(d.passed || d.links.isEmpty, 'abstention must clear links');
  }
  var calls = 0;
  double spy(int i, int j) {
    calls++;
    return 0;
  }

  for (final result in [
    multiscaleVeto(3, 3, a, b, spy, spy, policy, maxComparisons: 1),
    multiscaleVeto(3, 3, a, b, spy, spy, policy, maxSummaryCells: 1),
  ]) {
    check(
      result.budgetExceeded && !result.passed && calls == 0,
      'preflight budget',
    );
  }
  final singleton = multiscaleVeto(1, 3, [0, 0], b, spy, spy, policy);
  check(!singleton.passed && calls == 0, 'singleton abstains before scoring');
  final tied = multiscaleVeto(3, 3, a, b, (_, _) => 1, (_, _) => 1, policy);
  check(
    !tied.passed && tied.coarseAnchors == 0 && tied.fineGroups == 0,
    'ties abstain',
  );
  var invalid = false;
  try {
    multiscaleVeto(3, 3, [0, 0, 0], b, spy, spy, policy);
  } on ArgumentError {
    invalid = true;
  }
  check(invalid, 'missing group invalid');

  var count = 0, comparisons = 0;
  for (final path in args) {
    final fixture = jsonDecode(File(path).readAsStringSync()) as Map;
    final p = fixture['policy'] as Map;
    final MultiscalePolicy current = (
      fineRawFloor: (p['fineRawFloor'] as num).toDouble(),
      fineMargin: (p['fineMargin'] as num).toDouble(),
      minimumFineGroups: p['minimumFineGroups'] as int,
      minimumFineFraction: (p['minimumFineFraction'] as num).toDouble(),
      minimumCoarseAnchors: p['minimumCoarseAnchors'] as int,
      legacyRequiresFine: p['legacyRequiresFine'] as bool,
    );
    for (final row in fixture['cases'] as List) {
      final coarse = matrix(row['coarse']), raw = matrix(row['raw']);
      final ap = (row['a'] as List).cast<int>(),
          bp = (row['b'] as List).cast<int>();
      final d = multiscaleVeto(
        coarse.length,
        coarse.first.length,
        ap,
        bp,
        (i, j) => coarse[i][j],
        (i, j) => raw[i][j],
        current,
        maxComparisons: 20000000,
        maxSummaryCells: 2000000,
      );
      check(!d.budgetExceeded, 'unexpected real case budget exceeded');
      final expected = row['expected'] as Map;
      for (final entry in values(d).entries) {
        check(
          expected[entry.key] == entry.value,
          'matrix $count: ${entry.key}: ${entry.value} != ${expected[entry.key]}',
        );
      }
      check(
        BigInt.from(d.comparisons) <= d.requiredComparisons,
        'real matrix budget',
      );
      count++;
      comparisons += d.comparisons;
    }
  }
  print(
    'Multiscale checks passed (80 transposes and fine permutations, ties, budgets, singleton, invalid groups).',
  );
  print(
    jsonEncode({
      'realMatrixComparisons': count,
      'scoreCalls': comparisons,
      'exactAgreement': true,
    }),
  );
}
