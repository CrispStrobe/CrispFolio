part of '../commands.dart';

/// Optional platform telemetry hook (populated by `cli.dart` on Dart VM to
/// report real OS, CPU count, and `ProcessInfo.maxRss` without importing
/// `dart:io` in web-safe `folio_tools.dart`).
typedef StudyRuntimeProbe = ({
  BenchmarkEnvironment Function() environment,
  int? Function() peakRssBytes,
});

/// Platform telemetry probe used by `study-scale` and `study-benchmark`.
StudyRuntimeProbe? studyRuntimeProbe;

const _benchmarkCommands = <Command>[_studyBenchmarkCommand, _studyScaleCommand, _studyDiffCommand];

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

const _studyScaleCommand = Command(
  'study-scale',
  'study_scale',
  'Runs the STUDY-14 multi-scale benchmark across distinct works (e.g. 100k and 1M tokens) or '
      'installed packs: records cold/warm indexing, index bytes, peak RSS (on Dart VM), separate '
      'first-visible-hit vs. full-query p50/p95 latencies, hardware/sample counts, and mid-flight '
      'cancellation + restart parity for tables and review keys.',
  [
    Param(
      'scales',
      'Comma-separated token scales (e.g. 10000,100000 or 100000,1000000), or "installed" to measure installed texts',
      fallback: '10000,100000',
    ),
    Param(
      'text',
      'Optional text selector (comma-separated IDs, all, or scope:<name>) used when --scales=installed',
    ),
    Param(
      'query',
      'Sidecar query evaluated for first-hit vs. full-query latencies',
      fallback: 'pos=VERB & feat.Tense=Past',
    ),
    Param(
      'samples',
      'Number of timed query samples per scale tier for p50/p95 latency (3..50)',
      type: 'integer',
      fallback: 9,
    ),
    Param(
      'seed',
      'Deterministic RNG seed for distinct-work scale generation',
      type: 'integer',
      fallback: 42,
    ),
    Param(
      'check_cancel',
      'yes: verify mid-flight cancellation and clean restart produce identical tables and review keys',
      fallback: 'yes',
    ),
    Param('format', 'Output format: text, markdown, csv, or json', fallback: 'text'),
  ],
  _runStudyScale,
  _showStudyScale,
);

const _studyDiffCommand = Command(
  'study-diff',
  'study_diff',
  'Compares two pinned study runs (study-benchmark, study-scale, or corpus_research JSON), '
      'reporting regressions, improvements, changed metrics, timing deltas, and review-key changes '
      'while strictly omitting private reviewer notes and restricted passage text.',
  [
    Param(
      'baseline',
      'Baseline pinned run JSON (inline JSON or @path/to/baseline.json)',
      required: true,
      table: true,
    ),
    Param(
      'candidate',
      'Candidate pinned run JSON (inline JSON or @path/to/candidate.json)',
      required: true,
      table: true,
    ),
    Param(
      'baseline_label',
      'Optional short display label for the baseline run (CLI supplies filename for @file)',
    ),
    Param(
      'candidate_label',
      'Optional short display label for the candidate run (CLI supplies filename for @file)',
    ),
    Param(
      'tolerance',
      'Absolute numeric tolerance below which metric shifts count as unchanged',
      fallback: '0.0001',
    ),
    Param(
      'changed_only',
      'yes: emit only changed, regressed, improved, added, or removed cases',
      fallback: 'no',
    ),
    Param(
      'format',
      'Output format: text, markdown, csv, json, or verify (JSON with exit code 2 on regressions)',
      fallback: 'text',
    ),
  ],
  _runStudyDiff,
  _showStudyDiff,
);

BenchmarkEnvironment _benchmarkEnvironment() =>
    studyRuntimeProbe?.environment() ??
    const BenchmarkEnvironment(surface: 'cli/mcp', platform: 'dart-vm-or-web', cpuCount: 1);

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

  final env = _benchmarkEnvironment();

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

