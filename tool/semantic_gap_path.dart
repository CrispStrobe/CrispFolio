/// Offline monotone many-to-many alignment with explicit free abstentions.
/// Neither the search nor its candidate guards receive editorial references.
library;

import 'dart:math' as math;
import 'dart:typed_data';

/// Half-open ranges of ordered source and target units.
typedef GapBlock = ({int from, int to, int start, int end});
typedef GapPath = ({
  List<GapBlock> blocks,
  double objective,
  int requiredStates,
  int candidateBlocks,
  int admissibleBlocks,
  bool budgetExceeded,
  bool ambiguous,
});

class _Top {
  _Top(this.limit);
  final int limit;
  final values = <(int, double)>[];

  void add(int i, double score) {
    var p = 0;
    while (p < values.length && values[p].$2 >= score) {
      p++;
    }
    if (p >= limit) return;
    values.insert(p, (i, score));
    if (values.length > limit) values.removeLast();
  }

  double? outside(int from, int to) {
    for (final (i, score) in values) {
      if (i < from || i >= to) return score;
    }
    return null;
  }
}

/// Reusable block reward and optional outside-competitor guard. Both path
/// solvers validate matrix shape, finite scores and budgets before creating
/// this scorer. It receives no labels and has no path or reference state.
class GapCandidateScorer {
  GapCandidateScorer(
    this.scores, {
    required this.maxGroup,
    required this.minimumScore,
    required this.extraUnitPenalty,
    required this.guarded,
    required this.outsideMargin,
  }) : _rowBest = Float64List(maxGroup),
       _colBest = Float64List(maxGroup) {
    final n = scores.length, m = scores.first.length;
    _rows = guarded ? List.generate(n, (_) => _Top(maxGroup + 1)) : <_Top>[];
    _cols = guarded ? List.generate(m, (_) => _Top(maxGroup + 1)) : <_Top>[];
    if (guarded) {
      for (var i = 0; i < n; i++) {
        for (var j = 0; j < m; j++) {
          _rows[i].add(j, scores[i][j]);
          _cols[j].add(i, scores[i][j]);
        }
      }
    }
  }
  final List<List<double>> scores;
  final int maxGroup;
  final double minimumScore, extraUnitPenalty, outsideMargin;
  final bool guarded;
  final Float64List _rowBest, _colBest;
  late final List<_Top> _rows, _cols;
  double? reward(GapBlock b) {
    final a = b.to - b.from, c = b.end - b.start;
    _rowBest.fillRange(0, a, double.negativeInfinity);
    _colBest.fillRange(0, c, double.negativeInfinity);
    for (var i = b.from; i < b.to; i++) {
      for (var j = b.start; j < b.end; j++) {
        final score = scores[i][j];
        if (score <= minimumScore) return null;
        _rowBest[i - b.from] = math.max(_rowBest[i - b.from], score);
        _colBest[j - b.start] = math.max(_colBest[j - b.start], score);
      }
    }
    if (guarded) {
      for (var i = b.from; i < b.to; i++) {
        final outside = _rows[i].outside(b.start, b.end);
        if (outside == null || _rowBest[i - b.from] - outside <= outsideMargin) return null;
      }
      for (var j = b.start; j < b.end; j++) {
        final outside = _cols[j].outside(b.from, b.to);
        if (outside == null || _colBest[j - b.start] - outside <= outsideMargin) return null;
      }
    }
    var excess = 0.0;
    for (var k = 0; k < a; k++) {
      excess += _rowBest[k] - minimumScore;
    }
    for (var k = 0; k < c; k++) {
      excess += _colBest[k] - minimumScore;
    }
    final value = excess / 2 - extraUnitPenalty * (a + c - 2);
    return value > 1e-12 ? value : null;
  }
}

