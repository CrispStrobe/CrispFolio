import 'dart:async';

import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/hits.dart';
import '../parts/status_bar.dart';
import 'reader_page.dart';

/// Interactive assisted-discovery page ranking unusual constructions, diachronic
/// shifts, and possible literary allusions against an explicit reference corpus
/// with multiple-testing controls, alternative explanations, and an enforced
/// human-review gate (STUDY-07).
class HypothesesPage extends StatefulWidget {
  const HypothesesPage({super.key, required this.pack});

  final Pack pack;

  @override
  State<HypothesesPage> createState() => _HypothesesPageState();
}

class _HypothesesPageState extends State<HypothesesPage> {
  final Set<String> _refIds = {};
  bool _initialized = false;
  bool _working = false;
  bool _includeConstructions = true;
  bool _includeShifts = true;
  bool _includeAllusions = true;
  double _fdrAlpha = 0.05;
  HypothesisSuggestionReport? _report;
  final Map<String, HypothesisReviewStatus> _humanReviews = {};
  Object? _error;

  List<PackInfo> _referenceCandidates(Shelf shelf) => [
    for (final item in shelf.items)
      if (isText(item.info) && item.info.id != widget.pack.info.id) item.info,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final shelf = ShelfScope.of(context);
    for (final info in _referenceCandidates(shelf).take(4)) {
      _refIds.add(info.id);
    }
    if (_refIds.isNotEmpty) {
      unawaited(_scan(shelf));
    }
  }

