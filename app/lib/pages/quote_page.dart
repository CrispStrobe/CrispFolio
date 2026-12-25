import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/entries.dart';
import '../parts/hits.dart';
import '../parts/script_keys.dart';
import '../theme.dart';
import '../words/words.dart';
import 'reader_page.dart';
import '../parts/typed.dart';

/// Finds a quotation in the installed texts and shows where it departs.
class QuotePage extends StatefulWidget {
  const QuotePage({super.key});

  @override
  State<QuotePage> createState() => _QuotePageState();
}

class _QuotePageState extends State<QuotePage> {
  final _field = TextEditingController();
  Future<Json>? _result;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final any = shelf.packs.any(isText);
    return PageFrame(
      title: tr('Quotations'),
      children: [
        Text(
          tr('Paste a quotation to see where it comes from and whether it is accurate.'),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),
        if (!any)
          Message(tr('No texts installed yet. Download the text you quote from under Texts.'))
        else ...[
          Typed(
            _field,
            languages: [
              for (final p in shelf.packs)
                if (isText(p)) p.language,
            ],
            (direction) => TextField(
              controller: _field,
              textDirection: direction,
              minLines: 3,
              maxLines: 8,
              style: readingStyle(context, 'grc', 19, typed: true),
              decoration: InputDecoration(
                labelText: tr('Quotation'),
                alignLabelWithHint: true,
                suffixIcon: ScriptKeysButton.forLanguages(_field, [
                  for (final p in shelf.packs)
                    if (isText(p)) p.language,
                ]),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: () {
                ArabicTyping.finish(_field);
                if (_field.text.trim().isEmpty) return;
                final result = runCommand(shelf, 'quote', {'quote': _field.text});
                setState(() {
                  _result = result;
                });
              },
              child: Text(tr('Check the quotation')),
            ),
          ),
        ],
        if (_result case final result?)
          Later<Json>(key: ObjectKey(result), result, explain: explain, _Found.new),
      ],
    );
  }
}

class _Found extends StatelessWidget {
  const _Found(this.result);

  final Json result;

  @override
  Widget build(BuildContext context) {
    if (result['found'] == false) {
      return Message(
        tr(
          'Not found in your texts. Either it is not there, or more than half of its words differ.',
        ),
        icon: Icons.search_off,
      );
    }
    final theme = Theme.of(context);
    final shelf = ShelfScope.of(context);
    final info = shelf.packs.firstWhere((p) => p.id == (result['source'] as Json)['id']);
    final ref = result['ref'] as String;
    final all = (result['differences'] as List).cast<Json>();
    // Accents must not bury the words that are really different.
    final other = [
      for (final d in all)
        if (d['spelling'] != true) d,
    ];
    final differences = other.isEmpty ? all : other;
    final spelled = all.length - differences.length;
    final (icon, verdict) = switch (result['fidelity']) {
      'exact' => (Icons.check_circle_outline, tr('Word for word')),
      'spelling' => (Icons.check_circle_outline, tr('The same words, spelled differently')),
      _ => (Icons.difference_outlined, tr('Some words differ')),
    };
    final style = readingStyle(context, info.language, shelf.textSize);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 28),
        Row(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(child: Text(verdict, style: theme.textTheme.titleLarge)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${shownRef(ref, info.references)}, ${info.shownTitle}',
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.tertiary),
        ),
        const SizedBox(height: 12),
        SelectableText(
          result['passage'] as String,
          textDirection: info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
          style: style,
        ),
        if (differences.isNotEmpty) ...[
          const SizedBox(height: 16),
          Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            border: TableBorder(
              horizontalInside: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
            children: [
              TableRow(
                children: [
                  for (final t in [tr('Quoted'), tr('In the text')])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(t, style: theme.textTheme.bodySmall),
                    ),
                ],
              ),
              for (final d in differences)
                TableRow(
                  children: [
                    _cell(context, d['quoted'] as String, tr('left out'), style),
                    _cell(context, d['text'] as String, tr('not in the text'), style),
                  ],
                ),
            ],
          ),
        ],
        if (spelled > 0)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              spelled == 1
                  ? tr('One more word differs only in accents or spelling.')
                  : tr('{0} more words differ only in accents or spelling.', [spelled]),
              style: theme.textTheme.bodyMedium,
            ),
          ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.menu_book_outlined),
            label: Text(tr('Read it in its place')),
            onPressed: () => openReader(context, info.id, ref: result['start'] as String),
          ),
        ),
        Credit('${info.shownEdition ?? info.shownTitle}. ${info.attribution}'),
      ],
    );
  }

  Widget _cell(BuildContext context, String word, String empty, TextStyle style) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: word.isEmpty
        ? Text(empty, style: Theme.of(context).textTheme.bodySmall)
        : Text(word, style: style),
  );
}
