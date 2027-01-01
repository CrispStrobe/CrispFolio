import 'dart:async';
import 'dart:convert';

import 'package:file_selector/file_selector.dart' show openFile;
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart' show runInstalledStudyBenchmark;
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/status_bar.dart';

/// Shared GUI runner for the reproducible `STUDY-01` corpus benchmark suite.
///
/// Executes the exact same [runBuiltinStudyBenchmark] engine as CLI
/// `folio study-benchmark`, showing expected vs. observed parity, stratified
/// reuse Recall@K & hard-negative FP rates, split-hygiene leakage audit,
/// cold/warm timing receipts, and machine-readable failure exports.
class BenchmarkPage extends StatefulWidget {
  const BenchmarkPage({
    super.key,
    this.includeTimings = true,
    this.selectManifest,
    this.selectBaselineRun,
  });

  final bool includeTimings;
  final Future<({String path, String json})?> Function()? selectManifest;
  final Future<({String path, String json})?> Function()? selectBaselineRun;

  @override
  State<BenchmarkPage> createState() => _BenchmarkPageState();
}

class _BenchmarkPageState extends State<BenchmarkPage> {
  late bool _includeTimings = widget.includeTimings;
  late StudyBenchmarkReport _report;
  ({String path, String json})? _manifest;
  ({String path, String json})? _baselineRun;
  StudyRunDiffReport? _diff;
  bool _diffChangedOnly = true;
  String? _error;
  bool _busy = false;
  static const _environment = BenchmarkEnvironment(
    surface: 'reader-gui',
    platform: 'flutter',
    cpuCount: 1,
  );

  @override
  void initState() {
    super.initState();
    _run();
  }

  void _run() {
    _report = runBuiltinStudyBenchmark(environment: _environment, includeTimings: _includeTimings);
    _recomputeDiff();
  }

  Future<({String path, String json})?> _chooseManifest() async {
    final selector = widget.selectManifest;
    if (selector != null) return selector();
    final file = await openFile();
    if (file == null) return null;
    return (path: file.path.isEmpty ? file.name : file.path, json: await file.readAsString());
  }

  Future<({String path, String json})?> _chooseBaselineRun() async {
    final selector = widget.selectBaselineRun;
    if (selector != null) return selector();
    final file = await openFile();
    if (file == null) return null;
    return (path: file.path.isEmpty ? file.name : file.path, json: await file.readAsString());
  }

  void _recomputeDiff() {
    final baseline = _baselineRun;
    if (baseline == null) {
      _diff = null;
      return;
    }
    try {
      _diff = compareStudyRuns(
        baseline.json,
        jsonEncode(_report.toJson()),
        baselineName: baseline.path,
        candidateName: _manifest?.path ?? _report.provenance.suiteId,
        changedOnly: _diffChangedOnly,
      );
      _error = null;
    } on FormatException catch (e) {
      _diff = null;
      _error = 'Cannot compare run JSON: ${e.message}';
    }
  }

