import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../words/words.dart';

typedef CatalogueSelections = Map<CatalogueFacetDimension, CatalogueFacetSelection>;

String _dimensionLabel(CatalogueFacetDimension dimension) => switch (dimension) {
  CatalogueFacetDimension.subject => tr('Research subject'),
  CatalogueFacetDimension.form => tr('Literary form'),
  CatalogueFacetDimension.tradition => tr('Tradition'),
  CatalogueFacetDimension.region => tr('Region'),
};

String _tagLabel(String path) => switch (path) {
  'philosophy' => tr('Philosophy'),
  'ethics' => tr('Ethics'),
  'epistemology' => tr('Epistemology'),
  'metaphysics' => tr('Metaphysics'),
  'natural-philosophy' => tr('Natural philosophy'),
  'political-philosophy' => tr('Political philosophy'),
  'logic' => tr('Logic'),
  'law' => tr('Law'),
  'religious-law' => tr('Religious law'),
  'religion' => tr('Religion'),
  'science' => tr('Science'),
  'medicine' => tr('Medicine'),
  'history' => tr('History'),
  'theology' => tr('Theology'),
  'apologetics' => tr('Apologetics'),
  'mysticism' => tr('Mysticism'),
  'dialogue' => tr('Dialogue'),
  'autobiography' => tr('Autobiography'),
  'poetry' => tr('Poetry'),
  'epic' => tr('Epic'),
  'aphorisms' => tr('Aphorisms'),
  'scholastic-question' => tr('Scholastic question'),
  'treatise' => tr('Treatise'),
  'refutation' => tr('Refutation'),
  'apology' => tr('Apology'),
  'peripatetic' => tr('Peripatetic'),
  'platonic' => tr('Platonic'),
  'neoplatonic' => tr('Neoplatonic'),
  'stoic' => tr('Stoic'),
  'patristic' => tr('Patristic'),
  'ashari-kalam' => tr('Ashari kalam'),
  'ishraqi' => tr('Illuminationist'),
  'transcendent-theosophy' => tr('Transcendent theosophy'),
  'akbarian' => tr('Akbarian Sufism'),
  'jewish-philosophy' => tr('Jewish philosophy'),
  'scholasticism' => tr('Scholasticism'),
  'classical-yoga' => tr('Classical Yoga'),
  'buddhist' => tr('Buddhist'),
  'rationalism' => tr('Rationalism'),
  'early-modern' => tr('Early modern'),
  'empiricism' => tr('Empiricism'),
  'enlightenment' => tr('Enlightenment'),
  'german-idealism' => tr('German Idealism'),
  'existentialism' => tr('Existentialism'),
  'mediterranean' => tr('Mediterranean'),
  'greece' => tr('Greece'),
  'italy' => tr('Italy'),
  'egypt' => tr('Egypt'),
  'north-africa' => tr('North Africa'),
  'al-andalus' => tr('Al-Andalus'),
  'west-asia' => tr('West Asia'),
  'levant' => tr('Levant'),
  'iraq' => tr('Iraq'),
  'iran' => tr('Iran'),
  'europe' => tr('Europe'),
  'france' => tr('France'),
  'netherlands' => tr('Netherlands'),
  'britain' => tr('Britain'),
  'germany' => tr('Germany'),
  'denmark' => tr('Denmark'),
  'south-asia' => tr('South Asia'),
  'india' => tr('India'),
  _ => path,
};

String _pathLabel(String path) => path.split('/').map(_tagLabel).join(' › ');

/// Distinct eligible classification assertions, not claims about the licence or
/// origin of the edition itself. Retain the stable target and original evidence.
List<CatalogueFacetClaim> catalogueEvidenceFor(
  Iterable<PackInfo> editions, {
  required bool forStore,
}) {
  final index = CataloguePilotIndex(forStore: forStore);
  final claims =
      <
        (CatalogueFacetDimension, CatalogueFacetScope, String, String?, String, String, String),
        CatalogueFacetClaim
      >{};
  for (final edition in editions) {
    for (final claim in index.claimsFor(edition)) {
      claims[(
            claim.dimension,
            claim.scope,
            claim.targetId,
            claim.path,
            claim.source,
            claim.sourceRevision,
            claim.licence.id,
          )] =
          claim;
    }
  }
  return claims.values.toList();
}

/// The exact scope, primary evidence and reuse terms of a classification.
/// Empty evidence is not a verified absence or a claim of affiliation.
class CatalogueFacetEvidence extends StatelessWidget {
  const CatalogueFacetEvidence(this.claims, {super.key});
  final List<CatalogueFacetClaim> claims;

