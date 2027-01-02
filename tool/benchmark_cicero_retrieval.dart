/// Cross-work transfer of published Bellum Alexandrinum E5 margins.
/// No text or embeddings are returned, and no Cicero data tune thresholds.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_tools/folio_tools.dart' hide Sentence;
import 'package:folio_translate/folio_translate.dart';
import 'alignment_model_eval.dart';
import 'benchmark_xlwa.dart' as xlwa;
import 'semantic_retrieval_eval.dart';

void main(List<String> args) {
  if (args.length != 3) {
    stderr.writeln(
      'Usage: benchmark_cicero_retrieval.dart <Cicero local JSON> <Balex local JSON> <E5 GGUF>',
    );
    exitCode = 64;
    return;
  }
  const inputSha = '0a580fc329052ed98333aa6cb4e56f9d6217d5cf7a99c308df3a91916ef3b82b';
  final data =
      jsonDecode(utf8.decode(xlwa.checked(args[0], 153605, inputSha))) as Map<String, dynamic>;
  final other =
      jsonDecode(
            utf8.decode(
              xlwa.checked(
                args[1],
                190373,
                'c04d34a479723ce8aac67b768a4e8b7fb8ce9f27a0daf2d8f04a62fa92869f06',
              ),
            ),
          )
          as Map<String, dynamic>;
  final rows = parseAlignmentGoldJson(jsonEncode(data['rows']));
  final dev = parseAlignmentGoldJson(jsonEncode(other['development']));
  if (rows.length != 104 || dev.length != 174 || rows.any((r) => r.allPossible.isNotEmpty)) {
    throw StateError('Unexpected reference census');
  }
  verifyDisjointAlignmentSplits(dev, rows);
  final test = xlwa.sample(rows, 48);
  const model = BenchmarkEncoder.e5Small;
  final encoder = MeaningModel(GgufFile(xlwa.checked(args[2], model.bytes, model.sha)));
  final prompt = meaningModels.firstWhere((m) => m.id == 'meaning').prompt;
  final vectors = <String, Float32List>{};
  var truncated = 0;
  final texts = {
    for (final row in test) ...[canonicalSentence(row.source), canonicalSentence(row.target)],
  };
  for (final (i, text) in texts.indexed) {
    if (encoder.encode('$prompt$text', longest: 257).length > 256) truncated++;
    vectors[text] = encoder.vector('$prompt$text');
    if ((i + 1) % 8 == 0 || i + 1 == texts.length) {
      stderr.writeln('vectors ${i + 1}/${texts.length}');
    }
  }
  double sim(String a, String b) {
    final x = vectors[a]!, y = vectors[b]!;
    var sum = 0.0;
    for (var i = 0; i < x.length; i++) {
      sum += x[i] * y[i];
    }
    return sum;
  }

  final results = <Map<String, Object>>[];
  for (final reverse in [false, true]) {
    final q = retrievalQueries(test, reverse: reverse);
    final r = rankReferences(q, sim);
    final pMargin = reverse ? 0.0 : .005, fullMargin = reverse ? .005 : .01;
    final ratio = lengthRatio(dev, reverse: reverse);
    results.add({
      'direction': reverse ? 'reverse' : 'forward',
      'test': retrievalMetrics(r),
      'pilotFrozenMargin': pMargin,
      'testAtPilotFrozenMargin': retrievalMetrics(r, margin: pMargin),
      'fullFrozenMargin': fullMargin,
      'testAtFullFrozenMargin': retrievalMetrics(r, margin: fullMargin),
      'lengthOnly': retrievalMetrics(rankReferences(q, (a, b) => lengthSimilarity(a, b, ratio))),
    });
  }
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'repository': data['repository'],
      'revision': data['revision'],
      'licence': data['licence'],
      'inputSha256': inputSha,
      'edition': data['edition'],
      'rows': rows.length,
      'sampleRows': test.length,
      'model': model.repository,
      'modelSha256': model.sha,
      'modelLicence': model.licence,
      'modelRevision': model.revision,
      'prompt': prompt,
      'uniqueTextsEncoded': vectors.length,
      'textsTruncatedAt256': truncated,
      'selection':
          '48 deterministic evenly-spaced Cicero sections, frozen published Balex margins; length ratio from all 174 Balex development rows. Editorial section reference proxy, no Cicero tuning; no positional clues.',
      'results': results,
    }),
  );
}
