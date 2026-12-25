import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../words/words.dart';

/// The forms of a word in tables, as in a grammar. Each leads to its passages.
class ParadigmView extends StatelessWidget {
  const ParadigmView({
    super.key,
    required this.tables,
    required this.language,
    required this.onForm,
  });

  final List<ParadigmTable> tables;
  final String language;
  final void Function(String form) onForm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final t in tables) ...[
          const SizedBox(height: 12),
          if (t.title.isNotEmpty)
            Text('${trGrammar(t.title)} (${grouped(t.count)})', style: theme.titleSmall),
          Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            columnWidths: {0: FlexColumnWidth(t.rows.any((r) => r.name.isNotEmpty) ? 0.8 : 0.01)},
            border: TableBorder(
              horizontalInside: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
            ),
            children: [
              if (t.columns.any((c) => c.isNotEmpty))
                TableRow(
                  children: [
                    const SizedBox(),
                    for (final c in t.columns) Text(trGrammar(c), style: theme.bodySmall),
                  ],
                ),
              for (final r in t.rows)
                TableRow(
                  children: [
                    Text(trGrammar(r.name), style: theme.bodySmall),
                    for (final cell in r.cells)
                      Wrap(spacing: 4, children: [for (final f in cell) _form(context, f)]),
                  ],
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _form(BuildContext context, AttestedForm f) => InkWell(
    onTap: () => onForm(f.form),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
      child: Text.rich(
        TextSpan(
          text: f.form,
          style: readingStyle(context, language, 18),
          children: [
            // Kept apart, so that the number stays right of a Hebrew form.
            TextSpan(
              text: '\u200E\u00A0${grouped(f.count)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    ),
  );
}
