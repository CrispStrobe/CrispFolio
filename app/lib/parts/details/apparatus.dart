part of '../details.dart';

/// Filterable manuscript apparatus view for a passage or passage range (`SCH-09`, `MED-32`).
///
/// Surfaces structured [ApparatusEntry] readings extracted via [extractApparatus]
/// without mutating the diplomatic base tokens of [pack], lets readers filter by
/// [VariantKind] (including transpositions), toggle uncertain readings and
/// overlapping spans, and optionally preview non-destructive abbreviation
/// expansions via [renderDiplomaticView].
class ManuscriptApparatusPanel extends StatefulWidget {
  const ManuscriptApparatusPanel({
    super.key,
    required this.pack,
    required this.passage,
    this.lastPassage,
  });

  final Pack pack;
  final int passage;
  final int? lastPassage;

  @override
  State<ManuscriptApparatusPanel> createState() => _ManuscriptApparatusPanelState();
}

class _ManuscriptApparatusPanelState extends State<ManuscriptApparatusPanel> {
  final Set<VariantKind> _selectedKinds = <VariantKind>{};
  bool _includeUncertain = true;
  bool _onlyOverlapping = false;
  bool _expandAbbreviations = false;

  List<ApparatusEntry> _entries() {
    final last = widget.lastPassage ?? widget.passage;
    return [for (var p = widget.passage; p <= last; p++) ...extractApparatus(widget.pack, p)];
  }

  static String _kindLabel(VariantKind kind) => switch (kind) {
    VariantKind.omission => tr('Omission'),
    VariantKind.addition => tr('Addition'),
    VariantKind.substitution => tr('Substitution'),
    VariantKind.transposition => tr('Transposition'),
    VariantKind.orthography => tr('Orthography'),
    VariantKind.expansion => tr('Expansion'),
    VariantKind.correction => tr('Correction'),
    VariantKind.lacuna => tr('Lacuna'),
    VariantKind.unclear => tr('Unclear'),
  };

  @override
  Widget build(BuildContext context) {
    final all = _entries();
    if (all.isEmpty) return const SizedBox.shrink();

    final presentKinds = [
      for (final kind in VariantKind.values)
        if (all.any((e) => e.kind == kind)) kind,
    ];
    final overlapIndices = overlappingApparatusIndices(all);
    final hasUncertain = all.any(
      (e) =>
          e.certainty == 'uncertain' ||
          e.kind == VariantKind.unclear ||
          e.kind == VariantKind.lacuna,
    );
    final hasExpansions = all.any((e) => e.kind == VariantKind.expansion);
    final visible = filterApparatus(
      all,
      kinds: _selectedKinds.isEmpty ? null : _selectedKinds,
      includeUncertain: _includeUncertain,
      onlyOverlapping: _onlyOverlapping,
    );
    final overlapEntries = {for (final i in overlapIndices) all[i]};
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final last = widget.lastPassage ?? widget.passage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle('${tr('Manuscript apparatus')} (${visible.length}/${all.length})'),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            FilterChip(
              label: Text(tr('All')),
              selected: _selectedKinds.isEmpty,
              onSelected: (_) => setState(_selectedKinds.clear),
            ),
            for (final kind in presentKinds)
              FilterChip(
                label: Text(_kindLabel(kind)),
                selected: _selectedKinds.contains(kind),
                onSelected: (on) => setState(() {
                  if (on) {
                    _selectedKinds.add(kind);
                  } else {
                    _selectedKinds.remove(kind);
                  }
                }),
              ),
          ],
        ),
        if (hasUncertain || overlapIndices.isNotEmpty || hasExpansions) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (hasUncertain)
                FilterChip(
                  label: Text(tr('Include uncertain')),
                  selected: _includeUncertain,
                  onSelected: (on) => setState(() => _includeUncertain = on),
                ),
              if (overlapIndices.isNotEmpty)
                FilterChip(
                  label: Text(tr('Overlapping only')),
                  selected: _onlyOverlapping,
                  onSelected: (on) => setState(() => _onlyOverlapping = on),
                ),
              if (hasExpansions)
                FilterChip(
                  label: Text(tr('Show expanded abbreviations')),
                  selected: _expandAbbreviations,
                  onSelected: (on) => setState(() => _expandAbbreviations = on),
                ),
            ],
          ),
        ],
        if (_expandAbbreviations && hasExpansions) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Directionality(
              textDirection: widget.pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
              child: SelectableText(
                [
                  for (var p = widget.passage; p <= last; p++)
                    renderDiplomaticView(widget.pack, p, expandAbbreviations: true),
                ].join('\n'),
                style: readingStyle(context, widget.pack.info.language, 16),
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
        if (visible.isEmpty)
          Text(tr('No readings match the current filters.'), style: theme.textTheme.bodySmall)
        else
          for (final entry in visible)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                border: Border.all(color: scheme.outlineVariant),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        _kindLabel(entry.kind),
                        style: theme.textTheme.labelMedium?.copyWith(color: scheme.primary),
                      ),
                      if (entry.certainty == 'uncertain')
                        Text(
                          tr('Uncertain'),
                          style: theme.textTheme.labelSmall?.copyWith(color: scheme.tertiary),
                        ),
                      if (overlapEntries.contains(entry))
                        Text(
                          tr('Overlapping span'),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      if (entry.anchor.citation.isNotEmpty)
                        Text(entry.anchor.citation, style: theme.textTheme.labelSmall),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Directionality(
                    textDirection: widget.pack.info.rightToLeft
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    child: Text(
                      entry.reading.isEmpty
                          ? (entry.lemma.isEmpty ? '—' : '${entry.lemma} → ∅')
                          : (entry.lemma.isEmpty
                                ? '+ ${entry.reading}'
                                : '${entry.lemma} → ${entry.reading}'),
                      style: readingStyle(context, widget.pack.info.language, 15),
                    ),
                  ),
                  if (entry.witnesses.isNotEmpty)
                    Text(
                      '${tr('Witnesses')}: ${entry.witnesses.join(', ')}',
                      style: theme.textTheme.bodySmall,
                    ),
                  if (entry.note.isNotEmpty) Text(entry.note, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
      ],
    );
  }
}
