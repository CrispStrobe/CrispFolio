import 'dart:math' as math;

import 'package:test/test.dart';

import '../../../tool/semantic_gap_path.dart';

void main() {
  const a = (from: 0, to: 1, start: 0, end: 1);
  test('explicit omission, merge and split with no fabricated fallback links', () {
    final path = gapAwarePath([
      [.8, -.2, -.2, -.2],
      [-.2, -.2, -.2, -.2], // omitted source
      [-.2, .8, -.2, -.2],
      [-.2, .8, -.2, -.2],
      [-.2, -.2, -.2, .8], // target 2 absent
    ]);
    expect(path.blocks, [
      a,
      (from: 2, to: 4, start: 1, end: 2),
      (from: 4, to: 5, start: 3, end: 4),
    ]);
    expect(path.ambiguous, isFalse);
    final transposed = gapAwarePath([
      [.8, -.2, -.2, -.2, -.2],
      [-.2, -.2, .8, .8, -.2],
      [-.2, -.2, -.2, -.2, -.2],
      [-.2, -.2, -.2, -.2, .8],
    ]);
    expect(transposed.blocks, [
      a,
      (from: 1, to: 2, start: 2, end: 4),
      (from: 3, to: 4, start: 4, end: 5),
    ]);
  });
  test('genuinely many-to-many block requires all internal edges supported', () {
    final p = gapAwarePath([
      [.8, .8, -.2],
      [.8, .8, -.2],
      [-.2, -.2, .8],
    ]);
    // Two diagonal links have the same maximum coverage reward but lower
    // penalty; their outside-block ties fail the strict guard.
    expect(p.blocks, [(from: 0, to: 2, start: 0, end: 2), (from: 2, to: 3, start: 2, end: 3)]);
    final broken = gapAwarePath([
      [.8, .8, -.2],
      [.8, -.2, -.2],
      [-.2, -.2, .8],
    ]);
    expect(broken.blocks, isNot(contains((from: 0, to: 2, start: 0, end: 2))));
  });
  test('strict score and outside guards; ambiguity abstains only for distinct paths', () {
    final gaps = gapAwarePath([
      [-.1, -.1],
      [-.1, -.1],
    ]);
    expect(gaps.blocks, isEmpty);
    expect(gaps.ambiguous, isFalse); // gap order is irrelevant
    final tied = gapAwarePath(
      [
        [.7, .7],
        [-.2, -.2],
      ],
      maxGroup: 1,
      guarded: false,
    );
    expect(tied.ambiguous, isTrue);
    expect(tied.blocks, isEmpty);
    expect(
      gapAwarePath([
        [.7, .7],
        [-.2, -.2],
      ], maxGroup: 1).blocks,
      isEmpty,
    );
    expect(
      gapAwarePath([
        [.02, -.1],
        [-.1, .02],
      ]).blocks,
      isEmpty,
    );
  });
  test('strict state budget and invalid parameters', () {
    final over = gapAwarePath([
      [.8, -.2],
      [-.2, .8],
    ], maxStates: 8);
    expect(over.requiredStates, 9);
    expect(over.candidateBlocks, 0);
    expect(over.budgetExceeded, isTrue);
    expect(over.blocks, isEmpty);
    expect(
      gapAwarePath([
        [.8, -.2],
        [-.2, .8],
      ], maxStates: 9).blocks,
      hasLength(2),
    );
    expect(
      () => gapAwarePath([
        [double.nan],
      ]),
      throwsArgumentError,
    );
    expect(
      () => gapAwarePath([
        [1],
        [1, 2],
      ]),
      throwsArgumentError,
    );
    expect(
      () => gapAwarePath([
        [1],
      ], maxGroup: 0),
      throwsArgumentError,
    );
  });
  test('dynamic program and bounded top summary match exhaustive tiny-grid paths', () {
    final random = math.Random(61);
    for (var trial = 0; trial < 30; trial++) {
      final x = [
        for (var i = 0; i < 3; i++) [for (var j = 0; j < 3; j++) random.nextInt(7) * .03],
      ];
      for (final guarded in [false, true]) {
        double? referenceReward(GapBlock b) {
          double row(int i) => x[i].sublist(b.start, b.end).reduce(math.max);
          double col(int j) => x.sublist(b.from, b.to).map((r) => r[j]).reduce(math.max);
          for (var i = b.from; i < b.to; i++) {
            for (var j = b.start; j < b.end; j++) {
              if (x[i][j] <= .02) return null;
            }
            if (guarded &&
                [
                  for (var j = 0; j < 3; j++)
                    if (j < b.start || j >= b.end) x[i][j],
                ].any((s) => s >= row(i))) {
              return null;
            }
          }
          if (guarded) {
            for (var j = b.start; j < b.end; j++) {
              if ([
                for (var i = 0; i < 3; i++)
                  if (i < b.from || i >= b.to) x[i][j],
              ].any((s) => s >= col(j))) {
                return null;
              }
            }
          }
          final sum = [
            for (var i = b.from; i < b.to; i++) row(i) - .02,
            for (var j = b.start; j < b.end; j++) col(j) - .02,
          ].fold(0.0, (a, b) => a + b);
          final value = sum / 2 - .015 * (b.to - b.from + b.end - b.start - 2);
          return value > 1e-12 ? value : null;
        }

        var optimum = -1.0;
        final withoutSource = List<double>.filled(3, 0), withoutTarget = List<double>.filled(3, 0);
        final solutions = <String>{};
        String key(List<GapBlock> b) =>
            b.map((x) => '${x.from}:${x.to}:${x.start}:${x.end}').join(',');
        void visit(int i, int j, double objective, List<GapBlock> blocks) {
          if (i == 3 && j == 3) {
            for (var k = 0; k < 3; k++) {
              if (!blocks.any((b) => b.from <= k && k < b.to)) {
                withoutSource[k] = math.max(withoutSource[k], objective);
              }
              if (!blocks.any((b) => b.start <= k && k < b.end)) {
                withoutTarget[k] = math.max(withoutTarget[k], objective);
              }
            }
            if (objective > optimum + 1e-12) {
              optimum = objective;
              solutions.clear();
            }
            if ((optimum - objective).abs() <= 1e-12) solutions.add(key(blocks));
            return;
          }
          if (i < 3) visit(i + 1, j, objective, blocks);
          if (j < 3) visit(i, j + 1, objective, blocks);
          for (var a = 1; a <= 2 && i + a <= 3; a++) {
            for (var c = 1; c <= 2 && j + c <= 3; c++) {
              final b = (from: i, to: i + a, start: j, end: j + c);
              final reward = referenceReward(b);
              if (reward != null) visit(i + a, j + c, objective + reward, [...blocks, b]);
            }
          }
        }

        visit(0, 0, 0, []);
        final p = gapAwarePath(x, guarded: guarded);
        final evidence = gapOmissionEvidence(x, guarded: guarded);
        expect(evidence.path.blocks, p.blocks);
        expect(evidence.path.objective, p.objective);
        expect(p.objective, closeTo(optimum, 1e-12), reason: 'trial $trial, guarded $guarded');
        expect(p.ambiguous, solutions.length > 1, reason: 'trial $trial, guarded $guarded');
        if (p.ambiguous) {
          expect(p.blocks, isEmpty);
        } else {
          expect(key(p.blocks), solutions.single);
          for (var k = 0; k < 3; k++) {
            expect(evidence.sourceMargins[k], closeTo(optimum - withoutSource[k], 1e-12));
            expect(evidence.targetMargins[k], closeTo(optimum - withoutTarget[k], 1e-12));
          }
          final filtered = evidence.filter(.03);
          expect(
            filtered.blocks,
            p.blocks
                .where(
                  (b) =>
                      evidence.sourceMargins.sublist(b.from, b.to).every((m) => m > .03 + 1e-12) &&
                      evidence.targetMargins.sublist(b.start, b.end).every((m) => m > .03 + 1e-12),
                )
                .toList(),
          );
          expect(
            filtered.objective,
            closeTo(filtered.blocks.fold<double>(0, (v, b) => v + referenceReward(b)!), 1e-12),
          );
        }
      }
    }
  });

  test('exact omission evidence drops a weak attached unit as a whole block', () {
    final x = [
      [.8, -.2, -.2],
      [-.2, .8, -.2],
      [-.2, .03, -.2],
    ];
    final e = gapOmissionEvidence(x, minimumScore: .01, extraUnitPenalty: .0025, guarded: false);
    expect(e.path.blocks, [a, (from: 1, to: 3, start: 1, end: 2)]);
    expect(e.sourceMargins[2], closeTo(.0075, 1e-12));
    expect(e.targetMargins[2], closeTo(0, 1e-12));
    expect(e.filter(.005).blocks, e.path.blocks);
    expect(e.filter(.01).blocks, [a]);
    expect(e.filter(.01).objective, closeTo(.79, 1e-12));
    expect(() => e.filter(double.nan), throwsArgumentError);
    expect(() => e.filter(-.01), throwsArgumentError);
    expect(() => e.sourceMargins[0] = 100, throwsUnsupportedError);
  });

  test('ambiguous and budget-exceeded paths stay fail-closed', () {
    final ambiguous = gapOmissionEvidence(
      [
        [.7, .7],
        [-.2, -.2],
      ],
      maxGroup: 1,
      guarded: false,
    );
    expect(ambiguous.path.ambiguous, isTrue);
    expect(ambiguous.sourceMargins, isEmpty);
    expect(ambiguous.filter(0).blocks, isEmpty);
    final over = gapOmissionEvidence([
      [.7, -.2],
      [-.2, .7],
    ], maxStates: 8);
    expect(over.path.budgetExceeded, isTrue);
    expect(over.targetMargins, isEmpty);
    expect(over.filter(0).blocks, isEmpty);
  });

  test('labels used only in evaluation, partial memberships are not dropped', () {
    final source = <({String text, Set<String> refs})>[
      (text: 'a', refs: {'1'}),
      (text: 'b', refs: {'2'}),
      (text: 'c', refs: {'3'}),
    ];
    final target = <({String text, Set<String> refs})>[
      (text: 'x', refs: {'1', '2'}),
      (text: 'y', refs: {'4'}),
    ];
    final p = gapAwarePath([
      [.8, -.2],
      [.8, -.2],
      [-.2, -.2],
    ]);
    final metrics = gapPathMetrics(source, target, p);
    expect(metrics['goldEdges'], 2);
    expect(metrics['correctEdges'], 2);
    expect(metrics['falseEdges'], 0);
    expect(metrics['sourceUnitsAbstained'], 1);
    expect(metrics['targetUnitsAbstained'], 1);
  });
}
