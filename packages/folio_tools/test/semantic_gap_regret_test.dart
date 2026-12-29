import 'package:test/test.dart';

import '../../../tool/semantic_gap_regret.dart';
import '../../../tool/semantic_gap_path_eval.dart';
import '../../../tool/semantic_window_retrieval.dart';

WindowUnit unit(String ref, [String? second]) => (text: ref, refs: {ref, ?second});

void main() {
  test('explicit gaps leave low-evidence units unmapped in both directions', () {
    final path = gapAwareRegretPath(
      [
        [.8, .03],
        [.06, .04],
        [.04, .8],
      ],
      floor: .1,
      mergePenalty: .02,
    );
    expect(gapEdges(path), {(0, 0), (2, 1)});
    expect(path.forced.length, 2);
    expect(path.optimalPaths, BigInt.one);
  });

  test('whole unequal moves require support for every unit', () {
    final oneToTwo = gapAwareRegretPath(
      [
        [.8, .7],
      ],
      floor: .1,
      mergePenalty: .02,
    );
    final twoToOne = gapAwareRegretPath(
      [
        [.8],
        [.7],
      ],
      floor: .1,
      mergePenalty: .02,
    );
    expect(oneToTwo.forced, [(from: 0, to: 1, start: 0, end: 2)]);
    expect(twoToOne.forced, [(from: 0, to: 2, start: 0, end: 1)]);
    final weak = gapAwareRegretPath(
      [
        [.8, .04],
      ],
      floor: .1,
      mergePenalty: .02,
    );
    expect(gapEdges(weak), {(0, 0)});
    final expensive = gapAwareRegretPath(
      [
        [.8, .7],
      ],
      floor: .1,
      mergePenalty: 1,
    );
    expect(gapEdges(expensive), {(0, 0)});
  });

  test('ambiguity abstains, even when a separate move is forced', () {
    final result = gapAwareRegretPath(
      [
        [.9, .01, .01],
        [.01, .6, .6],
      ],
      floor: .1,
      mergePenalty: 1,
    );
    expect(gapEdges(result), {(0, 0)});
    expect(result.optimalPaths, BigInt.two);
    expect(result.optimalMatchedMoves, 3);
    final noEvidence = gapAwareRegretPath(
      [
        [0, 0],
        [0, 0],
      ],
      floor: 0,
      mergePenalty: 0,
    );
    expect(noEvidence.forced, isEmpty);
    expect(noEvidence.optimalScore, 0);
    expect(noEvidence.optimalPaths, BigInt.from(6));
  });

  test('transpose is symmetric and never crosses section order', () {
    final matrix = [
      [.7, .01, .01, .01],
      [.01, .72, .62, .01],
      [.01, .01, .01, .81],
    ];
    final path = gapAwareRegretPath(matrix, floor: .1, mergePenalty: .02);
    final reverse = gapAwareRegretPath(
      [
        for (var j = 0; j < matrix.first.length; j++) [for (final row in matrix) row[j]],
      ],
      floor: .1,
      mergePenalty: .02,
    );
    expect(gapEdges(path), {(0, 0), (1, 1), (1, 2), (2, 3)});
    expect(gapEdges(reverse).map((e) => (e.$2, e.$1)).toSet(), gapEdges(path));
    expect(reverse.optimalScore, path.optimalScore);
  });

  test('diagonal-cut regret equals exhaustive forbidden-move path loss', () {
    final matrices = [
      [
        [.8, .03],
        [.06, .04],
        [.04, .8],
      ],
      [
        [.7, .1, .2],
        [.1, .72, .62],
      ],
      [
        [.9, .01, .01],
        [.01, .6, .6],
      ],
    ];
    for (final matrix in matrices) {
      final n = matrix.length, m = matrix.first.length;
      const floor = .08, penalty = .02;
      final paths = <({int score, Set<GapMove> moves})>[];
      void enumerate(int i, int j, int score, Set<GapMove> moves) {
        if (i == n && j == m) {
          paths.add((score: score, moves: moves));
          return;
        }
        if (i < n) enumerate(i + 1, j, score, moves);
        if (j < m) enumerate(i, j + 1, score, moves);
        for (final (a, b) in [(1, 1), (1, 2), (2, 1)]) {
          if (i + a > n || j + b > m) continue;
          // Enumerate each legal transition independently of the DP.
          final scores = [
            for (var x = i; x < i + a; x++) (matrix[x].sublist(j, j + b)..sort()).last,
            for (var y = j; y < j + b; y++)
              ([for (var x = i; x < i + a; x++) matrix[x][y]]..sort()).last,
          ];
          if (scores.any((s) => s <= floor)) continue;
          final value =
              ((scores.fold(0.0, (v, s) => v + s - floor) / 2 - (a + b - 2) * penalty) * 1000000)
                  .round();
          if (value <= 0) continue;
          enumerate(i + a, j + b, score + value, {
            ...moves,
            (from: i, to: i + a, start: j, end: j + b),
          });
        }
      }

      enumerate(0, 0, 0, {});
      final optimum = (paths.map((p) => p.score).toList()..sort()).last;
      final optimal = paths.where((p) => p.score == optimum).toList();
      final forced = optimal.first.moves
          .where((m) => optimal.every((p) => p.moves.contains(m)))
          .toSet();
      final result = gapAwareRegretPath(matrix, floor: floor, mergePenalty: penalty);
      expect(result.optimalScore, optimum);
      expect(result.optimalPaths, BigInt.from(optimal.length));
      expect(result.forced.toSet(), forced);
      for (final move in forced) {
        final alternative =
            (paths.where((p) => !p.moves.contains(move)).map((p) => p.score).toList()..sort()).last;
        expect(result.regretMicrounits[move], optimum - alternative);
      }
      expect(retainedGapMoves(result, minimumRegret: 100), isEmpty);
    }
  });

  test('malformed inputs and overlarge matrices fail closed', () {
    final bad = <List<List<double>>>[
      <List<double>>[],
      [
        [double.nan],
      ],
      [
        [.1],
        [],
      ],
    ];
    for (final m in bad) {
      expect(() => gapAwareRegretPath(m, floor: .1, mergePenalty: .1), throwsArgumentError);
    }
    expect(
      () => gapAwareRegretPath(
        [
          [.5, .5],
          [.5, .5],
        ],
        floor: 0,
        mergePenalty: 0,
        maxCells: 8,
      ),
      throwsArgumentError,
    );
  });

  test('development calibration refuses high precision that hides absent units', () {
    final source = [unit('a'), unit('b'), unit('c')];
    final target = [unit('a'), unit('c')];
    final scores = [
      [.8, .01],
      [.89, .9],
      [.01, .8],
    ];
    final scenario = (
      name: 'omitted',
      source: source,
      target: target,
      scores: {'full': scores, 'local': scores},
    );
    final bad = evaluateGapPolicy(scenario, (
      method: 'local',
      floor: .02,
      mergePenalty: 0.0,
      minimumRegret: 0.0,
    ));
    expect(bad['absentSourceAccepted'], 1);
    expect(summarizeGapPolicy([bad])['qualifies'], false);
    // Here the false source has strong evidence. The fixed grid cannot
    // meet the omission constraint without sacrificing the true unit.
    expect(selectGapPolicy([scenario]).selected, isNull);
  });
}
