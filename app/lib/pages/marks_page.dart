import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import '../data/mark.dart';
import '../data/notices.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/mark_note.dart';
import '../parts/save_file.dart';
import '../theme.dart';
import '../words/words.dart';
import 'reader_page.dart';

/// Leads to the marked places, if there are any.
class MarksTile extends StatelessWidget {
  const MarksTile({super.key});

  @override
  Widget build(BuildContext context) {
    final words = FolioWords.of(context);
    final marks = ShelfScope.of(context).marks;
    final notes = marks.where((m) => m.note.isNotEmpty).length;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.bookmarks_outlined),
      title: Text(words.tr('Bookmarks and notes')),
      subtitle: Text(
        [
          words.plural(marks.length, '1 place', '{0} places'),
          if (notes > 0) words.tr('{0} with a note', [notes]),
        ].join(', '),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/marks'),
          builder: (_) => const MarksPage(),
        ),
      ),
    );
  }
}

/// All places that the reader marked, text by text.
class MarksPage extends StatelessWidget {
  const MarksPage({super.key});

  Future<void> _saveMarkdown(BuildContext context) async {
    final shelf = ShelfScope.of(context);
    final box = context.findRenderObject() as RenderBox?;
    try {
      await saveFile(
        'crispfolio-notes.md',
        utf8.encode(marksAsMarkdown(shelf.marks)),
        from: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  Future<void> _saveBackup(BuildContext context) async {
    final shelf = ShelfScope.of(context);
    final box = context.findRenderObject() as RenderBox?;
    try {
      await saveFile(
        'crispfolio-backup.json',
        utf8.encode(marksAsJson(shelf.marks, places: shelf.places, choices: shelf.choices)),
        from: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  Future<void> _restoreBackup(BuildContext context) async {
    final shelf = ShelfScope.of(context);
    try {
      final file = await openFile();
      if (file == null) return;
      final backup = marksFromJson(utf8.decode(await file.readAsBytes()));
      final done = await shelf.importMarksBackup(backup);
      final changed = done.added + done.updated;
      shelf.notices.say(
        changed == 0 && done.places == 0 && done.readings == 0
            ? tr('Nothing new in this backup')
            : done.readings > 0
            ? tr('Restored {0} bookmarks, {1} reading places and {2} chosen readings', [
                changed,
                done.places,
                done.readings,
              ])
            : tr('Restored {0} bookmarks and {1} reading places', [changed, done.places]),
      );
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final byText = <String, List<Mark>>{};
    for (final m in shelf.marks) {
      (byText[m.text] ??= []).add(m);
    }
    return Scaffold(
      body: PageFrame(
        title: tr('Bookmarks and notes'),
        actions: [
          BarAction(
            label: tr('Restore backup'),
            icon: Icons.restore,
            onPressed: () => _restoreBackup(context),
          ),
          if (byText.isNotEmpty || shelf.places.isNotEmpty || shelf.choices.isNotEmpty)
            Builder(
              builder: (context) => PopupMenuButton<String>(
                tooltip: tr('Save as a file'),
                icon: const Icon(Icons.save_alt),
                onSelected: (choice) {
                  if (choice == 'json') {
                    _saveBackup(context);
                  } else {
                    _saveMarkdown(context);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'json', child: Text(tr('Save backup'))),
                  if (byText.isNotEmpty)
                    PopupMenuItem(value: 'md', child: Text(tr('Save as Markdown'))),
                ],
              ),
            ),
          const SizedBox(width: 8),
        ],
        children: [
          if (byText.isEmpty)
            Message(
              tr('Nothing marked yet. Select the number of a verse or section, then the bookmark.'),
              icon: Icons.bookmarks_outlined,
            ),
          for (final some in byText.values) ...[
            SectionTitle(trTitle(some.first.title)),
            if (!shelf.has(some.first.text))
              Message(tr('This text is not on this device any more. The notes stay.')),
            for (final m in some) _MarkTile(m),
          ],
        ],
      ),
    );
  }
}

class _MarkTile extends StatelessWidget {
  const _MarkTile(this.mark);

  final Mark mark;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final info = shelf.packs.where((p) => p.id == mark.text).firstOrNull;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: info == null ? null : () => openReader(context, mark.text, ref: mark.ref),
      title: Text(mark.place),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            mark.words,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textDirection: info?.rightToLeft ?? false ? TextDirection.rtl : TextDirection.ltr,
            style: info == null ? null : readingStyle(context, info.language, 17),
          ),
          if (mark.note.isNotEmpty) Text(mark.note, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: mark.note.isEmpty ? tr('Write a note') : tr('Change the note'),
            icon: const Icon(Icons.edit_note),
            onPressed: () => editNote(context, mark),
          ),
          IconButton(
            tooltip: tr('Remove the bookmark'),
            icon: const Icon(Icons.bookmark_remove_outlined),
            onPressed: () => removeMark(context, mark),
          ),
        ],
      ),
    );
  }
}
