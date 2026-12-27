part of '../reader_page.dart';

/// The range is reviewed. Positions within it are only suggestions.
Future<void> _showCounterpart(
  BuildContext context,
  Shelf shelf,
  Pack source,
  int passage,
  String id,
) async {
  final Pack target;
  try {
    target = await shelf.openTransient(id);
  } catch (_) {
    if (context.mounted) {
      shelf.notices.say(tr('Could not open the parallel edition.'), kind: NoticeKind.warning);
    }
    return;
  }
  if (!context.mounted) return;
  final matches = counterpartPassages(source, passage, target);
  if (matches.isEmpty) {
    shelf.notices.say(tr('No reviewed chapter link for this passage.'));
    return;
  }
  final ref = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: Text(target.info.shownTitle),
            subtitle: Text(
              tr(
                'Possible matches by position in the linked chapter. Select a passage to open it.',
              ),
            ),
          ),
          for (final p in matches)
            ListTile(
              title: Text(target.refs[p]),
              subtitle: Text(
                target.passageText(p),
                textDirection: target.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => Navigator.pop(context, target.refs[p]),
            ),
        ],
      ),
    ),
  );
  if (ref != null && context.mounted) await openReader(context, id, ref: ref);
}
