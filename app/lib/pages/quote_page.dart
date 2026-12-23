import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/entries.dart';
import '../theme.dart';
import 'reader_page.dart';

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
    final any = shelf.packs.any((p) => const {'bible', 'plain'}.contains(p.references));
    return PageFrame(
      title: 'Quotations',
      children: [
        Text(
          'Paste a quotation to see where it comes from and whether it is accurate.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),
        if (!any)
          const Message('No texts installed yet. Download the text you quote from under Texts.')
        else ...[
          TextField(
            controller: _field,
            minLines: 3,
            maxLines: 8,
            style: readingStyle(context, 'grc', 19),
            decoration: const InputDecoration(labelText: 'Quotation', alignLabelWithHint: true),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: () {
                if (_field.text.trim().isEmpty) return;
                final result = runCommand(shelf, 'quote', {'quote': _field.text});
                setState(() {
                  _result = result;
                });
              },
              child: const Text('Check the quotation'),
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
      return const Message(
        'Not found in your texts. Either it is not there, or more than half of its words differ.',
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
      'exact' => (Icons.check_circle_outline, 'Word for word'),
      'spelling' => (Icons.check_circle_outline, 'The same words, spelled differently'),
      _ => (Icons.difference_outlined, 'Some words differ'),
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
          '${displayRef(ref, info.references)}, ${info.title}',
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
                  for (final t in const ['Quoted', 'In the text'])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(t, style: theme.textTheme.bodySmall),
                    ),
                ],
              ),
              for (final d in differences)
                TableRow(
                  children: [
                    _cell(context, d['quoted'] as String, 'left out', style),
                    _cell(context, d['text'] as String, 'not in the text', style),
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
                  ? 'One more word differs only in accents or spelling.'
                  : '$spelled more words differ only in accents or spelling.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.menu_book_outlined),
            label: const Text('Read it in its place'),
            onPressed: () => openReader(context, info.id, ref: result['start'] as String),
          ),
        ),
        Credit('${info.edition ?? info.title}. ${info.attribution}'),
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
