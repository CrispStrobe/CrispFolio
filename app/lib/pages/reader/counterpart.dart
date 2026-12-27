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
  final cues = counterpartCues(source, passage);
  int? selected;
  final ref = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) => StatefulBuilder(
      builder: (context, update) {
        final hits = <int, int>{};
        final candidates = selected == null
            ? matches
            : counterpartPassages(source, passage, target, cueToken: selected, cueHits: hits);
        String preview(int p) {
          final hit = hits[p];
          if (hit == null) return target.passageText(p);
          final start = math.max(target.start(p), hit - 6);
          final end = math.min(target.end(p), hit + 16);
          return [
            if (start > target.start(p)) '…',
            target.text(start, end).trim(),
            if (end < target.end(p)) '…',
          ].join(' ');
        }

        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: Text(target.info.shownTitle),
                subtitle: Text(
                  tr(
                    cues.isEmpty
                        ? 'Possible matches by position in the linked chapter. Select a passage to open it.'
                        : 'Select a word to refine suggestions, or a passage to open it. Numbers indicate token positions.',
                  ),
                ),
              ),
              if (cues.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(tr('Position only')),
                        selected: selected == null,
                        onSelected: (_) => update(() => selected = null),
                      ),
                      for (final cue in cues)
                        ChoiceChip(
                          label: Text('${cue.text} · ${cue.token - source.start(passage) + 1}'),
                          selected: selected == cue.token,
                          onSelected: (active) =>
                              update(() => selected = active ? cue.token : null),
                        ),
                    ],
                  ),
                ),
              for (final p in candidates)
                ListTile(
                  title: Text(target.refs[p]),
                  subtitle: Text(
                    preview(p),
                    textDirection: target.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => Navigator.pop(context, target.refs[p]),
                ),
            ],
          ),
        );
      },
    ),
  );
  if (ref != null && context.mounted) await openReader(context, id, ref: ref);
}
