import 'dart:async';
import 'dart:convert';

import 'package:file_selector/file_selector.dart' show openFile;
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/status_bar.dart';

/// Shared Flutter Reader GUI for `STUDY-13` Fixed-Review-Budget Multi-Stratum
/// Reuse Evaluation.
///
/// Runs the exact same [evaluateReuseAtBudget] engine as CLI `folio reuse-budget`
/// and MCP `reuse_budget_eval`, showing Recall@1/5/10 with 95% Wilson CIs,
/// judged precision at budget, hard-negative FP by stratum, HNSW vs. exact
/// cosine parity on identical vectors, and side-by-side misses & competing
/// sources across lexical, semantic, hybrid, and optional external baselines.
class ReuseBudgetPage extends StatefulWidget {
  const ReuseBudgetPage({
    super.key,
    this.initialBudget = 10,
    this.selectDataset,
    this.selectExternalBaseline,
  });

  final int initialBudget;
  final Future<({String path, String json})?> Function()? selectDataset;
  final Future<({String path, String json})?> Function()? selectExternalBaseline;

  @override
  State<ReuseBudgetPage> createState() => _ReuseBudgetPageState();
}

class _ReuseBudgetPageState extends State<ReuseBudgetPage> {
  late int _budget = widget.initialBudget;
  late ReuseBudgetDataset _dataset = builtinStudy13Dataset();
  ExternalReuseBaseline? _external = builtinStudy13PassimBaseline();
  late ReuseBudgetEvaluationReport _report;
  String? _datasetPath;
  String? _externalPath;
  String? _error;

  @override
  void initState() {
    super.initState();
    _recompute();
  }

  void _recompute() {
    _report = evaluateReuseAtBudget(
      _dataset,
      externalBaseline: _external,
      reviewBudget: _budget,
      datasetPath: _datasetPath,
      externalPath: _externalPath,
    );
  }

  Future<({String path, String json})?> _pickFile(
    Future<({String path, String json})?> Function()? override,
  ) async {
    if (override != null) return override();
    final file = await openFile();
    if (file == null) return null;
    return (path: file.path.isEmpty ? file.name : file.path, json: await file.readAsString());
  }

