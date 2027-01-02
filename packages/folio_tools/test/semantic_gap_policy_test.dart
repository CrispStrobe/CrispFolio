import 'package:test/test.dart';

import '../../../tool/semantic_gap_policy.dart';

void main() {
  test('development selection rejects false links to absent units', () {
    final source = [
      for (final id in ['a', 'b', 'c']) (text: id, refs: {id}),
    ];
    final target = source.sublist(0, 2);
    final scores = [
      [.8, -.2],
      [-.2, .8],
      [-.2, .025],
    ];
    final selection = selectGapPolicy([
      (name: 'omission', source: source, target: target, scores: scores),
    ]);
    final candidates = selection['candidates'] as List<Map<String, Object>>;
    expect(candidates, hasLength(30));
    expect(
      candidates.any((c) => c['eligible'] == false && (c['absentDirectionalEdges'] as int) > 0),
      isTrue,
    );
    final chosen = readGapPolicy(selection['chosen']);
    expect(chosen, isNotNull);
    final chosenResult = candidates.singleWhere((c) => readGapPolicy(c['policy']) == chosen);
    expect(chosenResult['absentDirectionalEdges'], 0);
    expect(chosenResult['eligible'], isTrue);
    expect(chosenResult['correctEdges'], 2);
  });

  test('no eligible path fails closed; only frozen grid is accepted', () {
    final units = [
      (text: 'a', refs: {'a'}),
    ];
    expect(
      selectGapPolicy([
        (
          name: 'negative',
          source: units,
          target: units,
          scores: [
            [-.1],
          ],
        ),
      ])['chosen'],
      isNull,
    );
    expect(
      () => readGapPolicy({'minimumScore': .013, 'extraUnitPenalty': .015, 'guarded': true}),
      throwsArgumentError,
    );
  });
}