  Future<void> _compareWithBaseline() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final selected = await _chooseBaselineRun();
      if (selected == null || !mounted) return;
      setState(() {
        _baselineRun = selected;
        _recomputeDiff();
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Cannot open baseline run: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runManifest({required bool choose}) async {
    final shelf = ShelfScope.read(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final selected = choose ? await _chooseManifest() : _manifest;
      if (selected == null || !mounted) return;
      final report = await runInstalledStudyBenchmark(
        shelf,
        selected.json,
        environment: _environment,
        manifestPath: selected.path,
      );
      if (!mounted) return;
      setState(() {
        _manifest = selected;
        _report = report;
        _recomputeDiff();
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Cannot run manifest: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _copy(String label, String text) {
    final shelf = ShelfScope.read(context);
    unawaited(Clipboard.setData(ClipboardData(text: text)));
    shelf.notices.say('Copied $label');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final small = theme.textTheme.bodySmall;
    final report = _report;
    final prov = report.provenance;
    final ci = report.passRateCi;
    final rr = report.reuseReport;
    final sa = report.splitAudit;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reproducible Benchmark Suite'),
        actions: [
          IconButton(
            key: const ValueKey('bench-rerun'),
            tooltip: 'Re-run suite',
            icon: const Icon(Icons.refresh),
            onPressed: _busy
                ? null
                : () {
                    if (_manifest == null) {
                      setState(_run);
                    } else {
                      unawaited(_runManifest(choose: false));
                    }
                  },
          ),
        ],
      ),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: const ValueKey('bench-open-manifest'),
                    icon: const Icon(Icons.folder_open),
                    label: const Text('Open benchmark JSON'),
                    onPressed: _busy ? null : () => _runManifest(choose: true),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('bench-compare-runs'),
                    icon: const Icon(Icons.compare_arrows),
                    label: const Text('Compare runs'),
                    onPressed: _busy ? null : _compareWithBaseline,
                  ),
                  if (_diff != null)
                    OutlinedButton(
                      key: const ValueKey('bench-clear-diff'),
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              _baselineRun = null;
                              _diff = null;
                            }),
                      child: const Text('Clear comparison'),
                    ),
                  if (_manifest != null)
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              _manifest = null;
                              _error = null;
                              _run();
                            }),
                      child: const Text('Use built-in suite'),
                    ),
                ],
              ),
              if (_busy) const LinearProgressIndicator(),
              if (_error != null)
                Text('$_error — showing previous report', style: TextStyle(color: colors.error)),
              if (_manifest != null) SelectableText('Manifest: ${_manifest!.path}'),
              if (_diff case final diff?) ...[
                const SizedBox(height: 10),
                _RunDiffCard(
                  diff: diff,
                  changedOnly: _diffChangedOnly,
                  onToggleChangedOnly: (v) => setState(() {
                    _diffChangedOnly = v;
                    _recomputeDiff();
                  }),
                  onCopy: _copy,
                ),
                const SizedBox(height: 10),
              ],
              // Strict synthetic-vs-real evidence disclosure banner.
              Card(
                key: const ValueKey('bench-disclosure-banner'),
                color: prov.evidenceKind == BenchmarkEvidenceKind.syntheticRegression
                    ? colors.secondaryContainer
                    : colors.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.verified_outlined, size: 20, color: colors.onSecondaryContainer),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${prov.suiteId} (${prov.version}) · ${prov.evidenceKind.name}',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(prov.disclosure, style: small),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Summary status + controls + exports.
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Chip(
                    key: const ValueKey('bench-summary-chip'),
                    avatar: Icon(
                      report.allPassed ? Icons.check_circle_outline : Icons.error_outline,
                      size: 18,
                      color: report.allPassed ? colors.primary : colors.error,
                    ),
                    label: Text(
                      '${report.passedAssertions}/${report.totalAssertions} passed · '
                      '${report.failedAssertions} failed '
                      '(95% CI ${(ci.low * 100).toStringAsFixed(0)}–${(ci.high * 100).toStringAsFixed(0)}%)',
                    ),
                  ),
                  if (_manifest == null)
                    FilterChip(
                      label: const Text('Cold/warm timings'),
                      selected: _includeTimings,
                      onSelected: (v) => setState(() {
                        _includeTimings = v;
                        _run();
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    key: const ValueKey('bench-copy-failures'),
                    icon: const Icon(Icons.bug_report_outlined, size: 16),
                    label: const Text('Copy Failure JSON'),
                    onPressed: () => _copy('machine-readable failure JSON', report.failuresJson()),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('bench-copy-csv'),
                    icon: const Icon(Icons.table_chart_outlined, size: 16),
                    label: const Text('Copy CSV'),
                    onPressed: () => _copy('benchmark CSV', report.toCsv()),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('bench-copy-md'),
                    icon: const Icon(Icons.description_outlined, size: 16),
                    label: const Text('Copy Markdown'),
                    onPressed: () => _copy('benchmark Markdown report', report.toMarkdown()),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('bench-copy-json'),
                    icon: const Icon(Icons.data_object, size: 16),
                    label: const Text('Copy Full JSON'),
                    onPressed: () => _copy(
                      'full benchmark JSON',
                      const JsonEncoder.withIndent('  ').convert(report.toJson()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Expected vs. Observed Parity Table.
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Expected vs. Observed Parity', style: theme.textTheme.titleSmall),
                      const SizedBox(height: 8),
                      for (final a in report.assertions)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                a.passed ? Icons.check_circle : Icons.cancel,
                                size: 16,
                                color: a.passed ? colors.primary : colors.error,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${a.caseId} · ${a.referenceTool}',
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '${a.statusCode} · ${a.metric}: expected ${a.expected.toStringAsFixed(3)} · '
                                      'observed ${a.observed.toStringAsFixed(3)} '
                                      '(Δ ${a.delta.toStringAsFixed(3)})'
                                      '${a.note.isEmpty ? '' : ' — ${a.note}'}',
                                      style: small,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              if (report.udTreebanks.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  key: const ValueKey('bench-ud-treebanks-card'),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Grammar Evaluation by Treebank', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 6),
                        for (final u in report.udTreebanks)
                          Text(
                            '• ${u.treebank} (${u.language}, ${u.alignment}): '
                            '${u.report.evaluatedTokens}/${u.report.goldTokens} tok · '
                            'UPOS ${(u.report.uposAccuracy * 100).toStringAsFixed(1)}% · '
                            'Lemma ${(u.report.lemmaAccuracy * 100).toStringAsFixed(1)}% · '
                            'Morph F1 ${u.report.morphF1 == null ? 'unavailable' : '${(u.report.morphF1! * 100).toStringAsFixed(1)}%'} · '
                            'UAS ${(u.report.uas * 100).toStringAsFixed(1)}% · '
                            'LAS ${(u.report.las * 100).toStringAsFixed(1)}%',
                            style: small,
                          ),
                      ],
                    ),
                  ),
                ),
              ],

              if (rr != null) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Stratified Text Reuse & Hard-Negative Controls',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Recall@5: ${((rr.recallAtK[5] ?? 0.0) * 100).toStringAsFixed(1)}% · '
                          'Mean Span IoU: ${rr.meanSpanIou?.toStringAsFixed(3) ?? 'unavailable'} (${rr.spanOverlapScored}) · '
                          'MRR: ${rr.baseReport.mrr.toStringAsFixed(3)} · '
                          'Hard-negative FP: ${rr.hardNegatives.triggeredCount}/${rr.hardNegatives.totalNegatives}',
                          style: small,
                        ),
                        const SizedBox(height: 6),
                        for (final s in rr.strata)
                          Text(
                            '• ${s.stratum}: ${s.matchedCount}/${s.goldCount} '
                            '(Recall ${(s.recall * 100).toStringAsFixed(0)}%, '
                            'Span IoU ${s.meanSpanIou?.toStringAsFixed(2) ?? 'unavailable'} (${s.spanOverlapScored}), '
                            'MRR ${s.mrr.toStringAsFixed(2)})',
                            style: small,
                          ),
                      ],
                    ),
                  ),
                ),
              ],

              if (sa != null) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Split Hygiene, Exclusions & Denominators',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Included: ${sa.includedRecords}/${sa.totalRecords} · '
                          'Excluded: ${sa.excludedRecords} · '
                          'Leakages: ${sa.leakages.length} (${sa.clean ? 'clean' : 'leak detected'})',
                          style: small,
                        ),
                        if (sa.exclusions.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text('Exclusions: ${sa.exclusions.join('; ')}', style: small),
                        ],
                      ],
                    ),
                  ),
                ),
              ],

              if (report.timings.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Cold vs. Warm Performance & Scaling',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 6),
                        for (final t in report.timings)
                          Text(
                            '• ${t.scaleLabel} (${t.tokenCount} tok): '
                            'cold idx ${t.coldIndexMs.toStringAsFixed(2)} ms · '
                            'warm idx ${t.warmIndexMs.toStringAsFixed(2)} ms · '
                            'warm q p50 ${t.warmQueryP50Ms.toStringAsFixed(2)} ms · '
                            'p95 ${t.warmQueryP95Ms.toStringAsFixed(2)} ms · '
                            '${t.indexBytes} B',
                            style: small,
                          ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 12),
              SelectableText('CLI reproduce: ${report.reproducibleCommand}', style: small),
            ],
          ),
        ),
      ),
    );
  }
}