/// Exact maximum-reward monotone path. A gap consumes one unit, costs zero,
/// and yields no link. Each matched rectangle consumes 1..[maxGroup] units
/// on each side. All of its constituent edges must clear the fixed score
/// floor. Reward is half the sum of directional best excess scores, less a
/// per-extra-unit penalty; this avoids rewarding the Cartesian edge count.
/// Optionally every unit also strictly prefers its block to all competitors
/// outside it. A top-(maxGroup+1) summary suffices for that exact guard.
/// Distinct optimal match sequences (within 1e-12) abstain; permutations of
/// identical gap-only moves do not count as distinct match sequences.
/// [maxStates] bounds the dynamic-programming grid; no partial-path fallback.
GapPath gapAwarePath(
  List<List<double>> scores, {
  int maxGroup = 2,
  double minimumScore = .02,
  double extraUnitPenalty = .015,
  bool guarded = true,
  double outsideMargin = 0,
  int maxStates = 1000000,
}) => _solveGapPath(
  scores,
  maxGroup: maxGroup,
  minimumScore: minimumScore,
  extraUnitPenalty: extraUnitPenalty,
  guarded: guarded,
  outsideMargin: outsideMargin,
  maxStates: maxStates,
);

GapPath _solveGapPath(
  List<List<double>> scores, {
  int maxGroup = 2,
  double minimumScore = .02,
  double extraUnitPenalty = .015,
  bool guarded = true,
  double outsideMargin = 0,
  int maxStates = 1000000,
  void Function(List<double>, List<double>, List<double>)? omissionEvidence,
}) {
  if (scores.isEmpty ||
      scores.first.isEmpty ||
      scores.any((r) => r.length != scores.first.length) ||
      maxGroup < 1 ||
      maxGroup > 3 ||
      maxStates < 1 ||
      !minimumScore.isFinite ||
      minimumScore < 0 ||
      !extraUnitPenalty.isFinite ||
      extraUnitPenalty < 0 ||
      !outsideMargin.isFinite ||
      outsideMargin < 0) {
    throw ArgumentError('Invalid path matrix or policy');
  }
  final n = scores.length, m = scores.first.length, width = m + 1;
  final states = (n + 1) * width;
  if (states > maxStates) {
    return (
      blocks: <GapBlock>[],
      objective: 0,
      requiredStates: states,
      candidateBlocks: 0,
      admissibleBlocks: 0,
      budgetExceeded: true,
      ambiguous: false,
    );
  }
  if (scores.any((r) => r.any((v) => !v.isFinite))) throw ArgumentError('Nonfinite similarity');
  final scoring = GapCandidateScorer(
    scores,
    maxGroup: maxGroup,
    minimumScore: minimumScore,
    extraUnitPenalty: extraUnitPenalty,
    guarded: guarded,
    outsideMargin: outsideMargin,
  );

  final best = Float64List(states)..fillRange(0, states, double.negativeInfinity);
  best[0] = 0;
  final signature = Int32List(states), ambiguous = Uint8List(states);
  final nodes = <({int previous, GapBlock block})>[];
  var candidates = 0, admissible = 0;
  const epsilon = 1e-12;
  for (var i = 0; i <= n; i++) {
    for (var j = 0; j <= m; j++) {
      if (i == 0 && j == 0) continue;
      final at = i * width + j;
      // Allocate a path node only for the winning matched transition at
      // this state. A matched transition ends here and is distinct from
      // every other transition, whereas gap paths may share a signature.
      GapBlock? winner;
      var winnerPrevious = 0;
      void consider(int previous, double gain, [GapBlock? block]) {
        final score = best[previous] + gain;
        if (score < best[at] - epsilon) return;
        final id = signature[previous];
        if (score > best[at] + epsilon) {
          best[at] = score;
          winner = block;
          winnerPrevious = id;
          ambiguous[at] = ambiguous[previous];
        } else {
          final differs =
              block != null ||
              winner != null ||
              winnerPrevious != id ||
              ambiguous[at] != 0 ||
              ambiguous[previous] != 0;
          if (score > best[at]) {
            best[at] = score;
            winner = block;
            winnerPrevious = id;
          }
          ambiguous[at] = differs ? 1 : 0;
        }
      }

      if (i > 0) consider(at - width, 0);
      if (j > 0) consider(at - 1, 0);
      for (var a = 1; a <= math.min(maxGroup, i); a++) {
        for (var b = 1; b <= math.min(maxGroup, j); b++) {
          final block = (from: i - a, to: i, start: j - b, end: j);
          candidates++;
          final gain = scoring.reward(block);
          if (gain != null) {
            admissible++;
            consider((i - a) * width + j - b, gain, block);
          }
        }
      }
      if (winner case final block?) {
        nodes.add((previous: winnerPrevious, block: block));
        signature[at] = nodes.length;
      } else {
        signature[at] = winnerPrevious;
      }
    }
  }
  final blocks = <GapBlock>[];
  if (ambiguous.last == 0) {
    var id = signature.last;
    while (id != 0) {
      final node = nodes[id - 1];
      blocks.add(node.block);
      id = node.previous;
    }
  }
  // Forced omissions use the very same admissible rectangles and rewards.
  // A path omitting source i must cross exactly one single-source-gap
  // transition (i,j)->(i+1,j). The best prefix and suffix therefore give
  // its exact optimum, without re-solving once per unit or re-scaling CSLS.
  if (omissionEvidence != null && ambiguous.last == 0) {
    final suffix = Float64List(states);
    for (var i = n; i >= 0; i--) {
      for (var j = m; j >= 0; j--) {
        final at = i * width + j;
        var value = 0.0;
        if (i < n) value = math.max(value, suffix[at + width]);
        if (j < m) value = math.max(value, suffix[at + 1]);
        for (var a = 1; a <= math.min(maxGroup, n - i); a++) {
          for (var b = 1; b <= math.min(maxGroup, m - j); b++) {
            final gain = scoring.reward((from: i, to: i + a, start: j, end: j + b));
            if (gain != null) {
              value = math.max(value, gain + suffix[(i + a) * width + j + b]);
            }
          }
        }
        suffix[at] = value;
      }
    }
    final sourceMargins = List<double>.filled(n, 0), targetMargins = List<double>.filled(m, 0);
    for (var i = 0; i < n; i++) {
      var alternative = 0.0;
      for (var j = 0; j <= m; j++) {
        final at = i * width + j;
        alternative = math.max(alternative, best[at] + suffix[at + width]);
      }
      sourceMargins[i] = math.max(0, best.last - alternative);
    }
    for (var j = 0; j < m; j++) {
      var alternative = 0.0;
      for (var i = 0; i <= n; i++) {
        final at = i * width + j;
        alternative = math.max(alternative, best[at] + suffix[at + 1]);
      }
      targetMargins[j] = math.max(0, best.last - alternative);
    }
    omissionEvidence(sourceMargins, targetMargins, [
      for (final block in blocks.reversed) scoring.reward(block)!,
    ]);
  }
  return (
    blocks: blocks.reversed.toList(),
    objective: best.last,
    requiredStates: states,
    candidateBlocks: candidates,
    admissibleBlocks: admissible,
    budgetExceeded: false,
    ambiguous: ambiguous.last != 0,
  );
}

