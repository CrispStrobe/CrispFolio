import 'package:test/test.dart';

import '../../../tool/semantic_gap_path.dart';
import '../../../tool/semantic_gap_window_support.dart';
import '../../../tool/benchmark_gap_window_support.dart'
    show grid, summarize, readPolicy, policyJson;

void main() {
  test('coverage uses the worst directional member, not the strongest window', () {
    const source = [
      ['a', 'b'],
      ['c'],
    ];
    const target = [
      ['x'],
      ['y'],
    ];
    const block = (from: 0, to: 2, start: 0, end: 2);
    double similarity(String a, String b) =>
        const {('a', 'x'), ('b', 'x'), ('c', 'y')}.contains((a, b)) ? .9 : .2;
    expect(minimumBlockWindowCoverage(source, target, block, similarity, .8), 1);
    expect(minimumBlockWindowCoverage(source, target, block, similarity, .91), 0);
    double missing(String a, String b) => a == 'c' ? .2 : similarity(a, b);
    expect(minimumBlockWindowCoverage(source, target, block, missing, .8), 0);
    expect(
      minimumBlockWindowCoverage(
        [
          ['a', 'b', 'c'],
        ],
        [
          ['x', 'y'],
        ],
        (from: 0, to: 1, start: 0, end: 1),
        similarity,
        .8,
      ),
      1,
    );
    double oneWeak(String a, String b) => a == 'b' ? .2 : similarity(a, b);
    expect(minimumBlockWindowCoverage(source, target, block, oneWeak, .8), .5);
    expect(minimumBlockWindowCoverage(target, source, block, (a, b) => oneWeak(b, a), .8), .5);
  });
  test('outside-window contrast distinguishes strong ties from independent support', () {
    const source = [
          ['a'],
          ['b'],
        ],
        target = [
          ['x'],
          ['y'],
        ];
    const block = (from: 0, to: 1, start: 0, end: 1);
    double tied(String a, String b) => .9;
    expect(minimumBlockWindowCoverage(source, target, block, tied, .8), 1);
    expect(minimumBlockWindowCoverage(source, target, block, tied, .8, minimumContrast: 0), 0);
    double preferred(String a, String b) => a == 'a' && b == 'x' ? .9 : .8;
    expect(
      minimumBlockWindowCoverage(source, target, block, preferred, .8, minimumContrast: .05),
      1,
    );
    expect(
      minimumBlockWindowCoverage(source, target, block, preferred, .8, minimumContrast: .11),
      0,
    );
    expect(
      minimumBlockWindowCoverage(
        [
          ['a'],
        ],
        [
          ['x'],
        ],
        block,
        preferred,
        .8,
        minimumContrast: 0,
      ),
      0,
    );
  });
  test('one-to-many retains full valid rectangle or abstains without reoptimization', () {
    final matrix = [
      [.8, .7],
    ];
    final path = gapAwarePath(matrix, guarded: false);
    final scorer = GapCandidateScorer(
      matrix,
      maxGroup: 2,
      minimumScore: .02,
      extraUnitPenalty: .015,
      guarded: false,
      outsideMargin: 0,
    );
    expect(path.blocks, [(from: 0, to: 1, start: 0, end: 2)]);
    final retained = filterGapWindowSupport(
      path,
      [
        ['a', 'b'],
      ],
      [
        ['x'],
        ['y'],
      ],
      (a, b) => a == 'a' && b == 'x' || a == 'b' && b == 'y' ? .9 : .2,
      scorer,
      floor: .8,
      coverage: 1,
    );
    expect(retained.blocks, path.blocks);
    expect(retained.objective, closeTo(path.objective, 1e-12));
    final rejected = filterGapWindowSupport(
      path,
      [
        ['a', 'b'],
      ],
      [
        ['x'],
        ['y'],
      ],
      (a, b) => b == 'y' ? .2 : .9,
      scorer,
      floor: .8,
      coverage: .5,
    );
    expect(rejected.blocks, isEmpty);
    expect(rejected.objective, 0);
  });
  test('invalid windows/thresholds fail closed and budget remains abstention', () {
    const block = (from: 0, to: 1, start: 0, end: 1);
    expect(
      () => minimumBlockWindowCoverage(
        [[]],
        [
          ['x'],
        ],
        block,
        (a, b) => .8,
        .5,
      ),
      throwsArgumentError,
    );
    expect(
      () => minimumBlockWindowCoverage(
        [
          ['a'],
        ],
        [
          ['x'],
        ],
        block,
        (a, b) => double.nan,
        .5,
      ),
      throwsArgumentError,
    );
    final matrix = [
      [.9],
    ];
    final path = gapAwarePath(matrix, maxStates: 1);
    final scorer = GapCandidateScorer(
      matrix,
      maxGroup: 2,
      minimumScore: .02,
      extraUnitPenalty: .015,
      guarded: false,
      outsideMargin: 0,
    );
    expect(
      filterGapWindowSupport(
        path,
        [
          ['a'],
        ],
        [
          ['x'],
        ],
        (a, b) => throw StateError('no scoring'),
        scorer,
        floor: .8,
        coverage: 1,
      ),
      path,
    );
    expect(
      () => filterGapWindowSupport(
        path,
        [
          ['a'],
        ],
        [
          ['x'],
        ],
        (a, b) => .9,
        scorer,
        floor: .8,
        coverage: 0,
      ),
      throwsArgumentError,
    );
  });
  test('frozen grid and gate refuse no-overlap false links and sparse coverage', () {
    expect(grid(), hasLength(72));
    expect(grid().toSet(), hasLength(72));
    expect(grid(refined: true).toSet(), hasLength(168));
    for (final p in grid(refined: true)) {
      expect(readPolicy(policyJson(p), refined: true), p);
    }
    for (final p in grid()) {
      expect(readPolicy(policyJson(p)), p);
    }
    expect(() => readPolicy({'cosine': .95, 'coverage': .5, 'margin': 0}), throwsArgumentError);
    Map<String, Object> row(int gold, int correct, int accepted, {int absent = 0}) => {
      'goldEdges': gold,
      'correctEdges': correct,
      'acceptedEdges': accepted,
      'absentSourceEdges': absent,
      'absentTargetEdges': 0,
      'ambiguous': false,
      'budgetExceeded': false,
    };
    expect(summarize([row(10, 4, 4), row(0, 0, 0)])['eligible'], isTrue);
    expect(summarize([row(10, 3, 3), row(0, 0, 0)])['eligible'], isFalse);
    expect(summarize([row(10, 4, 4), row(0, 0, 1, absent: 1)])['eligible'], isFalse);
    expect(summarize([row(10, 10, 10), row(1, 0, 0)])['eligible'], isFalse);
  });
}
