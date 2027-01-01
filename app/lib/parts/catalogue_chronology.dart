import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../words/words.dart';

enum CatalogueDateOrder { source, oldest, newest }

String historicalDateKindLabel(HistoricalDateKind kind) => switch (kind) {
  HistoricalDateKind.birth => tr('Birth year'),
  HistoricalDateKind.death => tr('Death year'),
  HistoricalDateKind.floruit => tr('Activity year'),
};

String _coverageLabel(HistoricalDateCoverage coverage) => switch (coverage) {
  HistoricalDateCoverage.any => tr('Any date'),
  HistoricalDateCoverage.known => tr('Known dates only'),
  HistoricalDateCoverage.unknown => tr('Unknown dates only'),
};

String _orderLabel(CatalogueDateOrder order) => switch (order) {
  CatalogueDateOrder.source => tr('Catalogue order'),
  CatalogueDateOrder.oldest => tr('Oldest first'),
  CatalogueDateOrder.newest => tr('Newest first'),
};

String _precisionLabel(HistoricalDatePrecision precision) => switch (precision) {
  HistoricalDatePrecision.exactYear => tr('Exact year'),
  HistoricalDatePrecision.approximate => tr('Approximate date'),
  HistoricalDatePrecision.range => tr('Date range'),
};

/// Shared date filter/sort state for author groups, flat editions and facets.
class CatalogueDateSelection {
  CatalogueDateSelection({
    this.kind = HistoricalDateKind.death,
    this.coverage = HistoricalDateCoverage.any,
    this.from,
    this.through,
    this.order = CatalogueDateOrder.source,
  }) : range = from == null && through == null
           ? null
           : HistoricalDateBounds.fromYears(from: from, through: through) {
    if (coverage == HistoricalDateCoverage.unknown && range != null) {
      throw ArgumentError('Unknown dates have no bounds');
    }
  }

  final HistoricalDateKind kind;
  final HistoricalDateCoverage coverage;
  final HistoricalYear? from, through;
  final HistoricalDateBounds? range;
  final CatalogueDateOrder order;

  bool get filters => range != null || coverage != HistoricalDateCoverage.any;
  bool get sorts => order != CatalogueDateOrder.source;
  bool get active => filters || sorts;

  /// Keep the user's actual calendar and open endpoints visible after apply.
  String get summary {
    String year(HistoricalYear y) => '${y.year} ${y.era.name.toUpperCase()}';
    final lower = from, upper = through;
    return [
      historicalDateKindLabel(kind),
      if (lower != null && upper != null)
        '${year(lower)} – ${year(upper)}'
      else if (lower != null)
        tr('From {0}', [year(lower)])
      else if (upper != null)
        tr('Through {0}', [year(upper)])
      else
        _coverageLabel(coverage),
      if (sorts) _orderLabel(order),
    ].join(' · ');
  }

  bool matches(CatalogueAuthorChronology chronology, String? authorId) =>
      !filters || chronology.index.matches(authorId ?? '', kind, range: range, coverage: coverage);

  int compare(CatalogueAuthorChronology chronology, String? a, String? b) => sorts
      ? chronology.index.compareAuthors(
          a ?? '',
          b ?? '',
          kind,
          descending: order == CatalogueDateOrder.newest,
        )
      : 0;
}

class CatalogueChronologyDialog extends StatefulWidget {
  const CatalogueChronologyDialog(this.selection, {super.key});
  final CatalogueDateSelection selection;

  @override
  State<CatalogueChronologyDialog> createState() => _CatalogueChronologyDialogState();
}

class _CatalogueChronologyDialogState extends State<CatalogueChronologyDialog> {
  late HistoricalDateKind _kind = widget.selection.kind;
  late HistoricalDateCoverage _coverage = widget.selection.coverage;
  late CatalogueDateOrder _order = widget.selection.order;
  late HistoricalDateEra _fromEra = widget.selection.from?.era ?? HistoricalDateEra.ce;
  late HistoricalDateEra _throughEra = widget.selection.through?.era ?? HistoricalDateEra.ce;
  late final _from = TextEditingController(text: widget.selection.from?.year.toString() ?? '');
  late final _through = TextEditingController(
    text: widget.selection.through?.year.toString() ?? '',
  );
  String? _error;

  @override
  void dispose() {
    _from.dispose();
    _through.dispose();
    super.dispose();
  }

