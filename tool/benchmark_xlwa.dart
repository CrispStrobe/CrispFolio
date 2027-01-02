/// Offline, aggregate-only benchmark. Exact input files and model digest are
/// verified before inference. No downloading, uploads or model training.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart' hide Sentence;
import 'package:folio_translate/folio_translate.dart';

const revision = 'f5c9ea26daa4e53e5f3fa133a45e1bede1db816d';
const repository = 'https://github.com/SapienzaNLP/XL-WA';
const modelRevision = '6cba192511c60c3299235ea8767c23cc87efeb61';
const modelSha = '865bdbfb569d5514fffe3c99fa9ea6b62d9707239431faa65f1938a346192109';
const modelBytes = 160302304;
const thresholds = [.001, .01, .025, .05, .1, .2, .3, .5, .7, .9];
const inputs = [
  (
    lang: 'es',
    split: 'dev',
    bytes: 31696,
    hash: '3002d91e64d9e51e757316270c57bfcb5466f0a168988f6b500232e24c94529f',
    rows: 105,
    links: 1961,
    duplicates: 0,
  ),
  (
    lang: 'es',
    split: 'test',
    bytes: 75172,
    hash: 'ed58830737e510299abc69df81fc922c4ae321a327f9eacd166f63bf995dba5e',
    rows: 245,
    links: 4722,
    duplicates: 0,
  ),
  (
    lang: 'it',
    split: 'dev',
    bytes: 31979,
    hash: '11c390402648c2d3608d06f2b1fc4c749b0ce5b601e7749458202d19eb71e88d',
    rows: 103,
    links: 1980,
    duplicates: 0,
  ),
  (
    lang: 'it',
    split: 'test',
    bytes: 75068,
    hash: 'e253ae9a6e0b057883700903d912d7ddd0ff9445ff2394d5e6128fd75ca62f48',
    rows: 243,
    links: 4765,
    duplicates: 0,
  ),
  (
    lang: 'pt',
    split: 'dev',
    bytes: 29806,
    hash: '4892411003ef3f208cf3a6c73cd7affddb4a59b7d9eb0e84febd05aaca48479c',
    rows: 105,
    links: 1849,
    duplicates: 1,
  ),
  (
    lang: 'pt',
    split: 'test',
    bytes: 74424,
    hash: 'be482c3d3c63b4b0ceeaaf339f27b24eb62e51cbf5d7e1d739a7170787eb968d',
    rows: 245,
    links: 4578,
    duplicates: 1,
  ),
];

Uint8List checked(String path, int length, String hash) {
  final b = File(path).readAsBytesSync();
  if (b.length != length || sha256.convert(b).toString() != hash) {
    throw StateError('Unverified input: $path');
  }
  return b;
}

/// Deterministic evenly spaced rows; no gold-link criteria or cherry-picking.
List<GoldSentence> sample(List<GoldSentence> rows, int limit) {
  final n = limit < rows.length ? limit : rows.length;
  return [for (var i = 0; i < n; i++) rows[((i + .5) * rows.length / n).floor()]];
}

Sentence sentence(String text) {
  final words = alignmentTokens(text);
  return (words: words, gaps: List.filled(words.length, ' '));
}

List<ScoredAlignmentRow> scoreRows(WordMatcher model, List<GoldSentence> gold, String tag) {
  final scored = <ScoredAlignmentRow>[];
  for (final (i, row) in gold.indexed) {
    final results = model.judge(sentence(row.source), sentence(row.target));
    final matrix = results.last;
    if (matrix == null) throw StateError('Model returned no matrix');
    scored.add(ScoredAlignmentRow(row, matrix));
    if ((i + 1) % 12 == 0 || i + 1 == gold.length) {
      stderr.writeln('$tag: ${i + 1}/${gold.length}');
    }
  }
  return scored;
}

Map<String, Object> result(AlignmentThresholdResult r) => {
  'threshold': r.threshold,
  ...r.score.toJson(),
};

