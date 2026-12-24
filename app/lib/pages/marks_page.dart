import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../data/mark.dart';
import '../data/notices.dart';
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/mark_note.dart';
import '../parts/save_file.dart';
import '../theme.dart';
import 'reader_page.dart';

/// Leads to the marked places, if there are any.
class MarksTile extends StatelessWidget {
  const MarksTile({super.key});

  @override
  Widget build(BuildContext context) {
    final marks = ShelfScope.of(context).marks;
    final notes = marks.where((m) => m.note.isNotEmpty).length;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.bookmarks_outlined),
      title: const Text('Bookmarks and notes'),
      subtitle: Text(
        [
          '${marks.length} ${marks.length == 1 ? 'place' : 'places'}',
          if (notes > 0) '$notes with a note',
        ].join(', '),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () =>
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MarksPage())),
    );
  }
}

/// All places that the reader marked, text by text.
class MarksPage extends StatelessWidget {
  const MarksPage({super.key});

  Future<void> _save(BuildContext context) async {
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

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final byText = <String, List<Mark>>{};
    for (final m in shelf.marks) {
      (byText[m.text] ??= []).add(m);
    }
    return Scaffold(
      body: PageFrame(
        title: 'Bookmarks and notes',
        actions: [
          if (byText.isNotEmpty)
            Builder(
              builder: (context) => TextButton.icon(
                onPressed: () => _save(context),
                icon: const Icon(Icons.save_alt),
                label: const Text('Save as a file'),
              ),
            ),
          const SizedBox(width: 8),
        ],
        children: [
          if (byText.isEmpty)
            const Message(
              'Nothing marked yet. Select the number of a verse or section, then the bookmark.',
              icon: Icons.bookmarks_outlined,
            ),
          for (final some in byText.values) ...[
            SectionTitle(some.first.title),
            if (!shelf.has(some.first.text))
              const Message('This text is not on this device any more. The notes stay.'),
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
            tooltip: mark.note.isEmpty ? 'Write a note' : 'Change the note',
            icon: const Icon(Icons.edit_note),
            onPressed: () => editNote(context, mark),
          ),
          IconButton(
            tooltip: 'Remove the bookmark',
            icon: const Icon(Icons.bookmark_remove_outlined),
            onPressed: () => removeMark(context, mark),
          ),
        ],
      ),
    );
  }
}
