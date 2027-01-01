/// Run the production scale measurement on real, provenance-checked packs.
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

void main(List<String> args) {
  if (args.length != 1) throw ArgumentError('Expected one prepared tier directory');
  final dir = args.single;
  final inputs = (jsonDecode(File('$dir/inputs.json').readAsStringSync()) as Map)
      .cast<String, Object?>();
  final packs = <Pack>[];
  for (final item in inputs['packs'] as List) {
    final path = '$dir/${item['sample_file']}';
    final bytes = File(path).readAsBytesSync();
    if (sha256Hex(bytes) != item['sample_sha256']) {
      throw StateError('Sample bytes changed: $path');
    }
    final pack = Pack.open(
      parseConllu(
        utf8.decode(bytes),
        PackInfo(
          id: item['id'] as String,
          title: item['treebank'] as String,
          language: item['language'] as String,
          licence: Licence.parse(item['licence'] as String),
          attribution: 'Universal Dependencies 2.17: ${item['treebank']}',
          source: item['url'] as String,
          revision: item['revision'] as String,
        ),
      ).build(),
    );
    if (pack.tokenCount != item['tokens'] || pack.passageCount != item['passages']) {
      throw StateError('Pack changed source token or sentence count: $path');
    }
    packs.add(pack);
  }
  final target = inputs['requested_tokens'] as int;
  final query = inputs['query'] as String;
  final tier = measureStudyScaleTier(
    packs,
    scaleLabel: '$target historical UD tokens',
    targetTokens: target,
    query: query,
    sampleCount: 9,
    readPeakRssBytes: () => ProcessInfo.maxRss,
  );
  final report = StudyScaleReport(
    suiteId: 'crispfolio-study14-historical-ud',
    version: '1.0.0',
    evidenceKind: BenchmarkEvidenceKind.realEvaluation,
    environment: BenchmarkEnvironment(
      surface: 'dart-vm',
      platform: Platform.operatingSystemVersion,
      cpuCount: Platform.numberOfProcessors,
      notes: 'Distinct UD source-file packs, not verified bibliographic works',
    ),
    query: query,
    seed: 42,
    sampleCount: 9,
    tiers: [tier],
    reproducibleCommand: 'dart run tool/study14_historical_scale.dart $dir',
  );
  final out = {
    ...report.toJson(),
    'dataset_provenance': inputs,
    'independent_hit_count_matches': tier.hitCount == inputs['expected_hits'],
  };
  File('$dir/receipt.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert(out));
  stdout.writeln(report.toMarkdown());
  if (tier.actualTokens != inputs['actual_tokens'] ||
      tier.passageCount != inputs['passages'] ||
      tier.hitCount != inputs['expected_hits'] ||
      !report.allChecksPassed) {
    throw StateError('Historical scale count or cancellation parity failed');
  }
}