Future<Json> _runStudyScale(Library library, Json a) async {
  final fmt = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'markdown', 'csv', 'json'}.contains(fmt)) {
    throw UserError('Unknown format "${a['format']}": use text, markdown, csv, or json');
  }
  final samples = (a['samples'] as int).clamp(3, 50);
  final seed = a['seed'] as int;
  final query = (a['query'] as String).trim();
  if (query.isEmpty) {
    throw UserError('Query must not be empty.');
  }
  final checkCancel = (a['check_cancel'] as String).trim().toLowerCase() != 'no';
  final rawScales = (a['scales'] as String).trim().toLowerCase();

  List<Pack>? installed;
  var parsedScales = const <int>[10000, 100000];
  if (rawScales == 'installed') {
    final selector = ((a['text'] as String?) ?? 'all').trim();
    installed = await _resolveTextPacks(library, selector.isEmpty ? 'all' : selector);
    if (installed.isEmpty) {
      throw UserError('No installed texts matched for --scales=installed.');
    }
  } else {
    final list = <int>[];
    for (final part in rawScales.split(',')) {
      final token = part.trim();
      if (token.isEmpty) continue;
      final int? n;
      if (token.endsWith('m')) {
        final v = double.tryParse(token.substring(0, token.length - 1));
        n = v == null ? null : (v * 1000000).round();
      } else if (token.endsWith('k')) {
        final v = double.tryParse(token.substring(0, token.length - 1));
        n = v == null ? null : (v * 1000).round();
      } else {
        n = int.tryParse(token);
      }
      if (n == null || n < 100 || n > 5000000) {
        throw UserError(
          'Invalid scale "$token": use token counts in 100..5000000 (e.g. 10000,100000,1000000) or "installed"',
        );
      }
      list.add(n);
    }
    if (list.isEmpty) {
      throw UserError('Provide at least one token scale or "installed".');
    }
    parsedScales = list;
  }

  final report = runStudyScaleBenchmark(
    tokenScales: parsedScales,
    installedPacks: installed,
    query: query,
    sampleCount: samples,
    seed: seed,
    checkCancellation: checkCancel,
    environment: _benchmarkEnvironment(),
    readPeakRssBytes: studyRuntimeProbe?.peakRssBytes,
  );

  final output = switch (fmt) {
    'markdown' => report.toMarkdown(),
    'csv' => report.toCsv(),
    'json' => const JsonEncoder.withIndent('  ').convert(report.toJson()),
    _ => '',
  };
  return {...report.toJson(), 'format': fmt, if (output.isNotEmpty) 'output': output};
}

Future<Json> _runStudyDiff(Library library, Json a) async {
  final fmt = (a['format'] as String).trim().toLowerCase();
  if (!const {'text', 'markdown', 'csv', 'json', 'verify'}.contains(fmt)) {
    throw UserError('Unknown format "${a['format']}": use text, markdown, csv, json, or verify');
  }
  final tol = double.tryParse((a['tolerance'] as String).trim());
  if (tol == null || tol < 0 || !tol.isFinite) {
    throw UserError('Invalid tolerance "${a['tolerance']}": expected a non-negative number');
  }
  final changedOnly = (a['changed_only'] as String).trim().toLowerCase() == 'yes';
  final baseline = (a['baseline'] as String?)?.trim() ?? '';
  final candidate = (a['candidate'] as String?)?.trim() ?? '';

  final StudyRunDiffReport diff;
  try {
    diff = compareStudyRuns(
      baseline,
      candidate,
      tolerance: tol,
      changedOnly: changedOnly,
      baselineName: a['baseline_label'] as String?,
      candidateName: a['candidate_label'] as String?,
    );
  } on FormatException catch (e) {
    throw UserError(e.message);
  }

  final output = switch (fmt) {
    'markdown' => diff.toMarkdown(),
    'csv' => diff.toCsv(),
    'json' || 'verify' => const JsonEncoder.withIndent('  ').convert(diff.toJson()),
    _ => diff.toText(),
  };
  return {...diff.toJson(), 'format': fmt, 'output': output};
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

String _showStudyScale(Json r) {
  final fmt = r['format'] as String? ?? 'text';
  if (fmt != 'text') return r['output'] as String? ?? '';
  final env = r['environment'] as Json;
  final tiers = _list(r, 'tiers');
  final lines = <String>[
    'Study Scale Benchmark: ${r['suite_id']} (${r['version']}) [${r['evidence_kind']}]',
    '  Environment: ${env['surface']} on ${env['platform']} (${env['cpu_count']} CPUs)',
    '  Query: ${r['query']} · Samples: ${r['sample_count']} · All checks passed: ${r['all_checks_passed']}',
  ];
  for (final t in tiers) {
    final rss = t['peak_rss_bytes'] is num
        ? ' · peak RSS ${((t['peak_rss_bytes'] as num) / (1024 * 1024)).toStringAsFixed(1)} MiB'
        : '';
    final cancel = t['cancellation_check'] as Json?;
    final cancelLabel = cancel == null
        ? ''
        : ' · cancel/restart ${cancel['passed'] == true ? 'PASS' : 'FAIL'} '
              '(tables=${cancel['tables_identical']}, keys=${cancel['review_keys_identical']})';
    lines.add(
      '  ${t['scale_label']}: ${t['actual_tokens']} tok across ${t['work_count']} distinct works · '
      'cold idx ${t['cold_index_ms']} ms · warm idx ${t['warm_index_ms']} ms · '
      'first-hit p50/p95 ${t['first_hit_p50_ms']}/${t['first_hit_p95_ms']} ms · '
      'full-query p50/p95 ${t['full_query_p50_ms']}/${t['full_query_p95_ms']} ms · '
      '${t['hit_count']} hits · ${t['index_bytes']} B$rss$cancelLabel',
    );
  }
  lines.add('  Reproduce: ${r['reproducible_command']}');
  return lines.join('\n');
}

String _showStudyDiff(Json r) => (r['output'] as String?) ?? '';
