/// Shared offline comparison of extraction rules on identical encoded inputs.
library;

import 'dart:io';
import 'package:folio_tools/folio_tools.dart' hide Sentence;
import 'package:folio_translate/folio_translate.dart';
import 'benchmark_xlwa.dart' as xlwa;

/// Only exact registered local GGUFs are accepted. E5 uses contextual token
/// vectors from the final layer, not pooled sentence embeddings; this is an
/// experimental extraction comparison, not a new reader model capability.
enum BenchmarkEncoder {
  awesomeAlign(
    'awesome-align',
    'cstr/awesome-align-co-GGUF',
    xlwa.modelRevision,
    xlwa.modelBytes,
    xlwa.modelSha,
    'BSD-3-Clause',
  ),
  dragoman(
    'dragoman',
    'open-greek/dragoman',
    'd99cc149eb0ca45ab5f6fd7ab715acaa4efe816f',
    270501184,
    '71a2699b4e617430e9c535f31526fc86d68fdef9ef1f7b021b40f22389b1af6b',
    'CC-BY-4.0',
  ),
  e5Small(
    'e5-small',
    'cstr/multilingual-e5-small-GGUF',
    '178420da727e544c2689e89b6648b205ad176eda',
    131624960,
    '0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8',
    'MIT',
  );

  const BenchmarkEncoder(
    this.id,
    this.repository,
    this.revision,
    this.bytes,
    this.sha,
    this.licence,
  );
  final String id, repository, revision, sha, licence;
  final int bytes;

  WordMatcher load(String path) => WordMatcher.ofFile(xlwa.checked(path, bytes, sha));

  /// Strip one optional trailing encoder flag before the existing positional
  /// arguments are interpreted. Preserve the previous default and CLI shapes.
  static ({BenchmarkEncoder encoder, List<String> positional}) parse(List<String> args) {
    final positional = args.toList();
    var encoder = awesomeAlign;
    if (positional.isNotEmpty && positional.last.startsWith('--encoder=')) {
      final id = positional.removeLast().substring('--encoder='.length);
      encoder = values.firstWhere((e) => e.id == id, orElse: () => throw ArgumentError.value(id));
    }
    if (positional.any((arg) => arg.startsWith('--encoder'))) {
      throw ArgumentError('Pass one trailing --encoder flag');
    }
    return (encoder: encoder, positional: positional);
  }
}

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
