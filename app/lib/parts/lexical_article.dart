import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../words/words.dart';

/// Structured presentation of a lexical entry: ordered senses, examples,
/// labels and forms. Falls back to nothing when a source supplied no senses;
/// the surrounding article view remains the readable raw-text fallback.
class LexicalArticleView extends StatelessWidget {
  const LexicalArticleView(
    this.entry, {
    super.key,
    this.expanded = false,
    this.formsOnly = false,
    this.highlightSenseId,
    this.textDirection,
    this.hideWordnetIds = false,
    this.firstSensePrefix = '',
  });

  final LexicalEntryRecord entry;
  final bool expanded;
  final bool formsOnly;
  final String? highlightSenseId;
  final TextDirection? textDirection;
  final bool hideWordnetIds;

  /// A source-supplied opening form, isolated from the surrounding prose.
  final String firstSensePrefix;

  bool _isHighlighted(LexicalSenseRecord sense) {
    final target = highlightSenseId?.trim();
    if (target == null || target.isEmpty) return false;
    return sense.id == target ||
        '${sense.order}' == target ||
        sense.id.endsWith('.$target') ||
        sense.id.endsWith('.s$target') ||
        sense.id.endsWith('-$target');
  }

  static bool _isWordnetIdLabel(String label) =>
      label.startsWith('sense ') || label.startsWith('synset ') || label.startsWith('ILI ');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = theme.textTheme.bodyMedium;
    final visibleSenses = expanded ? entry.senses : entry.senses.take(4);
    final hiddenSenses = expanded ? 0 : (entry.senses.length - 4);
    final visibleNotes = expanded ? entry.notes : entry.notes.take(2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (entry.partOfSpeech case final pos? when pos.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(trGrammar(pos), style: theme.textTheme.labelMedium),
          ),
        if (!formsOnly) ...[
          for (final sense in visibleSenses)
            () {
              final highlighted = _isHighlighted(sense);
              final needsOrdinal =
                  entry.senses.length > 1 &&
                  entry.structure != 'numbered' &&
                  !hasLeadingSenseMarker(sense.definition);
              final synsetPos = latinSynsetPos(sense.definition);
              final labels = [
                for (final label in sense.labels)
                  if (label.trim().isNotEmpty &&
                      label.trim().toLowerCase() != 'needs_review' &&
                      (!hideWordnetIds || !_isWordnetIdLabel(label.trim())) &&
                      (synsetPos == null || !matchesLexiconPos(label.trim(), synsetPos)) &&
                      (!needsOrdinal ||
                          (label.trim().toLowerCase() != 'sense ${sense.order}' &&
                              label.trim() != '${sense.order}')))
                    label.trim(),
              ];
              final row = Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (needsOrdinal)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        '${sense.order}.',
                        style: textStyle?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (labels.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 2,
                              children: [
                                for (final label in labels)
                                  Text(
                                    label,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        if (identical(sense, entry.senses.first) && firstSensePrefix.isNotEmpty)
                          SelectableText.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: firstSensePrefix,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                TextSpan(text: sense.definition),
                              ],
                            ),
                            style: textStyle,
                            textDirection: textDirection,
                          )
                        else
                          SelectableText(
                            sense.definition,
                            style: textStyle,
                            textDirection: textDirection,
                          ),
                        for (final example in sense.examples)
                          Padding(
                            padding: const EdgeInsets.only(top: 3, left: 8),
                            child: SelectableText(
                              example,
                              style: textStyle?.copyWith(
                                fontStyle: FontStyle.italic,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              textDirection: textDirection,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
              return Padding(
                key: ValueKey('lexical-sense-${sense.id}'),
                padding: const EdgeInsets.only(bottom: 8),
                child: highlighted
                    ? Container(
                        key: ValueKey('highlighted-sense-${sense.id}'),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: row,
                      )
                    : row,
              );
            }(),
          if (hiddenSenses > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                tr('{0} more', ['$hiddenSenses']),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          if (visibleNotes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final note in visibleNotes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: SelectableText(
                        note,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        textDirection: textDirection,
                      ),
                    ),
                ],
              ),
            ),
        ],
        if (entry.forms.isNotEmpty) ...[
          Divider(color: theme.dividerColor.withValues(alpha: 0.4)),
          Text(tr('Forms'), style: theme.textTheme.labelMedium),
          const SizedBox(height: 4),
          Wrap(
            key: const ValueKey('lexical-forms'),
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final form in expanded ? entry.forms : entry.forms.take(5))
                Tooltip(
                  message: form.source ?? form.form,
                  child: Chip(
                    label: Text(
                      [form.form, if (form.tags.isNotEmpty) form.tags.join(' ')].join(' · '),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
