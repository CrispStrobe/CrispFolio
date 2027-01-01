import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../words/words.dart';

/// Structured presentation of a lexical entry: ordered senses, examples,
/// labels and forms. Falls back to nothing when a source supplied no senses;
/// the surrounding article view remains the readable raw-text fallback.
class LexicalArticleView extends StatelessWidget {
  const LexicalArticleView(this.entry, {super.key, this.expanded = false, this.formsOnly = false});

  final LexicalEntryRecord entry;
  final bool expanded;
  final bool formsOnly;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = theme.textTheme.bodyMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (entry.partOfSpeech case final pos? when pos.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(trGrammar(pos), style: theme.textTheme.labelMedium),
          ),
        if (!formsOnly)
          for (final sense in expanded ? entry.senses : entry.senses.take(4))
            Padding(
              key: ValueKey('lexical-sense-${sense.id}'),
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (entry.senses.length > 1 && entry.structure != 'numbered')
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
                        if (sense.labels.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 2,
                              children: [
                                for (final label in sense.labels)
                                  Text(
                                    label,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        SelectableText(sense.definition, style: textStyle),
                        for (final example in sense.examples)
                          Padding(
                            padding: const EdgeInsets.only(top: 3, left: 8),
                            child: SelectableText(
                              example,
                              style: textStyle?.copyWith(
                                fontStyle: FontStyle.italic,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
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
