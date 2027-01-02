/// Local-only Latin–English alignment example. Input is the output of the
/// byte-pinned prepare_alpheios_alignment.py converter, never vendored.
library;

import 'dart:convert';
import 'dart:io';
import 'package:folio_tools/folio_tools.dart' hide Sentence;
import 'alignment_model_eval.dart';
import 'benchmark_xlwa.dart' as xlwa;

const inputSha = 'c582fb1e5a408a353ff41a9946aa257fa5f65344eeb47242aad8d688cc7586a4';
const inputBytes = 14666;
const licence = 'CC-BY-NC-SA-3.0-US';
const corpusLicence = 'LicenseRef-CC-BY-NC-SA-3.0-US';
const source = 'https://www.alpheios.net/alpheios-texts/Perseus.text.1999.02.0066/';
const pair = 'la-en';

void main(List<String> arguments) {
  final (encoder: encoder, positional: args) = BenchmarkEncoder.parse(arguments);
  if (args.isEmpty ||
      args.length > 2 ||
      (encoder != BenchmarkEncoder.awesomeAlign && args.length != 2)) {
    stderr.writeln(
      'Usage: dart run tool/benchmark_alpheios_alignment.dart <converted scratch JSON> [verified GGUF] [--encoder=awesome-align|e5-small|dragoman]',
    );
    exitCode = 64;
    return;
  }
  final (dev: dev, test: test) = loadVerifiedAlpheios(args[0]);
  final all = [...dev, ...test];
  final statistical = benchmarkStatisticalAlignment(
    pair: pair,
    sourceLang: 'la',
    targetLang: 'en',
    gold: test,
    licence: corpusLicence,
    attribution: 'Alpheios, Propertius, Gantillon translation (1884)',
    source: source,
  );
  final raw = scoreFoldedStatisticalAlignment(all, sourceLang: 'la', targetLang: 'en');
  final d = alignmentThresholdSweep(
    pair: pair,
    gold: dev,
    scored: raw.take(dev.length).toList(),
    thresholds: xlwa.thresholds,
  );
  final best = chooseAlignmentThreshold(d, minPredictions: 30);
  final precise = chooseAlignmentThreshold(d, minPredictions: 30, minPrecision: .8);
  final t = alignmentThresholdSweep(
    pair: pair,
    gold: test,
    scored: raw.skip(dev.length).toList(),
    thresholds: {
      .3,
      .5,
      if (best != null) best.threshold,
      if (precise != null) precise.threshold,
    }.toList(),
  );
  final result = <String, Object?>{
    'source': source,
    'licence': licence,
    'corpusLicence': corpusLicence,
    'convertedBytes': inputBytes,
    'convertedSha256': inputSha,
    'referenceType':
        'independent published alignment examples; reciprocal references used as sure proxy, one-way links possible; human review not independently established',
    'split':
        'poem 1 development, poem 2 test; excludes s7 and s9 with duplicate token IDs; lexical span coordinates',
    'developmentRows': dev.length,
    'testRows': test.length,
    'pair': pair,
    'testPosition': benchmarkPositionAligner(pair: pair, gold: test).toJson(),
    'testStatisticalTransductive': statistical.all.toJson(),
    'testStatisticalSure': statistical.sure.toJson(),
    'foldedStatistical': {
      'development': [for (final r in d) xlwa.result(r)],
      'devMinAerThreshold': best?.threshold,
      'devPrecision80Threshold': precise?.threshold,
      'test': [for (final r in t) xlwa.result(r)],
    },
  };
  if (args.length == 2) {
    final model = encoder.load(args[1]);
    result['model'] = {
      'repository': encoder.repository,
      'revision': encoder.revision,
      'bytes': encoder.bytes,
      'sha256': encoder.sha,
      'licence': encoder.licence,
      if (encoder == BenchmarkEncoder.dragoman)
        'encoderNote': 'CrispEmbed layer 8 export with Q8_0 encoder and embedding table',
      if (encoder == BenchmarkEncoder.e5Small)
        'encoderNote': 'final-layer contextual token vectors, not pooled E5 sentence embeddings',
      ...evaluateModelMethods(model, pair, dev, test),
    };
  }
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(result));
}

({List<GoldSentence> dev, List<GoldSentence> test}) loadVerifiedAlpheios(String path) {
  final decoded =
      jsonDecode(utf8.decode(xlwa.checked(path, inputBytes, inputSha))) as Map<String, dynamic>;
  if (decoded['licence'] != licence) throw StateError('Unexpected grant');
  final pages = (decoded['pages'] as List).cast<Map<String, dynamic>>();
  if (pages.length != 2 ||
      pages.first['page'] != 'book1_poem1.html' ||
      pages.last['page'] != 'book1_poem2.html') {
    throw StateError('Unexpected page identities');
  }
  final dev = parseAlignmentGoldJson(jsonEncode(pages.first['rows']));
  final test = parseAlignmentGoldJson(jsonEncode(pages.last['rows']));
  verifyDisjointAlignmentSplits(dev, test);
  if (dev.length != 16 ||
      test.length != 15 ||
      dev.fold<int>(0, (n, r) => n + r.sure.length) != 326 ||
      test.fold<int>(0, (n, r) => n + r.sure.length) != 310 ||
      dev.fold<int>(0, (n, r) => n + r.possible.length) != 2 ||
      test.fold<int>(0, (n, r) => n + r.possible.length) != 7) {
    throw StateError('Unexpected label census');
  }
  return (dev: dev, test: test);
}
