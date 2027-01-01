import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';

/// Universal Flutter UI for any declarative [CommentaryMapDocument]
/// (`.commentary-map.json` / `.commentary-map.json.gz`), supporting arbitrary
/// traditions and citation schemes (Maimonides, Avicenna, Averroes, Aristotle,
/// Plato, Proclus, Aquinas, etc.) without work-specific hardcoding.
class CommentaryMapPage extends StatefulWidget {
  const CommentaryMapPage({
    super.key,
    required this.document,
    this.initialFromKey,
    this.initialRef,
  });

  final CommentaryMapDocument document;
  final String? initialFromKey;
  final String? initialRef;

  @override
  State<CommentaryMapPage> createState() => _CommentaryMapPageState();
}

class _CommentaryMapPageState extends State<CommentaryMapPage> {
  late String _fromKey;
  late final TextEditingController _refController;
  String? _groupFilter;
  bool _gapsOnly = false;
  final Map<String, CommentaryLinkReviewRecord> _reviews = {};
  Map<String, Pack> _installedPacks = const {};
  bool _loadedPacks = false;

  CommentaryMapDocument get _doc => widget.document;

  @override
  void initState() {
    super.initState();
    final requestedFrom = widget.initialFromKey;
    _fromKey = (requestedFrom != null && _doc.editionFor(requestedFrom) != null)
        ? _doc.editionFor(requestedFrom)!.key
        : _doc.baseKey;
    final defaultRef = widget.initialRef ?? (_doc.units.isNotEmpty ? _doc.units.first.id : '');
    _refController = TextEditingController(text: defaultRef);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedPacks) {
      _loadedPacks = true;
      unawaited(_loadInstalledMapPacks());
    }
  }

  @override
  void dispose() {
    _refController.dispose();
    super.dispose();
  }

  Future<void> _loadInstalledMapPacks() async {
    final shelf = ShelfScope.maybeOf(context);
    if (shelf == null) return;
    final wantedIds = {
      for (final ed in _doc.editions)
        if (ed.packId.isNotEmpty) ed.packId.toLowerCase(),
    };
    final found = <String, Pack>{};
    for (final info in shelf.packs) {
      if (wantedIds.contains(info.id.toLowerCase()) || _doc.editionFor(info.id) != null) {
        try {
          found[info.id] = await shelf.open(info.id);
        } catch (_) {
          // Ignore unreadable packs; declarative map remains browsable offline.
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

  bool _isRtlLanguage(String lang) => const {'ar', 'he', 'jrb', 'fa', 'syc', 'arc'}.contains(lang);

  Future<void> _reviewLink(CommentaryCandidateLink link) async {
    final reviewEdKey = link.targetKey == _doc.baseKey ? link.sourceKey : link.targetKey;
    final existing =
        _reviews['${link.unitId.toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '')}|${reviewEdKey.toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '')}'];
    var status = existing?.status ?? link.reviewStatus;
    final reviewerCtrl = TextEditingController(text: existing?.reviewer ?? '');
    final refCtrl = TextEditingController(text: existing?.reviewedRef ?? link.targetRef ?? '');
    final noteCtrl = TextEditingController(text: existing?.note ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Review ${link.unitLabel} · $reviewEdKey'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Human review updates only this session overlay until exported. '
                  'Candidate links stay unreviewed unless verified.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in CommentaryLinkReviewStatus.values)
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
        final rec = CommentaryLinkReviewRecord(
          unitId: link.unitId,
          editionKey: reviewEdKey,
          status: status,
          candidateRef: link.targetRef,
          reviewedRef: refCtrl.text.trim().isEmpty ? null : refCtrl.text.trim(),
          reviewer: reviewerCtrl.text.trim(),
          note: noteCtrl.text.trim(),
        );
        if (status == CommentaryLinkReviewStatus.unreviewedCandidate && rec.note.isEmpty) {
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
    final resolution = _doc.resolve(
      _refController.text,
      from: _fromKey,
      reviews: _reviews,
      installedPacks: _installedPacks,
    );
    final coverage = _doc.coverageReport(
      group: _groupFilter,
      gapsOnly: _gapsOnly,
      reviews: _reviews,
    );
    final groups = _doc.groups;

    return Scaffold(
      appBar: AppBar(
        title: Text(_doc.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            key: const ValueKey('cmap-copy-tsv'),
            tooltip: 'Copy TSV',
            icon: const Icon(Icons.table_chart_outlined),
            onPressed: () =>
                _copy('TSV', resolution != null ? resolution.toTsv() : coverage.toTsv()),
          ),
          IconButton(
            key: const ValueKey('cmap-copy-markdown'),
            tooltip: 'Copy Markdown',
            icon: const Icon(Icons.description_outlined),
            onPressed: () => _copy(
              'Markdown',
              resolution != null ? resolution.toMarkdown() : coverage.toMarkdown(),
            ),
          ),
          IconButton(
            key: const ValueKey('cmap-copy-json'),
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
          // Explicit candidate disclosure banner.
          Container(
            key: const ValueKey('cmap-disclosure-banner'),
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
                  'Bidirectional commentary map · ${_doc.id}',
                  style: theme.textTheme.titleSmall?.copyWith(color: scheme.onTertiaryContainer),
                ),
                const SizedBox(height: 4),
                Text(
                  _doc.disclosure,
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onTertiaryContainer),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text('${coverage.totalUnits} units'),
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

          // Direction & unit controls.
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
                      for (final ed in _doc.editions)
                        ChoiceChip(
                          key: ValueKey('cmap-from-${ed.key}'),
                          label: Text('${ed.displayName} (${ed.role.wireName})'),
                          selected: _fromKey == ed.key,
                          onSelected: (_) => setState(() => _fromKey = ed.key),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const ValueKey('cmap-ref-input'),
                    controller: _refController,
                    decoration: const InputDecoration(
                      labelText: 'Unit / chapter / section reference',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  if (_doc.units.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final u in _doc.units.take(6))
                          ActionChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(u.label),
                            onPressed: () => setState(() => _refController.text = u.id),
                          ),
                      ],
                    ),
                  ],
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
                  'Enter any unit reference from "${_doc.title}" to inspect bidirectional links and export gaps.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            )
          else ...[
            Text(
              '${resolution.unit.label} · ${resolution.fromEdition.displayName} → ${resolution.links.length} editions',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            if (resolution.sourceHasGap)
              Container(
                key: const ValueKey('cmap-source-gap-banner'),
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
                key: ValueKey('cmap-link-${link.targetKey}'),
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
                            '${link.targetAuthor.isNotEmpty ? link.targetAuthor : link.targetKey} '
                            '(${link.targetKey} · ${link.targetRole.wireName})',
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
                        '${link.direction} · ${link.targetPackId.isEmpty ? link.targetKey : link.targetPackId}',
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
                        Builder(
                          builder: (context) {
                            final lang = _doc.editionFor(link.targetKey)?.language ?? '';
                            return Directionality(
                              textDirection: _isRtlLanguage(lang)
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
                              child: Text(link.targetIncipit!, style: theme.textTheme.bodySmall),
                            );
                          },
                        ),
                      ],
                      if (link.lexicalOverlapTokens.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Heuristic lexical overlap (${link.lexicalOverlapTokens.length}; not verification): '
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
                          key: ValueKey('cmap-review-btn-${link.targetKey}'),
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
              title: const Text('Coverage & Export Gaps'),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('All groups'),
                      selected: _groupFilter == null,
                      onSelected: (_) => setState(() => _groupFilter = null),
                    ),
                    for (final g in groups)
                      if (g != 'All')
                        ChoiceChip(
                          label: Text(g),
                          selected: _groupFilter == g,
                          onSelected: (_) => setState(() => _groupFilter = g),
                        ),
                    FilterChip(
                      key: const ValueKey('cmap-gaps-only-chip'),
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
                    title: Text(
                      '${ec.edition.displayName} (${ec.edition.key} · ${ec.edition.role.wireName})',
                    ),
                    subtitle: Text(
                      [
                        for (final g in coverage.groups)
                          '$g ${ec.groupPopulated[g] ?? 0}/${ec.groupTotals[g] ?? 0}',
                        if (ec.edition.sha256.length >= 10)
                          'SHA-256 ${ec.edition.sha256.substring(0, 10)}',
                      ].join(' · '),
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
                    'Units with export gaps (${coverage.units.length})',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final u in coverage.units.take(30))
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            '${u.label} (-${u.missingEditions(_doc.commentaryKeys).length})',
                          ),
                          onPressed: () => setState(() => _refController.text = u.id),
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
