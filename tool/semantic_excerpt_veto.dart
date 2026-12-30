/// Experimental whole-excerpt veto over bounded exact reciprocal CSLS.
/// No reference addresses, order evidence or production default settings.
library;

import 'dart:math' as math;

import '../packages/folio_core/lib/src/semantic_csls.dart';

typedef ExcerptVetoPolicy = ({
  double rawFloor,
  double margin,
  int minimumAnchors,
  double minimumFraction,
});

typedef ExcerptVetoResult = ({
  List<CslsLink> links,
  int supportedAnchors,
  double anchorFraction,
  bool passed,
  bool budgetExceeded,
  BigInt requiredComparisons,
  int comparisons,
});

/// Conservatively budgets two exhaustive similarity passes and at most one
/// additional raw score for each reciprocal anchor. A veto returns all
/// surviving baseline links or none; it never creates or edits an edge.
/// This is research tooling, not an assertion of passage non-overlap.
ExcerptVetoResult excerptVeto(
  int sourceCount,
  int targetCount,
  double Function(int source, int target) similarity,
  ExcerptVetoPolicy policy, {
  int neighbors = 10,
  int maxComparisons = 20000000,
  int maxSummaryCells = 2000000,
}) {
  if (sourceCount < 1 ||
      targetCount < 1 ||
      sourceCount > 0x7fffffff ||
      targetCount > 0x7fffffff ||
      neighbors < 1 ||
      maxComparisons < 0 ||
      maxSummaryCells < 0 ||
      !policy.rawFloor.isFinite ||
      policy.rawFloor < 0 ||
      policy.rawFloor > 1 ||
      !policy.margin.isFinite ||
      policy.margin < 0 ||
      policy.minimumAnchors < 1 ||
      !policy.minimumFraction.isFinite ||
      policy.minimumFraction <= 0 ||
      policy.minimumFraction > 1) {
    throw ArgumentError('Invalid excerpt-veto inputs');
  }
  final small = math.min(sourceCount, targetCount);
  // A single unit has no runner-up on one side, as in the offline diagnostic.
  final required = small < 2
      ? BigInt.zero
      : BigInt.two * BigInt.from(sourceCount) * BigInt.from(targetCount) +
            BigInt.from(small);
  ExcerptVetoResult abstain({required bool budget}) => (
    links: const [],
    supportedAnchors: 0,
    anchorFraction: 0,
    passed: false,
    budgetExceeded: budget,
    requiredComparisons: required,
    comparisons: 0,
  );
  if (small < 2) return abstain(budget: false);
  if (required > BigInt.from(maxComparisons)) return abstain(budget: true);
  final reciprocal = reciprocalCsls(
    sourceCount,
    targetCount,
    similarity,
    neighbors: neighbors,
    maxComparisons: maxComparisons - small,
    maxSummaryCells: maxSummaryCells,
  );
  if (reciprocal.budgetExceeded) return abstain(budget: true);
  var votes = 0, calls = reciprocal.comparisons;
  for (final link in reciprocal.links) {
    // All margins must be strict. The raw floor is inclusive. Recompute
    // raw score instead of retaining a dense matrix or changing CslsLink.
    final raw = similarity(link.source, link.target);
    calls++;
    if (!raw.isFinite) throw ArgumentError('Nonfinite anchor similarity');
    if (raw >= policy.rawFloor &&
        link.sourceMargin > policy.margin &&
        link.targetMargin > policy.margin) {
      votes++;
    }
  }
  final fraction = votes / small;
  final passed =
      votes >= policy.minimumAnchors && fraction >= policy.minimumFraction;
  return (
    links: passed ? reciprocal.links : const [],
    supportedAnchors: votes,
    anchorFraction: fraction,
    passed: passed,
    budgetExceeded: false,
    requiredComparisons: required,
    comparisons: calls,
  );
}
