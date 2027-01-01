import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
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
  const BenchmarkPage({super.key, this.includeTimings = true});

  final bool includeTimings;

  @override
  State<BenchmarkPage> createState() => _BenchmarkPageState();
}

class _BenchmarkPageState extends State<BenchmarkPage> {
  late bool _includeTimings = widget.includeTimings;
  late StudyBenchmarkReport _report;

  @override
  void initState() {
    super.initState();
    _run();
  }

  void _run() {
    _report = runBuiltinStudyBenchmark(
      environment: const BenchmarkEnvironment(
        surface: 'reader-gui',
        platform: 'flutter',
        cpuCount: 1,
      ),
      includeTimings: _includeTimings,
    );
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
            onPressed: () => setState(_run),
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
                                      '${a.metric}: expected ${a.expected.toStringAsFixed(3)} · '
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
                          'Mean Span IoU: ${rr.meanSpanIou.toStringAsFixed(3)} · '
                          'MRR: ${rr.baseReport.mrr.toStringAsFixed(3)} · '
                          'Hard-negative FP: ${rr.hardNegatives.triggeredCount}/${rr.hardNegatives.totalNegatives}',
                          style: small,
                        ),
                        const SizedBox(height: 6),
                        for (final s in rr.strata)
                          Text(
                            '• ${s.stratum}: ${s.matchedCount}/${s.goldCount} '
                            '(Recall ${(s.recall * 100).toStringAsFixed(0)}%, '
                            'Span IoU ${s.meanSpanIou.toStringAsFixed(2)}, '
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