  void _apply() {
    (HistoricalYear?, bool) parseYear(TextEditingController field, HistoricalDateEra era) {
      final value = field.text.trim();
      if (value.isEmpty) return (null, true);
      if (!RegExp(r'^\d+$').hasMatch(value)) return (null, false);
      final parsed = int.tryParse(value);
      if (parsed == null || parsed < 1 || parsed > 100000) return (null, false);
      return (HistoricalYear(parsed, era), true);
    }

    final (from, fromOk) = _coverage == HistoricalDateCoverage.unknown
        ? (null, true)
        : parseYear(_from, _fromEra);
    final (through, throughOk) = _coverage == HistoricalDateCoverage.unknown
        ? (null, true)
        : parseYear(_through, _throughEra);
    if (!fromOk || !throughOk) {
      setState(() => _error = tr('Enter a positive year (1–100000).'));
      return;
    }
    final CatalogueDateSelection selection;
    try {
      selection = CatalogueDateSelection(
        kind: _kind,
        coverage: _coverage,
        from: from,
        through: through,
        order: _order,
      );
    } on FormatException {
      setState(() => _error = tr('The date range is reversed.'));
      return;
    }
    Navigator.pop(context, selection);
  }

  @override
  Widget build(BuildContext context) {
    final useBounds = _coverage != HistoricalDateCoverage.unknown;
    Widget bound(
      String label,
      TextEditingController controller,
      HistoricalDateEra era,
      ValueChanged<HistoricalDateEra> change,
    ) => Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            enabled: useBounds,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: label),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
        ),
        const SizedBox(width: 8),
        DropdownButton<HistoricalDateEra>(
          value: era,
          items: [
            for (final e in HistoricalDateEra.values)
              DropdownMenuItem(value: e, child: Text(e.name.toUpperCase())),
          ],
          onChanged: !useBounds
              ? null
              : (value) {
                  if (value != null) {
                    setState(() {
                      change(value);
                      _error = null;
                    });
                  }
                },
        ),
      ],
    );
    return AlertDialog(
      title: Text(tr('Historical dates')),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr('Date event')),
              DropdownButton<HistoricalDateKind>(
                value: _kind,
                isExpanded: true,
                items: [
                  for (final kind in HistoricalDateKind.values)
                    DropdownMenuItem(value: kind, child: Text(historicalDateKindLabel(kind))),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _kind = value);
                },
              ),
              DropdownButton<HistoricalDateCoverage>(
                value: _coverage,
                isExpanded: true,
                items: [
                  for (final coverage in HistoricalDateCoverage.values)
                    DropdownMenuItem(value: coverage, child: Text(_coverageLabel(coverage))),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _coverage = value;
                      _error = null;
                      if (value == HistoricalDateCoverage.unknown) {
                        _from.clear();
                        _through.clear();
                      }
                    });
                  }
                },
              ),
              const SizedBox(height: 8),
              bound(tr('Earliest year'), _from, _fromEra, (value) => _fromEra = value),
              const SizedBox(height: 8),
              bound(tr('Latest year'), _through, _throughEra, (value) => _throughEra = value),
              const SizedBox(height: 8),
              Text(
                tr('Leave either year blank for an open range. AH/BH conversions are approximate.'),
              ),
              if (_error case final error?)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
              const SizedBox(height: 12),
              Text(tr('Date order')),
              DropdownButton<CatalogueDateOrder>(
                value: _order,
                isExpanded: true,
                items: [
                  for (final order in CatalogueDateOrder.values)
                    DropdownMenuItem(value: order, child: Text(_orderLabel(order))),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _order = value);
                },
              ),
              Text(tr('Undated authors sort last. Only reviewed events are used.')),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, CatalogueDateSelection()),
          child: Text(tr('Clear dates')),
        ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
        FilledButton(onPressed: _apply, child: Text(tr('Apply date filters'))),
      ],
    );
  }
}

/// Dates retain the source's label, uncertainty, source and independent data
/// rights. These are author events, never edition publication dates.
class CatalogueAuthorDateEvidence extends StatelessWidget {
  const CatalogueAuthorDateEvidence(this.claims, {super.key});
  final List<AuthorDateClaim> claims;

  @override
  Widget build(BuildContext context) {
    if (claims.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context).textTheme;
    final summary = claims
        .map((claim) => '${historicalDateKindLabel(claim.kind)}: ${claim.originalLabel}')
        .join(' · ');
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 8),
      shape: const Border(),
      collapsedShape: const Border(),
      dense: true,
      visualDensity: VisualDensity.compact,
      title: Text(tr('Date evidence'), style: theme.titleSmall),
      subtitle: Text(summary, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.bodySmall),
      children: [
        for (final claim in claims)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${historicalDateKindLabel(claim.kind)}: ${claim.originalLabel}',
                    style: theme.bodyMedium,
                  ),
                  SelectableText(
                    [
                      _precisionLabel(claim.precision),
                      claim.source,
                      if (claim.sourceRevision.isNotEmpty)
                        '${tr('Revision')}: ${claim.sourceRevision}',
                      '${tr('Licence')}: ${claim.licence.id}',
                    ].join(' · '),
                    style: theme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
