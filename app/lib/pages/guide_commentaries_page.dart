import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';

/// Shared Flutter UI for `SCH-01`: bidirectional positional chapter links
/// between Maimonides' *Guide for the Perplexed* (Ibn Tibbon Hebrew) and its
/// five medieval Hebrew commentaries (Efodi, Asher Crescas, Isaac Abarbanel,
/// Shem Tov, Moses Narboni), showing explicit export gaps, honest unreviewed
/// candidate labels, optional in-session human review tagging, live incipit
/// previews when packs are installed, and TSV/Markdown/JSON exports.
class GuideCommentariesPage extends StatefulWidget {
  const GuideCommentariesPage({
    super.key,
    this.initialFromKey = 'guide',
    this.initialRef = 'Part 2.1.1',
  });

  final String initialFromKey;
  final String initialRef;

  @override
  State<GuideCommentariesPage> createState() => _GuideCommentariesPageState();
}

class _GuideCommentariesPageState extends State<GuideCommentariesPage> {
  late String _fromKey;
  late final TextEditingController _refController;
  int? _partFilter;
  bool _gapsOnly = false;
  final Map<String, GuideLinkReviewRecord> _reviews = {};
  Map<String, Pack> _installedPacks = const {};
  bool _loadedPacks = false;

  @override
  void initState() {
    super.initState();
    _fromKey = GuideChapterIndex.normalizeEditionKey(widget.initialFromKey) ?? 'guide';
    _refController = TextEditingController(text: widget.initialRef);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedPacks) {
      _loadedPacks = true;
      unawaited(_loadInstalledGuidePacks());
    }
  }

  @override
  void dispose() {
    _refController.dispose();
    super.dispose();
  }

  Future<void> _loadInstalledGuidePacks() async {
    final shelf = ShelfScope.maybeOf(context);
    if (shelf == null) return;
    final found = <String, Pack>{};
    for (final info in shelf.packs) {
      if (GuideChapterIndex.normalizeEditionKey(info.id) != null) {
        try {
          found[info.id] = await shelf.open(info.id);
        } catch (_) {
          // Ignore unreadable packs; candidate links remain inspectable offline.
        }
      }
    }
    if (!mounted || found.isEmpty) return;
    setState(() => _installedPacks = found);
  }

  void _copy(String label, String text) {
    unawaited(Clipboard.setData(ClipboardData(text: text)));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Copied $label')));
  }

  Future<void> _reviewLink(GuideCandidateLink link) async {
    final commentaryKey = link.targetKey == 'guide' ? link.sourceKey : link.targetKey;
    final existing = _reviews['${link.guideRef}|$commentaryKey'];
    var status = existing?.status ?? link.reviewStatus;
    final reviewerCtrl = TextEditingController(text: existing?.reviewer ?? '');
    final refCtrl = TextEditingController(text: existing?.reviewedRef ?? link.targetRef ?? '');
    final noteCtrl = TextEditingController(text: existing?.note ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Review ${link.guideRef} · $commentaryKey'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Human review updates only this session overlay until exported. '
                  'Positional matches stay unreviewed unless verified.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in GuideLinkReviewStatus.values)
                      ChoiceChip(
                        label: Text(s.label),
                        selected: status == s,
                        onSelected: (_) => setDialogState(() => status = s),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: refCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Reviewed ref (optional)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: reviewerCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Reviewer initials / name',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Incipit / collation note',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      setState(() {
        final rec = GuideLinkReviewRecord(
          guideRef: link.guideRef,
          commentaryKey: commentaryKey,
          status: status,
          candidateRef: link.targetRef,
          reviewedRef: refCtrl.text.trim().isEmpty ? null : refCtrl.text.trim(),
          reviewer: reviewerCtrl.text.trim(),
          note: noteCtrl.text.trim(),
        );
        if (status == GuideLinkReviewStatus.unreviewedCandidate && rec.note.isEmpty) {
          _reviews.remove(rec.compositeKey);
        } else {
          _reviews[rec.compositeKey] = rec;
        }
      });
    }
    reviewerCtrl.dispose();
    refCtrl.dispose();
    noteCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final idx = GuideChapterIndex.canonical;
    final resolution = idx.resolve(
      _refController.text,
      from: _fromKey,
      reviews: _reviews,
      installedPacks: _installedPacks,
    );
    final coverage = idx.coverageReport(part: _partFilter, gapsOnly: _gapsOnly, reviews: _reviews);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Guide & 5 Commentaries'),
        actions: [
          IconButton(
            key: const ValueKey('guide-copy-tsv'),
            tooltip: 'Copy TSV',
            icon: const Icon(Icons.table_chart_outlined),
            onPressed: () =>
                _copy('TSV', resolution != null ? resolution.toTsv() : coverage.toTsv()),
          ),
          IconButton(
            key: const ValueKey('guide-copy-markdown'),
            tooltip: 'Copy Markdown',
            icon: const Icon(Icons.description_outlined),
            onPressed: () => _copy(
              'Markdown',
              resolution != null ? resolution.toMarkdown() : coverage.toMarkdown(),
            ),
          ),
          IconButton(
            key: const ValueKey('guide-copy-json'),
            tooltip: 'Copy JSON',
            icon: const Icon(Icons.data_object),
            onPressed: () => _copy(
              'JSON',
              const JsonEncoder.withIndent('  ')
                  .convert(resolution != null ? resolution.toJson() : coverage.toJson()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Explicit unreviewed positional candidate disclosure banner.
          Container(
            key: const ValueKey('guide-disclosure-banner'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.tertiaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: scheme.tertiary.withValues(alpha: 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Unreviewed positional candidates · Bidirectional index',
                  style: theme.textTheme.titleSmall?.copyWith(color: scheme.onTertiaryContainer),
                ),
                const SizedBox(height: 4),
                Text(
                  GuideChapterIndex.defaultDisclosure,
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onTertiaryContainer),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text('${coverage.totalChapters} chapters'),
                    ),
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text('${coverage.totalCandidateLinks} candidates'),
                    ),
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text('${coverage.totalGaps} export gaps'),
                    ),
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        '${coverage.reviewedLinks} reviewed / ${coverage.unreviewedLinks} unreviewed',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Direction & chapter controls.
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Direction (resolve from edition)', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final ed in idx.editions)
                        ChoiceChip(
                          key: ValueKey('guide-from-${ed.key}'),
                          label: Text(ed.key == 'guide' ? 'Guide (Ibn Tibbon)' : ed.author),
                          selected: _fromKey == ed.key,
                          onSelected: (_) => setState(() => _fromKey = ed.key),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const ValueKey('guide-ref-input'),
                    controller: _refController,
                    decoration: const InputDecoration(
                      labelText: 'Chapter reference (e.g. Part 2.1.1, II.19, 1.4, 3.51)',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final preset in const [
                        ('Part 1.1.1', 'I.1'),
                        ('Part 1.4.1', 'I.4 (Crescas gap)'),
                        ('Part 2.1.1', 'II.1 (Abarbanel gap)'),
                        ('Part 2.19.1', 'II.19 (Abarbanel 1st)'),
                        ('Part 3.51.1', 'III.51'),
                      ])
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(preset.$2),
                          onPressed: () => setState(() => _refController.text = preset.$1),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Bidirectional resolution results.
          if (resolution == null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  'Enter a Guide chapter reference (Parts 1.1–1.76, 2.1–2.48, 3.1–3.54) to inspect bidirectional links and export gaps.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            )
          else ...[
            Text(
              '${resolution.chapterLabel} · ${resolution.fromEdition.key == "guide" ? "Guide → 5 Commentaries" : "${resolution.fromEdition.author} → Guide & 4 Siblings"}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            if (resolution.sourceHasGap)
              Container(
                key: const ValueKey('guide-source-gap-banner'),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.errorContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  resolution.sourceGapNotice ?? 'Source export gap.',
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onErrorContainer),
                ),
              ),
            for (final link in resolution.links)
              Card(
                key: ValueKey('guide-link-${link.targetKey}'),
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${link.targetAuthor} (${link.targetKey})',
                            style: theme.textTheme.titleSmall,
                          ),
                          Chip(
                            visualDensity: VisualDensity.compact,
                            backgroundColor: link.isGap
                                ? scheme.errorContainer
                                : (link.reviewStatus.isReviewed
                                      ? scheme.primaryContainer
                                      : scheme.secondaryContainer),
                            label: Text(link.reviewLabel),
                          ),
                          if (!link.isGap && link.targetRef != null)
                            Text(
                              link.targetRef!,
                              style: theme.textTheme.labelMedium?.copyWith(color: scheme.primary),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${link.direction} · ${link.targetPackId}',
                        style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      if (link.gapNotice != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          link.gapNotice!,
                          style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
                        ),
                      ],
                      if (link.reviewNote.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Review (${link.reviewer.isEmpty ? "session" : link.reviewer}): ${link.reviewNote}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                      if (link.targetIncipit != null) ...[
                        const SizedBox(height: 6),
                        Directionality(
                          textDirection: TextDirection.rtl,
                          child: Text(link.targetIncipit!, style: theme.textTheme.bodySmall),
                        ),
                      ],
                      if (link.lexicalOverlapTokens.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Heuristic Hebrew overlap (${link.lexicalOverlapTokens.length}; not verification): '
                          '${link.lexicalOverlapTokens.take(6).join(", ")}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          key: ValueKey('guide-review-btn-${link.targetKey}'),
                          icon: const Icon(Icons.rate_review_outlined, size: 16),
                          label: const Text('Review link'),
                          onPressed: () => unawaited(_reviewLink(link)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],

          const SizedBox(height: 8),
          // Coverage & Gaps Explorer.
          Card(
            child: ExpansionTile(
              initiallyExpanded: true,
              title: const Text('Coverage & Export Gaps (Parts I–III)'),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('All Parts'),
                      selected: _partFilter == null,
                      onSelected: (_) => setState(() => _partFilter = null),
                    ),
                    for (final p in const [1, 2, 3])
                      ChoiceChip(
                        label: Text('Part $p'),
                        selected: _partFilter == p,
                        onSelected: (_) => setState(() => _partFilter = p),
                      ),
                    FilterChip(
                      key: const ValueKey('guide-gaps-only-chip'),
                      label: const Text('Gaps only'),
                      selected: _gapsOnly,
                      onSelected: (v) => setState(() => _gapsOnly = v),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final ec in coverage.editions)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('${ec.edition.author} (${ec.edition.key})'),
                    subtitle: Text(
                      'I ${ec.partPopulated[0]}/${ec.partTotals[0]} · '
                      'II ${ec.partPopulated[1]}/${ec.partTotals[1]} · '
                      'III ${ec.partPopulated[2]}/${ec.partTotals[2]} · '
                      'SHA-256 ${ec.edition.sha256.substring(0, 10)}',
                    ),
                    trailing: Text(
                      ec.totalGaps == 0 ? '0 gaps' : '${ec.totalGaps} gaps',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: ec.totalGaps == 0 ? scheme.primary : scheme.error,
                      ),
                    ),
                  ),
                if (_gapsOnly) ...[
                  const Divider(),
                  Text(
                    'Chapters with export gaps (${coverage.rows.length})',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final row in coverage.rows.take(30))
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text('${row.chapterLabel} (-${row.missingCommentaries.length})'),
                          onPressed: () => setState(() => _refController.text = row.guideRef),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