/// Exact counterfactual evidence for the selected path. Margins quantify
/// objective loss if one unit is forced to be omitted; they are not
/// probabilities or independent gold. The suffix pass adds one score grid.
/// Ambiguous or over-budget paths have no evidence and remain abstentions.
class GapOmissionEvidence {
  GapOmissionEvidence._(this.path, this.sourceMargins, this.targetMargins, this._rewards);

  final GapPath path;
  final List<double> sourceMargins;
  final List<double> targetMargins;
  final List<double> _rewards;

  /// Drop the entire block if *any* member lacks the required evidence.
  /// Never project a surviving partial Cartesian rectangle or reoptimize.
  /// The returned objective is the sum of retained block rewards.
  GapPath filter(double minimumMargin) {
    if (!minimumMargin.isFinite || minimumMargin < 0) {
      throw ArgumentError('Invalid omission margin');
    }
    if (path.ambiguous || path.budgetExceeded) return path;
    final retained = <GapBlock>[];
    var objective = 0.0;
    for (final (k, block) in path.blocks.indexed) {
      if (sourceMargins.sublist(block.from, block.to).any((m) => m <= minimumMargin + 1e-12) ||
          targetMargins.sublist(block.start, block.end).any((m) => m <= minimumMargin + 1e-12)) {
        continue;
      }
      retained.add(block);
      objective += _rewards[k];
    }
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
}

GapOmissionEvidence gapOmissionEvidence(
  List<List<double>> scores, {
  int maxGroup = 2,
  double minimumScore = .02,
  double extraUnitPenalty = .015,
  bool guarded = true,
  double outsideMargin = 0,
  int maxStates = 1000000,
}) {
  var sources = <double>[], targets = <double>[], rewards = <double>[];
  final path = _solveGapPath(
    scores,
    maxGroup: maxGroup,
    minimumScore: minimumScore,
    extraUnitPenalty: extraUnitPenalty,
    guarded: guarded,
    outsideMargin: outsideMargin,
    maxStates: maxStates,
    omissionEvidence: (a, b, c) {
      sources = a;
      targets = b;
      rewards = c;
    },
  );
  return GapOmissionEvidence._(
    path,
    List.unmodifiable(sources),
    List.unmodifiable(targets),
    List.unmodifiable(rewards),
  );
}

/// Gold membership edges are only assembled after the label-free path.
Map<String, Object> gapPathMetrics(
  List<({String text, Set<String> refs})> source,
  List<({String text, Set<String> refs})> target,
  GapPath path,
) {
  final gold = <(int, int)>{
    for (final (i, a) in source.indexed)
      for (final (j, b) in target.indexed)
        if (a.refs.intersection(b.refs).isNotEmpty) (i, j),
  };
  final edges = <(int, int)>{};
  var from = 0, to = 0;
  for (final b in path.blocks) {
    if (b.from < from ||
        b.start < to ||
        b.from >= b.to ||
        b.start >= b.end ||
        b.to > source.length ||
        b.end > target.length) {
      throw ArgumentError('Invalid path block');
    }
    for (var i = b.from; i < b.to; i++) {
      for (var j = b.start; j < b.end; j++) {
        edges.add((i, j));
      }
    }
    from = b.to;
    to = b.end;
  }
  final correct = gold.intersection(edges).length;
  final sourceGold = gold.map((e) => e.$1).toSet(), targetGold = gold.map((e) => e.$2).toSet();
  final sourceMatched = edges.map((e) => e.$1).toSet(),
      targetMatched = edges.map((e) => e.$2).toSet();
  return {
    'goldEdges': gold.length,
    'acceptedEdges': edges.length,
    'correctEdges': correct,
    'falseEdges': edges.length - correct,
    'precision': edges.isEmpty ? 0.0 : correct / edges.length,
    'recall': gold.isEmpty ? 0.0 : correct / gold.length,
    'absentSourceEdges': edges.where((e) => !sourceGold.contains(e.$1)).length,
    'absentTargetEdges': edges.where((e) => !targetGold.contains(e.$2)).length,
    'sourceUnitsAbstained': source.length - sourceMatched.length,
    'targetUnitsAbstained': target.length - targetMatched.length,
    'blocks': path.blocks.length,
    'multiUnitBlocks': path.blocks.where((b) => b.to - b.from > 1 || b.end - b.start > 1).length,
    'objective': path.objective,
    'requiredStates': path.requiredStates,
    'candidateBlocks': path.candidateBlocks,
    'admissibleBlocks': path.admissibleBlocks,
    'budgetExceeded': path.budgetExceeded,
    'ambiguous': path.ambiguous,
  };
}