void main(List<String> args) {
  if (args.length != 2 && args.length != 4) {
    stderr.writeln(
      'Usage: dart run tool/benchmark_xlwa.dart <local XL-WA checkout> <GGUF> [devRows testRows]',
    );
    exitCode = 64;
    return;
  }
  final devLimit = args.length == 4 ? int.parse(args[2]) : 12;
  final testLimit = args.length == 4 ? int.parse(args[3]) : 24;
  if (devLimit < 1 || testLimit < 1) throw ArgumentError('Row limits must be positive');
  checked(
    '${args[0]}/LICENSE.txt',
    20849,
    '1349a4b6148492b44f629e64eed676612e234fe9a839e4f3b277c1482c8849f1',
  );
  final parsed = <String, List<GoldSentence>>{};
  for (final input in inputs) {
    final path = 'data/${input.lang}/${input.split}.tsv';
    final data = parseAlignmentGoldTsv(
      utf8.decode(checked('${args[0]}/$path', input.bytes, input.hash)),
      refPrefix: '${input.lang}-${input.split}',
    );
    final links = data.rows.fold<int>(0, (n, row) => n + row.sure.length);
    if (data.rows.length != input.rows ||
        data.duplicateLinks != input.duplicates ||
        links + data.duplicateLinks != input.links) {
      throw StateError('Unexpected label census: $path');
    }
    parsed['${input.lang}-${input.split}'] = data.rows;
  }
  for (final lang in ['es', 'it', 'pt']) {
    verifyDisjointAlignmentSplits(parsed['$lang-dev']!, parsed['$lang-test']!);
  }
  final model = WordMatcher.ofFile(checked(args[1], modelBytes, modelSha));
  final output = <Map<String, Object?>>[];
  for (final lang in ['es', 'it', 'pt']) {
    final pair = 'en-$lang';
    final dev = sample(parsed['$lang-dev']!, devLimit),
        test = sample(parsed['$lang-test']!, testLimit);
    final d = scoreRows(model, dev, '$pair development');
    final devSweep = alignmentThresholdSweep(
      pair: pair,
      gold: dev,
      scored: d,
      thresholds: thresholds,
    );
    final best = chooseAlignmentThreshold(devSweep, minPredictions: 30);
    final precise = chooseAlignmentThreshold(devSweep, minPrecision: .8, minPredictions: 30);
    // Choose before reading test model scores; test labels are not used in selection.
    final t = scoreRows(model, test, '$pair held-out test');
    final fixed = {
      .001,
      .1,
      if (best != null) best.threshold,
      if (precise != null) precise.threshold,
    };
    final testSweep = alignmentThresholdSweep(
      pair: pair,
      gold: test,
      scored: t,
      thresholds: fixed.toList(),
    );
    final statistical = benchmarkStatisticalAlignment(
      pair: pair,
      sourceLang: 'en',
      targetLang: lang,
      gold: test,
      licence: 'CC-BY-NC-SA-4.0',
      attribution: 'Martelli et al., XL-WA (2023)',
      source: '$repository/tree/$revision',
    );
    output.add({
      'pair': pair,
      'developmentRows': dev.length,
      'testRows': test.length,
      'developmentUnknownCells': d.fold<int>(0, (n, row) => n + row.unknownCells),
      'testUnknownCells': t.fold<int>(0, (n, row) => n + row.unknownCells),
      'development': [for (final r in devSweep) result(r)],
      'devMinAerThreshold': best?.threshold,
      'devPrecision80Threshold': precise?.threshold,
      'test': [for (final r in testSweep) result(r)],
      'testPosition': benchmarkPositionAligner(pair: pair, gold: test).toJson(),
      'testStatisticalTransductive': statistical.all.toJson(),
    });
  }
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'repository': repository,
      'revision': revision,
      'licence': 'CC-BY-NC-SA-4.0',
      'licenseFile': {
        'bytes': 20849,
        'sha256': '1349a4b6148492b44f629e64eed676612e234fe9a839e4f3b277c1482c8849f1',
      },
      'model': 'cstr/awesome-align-co-GGUF',
      'modelRevision': modelRevision,
      'modelSha256': modelSha,
      'modelBytes': modelBytes,
      'modelLicence': 'BSD-3-Clause',
      'mode': 'experimental-language-pairs-not-in-reader-model-registry',
      'selection': 'evenly spaced rows; dev-only operating point; no model training',
      'inputs': [
        for (final i in inputs)
          {
            'path': 'data/${i.lang}/${i.split}.tsv',
            'bytes': i.bytes,
            'sha256': i.hash,
            'rows': i.rows,
            'linkOccurrences': i.links,
            'identicalDuplicateLinks': i.duplicates,
          },
      ],
      'results': output,
    }),
  );
}
