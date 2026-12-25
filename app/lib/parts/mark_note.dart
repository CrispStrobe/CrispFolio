import 'package:material_ui/material_ui.dart';

import '../data/mark.dart';
import '../data/shelf.dart';
import '../words/words.dart';
import 'typed.dart';

/// Lets the reader write the note of [mark].
Future<void> editNote(BuildContext context, Mark mark) async {
  final shelf = ShelfScope.of(context);
  final note = await showDialog<String>(context: context, builder: (_) => _NoteDialog(mark));
  if (note == null) return;
  await shelf.setMark(
    Mark(
      text: mark.text,
      title: mark.title,
      references: mark.references,
      ref: mark.ref,
      words: mark.words,
      note: note.trim(),
    ),
  );
}

/// Removes [mark]. Its note would be lost, so the reader is asked first.
Future<void> removeMark(BuildContext context, Mark mark) async {
  final shelf = ShelfScope.of(context);
  if (mark.note.isNotEmpty) {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Remove the note on {0}?', [mark.place])),
        content: Text(mark.note),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Keep'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Remove'))),
        ],
      ),
    );
    if (sure != true) return;
  }
  await shelf.removeMark(mark.text, mark.ref);
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog(this.mark);

  final Mark mark;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final _text = TextEditingController(text: widget.mark.note);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Note on {0}', [widget.mark.place])),
    content: SizedBox(
      width: 420,
      child: Typed(
        _text,
        (direction) => TextField(
          controller: _text,
          textDirection: direction,
          autofocus: true,
          minLines: 3,
          maxLines: 10,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: tr('Your note')),
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
      FilledButton(onPressed: () => Navigator.pop(context, _text.text), child: Text(tr('Save'))),
    ],
  );
}
