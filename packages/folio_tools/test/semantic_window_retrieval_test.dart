import 'package:test/test.dart';

import '../../../tool/semantic_window_retrieval.dart';

WindowUnit unit(String ref, [String? second]) => (text: ref, refs: {ref, ?second});

void main() {
  test('fixed windows retain short text and cover every word without reference labels', () {
    expect(overlappingWordWindows('a b c', width: 4, stride: 2), ['a b c']);
    expect(overlappingWordWindows('a b c d e f g', width: 4, stride: 2), [
      'a b c d',
      'c d e f',
      'e f g',
    ]);
    expect(() => overlappingWordWindows('a', width: 1, stride: 2), throwsArgumentError);
    expect(() => overlappingWordWindows('   '), throwsArgumentError);
  });

  test('balanced score penalizes unmatched windows in either direction', () {
    expect(
      balancedWindowScore([
        [.9],
      ]),
      .9,
    );
    final score = balancedWindowScore([
      [1, .1],
      [.2, .3],
    ]);
    expect(score, closeTo((.65 + .65) / 2, 1e-12));
    expect(
      balancedWindowScore([
        [1, .1],
      ]),
      closeTo(.775, 1e-12),
    );
    expect(
      () => balancedWindowScore([
        [.1],
        [],
      ]),
      throwsArgumentError,
    );
  });

  test('top rank ties at the cutoff abstain rather than selecting by order', () {
    expect(strictTop([.8, .8, .1], 1), isEmpty);
    expect(strictTop([.8, .8, .1], 2), {0, 1});
    expect(strictTop([.8, .1, .1], 2), isEmpty);
  });

  test('unequal boundaries track both reference edges, omissions and partial units', () {
    final source = [unit('a'), unit('b'), unit('c'), unit('d')];
    final target = [unit('a', 'b'), unit('c'), unit('e')];
    final matrix = [
      [.99, .1, .01],
      [.95, .15, .02],
      [.1, .99, .05],
      [.01, .05, .99],
    ];
    final report = windowRetrievalMetrics(source, target, matrix, csls: false);
    final one = report['reciprocalTopOne'] as Map;
    final two = report['reciprocalTopTwo'] as Map;
    expect(one['goldEdges'], 3);
    expect(one['correctEdges'], 2);
    expect(one['absentSourceEdges'], 1);
    expect(one['absentTargetEdges'], 1);
    expect(two['correctEdges'], 3);
    expect(two['falseEdges'], greaterThan(0));
    final partial = windowRetrievalMetrics(
      [source[0], source[2], source[3]],
      target,
      [matrix[0], matrix[2], matrix[3]],
      csls: false,
    );
    expect(partial['partialTargetUnits'], 1);
    expect((partial['reverseTopOne'] as Map)['absentQueries'], 1);
    expect((partial['reciprocalTopOne'] as Map)['goldEdges'], 2);
  });
}
