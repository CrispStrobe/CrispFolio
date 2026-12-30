/// Research-only pair-centred veto; no reader integration or default change.
library;

import 'dart:math' as math;

import 'package:folio_core/src/semantic_csls.dart';

import 'semantic_multiscale_veto.dart';

typedef CenteredPolicy = ({
  String kind,
  double residualFloor,
  double margin,
  int minimumGroups,
  double minimumFraction,
  int minimumRawAnchors,
  String combine,
});

typedef CenteredResult = ({
  bool passed,
  bool priorPassed,
  int rawAnchors,
  int residualGroups,
  double residualFraction,
  int residualPairs,
  bool rescued,
  bool vetoedPrior,
  bool budgetExceeded,
  BigInt requiredComparisons,
  BigInt requiredSummaryCells,
  int comparisons,
});

const frozenMultiscale = (
  fineRawFloor: .72,
  fineMargin: .01,
  minimumFineGroups: 2,
  minimumFineFraction: .5,
  minimumCoarseAnchors: 2,
  legacyRequiresFine: false,
);

/// Center each window against the mean of equally weighted parent means.
/// Parent membership need not be consecutive. Zero residuals remain zero.
/// The allocation limit counts the output and parent summaries, not bytes.
List<List<double>> centeredResiduals(
  List<List<double>> vectors,
  List<int> parents,
  int parentCount, {
  int maxValues = 2000000,
}) {
  if (vectors.isEmpty ||
      vectors.length != parents.length ||
      parentCount < 1 ||
      parentCount > vectors.length ||
      vectors.first.isEmpty ||
      maxValues < 0) {
    throw ArgumentError('Invalid residual input');
  }
  final d = vectors.first.length;
  final need =
      (BigInt.from(vectors.length) + BigInt.from(parentCount) + BigInt.two) * BigInt.from(d) +
      BigInt.from(parentCount);
  if (need > BigInt.from(maxValues)) throw StateError('Residual budget exceeded');
  final sums = List.generate(parentCount, (_) => List.filled(d, 0.0));
  final counts = List.filled(parentCount, 0);
  for (var i = 0; i < vectors.length; i++) {
    final p = parents[i], v = vectors[i];
    if (p < 0 || p >= parentCount || v.length != d) {
      throw ArgumentError('Invalid residual parent/dimension');
    }
    counts[p]++;
    for (var j = 0; j < d; j++) {
      if (!v[j].isFinite) throw ArgumentError('Nonfinite input');
      sums[p][j] += v[j];
    }
  }
  final center = List.filled(d, 0.0);
  for (var p = 0; p < parentCount; p++) {
    if (counts[p] == 0) throw ArgumentError('Missing parent group');
    for (var j = 0; j < d; j++) {
      center[j] += sums[p][j] / counts[p] / parentCount;
    }
  }
  return vectors.map((v) {
    final r = List.generate(d, (j) => v[j] - center[j]);
    final norm = math.sqrt(r.fold<double>(0, (a, x) => a + x * x));
    if (!norm.isFinite) throw ArgumentError('Nonfinite residual');
    if (norm <= 1e-10) return List.filled(d, 0.0);
    return [for (final x in r) x / norm];
  }).toList();
}

