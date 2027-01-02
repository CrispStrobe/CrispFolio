/// Absolute, bidirectional window support for an already proposed block.
/// Offline diagnostics: no labels, address evidence or reader defaults.
library;

import 'dart:math' as math;

import 'semantic_gap_path.dart';

typedef WindowSimilarity = double Function(String, String);

/// The worst fraction of windows with an absolute-cosine match over every
/// member of a rectangle. A merged block can draw support from its whole
/// opposite side, but cannot hide an unsupported member by averaging.
double minimumBlockWindowCoverage(
  List<List<String>> source,
  List<List<String>> target,
  GapBlock block,
  WindowSimilarity similarity,
  double floor, {
  double? minimumContrast,
}) {
  if ((minimumContrast != null && (!minimumContrast.isFinite || minimumContrast < 0)) ||
      !floor.isFinite ||
      floor < -1 ||
      floor > 1 ||
      block.from < 0 ||
      block.to > source.length ||
      block.from >= block.to ||
      block.start < 0 ||
      block.end > target.length ||
      block.start >= block.end) {
    throw ArgumentError('Invalid block support input');
  }
  final a = source.sublist(block.from, block.to);
  final b = target.sublist(block.start, block.end);
  if ([...a, ...b].any((u) => u.isEmpty)) throw ArgumentError('Empty window unit');
  final sourceWindows = a.expand((u) => u).toList();
  final targetWindows = b.expand((u) => u).toList();
  // Visit each pair once. Multiple overlapping windows are evidence, not
  // independent trials; this fraction is not a calibrated probability.
  final forward = List<double>.filled(sourceWindows.length, -double.infinity);
  final reverse = List<double>.filled(targetWindows.length, -double.infinity);
  for (var i = 0; i < sourceWindows.length; i++) {
    for (var j = 0; j < targetWindows.length; j++) {
      final score = similarity(sourceWindows[i], targetWindows[j]);
      if (!score.isFinite) throw ArgumentError('Nonfinite window similarity');
      forward[i] = math.max(forward[i], score);
      reverse[j] = math.max(reverse[j], score);
    }
  }
  // Absolute similarity can be high even for unrelated passages. For the
  // optional contrastive diagnostic, retain per-window outside competitors
  // from the supplied excerpt only, with strict ties abstaining.
  List<double>? forwardOutside, reverseOutside;
  if (minimumContrast != null) {
    final outsideSource = [
      for (var i = 0; i < source.length; i++)
        if (i < block.from || i >= block.to) ...source[i],
    ];
    final outsideTarget = [
      for (var j = 0; j < target.length; j++)
        if (j < block.start || j >= block.end) ...target[j],
    ];
    if (outsideSource.isEmpty || outsideTarget.isEmpty) return 0;
    double best(Iterable<double> scores) {
      var maximum = -double.infinity;
      for (final value in scores) {
        if (!value.isFinite) throw ArgumentError('Nonfinite outside-window similarity');
        maximum = math.max(maximum, value);
      }
      return maximum;
    }

    forwardOutside = [
      for (final x in sourceWindows) best(outsideTarget.map((y) => similarity(x, y))),
    ];
    reverseOutside = [
      for (final y in targetWindows) best(outsideSource.map((x) => similarity(x, y))),
    ];
  }
  double minimum(List<List<String>> units, List<double> maxima, List<double>? outside) {
    var start = 0, coverage = 1.0;
    for (final u in units) {
      final end = start + u.length;
      var covered = 0;
      for (var i = start; i < end; i++) {
        if (maxima[i] >= floor && (outside == null || maxima[i] - outside[i] > minimumContrast!)) {
          covered++;
        }
      }
      coverage = math.min(coverage, covered / u.length);
      start = end;
    }
    return coverage;
  }

  return math.min(minimum(a, forward, forwardOutside), minimum(b, reverse, reverseOutside));
}

/// Apply a frozen support threshold to complete proposed rectangles, without
/// reoptimization or invention of a partial correspondence. The same
/// candidate scorer supplies the retained objective.
GapPath filterGapWindowSupport(
  GapPath path,
  List<List<String>> source,
  List<List<String>> target,
  WindowSimilarity similarity,
  GapCandidateScorer scorer, {
  required double floor,
  required double coverage,
  double? minimumContrast,
}) {
  if ((minimumContrast != null && (!minimumContrast.isFinite || minimumContrast < 0)) ||
      !coverage.isFinite ||
      coverage <= 0 ||
      coverage > 1 ||
      !floor.isFinite ||
      floor < -1 ||
      floor > 1) {
    throw ArgumentError('Invalid support threshold');
  }
  if (path.ambiguous || path.budgetExceeded) return path;
  final retained = [
    for (final block in path.blocks)
      if (minimumBlockWindowCoverage(
            source,
            target,
            block,
            similarity,
            floor,
            minimumContrast: minimumContrast,
          ) >=
          coverage)
        block,
  ];
  final objective = retained.fold(0.0, (v, block) {
    final reward = scorer.reward(block);
    if (reward == null) throw StateError('Incompatible block scorer');
    return v + reward;
  });
  return (
    blocks: retained,
    objective: objective,
    requiredStates: path.requiredStates,
    candidateBlocks: path.candidateBlocks,
    admissibleBlocks: path.admissibleBlocks,
    budgetExceeded: false,
    ambiguous: false,
  );
}
