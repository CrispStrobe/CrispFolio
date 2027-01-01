part of '../commands.dart';

const _benchmarkCommands = <Command>[_studyBenchmarkCommand];

const _studyBenchmarkCommand = Command(
  'study-benchmark',
  'run_study_benchmark',
  'Runs the reproducible STUDY-01 corpus benchmark suite (CQP/AntConc/Sketch Engine/quanteda '
      'parity, CoNLL-2018 UD evaluation, stratified text-reuse Recall@K & hard-negative FP rates, '
      'HNSW ANN vs exact cosine parity, split-hygiene leakage audit, and cold/warm scaling receipts). '
      'Keeps synthetic regression fixtures strictly separate from real held-out evaluation claims.',
  [
    Param(
      'suite',
      'Built-in benchmark suite to run (builtin). Ignored when manifest is provided.',
      fallback: 'builtin',
    ),
    Param(
      'manifest',
      'Optional JSON benchmark manifest (inline JSON or @path/to/manifest.json) to evaluate against installed texts',
      table: true,
    ),
    Param(
      'manifest_path',
      'Local filename for the replay command (CLI supplies this automatically for @file)',
    ),
    Param(
      'seed',
      'Deterministic RNG seed for ANN/resampling checks',
      type: 'integer',
      fallback: 42,
    ),
    Param(
      'timings',
      'yes: include cold vs. warm indexing/query timing receipts at 1x and 4x scales',
      fallback: 'yes',
    ),
    Param(
      'format',
      'Output format: text, markdown, csv, json, failures, or verify (JSON with nonzero CLI exit on failure)',
      fallback: 'text',
    ),
  ],
  _runStudyBenchmark,
  _showStudyBenchmark,
);

Future<Json> _runStudyBenchmark(Library library, Json a) async {
  final fmt = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'markdown', 'csv', 'json', 'failures', 'verify'}.contains(fmt)) {
    throw UserError(
      'Unknown format "${a['format']}": use text, markdown, csv, json, failures, or verify',
    );
  }
  final seed = a['seed'] as int;
  final includeTimings = (a['timings'] as String).trim().toLowerCase() != 'no';
  final rawManifest = (a['manifest'] as String?)?.trim() ?? '';

  final env = const BenchmarkEnvironment(
    surface: 'cli/mcp',
    platform: 'dart-vm-or-web',
    cpuCount: 1,
  );

  final StudyBenchmarkReport report;
  if (a.containsKey('manifest')) {
    try {
      report = await runInstalledStudyBenchmark(
        library,
        rawManifest,
        environment: env,
        manifestPath: a['manifest_path'] as String?,
      );
    } on FormatException catch (e) {
      throw UserError('Invalid benchmark manifest: ${e.message}');
    }
  } else {
    final suite = (a['suite'] as String).trim().toLowerCase();
    if (suite != 'builtin' && suite.isNotEmpty) {
      throw UserError(
        'Unknown benchmark suite "${a['suite']}": use builtin or pass --manifest=@file.json',
      );
    }
    report = runBuiltinStudyBenchmark(environment: env, includeTimings: includeTimings, seed: seed);
  }

  final output = switch (fmt) {
    'markdown' => report.toMarkdown(),
    'csv' => report.toCsv(),
    'failures' => report.failuresJson(),
    'json' || 'verify' => const JsonEncoder.withIndent('  ').convert(report.toJson()),
    _ => '',
  };

  return {...report.toJson(), 'format': fmt, if (output.isNotEmpty) 'output': output};
}

/// Shared installed-pack resolver for the CLI, MCP and Reader.
Future<StudyBenchmarkReport> runInstalledStudyBenchmark(
  Library library,
  String rawManifest, {
  BenchmarkEnvironment environment = const BenchmarkEnvironment(),
  String? manifestPath,
}) async {
  final manifest = parseStudyBenchmarkManifest(rawManifest);
  final installed = {for (final info in library.packs) info.id};
  final packsById = <String, Pack>{};
  for (final id in manifest.requiredPackIds) {
    if (installed.contains(id)) packsById[id] = await openOnce(library, id);
  }
  return runManifestStudyBenchmark(
    manifest,
    packsById,
    environment: environment,
    manifestPath: manifestPath,
  );
}

String _showStudyBenchmark(Json r) {
  final fmt = r['format'] as String? ?? 'text';
  if (fmt != 'text') return r['output'] as String? ?? '';
  final prov = r['provenance'] as Json;
  final sum = r['summary'] as Json;
  final ci = sum['pass_rate_ci95'] as Json;
  final assertions = _list(r, 'assertions');
  final timings = _list(r, 'timings');
  final lines = <String>[
    'Study Benchmark: ${prov['suite_id']} (${prov['version']}) [${prov['evidence_kind']}]',
    '  Disclosure: ${prov['disclosure']}',
    '  Checks: ${sum['passed']}/${sum['total']} passed (${sum['failed']} failed) '
        '[95% Wilson CI: ${((ci['ci95_low'] as num) * 100).toStringAsFixed(1)}%–'
        '${((ci['ci95_high'] as num) * 100).toStringAsFixed(1)}%]',
  ];
  for (final a in assertions) {
    final tag = a['status'] == 'passed' ? 'PASS' : (a['status'] ?? 'FAIL');
    lines.add(
      '  [$tag] ${a['case_id']} (${a['reference_tool']}): ${a['metric']} '
      'expected=${a['expected']} observed=${a['observed']} (delta=${a['delta']})'
      '${a['note'] == null ? '' : ' — ${a['note']}'}',
    );
  }
  if (timings.isNotEmpty) {
    lines.add('  Performance & scaling:');
    for (final t in timings) {
      lines.add(
        '    ${t['scale']}: ${t['token_count']} tok · cold idx ${t['cold_index_ms']} ms · '
        'warm idx ${t['warm_index_ms']} ms · warm q p50 ${t['warm_query_p50_ms']} ms · '
        '${t['index_bytes']} B',
      );
    }
  }
  lines.add('  Reproduce: ${r['reproducible_command']}');
  return lines.join('\n');
}