/// Exact callback-based four-scale gate. No dense cross matrices are needed
/// by this wrapper. Its budget counts score callbacks (including coarse
/// aggregate callbacks), not the dot products inside those callbacks.
/// A preflight failure emits no partial decision or similarity calls.
CenteredResult centeredVeto(
  int sourceCount,
  int targetCount,
  List<int> sourceParents,
  List<int> targetParents,
  double Function(int, int) rawCoarse,
  double Function(int, int) rawFine,
  double Function(int, int) residualCoarse,
  double Function(int, int) residualFine,
  CenteredPolicy policy, {
  int neighbors = 10,
  int maxComparisons = 20000000,
  int maxSummaryCells = 2000000,
}) {
  final sn = sourceParents.length, tn = targetParents.length;
  if (sourceCount < 1 ||
      targetCount < 1 ||
      sn < sourceCount ||
      tn < targetCount ||
      [sourceCount, targetCount, sn, tn].any((n) => n > 0x7fffffff) ||
      neighbors < 1 ||
      maxComparisons < 0 ||
      maxSummaryCells < 0 ||
      !const ['coarse', 'fine', 'corroborated'].contains(policy.kind) ||
      !const ['replace', 'rescue'].contains(policy.combine) ||
      !policy.residualFloor.isFinite ||
      policy.residualFloor <= 0 ||
      policy.residualFloor > 1 ||
      !policy.margin.isFinite ||
      policy.margin < 0 ||
      policy.minimumGroups < 2 ||
      !policy.minimumFraction.isFinite ||
      policy.minimumFraction <= 0 ||
      policy.minimumFraction > 1 ||
      policy.minimumRawAnchors < 0) {
    throw ArgumentError('Invalid centred veto inputs');
  }
  BigInt calls(int n, int m) => math.min(n, m) < 2
      ? BigInt.zero
      : BigInt.two * BigInt.from(n) * BigInt.from(m) + BigInt.from(math.min(n, m));
  BigInt cells(int n, int m) =>
      BigInt.from(n) * BigInt.from(math.min(neighbors, m) + 4) +
      BigInt.from(m) * BigInt.from(math.min(neighbors, n) + 4);
  final required = sourceCount < 2 || targetCount < 2
      ? BigInt.zero
      : BigInt.two * (calls(sourceCount, targetCount) + calls(sn, tn));
  final perScale =
      cells(sourceCount, targetCount) +
      cells(sn, tn) +
      BigInt.from(6) * BigInt.from(math.min(sourceCount, targetCount)) +
      BigInt.from(10) * BigInt.from(math.min(sn, tn)) +
      BigInt.from(2) * (BigInt.from(sourceCount) + BigInt.from(targetCount));
  final summary = BigInt.two * perScale;
  CenteredResult empty(bool budget) => (
    passed: false,
    priorPassed: false,
    rawAnchors: 0,
    residualGroups: 0,
    residualFraction: 0,
    residualPairs: 0,
    rescued: false,
    vetoedPrior: false,
    budgetExceeded: budget,
    requiredComparisons: required,
    requiredSummaryCells: summary,
    comparisons: 0,
  );
  if (required > BigInt.from(maxComparisons) || summary > BigInt.from(maxSummaryCells)) {
    return empty(true);
  }
  final prior = multiscaleVeto(
    sourceCount,
    targetCount,
    sourceParents,
    targetParents,
    rawCoarse,
    rawFine,
    frozenMultiscale,
    neighbors: neighbors,
    maxComparisons: maxComparisons,
    maxSummaryCells: maxSummaryCells,
  );
  if (prior.budgetExceeded) return empty(true);
  if (sourceCount < 2 || targetCount < 2) return empty(false);
  var compared = prior.comparisons;
  final coarse = reciprocalCsls(
    sourceCount,
    targetCount,
    residualCoarse,
    neighbors: neighbors,
    maxComparisons: maxComparisons,
    maxSummaryCells: maxSummaryCells,
  );
  final fine = reciprocalCsls(
    sn,
    tn,
    residualFine,
    neighbors: neighbors,
    maxComparisons: maxComparisons,
    maxSummaryCells: maxSummaryCells,
  );
  compared += coarse.comparisons + fine.comparisons;
  bool supported(CslsLink link, double value) {
    if (!value.isFinite) throw ArgumentError('Nonfinite residual score');
    return value >= policy.residualFloor &&
        link.sourceMargin > policy.margin &&
        link.targetMargin > policy.margin;
  }

  final coarsePairs = <(int, int)>{}, finePairs = <(int, int)>{};
  for (final link in coarse.links) {
    compared++;
    if (supported(link, residualCoarse(link.source, link.target))) {
      coarsePairs.add((link.source, link.target));
    }
  }
  for (final link in fine.links) {
    compared++;
    if (supported(link, residualFine(link.source, link.target))) {
      finePairs.add((sourceParents[link.source], targetParents[link.target]));
    }
  }
  final pairs = switch (policy.kind) {
    'coarse' => coarsePairs,
    'fine' => finePairs,
    _ => finePairs.intersection(coarsePairs),
  };
  final a = pairs.map((e) => e.$1).toSet().length, b = pairs.map((e) => e.$2).toSet().length;
  final groups = math.min(a, b), fraction = math.min(a / sourceCount, b / targetCount);
  final positive =
      groups >= policy.minimumGroups &&
      fraction >= policy.minimumFraction &&
      prior.coarseAnchors >= policy.minimumRawAnchors;
  final passed = positive || (policy.combine == 'rescue' && prior.passed);
  return (
    passed: passed,
    priorPassed: prior.passed,
    rawAnchors: prior.coarseAnchors,
    residualGroups: groups,
    residualFraction: fraction,
    residualPairs: pairs.length,
    rescued: passed && !prior.passed,
    vetoedPrior: prior.passed && !passed,
    budgetExceeded: false,
    requiredComparisons: required,
    requiredSummaryCells: summary,
    comparisons: compared,
  );
}
