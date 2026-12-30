/// Standalone Dart regression suite; no Flutter/pub dependencies.
library;

import 'dart:math' as math;
import 'dart:convert';
import 'dart:io';

import 'semantic_excerpt_veto.dart';

void check(bool value, String message) {
  if (!value) throw StateError(message);
}

void main(List<String> args) {
  const policy = (
    rawFloor: .82,
    margin: .01,
    minimumAnchors: 2,
    minimumFraction: .5,
  );
  final scores = [
    [.9, .4, .4],
    [.4, .85, .4],
    [.4, .4, .8],
  ];
  var calls = 0;
  double similarity(int i, int j) {
    calls++;
    return scores[i][j];
  }

  final pass = excerptVeto(3, 3, similarity, policy, maxComparisons: 21);
  check(
    pass.passed && pass.links.length == 3 && pass.supportedAnchors == 2,
    'Pass failed',
  );
  check(
    pass.comparisons == calls && calls == 21,
    'Wrong comparison accounting',
  );
  calls = 0;
  final budget = excerptVeto(3, 3, similarity, policy, maxComparisons: 20);
  check(
    budget.budgetExceeded && !budget.passed && calls == 0,
    'Preflight must fail closed',
  );
  final memory = excerptVeto(3, 3, similarity, policy, maxSummaryCells: 1);
  check(memory.budgetExceeded && calls == 0, 'Memory budget must fail closed');
  final one = excerptVeto(1, 3, similarity, policy);
  check(
    !one.passed && calls == 0 && !one.budgetExceeded,
    'Singleton must abstain',
  );
  final strict = excerptVeto(3, 3, similarity, (
    rawFloor: .82,
    margin: .01,
    minimumAnchors: 3,
    minimumFraction: .5,
  ));
  check(
    !strict.passed && strict.links.isEmpty && strict.supportedAnchors == 2,
    'Failed gate leaked links',
  );
  final tied = excerptVeto(3, 3, (_, _) => .9, policy);
  check(
    !tied.passed && tied.links.isEmpty && tied.supportedAnchors == 0,
    'Tie leaked votes',
  );

  // Permutations and transposes preserve evidence and support, regardless
  // of whether the gate passes. Replay 80 deterministic matrix trials.
  final random = math.Random(61);
  for (var trial = 0; trial < 80; trial++) {
    final n = 2 + random.nextInt(8), m = 2 + random.nextInt(8);
    final raw = List.generate(
      n,
      (_) => List.generate(m, (_) => random.nextInt(100) / 100),
    );
    final left = List.generate(n, (i) => i)..shuffle(random);
    final right = List.generate(m, (i) => i)..shuffle(random);
    final a = excerptVeto(n, m, (i, j) => raw[i][j], policy);
    final b = excerptVeto(m, n, (j, i) => raw[i][j], policy);
    final c = excerptVeto(n, m, (i, j) => raw[left[i]][right[j]], policy);
    check(
      a.supportedAnchors == b.supportedAnchors &&
          a.supportedAnchors == c.supportedAnchors,
      'Evidence support changed under permutation',
    );
    check(
      a.passed == b.passed && a.passed == c.passed,
      'Gate changed under permutation',
    );
    check(
      a.links
          .map((x) => (x.source, x.target))
          .toSet()
          .containsAll(b.links.map((x) => (x.target, x.source))),
      'Transpose changed passing links',
    );
  }
  print(
    'Excerpt-veto checks passed (80 permutations and transposes, budgets, ties, veto).',
  );
  if (args.isNotEmpty) {
    final fixture = jsonDecode(File(args.single).readAsStringSync()) as Map;
    final p = fixture['policy'] as Map;
    final frozen = (
      rawFloor: (p['rawFloor'] as num).toDouble(),
      margin: (p['margin'] as num).toDouble(),
      minimumAnchors: p['minimumAnchors'] as int,
      minimumFraction: (p['minimumFraction'] as num).toDouble(),
    );
    final rows = fixture['cases'] as List;
    var comparisons = 0;
    for (final (index, row) in rows.indexed) {
      final matrix = (row['matrix'] as List)
          .map((r) => (r as List).map((v) => (v as num).toDouble()).toList())
          .toList();
      final result = excerptVeto(
        matrix.length,
        matrix.first.length,
        (i, j) => matrix[i][j],
        frozen,
      );
      final expected = row['expected'] as Map;
      final links = (row['links'] as List)
          .map((x) => (x[0] as int, x[1] as int))
          .toSet();
      check(
        !result.budgetExceeded &&
            result.passed == expected['passed'] &&
            result.supportedAnchors == expected['supportedAnchors'] &&
            (result.anchorFraction - (expected['anchorFraction'] as num))
                    .abs() <
                1e-12,
        'Python/Dart evidence mismatch at $index',
      );
      final got = result.links.map((x) => (x.source, x.target)).toSet();
      check(
        got.length == links.length && got.containsAll(links),
        'Python/Dart links mismatch at $index',
      );
      comparisons += result.comparisons;
    }
    print(
      jsonEncode({
        'realMatrixComparisons': rows.length,
        'scoreCalls': comparisons,
        'exactAgreement': true,
      }),
    );
  }
}
