/// Research-only two-scale excerpt comparability with explicit resource budgets.
library;

import 'dart:math' as math;

import '../packages/folio_core/lib/src/semantic_csls.dart';

typedef MultiscalePolicy = ({
  double fineRawFloor,
  double fineMargin,
  int minimumFineGroups,
  double minimumFineFraction,
  int minimumCoarseAnchors,
  bool legacyRequiresFine,
});

typedef MultiscaleResult = ({
  bool passed,
  bool legacyPassed,
  int coarseAnchors,
  int fineGroups,
  double fineFraction,
  int finePairs,
  bool rescueAccepted,
  bool budgetExceeded,
  BigInt requiredComparisons,
  BigInt requiredSummaryCells,
  int comparisons,
  List<CslsLink> links,
});

/// [sourceParents] and [targetParents] map each fine window to a coarse
/// unit. All coarse IDs must be represented. Neither unit ordering nor
/// passage addresses enter the decision. Repeated parent cells vote once.
///
/// Both exhaustive passes and anchor-score rereads are preflighted before
/// any similarity callback. A budget violation returns no partial result.
MultiscaleResult multiscaleVeto(
  int sourceCount,
  int targetCount,
  List<int> sourceParents,
  List<int> targetParents,
  double Function(int, int) coarseSimilarity,
  double Function(int, int) fineSimilarity,
  MultiscalePolicy policy, {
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
      !policy.fineRawFloor.isFinite ||
      policy.fineRawFloor < 0 ||
      policy.fineRawFloor > 1 ||
      !policy.fineMargin.isFinite ||
      policy.fineMargin < 0 ||
      policy.minimumFineGroups < 2 ||
      !policy.minimumFineFraction.isFinite ||
      policy.minimumFineFraction <= 0 ||
      policy.minimumFineFraction > 1 ||
      policy.minimumCoarseAnchors < 1) {
    throw ArgumentError('Invalid multiscale input');
  }
  BigInt calls(int n, int m) => math.min(n, m) < 2
      ? BigInt.zero
      : BigInt.two * BigInt.from(n) * BigInt.from(m) +
            BigInt.from(math.min(n, m));
  BigInt cells(int n, int m) =>
      BigInt.from(n) * BigInt.from(math.min(neighbors, m) + 4) +
      BigInt.from(m) * BigInt.from(math.min(neighbors, n) + 4);
  final required = sourceCount < 2 || targetCount < 2
      ? BigInt.zero
      : calls(sourceCount, targetCount) + calls(sn, tn);
  // Conservative cell count: both CSLS summaries, coarse/fine links,
  // parent membership validation and the deduplicated fine parent pairs.
  // This is a count of scalar summary entries, not an exact byte budget.
  final summary =
      cells(sourceCount, targetCount) +
      cells(sn, tn) +
      BigInt.from(6) * BigInt.from(math.min(sourceCount, targetCount)) +
      BigInt.from(10) * BigInt.from(math.min(sn, tn)) +
      BigInt.from(2) * (BigInt.from(sourceCount) + BigInt.from(targetCount));
  MultiscaleResult empty({required bool budget}) => (
    passed: false,
    legacyPassed: false,
    coarseAnchors: 0,
    fineGroups: 0,
    fineFraction: 0,
    finePairs: 0,
    rescueAccepted: false,
    budgetExceeded: budget,
    requiredComparisons: required,
    requiredSummaryCells: summary,
    comparisons: 0,
    links: const [],
  );
  if (required > BigInt.from(maxComparisons) ||
      summary > BigInt.from(maxSummaryCells)) {
    return empty(budget: true);
  }
  void validate(List<int> parents, int n) {
    final seen = <int>{};
    for (final p in parents) {
      if (p < 0 || p >= n) throw ArgumentError('Invalid parent ID');
      seen.add(p);
    }
    if (seen.length != n) throw ArgumentError('Missing parent group');
  }

  validate(sourceParents, sourceCount);
  validate(targetParents, targetCount);
  if (sourceCount < 2 || targetCount < 2) return empty(budget: false);

  final coarse = reciprocalCsls(
    sourceCount,
    targetCount,
    coarseSimilarity,
    neighbors: neighbors,
    maxComparisons: maxComparisons,
    maxSummaryCells: maxSummaryCells,
  );
  var compared = coarse.comparisons, count = 0;
  bool supported(CslsLink link, double raw, double floor, double margin) {
    if (!raw.isFinite) throw ArgumentError('Nonfinite anchor score');
    return raw >= floor &&
        link.sourceMargin > margin &&
        link.targetMargin > margin;
  }

  for (final link in coarse.links) {
    compared++;
    if (supported(link, coarseSimilarity(link.source, link.target), 0, .005)) {
      count++;
    }
  }
  final small = math.min(sourceCount, targetCount);
  final legacy = count >= 3 && count / small >= .1;
  final fine = reciprocalCsls(
    sn,
    tn,
    fineSimilarity,
    neighbors: neighbors,
    maxComparisons: maxComparisons,
    maxSummaryCells: maxSummaryCells,
  );
  compared += fine.comparisons;
  final pairs = <(int, int)>{}, sa = <int>{}, sb = <int>{};
  for (final link in fine.links) {
    compared++;
    if (supported(
      link,
      fineSimilarity(link.source, link.target),
      policy.fineRawFloor,
      policy.fineMargin,
    )) {
      final a = sourceParents[link.source], b = targetParents[link.target];
      pairs.add((a, b));
      sa.add(a);
      sb.add(b);
    }
  }
  final groups = math.min(sa.length, sb.length);
  final fraction = math.min(sa.length / sourceCount, sb.length / targetCount);
  final votes =
      groups >= policy.minimumFineGroups &&
      fraction >= policy.minimumFineFraction;
  final pass =
      (legacy && (votes || !policy.legacyRequiresFine)) ||
      (count >= policy.minimumCoarseAnchors && votes);
  return (
    passed: pass,
    legacyPassed: legacy,
    coarseAnchors: count,
    fineGroups: groups,
    fineFraction: fraction,
    finePairs: pairs.length,
    rescueAccepted: pass && !legacy,
    budgetExceeded: false,
    requiredComparisons: required,
    requiredSummaryCells: summary,
    comparisons: compared,
    links: pass ? coarse.links : const [],
  );
}