  Future<void> _scan(Shelf shelf) async {
    if (_refIds.isEmpty) {
      setState(() {
        _report = null;
        _error = null;
      });
      return;
    }
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final refPacks = <Pack>[];
      for (final id in _refIds) {
        refPacks.add(await shelf.openTransient(id));
      }
      if (!mounted) return;
      final rep = suggestResearchHypotheses(
        [widget.pack],
        refPacks,
        fdrAlpha: _fdrAlpha,
        includeConstructions: _includeConstructions,
        includeShifts: _includeShifts,
        includeAllusions: _includeAllusions,
      );
      setState(() {
        _report = rep;
        _working = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _working = false;
        });
      }
    }
  }

  void _recordHumanReview(Shelf shelf, ResearchHypothesis h, HypothesisReviewStatus status) {
    setState(() => _humanReviews[h.id] = status);
    shelf.notices.say('Recorded human review: ${h.title} → ${status.name}');
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final refs = _referenceCandidates(shelf);
    final rep = _report;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Research hypotheses', overflow: TextOverflow.ellipsis),
        actions: [
          if (rep != null) ...[
            IconButton(
              key: const ValueKey('hypotheses-copy-md-btn'),
              tooltip: 'Copy Markdown report',
              icon: const Icon(Icons.article_outlined),
              onPressed: () {
                unawaited(Clipboard.setData(ClipboardData(text: rep.toMarkdown())));
                shelf.notices.say('Copied research hypotheses Markdown report');
              },
            ),
            IconButton(
              key: const ValueKey('hypotheses-copy-csv-btn'),
              tooltip: 'Copy CSV',
              icon: const Icon(Icons.table_chart_outlined),
              onPressed: () {
                unawaited(Clipboard.setData(ClipboardData(text: rep.toCsv())));
                shelf.notices.say('Copied research hypotheses CSV');
              },
            ),
          ],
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
              Container(
                key: const ValueKey('hypotheses-review-banner'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.primaryContainer.withValues(alpha: 0.35),
                  borderRadius: const BorderRadius.all(Radius.circular(8)),
                ),
                child: Text(
                  'Suggestions only — human review required. Unusual constructions, diachronic '
                  'shifts, and possible allusions are ranked against an explicit reference corpus '
                  'with Benjamini–Hochberg FDR + Bonferroni controls and alternative explanations, '
                  'and are never promoted to attributions automatically.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Explicit reference corpus (${_refIds.length} selected):',
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: 6),
              if (refs.isEmpty)
                const Message(
                  'Install at least one additional text to use as an explicit reference corpus.',
                )
              else ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final info in refs.take(16))
                      FilterChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(info.title),
                        selected: _refIds.contains(info.id),
                        onSelected: (on) => setState(() {
                          if (on) {
                            _refIds.add(info.id);
                          } else {
                            _refIds.remove(info.id);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilterChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Constructions'),
                      selected: _includeConstructions,
                      onSelected: (v) => setState(() => _includeConstructions = v),
                    ),
                    FilterChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Shifts'),
                      selected: _includeShifts,
                      onSelected: (v) => setState(() => _includeShifts = v),
                    ),
                    FilterChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Allusions'),
                      selected: _includeAllusions,
                      onSelected: (v) => setState(() => _includeAllusions = v),
                    ),
                    for (final alpha in const [0.05, 0.10])
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text('FDR α=$alpha'),
                        selected: _fdrAlpha == alpha,
                        onSelected: (_) => setState(() => _fdrAlpha = alpha),
                      ),
                    FilledButton.icon(
                      key: const ValueKey('hypotheses-scan-btn'),
                      onPressed: _working || _refIds.isEmpty ? null : () => unawaited(_scan(shelf)),
                      icon: const Icon(Icons.lightbulb_outline, size: 16),
                      label: Text(_working ? 'Scanning…' : 'Suggest'),
                    ),
                  ],
                ),
              ],
              if (_working) ...[const SizedBox(height: 10), const LinearProgressIndicator()],
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text('Error: $_error', style: TextStyle(color: colors.error)),
                ),
              if (rep != null) ...[
                const SizedBox(height: 12),
                Text(
                  '${rep.hypotheses.length} suggestion(s) from ${rep.totalTestsRun} tests · '
                  '${rep.fdrSignificantCount} pass BH-FDR (α=${rep.fdrAlpha})',
                  style: theme.textTheme.labelMedium,
                ),
                if (rep.ocrWarning.hasWarning) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colors.errorContainer.withValues(alpha: 0.55),
                      borderRadius: const BorderRadius.all(Radius.circular(8)),
                    ),
                    child: Text(
                      rep.ocrWarning.message,
                      style: theme.textTheme.bodySmall?.copyWith(color: colors.onErrorContainer),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                for (final h in rep.hypotheses)
                  () {
                    final status = _humanReviews[h.id] ?? h.reviewStatus;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Chip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(h.kind.name),
                                ),
                                Chip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(status.name),
                                ),
                                if (h.passesFdr)
                                  Chip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text('BH q=${h.fdrQValue.toStringAsFixed(3)}*'),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(h.title, style: theme.textTheme.titleSmall),
                            const SizedBox(height: 2),
                            Text(
                              '${h.summary} · raw p=${h.pValue.toStringAsFixed(4)} · '
                              'BH q=${h.fdrQValue.toStringAsFixed(4)} · '
                              '95% CI [${h.ciLow.toStringAsFixed(2)}, ${h.ciHigh.toStringAsFixed(2)}]',
                              style: theme.textTheme.bodySmall,
                            ),
                            if (h.alternativeExplanations.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Alternative explanations: ${h.alternativeExplanations.join('; ')}',
                                style: theme.textTheme.labelSmall?.copyWith(color: colors.tertiary),
                              ),
                            ],
                            if (h.evidence.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              for (final ev in h.evidence.take(2))
                                InkWell(
                                  onTap: () => unawaited(
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => ReaderPage(
                                          id: ev.packId,
                                          ref: ev.ref.isEmpty ? null : ev.ref,
                                          compared: ev.otherPackId.isNotEmpty
                                              ? [ev.otherPackId]
                                              : const [],
                                          parallelRef: ev.otherRef.isEmpty ? null : ev.otherRef,
                                        ),
                                      ),
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 2),
                                    child: Text(
                                      '${ev.packId} ${ev.ref}: ${ev.snippet}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: colors.primary,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(Icons.check, size: 15),
                                  label: const Text('Confirm'),
                                  onPressed: () => _recordHumanReview(
                                    shelf,
                                    h,
                                    HypothesisReviewStatus.confirmedByHuman,
                                  ),
                                ),
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(Icons.schedule, size: 15),
                                  label: const Text('Defer'),
                                  onPressed: () =>
                                      _recordHumanReview(shelf, h, HypothesisReviewStatus.deferred),
                                ),
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(Icons.close, size: 15),
                                  label: const Text('Reject'),
                                  onPressed: () =>
                                      _recordHumanReview(shelf, h, HypothesisReviewStatus.rejected),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
