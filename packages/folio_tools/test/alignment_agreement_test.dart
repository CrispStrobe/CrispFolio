import 'dart:typed_data';

import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

import '../../../tool/alignment_agreement_eval.dart';
import '../../../tool/alignment_model_eval.dart';

void main() {
  test('benchmark encoder flags are explicit and preserve the original default', () {
    expect(BenchmarkEncoder.parse(['a', 'b']).encoder, BenchmarkEncoder.awesomeAlign);
    final parsed = BenchmarkEncoder.parse(['a', 'b', '--encoder=e5-small']);
    expect(parsed.encoder, BenchmarkEncoder.e5Small);
    expect(parsed.positional, ['a', 'b']);
    expect(parsed.encoder.sha.length, 64);
    expect(parsed.encoder.licence, 'MIT');
    expect(() => BenchmarkEncoder.parse(['--encoder=unknown']), throwsArgumentError);
    expect(
      () => BenchmarkEncoder.parse(['--encoder=e5-small', '--encoder=awesome-align']),
      throwsArgumentError,
    );
  });

  test('agreement keeps only the common original coordinates; union is separate', () {
    final a = [
      {(0, 0), (1, 1)},
      {(0, 1)},
    ];
    final b = [
      {(0, 0), (0, 1)},
      <(int, int)>{},
    ];
    expect(agree(a, b), [
      {(0, 0)},
      <(int, int)>{},
    ]);
    expect(agree(a, b, union: true), [
      {(0, 0), (0, 1), (1, 1)},
      {(0, 1)},
    ]);
    expect(() => agree(a, b.take(1).toList()), throwsArgumentError);
  });

  List<GoldSentence> gold(String split) => [
    for (var i = 0; i < 40; i++)
      GoldSentence(
        ref: '$split-$i',
        source: '$split-word$i alpha',
        target: '$split-target$i beta',
        sure: {(0, 0)},
      ),
  ];
  MethodScores matrices(List<GoldSentence> rows, Float32List Function(int) values) => {
    for (final m in WordMatching.values)
      m: [for (final (i, row) in rows.indexed) ScoredAlignmentRow(row, values(i))],
  };

  test('verified row identities and NaN abstention survive agreement', () {
    final rows = gold('dev');
    final scores = matrices(rows, (_) => Float32List.fromList([.9, double.nan, 0, 0]));
    const point = (method: WordMatching.inter, threshold: .7);
    expect(checkedLinks(rows, scores, point).first, {(0, 0)});
    expect(() => checkedLinks(gold('test'), scores, point), throwsArgumentError);
    expect(() => checkedLinks(rows.reversed.toList(), scores, point), throwsArgumentError);
  });

  test('development alone chooses precision gate, never held-out agreement', () {
    final dev = gold('dev'), test = gold('test');
    final correctDev = matrices(dev, (_) => Float32List.fromList([.9, 0, 0, 0]));
    final wrongTest = matrices(test, (_) => Float32List.fromList([0, .9, 0, 0]));
    final correctTest = matrices(test, (_) => Float32List.fromList([.9, 0, 0, 0]));
    final good = evaluateAgreement(
      pair: 'x-y',
      dev: dev,
      test: test,
      firstDev: correctDev,
      secondDev: correctDev,
      firstTest: wrongTest,
      secondTest: wrongTest,
    );
    expect(good['devPrecision80Intersection'], 'mutual-best');
    final options = good['options']! as List;
    expect(options.first['test']['intersection']['precision'], 0);
    final insufficient = matrices(dev, (i) => Float32List.fromList([i < 29 ? .9 : 0, 0, 0, 0]));
    final refused = evaluateAgreement(
      pair: 'x-y',
      dev: dev,
      test: test,
      firstDev: insufficient,
      secondDev: insufficient,
      firstTest: correctTest,
      secondTest: correctTest,
    );
    expect(refused['devPrecision80Intersection'], isNull);
  });
}
