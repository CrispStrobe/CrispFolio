import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../theme.dart';
import '../words/words.dart';
import 'common.dart';

/// Runs one of the commands that the command line and assistants use too.
Future<Json> runCommand(Shelf shelf, String name, Json arguments) =>
    commands.firstWhere((c) => c.name == name)(shelf, arguments);

/// Dictionary articles; long ones open on request.
class Entries extends StatelessWidget {
  const Entries(this.entries, {super.key});

  final List<Json> entries;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [for (final e in entries) _Entry(e)],
  );
}

class _Entry extends StatefulWidget {
  const _Entry(this.entry);

  final Json entry;

  @override
  State<_Entry> createState() => _EntryState();
}

class _EntryState extends State<_Entry> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final e = widget.entry;
    final id = e['dictionary'] as String;
    final info = shelf.packs.firstWhere((p) => p.id == id);
    final text = e['text'] as String;
    final long = text.length > 420;
    final style = readingStyle(context, 'en', shelf.textSize * 0.88);
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            e['headword'] as String,
            style: readingStyle(context, info.language, shelf.textSize * 1.15),
          ),
          Text(info.shownTitle, style: Theme.of(context).textTheme.bodySmall),
          // A long article begins with forms and places. This says first what the word means.
          if (long && e['gloss'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SelectableText(
                e['gloss'] as String,
                style: style.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          const SizedBox(height: 6),
          SelectableText(
            long && !_open ? '${text.substring(0, _cut(text, 380))} …' : text,
            style: style,
          ),
          if (long)
            TextButton(
              onPressed: () => setState(() => _open = !_open),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: Text(_open ? tr('Show less') : tr('Show the whole article')),
            ),
          if (_open || !long) Credit('${e['attribution']}'),
        ],
      ),
    );
  }

  static int _cut(String text, int near) {
    final space = text.lastIndexOf(RegExp(r'\s'), near);
    return space < near ~/ 2 ? near : space;
  }
}
