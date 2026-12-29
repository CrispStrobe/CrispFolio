/// Shared offline comparison of extraction rules on identical encoded inputs.
library;

import 'dart:io';
import 'package:folio_tools/folio_tools.dart' hide Sentence;
import 'package:folio_translate/folio_translate.dart';
import 'benchmark_xlwa.dart' as xlwa;

typedef MethodScores = Map<WordMatching, List<ScoredAlignmentRow>>;
final methods = WordMatching.values.toSet();

MethodScores score(WordMatcher model, List<GoldSentence> gold, String tag) {
  final out = {for (final method in methods) method: <ScoredAlignmentRow>[]};
  for (final (i, row) in gold.indexed) {
    final matrices = model
        .judgeMethods(xlwa.sentence(row.source), xlwa.sentence(row.target), methods)
        .last;
    if (matrices == null || matrices.length != methods.length) {
      throw StateError('Incomplete model result');
    }
    for (final method in methods) {
      out[method]!.add(ScoredAlignmentRow(row, matrices[method]!));
    }
    if ((i + 1) % 4 == 0 || i + 1 == gold.length) {
      stderr.writeln('$tag: ${i + 1}/${gold.length}');
    }
  }
  return out;
}

Map<String, Object?> evaluateModelMethods(
  WordMatcher model,
  String pair,
  List<GoldSentence> dev,
  List<GoldSentence> test,
) {
  verifyDisjointAlignmentSplits(dev, test);
  final d = score(model, dev, '$pair development');
  final devSweeps = {
    for (final method in methods)
      method: alignmentThresholdSweep(
        pair: pair,
        gold: dev,
        scored: d[method]!,
        thresholds: xlwa.thresholds,
      ),
  };
  final choices = {
    for (final method in methods)
      method: (
        minimumAer: chooseAlignmentThreshold(devSweeps[method]!, minPredictions: 30),
        precision80: chooseAlignmentThreshold(
          devSweeps[method]!,
          minPredictions: 30,
          minPrecision: .8,
        ),
      ),
  };
  final devOptions =
      [
        for (final method in methods)
          if (choices[method]!.minimumAer case final choice?) (method: method, choice: choice),
      ]..sort((a, b) {
        final aer = a.choice.score.aer.compareTo(b.choice.score.aer);
        if (aer != 0) return aer;
        final precision = b.choice.score.precision.compareTo(a.choice.score.precision);
        return precision == 0 ? a.method.index.compareTo(b.method.index) : precision;
      });
  final selected = devOptions.firstOrNull;
  final t = score(model, test, '$pair held-out test');
  return {
    'devMinAerMethod': selected?.method.name,
    'devMinAerThreshold': selected?.choice.threshold,
    'methods': [
      for (final method in methods)
        {
          'method': method.name,
          'developmentUnknownCells': d[method]!.fold<int>(0, (n, row) => n + row.unknownCells),
          'testUnknownCells': t[method]!.fold<int>(0, (n, row) => n + row.unknownCells),
          'development': [for (final r in devSweeps[method]!) xlwa.result(r)],
          'devMinAerThreshold': choices[method]!.minimumAer?.threshold,
          'devPrecision80Threshold': choices[method]!.precision80?.threshold,
          'test': [
            for (final r in alignmentThresholdSweep(
              pair: pair,
              gold: test,
              scored: t[method]!,
              thresholds: {
                .001,
                .1,
                if (choices[method]!.minimumAer case final choice?) choice.threshold,
                if (choices[method]!.precision80 case final choice?) choice.threshold,
              }.toList(),
            ))
              xlwa.result(r),
          ],
        },
    ],
  };
}