  @override
  Widget build(BuildContext context) {
    if (claims.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('Classification evidence'), style: theme.titleSmall),
          for (final claim in claims)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_dimensionLabel(claim.dimension)}: '
                    '${claim.path == null ? tr('Verified absence') : _pathLabel(claim.path!)}'
                    '${claim.primary ? ' (${tr('Primary subject')})' : ''}',
                    style: theme.bodyMedium,
                  ),
                  SelectableText(
                    [
                      tr(switch (claim.scope) {
                        CatalogueFacetScope.author => 'Author-level classification',
                        CatalogueFacetScope.work => 'Work-level classification',
                        CatalogueFacetScope.edition => 'Edition-level classification',
                      }),
                      claim.targetId,
                      if (claim.certainty == CatalogueFacetCertainty.provisional)
                        tr('Provisional classification'),
                      '${tr('Source')}: ${claim.source}',
                      if (claim.sourceRevision.isNotEmpty)
                        '${tr('Revision')}: ${claim.sourceRevision}',
                      '${tr('Licence')}: ${claim.licence.id}',
                    ].join(' · '),
                    style: theme.bodySmall,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Counts are per eligible edition, intersected with the other dimensions;
/// tags in the dimension being edited are not pre-filtered by themselves.
class CatalogueFacetDialog extends StatefulWidget {
  const CatalogueFacetDialog({super.key, required this.rows, required this.selections});

  final List<List<CatalogueFacetClaim>> rows;
  final CatalogueSelections selections;

  @override
  State<CatalogueFacetDialog> createState() => _CatalogueFacetDialogState();
}

class _CatalogueFacetDialogState extends State<CatalogueFacetDialog> {
  late final _selected = Map.of(widget.selections);
  CatalogueFacetDimension _dimension = CatalogueFacetDimension.subject;

  CatalogueFacetSelection get _selection =>
      _selected[_dimension] ?? CatalogueFacetSelection(dimension: _dimension);

  void _set({
    Iterable<String> paths = const [],
    CatalogueFacetCoverage? coverage,
    CatalogueFacetMatch? mode,
  }) {
    setState(() {
      if (paths.isEmpty && coverage == null) {
        _selected.remove(_dimension);
      } else {
        _selected[_dimension] = CatalogueFacetSelection(
          dimension: _dimension,
          paths: paths,
          coverage: coverage,
          mode: mode ?? _selection.mode,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final selection = _selection;
    final rows = widget.rows.where(
      (row) =>
          matchesCatalogueFacets(row, _selected.values.where((s) => s.dimension != _dimension)),
    );
    final counts = countCatalogueFacets(rows, _dimension);
    final paths = {...counts.tags.keys, ...selection.paths}.toList()..sort();
    return AlertDialog(
      title: Text(tr('Catalogue facets')),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr(
                  'Counts are eligible editions in the current search. Unclassified means evidence is missing.',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final dimension in CatalogueFacetDimension.values)
                    ChoiceChip(
                      label: Text(
                        '${_dimensionLabel(dimension)}${_selected.containsKey(dimension) ? ' ✓' : ''}',
                      ),
                      selected: _dimension == dimension,
                      onSelected: (_) => setState(() => _dimension = dimension),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (paths.isNotEmpty)
                Wrap(
                  spacing: 6,
                  children: [
                    for (final mode in CatalogueFacetMatch.values)
                      ChoiceChip(
                        label: Text(
                          tr(mode == CatalogueFacetMatch.any ? 'Match any tag' : 'Match all tags'),
                        ),
                        selected: selection.mode == mode,
                        onSelected: selection.paths.isEmpty
                            ? null
                            : (_) => _set(paths: selection.paths, mode: mode),
                      ),
                  ],
                ),
              for (final path in paths)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${_pathLabel(path)} · ${grouped(counts.tags[path] ?? 0)}'),
                  value: selection.paths.contains(path),
                  onChanged: (value) {
                    final next = {...selection.paths};
                    if (value == true) {
                      next.add(path);
                    } else {
                      next.remove(path);
                    }
                    _set(paths: next);
                  },
                ),
              for (final (coverage, label, count) in [
                (CatalogueFacetCoverage.unknown, tr('Unclassified'), counts.unknown),
                (CatalogueFacetCoverage.none, tr('Verified absence'), counts.none),
              ])
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('$label · ${grouped(count)}'),
                  value: selection.coverage == coverage,
                  onChanged: (value) => _set(coverage: value == true ? coverage : null),
                ),
              if (paths.isEmpty) Text(tr('No reviewed tags in this selection.')),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(onPressed: () => _set(), child: Text(tr('Clear this facet'))),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
        TextButton(
          onPressed: () => Navigator.pop(context, Map.of(_selected)),
          child: Text(tr('Apply facets')),
        ),
      ],
    );
  }
}