  Future<void> _openDataset() async {
    try {
      final picked = await _pickFile(widget.selectDataset);
      if (picked == null || !mounted) return;
      final decoded = jsonDecode(picked.json);
      if (decoded is! Map<String, Object?>) {
        setState(() => _error = 'Cannot load dataset JSON: expected a JSON object.');
        return;
      }
      final parsed = ReuseBudgetDataset.fromJson(decoded);
      setState(() {
        _dataset = parsed;
        _datasetPath = picked.path;
        _error = null;
        _recompute();
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Cannot load dataset JSON: $e');
    }
  }

  Future<void> _openExternal() async {
    try {
      final picked = await _pickFile(widget.selectExternalBaseline);
      if (picked == null || !mounted) return;
      final decoded = jsonDecode(picked.json);
      if (decoded is! Map<String, Object?>) {
        setState(() => _error = 'Cannot load external baseline JSON: expected a JSON object.');
        return;
      }
      final parsed = ExternalReuseBaseline.fromJson(
        decoded,
        rawSha256: sha256Hex(utf8.encode(picked.json)),
      );
      setState(() {
        _external = parsed;
        _externalPath = picked.path;
        _error = null;
        _recompute();
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Cannot load external baseline JSON: $e');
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
    final ann = report.annVsExact;

    return Scaffold(
      appBar: AppBar(title: const Text('Reuse Budget Evaluation')),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    key: const ValueKey('rb-open-dataset'),
                    icon: const Icon(Icons.folder_open),
                    label: const Text('Open dataset JSON'),
                    onPressed: _openDataset,
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('rb-open-external'),
                    icon: const Icon(Icons.compare_arrows),
                    label: const Text('Open external run'),
                    onPressed: _openExternal,
                  ),
                  for (final b in const [5, 10, 20])
                    ChoiceChip(
                      key: ValueKey('rb-budget-$b'),
                      label: Text('Budget $b'),
                      selected: _budget == b,
                      onSelected: (_) => setState(() {
                        _budget = b;
                        _recompute();
                      }),
                    ),
                ],
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!, style: TextStyle(color: colors.error)),
                ),
              const SizedBox(height: 10),
              Card(
                key: const ValueKey('rb-policy-banner'),
                color: colors.secondaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${report.datasetId} (v${report.datasetVersion}) · ${report.evidenceKind.name} · ${report.split}',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(ReuseBudgetEvaluationReport.attributionPolicy, style: small),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    key: const ValueKey('rb-copy-md'),
                    icon: const Icon(Icons.description_outlined, size: 16),
                    label: const Text('Copy Markdown'),
                    onPressed: () => _copy('reuse budget Markdown', report.toMarkdown()),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('rb-copy-misses'),
                    icon: const Icon(Icons.troubleshoot_outlined, size: 16),
                    label: const Text('Copy Misses'),
                    onPressed: () =>
                        _copy('side-by-side misses Markdown', report.toMissesMarkdown()),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('rb-copy-csv'),
                    icon: const Icon(Icons.table_chart_outlined, size: 16),
                    label: const Text('Copy CSV'),
                    onPressed: () => _copy('reuse budget CSV', report.toCsv()),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('rb-copy-json'),
                    icon: const Icon(Icons.data_object, size: 16),
                    label: const Text('Copy JSON'),
                    onPressed: () => _copy(
                      'reuse budget JSON',
                      const JsonEncoder.withIndent('  ').convert(report.toJson()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                key: const ValueKey('rb-channels-card'),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Channel Comparison (Top-$_budget Review Budget)',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      for (final c in report.channels)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.label, style: theme.textTheme.labelLarge),
                              Text(
                                'R@1 ${(c.recallAt1.point * 100).toStringAsFixed(1)}% · '
                                'R@5 ${(c.recallAt5.point * 100).toStringAsFixed(1)}% '
                                '(95% CI ${(c.recallAt5.low * 100).toStringAsFixed(0)}–${(c.recallAt5.high * 100).toStringAsFixed(0)}%) · '
                                'R@10 ${(c.recallAt10.point * 100).toStringAsFixed(1)}% · '
                                'MRR ${c.mrr.toStringAsFixed(3)}',
                                style: small,
                              ),
                              Text(
                                'Judged P@B ${(c.judgedPrecisionAtBudget.point * 100).toStringAsFixed(1)}% '
                                '(${c.positivesAtBudget}/${c.judgedAtBudget}, unjudged ${c.unjudgedAtBudget}) · '
                                'Hard-Neg FP ${(c.hardNegativeFpRate.point * 100).toStringAsFixed(1)}% · '
                                'Shared-Src ${(c.sharedSourceTriggerRate.point * 100).toStringAsFixed(1)}% · '
                                'Span IoU ${c.meanSpanIou == null ? 'n/a' : c.meanSpanIou!.toStringAsFixed(3)}',
                                style: small?.copyWith(color: colors.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                key: const ValueKey('rb-ann-card'),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Indexed HNSW vs. Exact Cosine (Same Vectors)',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      if (!ann.available)
                        Text('No passage vectors supplied in this dataset.', style: small)
                      else ...[
                        Text(
                          'Top-1 agreement: ${(ann.top1Agreement.point * 100).toStringAsFixed(1)}% '
                          '(${ann.top1Agreement.successes}/${ann.top1Agreement.total}) · '
                          'Top-5 overlap: ${(ann.top5Overlap * 100).toStringAsFixed(1)}% · '
                          'Top-10 overlap: ${(ann.top10Overlap * 100).toStringAsFixed(1)}%',
                          style: small,
                        ),
                        Text(
                          'Queries: ${ann.queryCount} (${ann.vectorDims}d) · '
                          'Max cosine delta: ${ann.maxCosineDelta.toStringAsFixed(5)} · '
                          'Recall@5 delta: ${ann.recallAt5Delta.toStringAsFixed(4)}',
                          style: small?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                key: const ValueKey('rb-misses-card'),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Side-by-Side Misses & Competing Sources (${report.missesAndCompetitors.length})',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      if (report.missesAndCompetitors.isEmpty)
                        Text('No misses or hard-negative confusions detected.', style: small)
                      else
                        for (final m in report.missesAndCompetitors)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${m.caseId} · ${m.targetPack}:${m.targetRef} → '
                                  '${m.expectedSourcePack}:${m.expectedSourceRef} '
                                  '[${m.stratum} · ${m.diagnosticTag}]',
                                  style: theme.textTheme.labelMedium,
                                ),
                                for (final ch in m.byChannel)
                                  Text(
                                    '  • ${ch.channelId}: ${ch.outcome}'
                                    '${ch.competingSources.isEmpty ? '' : ' · top: ${ch.competingSources.take(2).map((s) => '${s.sourcePack}:${s.sourceRef} (${s.disposition}, ${s.score.toStringAsFixed(2)})').join(', ')}'}',
                                    style: small,
                                  ),
                              ],
                            ),
                          ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SelectableText('CLI reproduce: ${report.reproducibleCommand}', style: small),
            ],
          ),
        ),
      ),
    );
  }
}
