/// Offline monotone alignment with explicit omissions and unequal groups.
/// The algorithm consumes only scores and positions, never reference IDs.
library;

import 'dart:math' as math;

typedef GapMove = ({int from, int to, int start, int end});
typedef GapPath = ({
  List<GapMove> forced,
  Map<GapMove, int> regretMicrounits,
  int optimalScore,
  int optimalMatchedMoves,
  BigInt optimalPaths,
});

const _scoreScale = 1000000;
const initialGapFloors = [0.0, .02, .04, .06, .08, .10, .12, .16, .20];
const initialGapMergePenalties = [0.0, .02, .05, .10];
// The original grid found no eligible policy on development alone. Refine
// the low-score interval before reading held-out scores; limits stay fixed.
const gapFloors = [
  0.0,
  .0025,
  .005,
  .0075,
  .01,
  .0125,
  .015,
  .0175,
  .02,
  .04,
  .06,
  .08,
  .10,
  .12,
  .16,
  .20,
];
const gapMergePenalties = [0.0, .005, .01, .015, .02, .05, .10];
const gapRegretThresholds = [0.0, .001, .0025, .005, .01, .02];

/// Global monotone path over 1:1, 1:2, 2:1 and single-side gap transitions.
/// Gaps cost zero, so a link must add positive evidence; every unit in a
/// multi-unit move must independently exceed the floor. No 2:2 rectangle
/// is manufactured. Scores are quantized for reproducible exact tie checks.
/// Report only moves forced in *all* optimal paths, even when gap ordering
/// or alternative alignments give an equally good path.
GapPath gapAwarePath(
  List<List<double>> matrix, {
  required double floor,
  required double mergePenalty,
  int maxCells = 100000,
}) {
  if (matrix.isEmpty ||
      matrix.first.isEmpty ||
      !floor.isFinite ||
      !mergePenalty.isFinite ||
      floor < 0 ||
      mergePenalty < 0 ||
      maxCells < 1 ||
      matrix.any((r) => r.length != matrix.first.length || r.any((v) => !v.isFinite))) {
    throw ArgumentError('Invalid gap-path input');
  }
  final n = matrix.length, m = matrix.first.length;
  if ((n + 1) * (m + 1) > maxCells) throw ArgumentError('Gap-path cell budget exceeded');
  int index(int i, int j) => i * (m + 1) + j;
  final cells = (n + 1) * (m + 1);

  Iterable<(int, int, int)> transitions(int i, int j) sync* {
    if (i < n) yield (i + 1, j, 0);
    if (j < m) yield (i, j + 1, 0);
    for (final (a, b) in [(1, 1), (1, 2), (2, 1)]) {
      if (i + a > n || j + b > m) continue;
      final evidence = [
        for (var x = i; x < i + a; x++) matrix[x].sublist(j, j + b).reduce(math.max),
        for (var y = j; y < j + b; y++)
          [for (var x = i; x < i + a; x++) matrix[x][y]].reduce(math.max),
      ];
      if (evidence.any((s) => s <= floor)) continue;
      final raw = evidence.fold(0.0, (v, s) => v + s - floor) / 2 - (a + b - 2) * mergePenalty;
      final score = (raw * _scoreScale).round();
      if (score > 0) yield (i + a, j + b, score);
    }
  }

  final forward = List<int>.filled(cells, -1), backward = List<int>.filled(cells, -1);
  final starts = List<BigInt>.filled(cells, BigInt.zero),
      ends = List<BigInt>.filled(cells, BigInt.zero);
  forward[0] = 0;
  starts[0] = BigInt.one;
  for (var i = 0; i <= n; i++) {
    for (var j = 0; j <= m; j++) {
      final at = index(i, j);
      for (final (x, y, score) in transitions(i, j)) {
        final next = index(x, y), value = forward[at] + score;
        if (value > forward[next]) {
          forward[next] = value;
          starts[next] = starts[at];
        } else if (value == forward[next]) {
          starts[next] += starts[at];
        }
      }
    }
  }
  backward.last = 0;
  ends.last = BigInt.one;
  for (var i = n; i >= 0; i--) {
    for (var j = m; j >= 0; j--) {
      final at = index(i, j);
      for (final (x, y, score) in transitions(i, j)) {
        final next = index(x, y), value = backward[next] + score;
        if (value > backward[at]) {
          backward[at] = value;
          ends[at] = ends[next];
        } else if (value == backward[at]) {
          ends[at] += ends[next];
        }
      }
    }
  }
  assert(forward.last == backward.first && starts.last == ends.first);
  final optimum = forward.last, paths = starts.last;
  final forced = <GapMove>[];
  // A path crosses each diagonal cut i+j=k exactly once. For a transition
  // beginning at (i,j), the best alternative path avoiding that transition
  // is the best *other* crossing of its start cut. Prefix/suffix optima
  // cannot include the forbidden transition. Track the best two distinct
  // crossings of every cut in one pass; no per-move rerun.
  final bestCross = List<int>.filled(n + m, -1);
  final secondCross = List<int>.filled(n + m, -1);
  final bestMove = List<GapMove?>.filled(n + m, null);
  var possible = 0;
  for (var i = 0; i <= n; i++) {
    for (var j = 0; j <= m; j++) {
      for (final (x, y, score) in transitions(i, j)) {
        final at = index(i, j), next = index(x, y);
        final global = forward[at] + score + backward[next];
        final move = (from: i, to: x, start: j, end: y);
        for (var k = i + j; k < x + y; k++) {
          if (global > bestCross[k]) {
            secondCross[k] = bestCross[k];
            bestCross[k] = global;
            bestMove[k] = move;
          } else if (global > secondCross[k]) {
            secondCross[k] = global;
          }
        }
        if (x == i || y == j || global != optimum) continue;
        possible++;
        if (starts[at] * ends[next] == paths) {
          forced.add(move);
        }
      }
    }
  }
  final regret = <GapMove, int>{};
  for (final move in forced) {
    final cut = move.from + move.start;
    if (bestMove[cut] != move ||
        bestCross[cut] != optimum ||
        secondCross[cut] < 0 ||
        secondCross[cut] >= optimum) {
      throw StateError('Inconsistent forced-move alternative');
    }
    regret[move] = optimum - secondCross[cut];
  }
  return (
    forced: forced,
    regretMicrounits: regret,
    optimalScore: optimum,
    optimalMatchedMoves: possible,
    optimalPaths: paths,
  );
}

List<GapMove> retainedGapMoves(GapPath path, {double minimumRegret = 0}) {
  if (!minimumRegret.isFinite || minimumRegret < 0) throw ArgumentError('Invalid regret threshold');
  final threshold = (minimumRegret * _scoreScale).ceil();
  return path.forced.where((m) => path.regretMicrounits[m]! >= threshold).toList();
}

Set<(int, int)> gapEdges(GapPath path, {double minimumRegret = 0}) => {
  for (final move in retainedGapMoves(path, minimumRegret: minimumRegret))
    for (var i = move.from; i < move.to; i++)
      for (var j = move.start; j < move.end; j++) (i, j),
};
