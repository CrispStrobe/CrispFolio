/// Offline dense-equivalence verification. The local matrix file contains
/// numerical similarities only, not text or reference labels.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:folio_core/src/semantic_csls.dart';

void check(bool value, String message) {
  if (!value) throw StateError(message);
}

List<CslsLink> dense(List<List<double>> raw, int k, double margin) {
  final n = raw.length, m = raw.first.length;
  double mean(List<double> values) {
    final ordered = [...values]..sort((a, b) => b.compareTo(a));
    final top = ordered.take(k).toList();
    return top.fold(0.0, (a, b) => a + b) / top.length;
  }

  final a = raw.map(mean).toList();
  final b = [
    for (var j = 0; j < m; j++) mean([for (final row in raw) row[j]]),
  ];
  final scores = [
    for (var i = 0; i < n; i++) [for (var j = 0; j < m; j++) 2 * raw[i][j] - a[i] - b[j]],
  ];
  List<int> sorted(List<double> values) =>
      List.generate(values.length, (i) => i)..sort((i, j) => values[j].compareTo(values[i]));
  final rows = scores.map(sorted).toList();
  final cols = [
    for (var j = 0; j < m; j++) sorted([for (final row in scores) row[j]]),
  ];
  return [
    for (var i = 0; i < n; i++)
      if (cols[rows[i][0]][0] == i)
        if ((
              sourceMargin: scores[i][rows[i][0]] - scores[i][rows[i][1]],
              targetMargin: scores[i][rows[i][0]] - scores[cols[rows[i][0]][1]][rows[i][0]],
            )
            case final gaps when gaps.sourceMargin > margin && gaps.targetMargin > margin)
          (
            source: i,
            target: rows[i][0],
            score: scores[i][rows[i][0]],
            sourceMargin: gaps.sourceMargin,
            targetMargin: gaps.targetMargin,
          ),
  ];
}

void main(List<String> args) {
  final inputs = (jsonDecode(File(args.single).readAsStringSync()) as Map).cast<String, Object?>();
  final results = <String, Object>{};
  for (final entry in inputs.entries) {
    final raw = (entry.value as List)
        .map((row) => (row as List).map((v) => (v as num).toDouble()).toList())
        .toList();
    var comparisons = 0;
    for (final k in [1, 3, 10, 128]) {
      for (final margin in [0.0, .01, .05]) {
        final got = reciprocalCsls(
          raw.length,
          raw.first.length,
          (i, j) => raw[i][j],
          neighbors: k,
          minimumMargin: margin,
        );
        final expected = dense(raw, k, margin);
        check(
          !got.budgetExceeded && got.comparisons == 2 * raw.length * raw.first.length,
          'Wrong score-call total',
        );
        check(got.links.length == expected.length, 'Wrong link count: ${entry.key}');
        for (var i = 0; i < expected.length; i++) {
          check(got.links[i] == expected[i], 'Wrong link or score: ${entry.key}');
        }
        comparisons++;
      }
    }
    results[entry.key] = comparisons;
  }
  final ties = reciprocalCsls(2, 2, (_, _) => 1);
  check(ties.links.isEmpty, 'Ties must abstain');
  final budget = reciprocalCsls(
    100,
    100,
    (_, _) => throw StateError('callback invoked'),
    maxComparisons: 19999,
  );
  check(budget.budgetExceeded && budget.comparisons == 0, 'Budget not respected');
  final summary = reciprocalCsls(
    100,
    100,
    (_, _) => throw StateError('callback invoked'),
    maxSummaryCells: 2799,
  );
  check(summary.budgetExceeded && summary.comparisons == 0, 'Summary budget not respected');
  try {
    reciprocalCsls(2, 2, (_, _) => double.nan);
    throw StateError('Accepted non-finite score');
  } on ArgumentError {
    // Expected.
  }
  final rng = math.Random(20261229);
  final a = List.generate(2048, (_) => List.generate(16, (_) => rng.nextDouble() - .5));
  final b = List.generate(3072, (_) => List.generate(16, (_) => rng.nextDouble() - .5));
  double dot(int i, int j) {
    var sum = 0.0;
    for (var d = 0; d < 16; d++) {
      sum += a[i][d] * b[j][d];
    }
    return sum;
  }

  final watch = Stopwatch()..start();
  final scale = reciprocalCsls(a.length, b.length, dot);
  watch.stop();
  check(
    !scale.budgetExceeded && scale.comparisons == 2 * a.length * b.length,
    'Scale fixture did not complete',
  );
  print(
    jsonEncode({
      'denseEquivalenceCases': results,
      'tiesAndBudgetAndNonfinite': true,
      'scale': {
        'sourceUnits': a.length,
        'targetUnits': b.length,
        'dimension': 16,
        'scoreCalls': scale.comparisons,
        'summaryCellsUpperBound': scale.requiredSummaryCells.toInt(),
        'accepted': scale.links.length,
        'seconds': watch.elapsedMicroseconds / 1e6,
        'note': 'Synthetic dot-product scale fixture; not dense-equivalence or mobile latency.',
      },
    }),
  );
}
