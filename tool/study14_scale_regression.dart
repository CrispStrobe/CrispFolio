import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln('Usage: dart run tool/study14_scale_regression.dart SCALE[,SCALE] OUTPUT');
    exitCode = 2;
    return;
  }
  final scales = args.first.split(',').map(int.parse).toList();
  if (scales.isEmpty || scales.toSet().length != scales.length ||
      scales.any((s) => s < 100000 || s > 2000000)) {
    throw const FormatException('Choose distinct scales from 100k to 2M tokens');
  }
  final report = runStudyScaleBenchmark(
    tokenScales: scales,
    seed: 42,
    sampleCount: 9,
    checkCancellation: true,
    environment: BenchmarkEnvironment(
      surface: 'cli',
      platform: Platform.operatingSystem,
      cpuCount: Platform.numberOfProcessors,
      notes: Platform.version,
    ),
    readPeakRssBytes: () => ProcessInfo.maxRss,
  );
  File(args[1]).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(report.toJson()));
  if (!report.allChecksPassed) exitCode = 1;
}