class _RunDiffCard extends StatelessWidget {
  const _RunDiffCard({
    required this.diff,
    required this.changedOnly,
    required this.onToggleChangedOnly,
    required this.onCopy,
  });

  final StudyRunDiffReport diff;
  final bool changedOnly;
  final ValueChanged<bool> onToggleChangedOnly;
  final void Function(String label, String text) onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final small = theme.textTheme.bodySmall;
    final visible = diff.visibleCases;

    return Card(
      key: const ValueKey('bench-diff-card'),
      color: diff.hasRegressions ? colors.errorContainer.withValues(alpha: 0.35) : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  diff.hasRegressions ? Icons.warning_amber_rounded : Icons.compare_arrows,
                  size: 20,
                  color: diff.hasRegressions ? colors.error : colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Run Comparison: ${diff.baselineLabel} → ${diff.candidateLabel}',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Chip(
                  label: Text(
                    '${diff.regressedCount} regressed · ${diff.improvedCount} improved · '
                    '${diff.metricChangedCount} changed · ${diff.unchangedCount} unchanged',
                  ),
                ),
                FilterChip(
                  key: const ValueKey('bench-diff-changed-only'),
                  label: const Text('Changed only'),
                  selected: changedOnly,
                  onSelected: onToggleChangedOnly,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Private notes and restricted passage text are omitted from diff exports '
              '(stripped ${diff.sanitization.strippedNoteFields} notes, '
              '${diff.sanitization.strippedTextFields} text fields).',
              style: small?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('bench-diff-copy-md'),
                  icon: const Icon(Icons.description_outlined, size: 16),
                  label: const Text('Copy Diff Markdown'),
                  onPressed: () => onCopy('run diff Markdown', diff.toMarkdown()),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('bench-diff-copy-csv'),
                  icon: const Icon(Icons.table_chart_outlined, size: 16),
                  label: const Text('Copy Diff CSV'),
                  onPressed: () => onCopy('run diff CSV', diff.toCsv()),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('bench-diff-copy-json'),
                  icon: const Icon(Icons.data_object, size: 16),
                  label: const Text('Copy Diff JSON'),
                  onPressed: () => onCopy(
                    'run diff JSON',
                    const JsonEncoder.withIndent('  ').convert(diff.toJson()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (visible.isEmpty)
              Text('No case differences between baseline and current run.', style: small)
            else
              for (final c in visible.take(30))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    '• [${c.change.name}] ${c.caseId} (${c.metric}): '
                    '${c.baselineStatus ?? '-'} (${c.baselineValue ?? '-'}) → '
                    '${c.candidateStatus ?? '-'} (${c.candidateValue ?? '-'})'
                    '${c.delta == null ? '' : ' · Δ ${c.delta!.toStringAsFixed(4)}'}',
                    style: small?.copyWith(
                      color: c.change == StudyDiffChangeKind.regressed ? colors.error : null,
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
