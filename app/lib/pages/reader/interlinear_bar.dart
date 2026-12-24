part of '../reader_page.dart';

/// What stands below the words, and the way to link a translation to them.
class _InterlinearBar extends StatelessWidget {
  const _InterlinearBar({
    required this.pack,
    required this.beside,
    required this.progress,
    required this.onLink,
  });

  final Pack pack;
  final Pack? beside;

  /// Share of the linking that is done, while it runs.
  final double? progress;
  final VoidCallback onLink;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final theme = Theme.of(context);
    final first = pack.start(0);
    final latin =
        pack.layerNames.contains('translit') ||
        (pack.tokenCount > 0 &&
            transliterate(pack.layer('text')!.value(first), pack.info.language) != null);
    final glosses = pack.layerNames.contains('gloss');
    final other = beside;
    final isLinked = other != null && linked(pack, other);
    final hint = switch (other) {
      null when !glosses => tr(
        'This text has no glosses. Choose a translation beside it to see it below the words.',
      ),
      final o? when !isLinked && progress == null => tr(
        'The words of {0} are not linked to this text yet.',
        [o.info.title],
      ),
      final o? when !isLinked => tr('Linking the words of {0}: {1} %', [
        o.info.title,
        (progress! * 100).floor(),
      ]),
      _ => null,
    };
    if (!latin && !glosses && hint == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: theme.dividerTheme.color!)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (latin)
            FilterChip(
              label: Text(tr('Transliteration')),
              selected: shelf.showTransliteration,
              onSelected: (v) {
                shelf.showTransliteration = v;
                shelf.saveSettings();
              },
            ),
          if (glosses)
            FilterChip(
              label: Text(tr('Glosses')),
              selected: shelf.showGlosses,
              onSelected: (v) {
                shelf.showGlosses = v;
                shelf.saveSettings();
              },
            ),
          if (hint != null) Text(hint, style: theme.textTheme.bodyMedium),
          if (other != null && !isLinked)
            progress == null
                ? FilledButton.tonal(onPressed: onLink, child: Text(tr('Link the words')))
                : SizedBox(width: 160, child: LinearProgressIndicator(value: progress)),
        ],
      ),
    );
  }
}
