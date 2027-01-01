import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../words/words.dart';

/// Structured presentation of a lexical entry: ordered senses, examples,
/// labels and forms. Falls back to nothing when a source supplied no senses;
/// the surrounding article view remains the readable raw-text fallback.
class LexicalArticleView extends StatelessWidget {
  const LexicalArticleView(this.lexical, {super.key});

  final Map<String, Object?> lexical;

  @override
  Widget build(BuildContext context) {
    final entry = LexicalEntryRecord.fromJson(lexical);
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
        for (final sense in entry.senses)
          Padding(
            key: ValueKey('lexical-sense-${sense.id}'),
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (entry.senses.length > 1)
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
                      if (sense.provisional)
                        Text(
                          tr('Unreviewed AI-assisted definition'),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.tertiary,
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
              for (final form in entry.forms)
                Chip(
                  label: Text(
                    [
                      form.form,
                      if (form.tags.isNotEmpty) form.tags.join(' '),
                      if (form.source != null) form.source!,
                    ].join(' · '),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ],
      ],
    );
  }
}
