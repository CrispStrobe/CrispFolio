import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

import '../../../tool/semantic_retrieval_eval.dart';

void main() {
  test('duplicate references build one query with multiple correct candidates', () {
    const gold = [
      GoldSentence(ref: '1', source: 'a  b', target: 'x', sure: {}),
      GoldSentence(ref: '2', source: 'a b', target: 'y', sure: {}),
      GoldSentence(ref: '3', source: 'c', target: 'z', sure: {}),
    ];
    final queries = retrievalQueries(gold);
    expect(queries.length, 2);
    expect(queries.first.answers, {'x', 'y'});
    expect(retrievalQueries(gold, reverse: true).length, 3);
    final scores = rankReferences(
      queries,
      (a, b) => a == 'a b' && b != 'z' || a == 'c' && b == 'z' ? 1 : 0,
    );
    expect(scores.map((r) => r.rank), [1, 1]);
    expect(scores.first.correct, isTrue);
    expect(scores.first.margin, 0);
    expect(retrievalMetrics(scores, margin: 0)['accepted'], 1);
  });

  test('incorrect ties have pessimistic rank and are not accepted', () {
    final rows = rankReferences([
      (text: 'a', answers: {'x'}),
      (text: 'b', answers: {'y'}),
    ], (_, _) => 1);
    expect(rows.map((r) => r.rank), [2, 2]);
    expect(rows.every((r) => !r.correct && r.margin == 0), isTrue);
    expect(retrievalMetrics(rows, margin: 0)['accepted'], 0);
    expect(
      () => rankReferences([
        (text: 'a', answers: {'x'}),
      ], (_, _) => 1),
      throwsArgumentError,
    );
  });

  test('non-pilot subset retains ranks against pilot distractors', () {
    final queries = [
      (text: 'a', answers: {'x'}),
      (text: 'b', answers: {'y'}),
      (text: 'c', answers: {'z'}),
    ];
    final ranks = rankReferences(
      queries,
      (a, b) => a == 'b' && b == 'x'
          ? 2
          : b == 'y'
          ? 1
          : 0,
    );
    final held = nonPilotResults(queries, ranks, [
      (text: 'a', answers: {'other-reference-to-same-query'}),
    ]);
    expect(held.length, 2);
    expect(held.first.rank, 2);
    expect(held.first.correct, isFalse);
    expect(() => nonPilotResults(queries, ranks.take(1).toList(), []), throwsArgumentError);
  });

  test('margin gate uses minimum development coverage and never labels test data', () {
    final dev = [
      for (var i = 0; i < 10; i++) (correct: true, rank: 1, margin: .05),
      for (var i = 0; i < 3; i++) (correct: false, rank: 2, margin: .01),
    ];
    expect(chooseSemanticMargin(dev), .01);
    expect(chooseSemanticMargin(dev.take(7).toList()), isNull);
    expect(retrievalMetrics([(correct: false, rank: 2, margin: .05)], margin: .01)['precision'], 0);
  });
}
