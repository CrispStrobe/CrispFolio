part of '../reader_page.dart';

/// The ways of showing a text and the text beside it, always in sight.
class _ViewBar extends StatelessWidget {
  const _ViewBar({
    required this.view,
    required this.beside,
    required this.others,
    required this.onView,
    required this.onBeside,
    required this.onTranslate,
    required this.onMore,
    required this.onOptions,
  });

  final ReadingView view;
  final PackInfo? beside;

  /// Texts of the library that might stand beside this one.
  final List<PackInfo> others;
  final ValueChanged<ReadingView> onView;
  final ValueChanged<String?> onBeside;
  final VoidCallback onTranslate, onMore;

  /// Shows or hides the options, where there is no room for them all the time.
  final VoidCallback? onOptions;

  static String nameOf(PackInfo info) => Shelf.isMachine(info.id)
      ? tr('{0} (machine translation)', [info.shownTitle])
      : info.shownTitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shown = view == ReadingView.text ? null : beside;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: theme.dividerTheme.color!)),
      ),
      child: LayoutBuilder(builder: (context, box) => _parts(context, box.maxWidth, shown)),
    );
  }

  Widget _parts(BuildContext context, double width, PackInfo? shown) {
    final roomy = width > MediaQuery.textScalerOf(context).scale(1) * 720;
    return Row(
      children: [
        Flexible(
          flex: 3,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SegmentedButton<ReadingView>(
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              selected: {view},
              onSelectionChanged: (v) => onView(v.single),
              segments: [
                for (final (v, icon, name) in [
                  (ReadingView.text, Icons.notes, tr('Text')),
                  (ReadingView.words, Icons.table_rows_outlined, tr('Word by word')),
                  (ReadingView.lines, Icons.format_line_spacing, tr('Line by line')),
                  (ReadingView.columns, Icons.vertical_split_outlined, tr('Side by side')),
                ])
                  ButtonSegment(
                    value: v,
                    tooltip: name,
                    icon: roomy ? null : Icon(icon, semanticLabel: name),
                    label: roomy ? Text(name) : null,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: PopupMenuButton<String>(
              tooltip: tr('Show another text beside this one'),
              onSelected: (id) => switch (id) {
                _machine => onTranslate(),
                _more => onMore(),
                _ => onBeside(id.isEmpty ? null : id),
              },
              itemBuilder: (_) => [
                // Flutter's CheckedPopupMenuItem cannot be activated by screen
                // readers on the web.
                for (final (id, title) in [
                  ('', tr('Only this text')),
                  for (final o in others) (o.id, nameOf(o)),
                  (_machine, tr('Translate by machine…')),
                  (_more, tr('More translations…')),
                ])
                  PopupMenuItem(
                    value: id,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 34,
                          child: id == (shown?.id ?? '')
                              ? Icon(Icons.check, size: 20, semanticLabel: tr('Chosen'))
                              : null,
                        ),
                        Expanded(child: Text(title)),
                      ],
                    ),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        shown == null ? tr('Translation') : nameOf(shown),
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (onOptions != null)
          IconButton(
            tooltip: tr('What is shown'),
            icon: const Icon(Icons.tune),
            onPressed: onOptions,
          ),
      ],
    );
  }
}

/// Offers what can stand beside a text: what is there already, what can be
/// downloaded, and a machine translation. Closes with the id of the choice.
class _BesideChoice extends StatelessWidget {
  const _BesideChoice({required this.pack, required this.others, required this.controller});

  final Pack pack;

  /// Texts of the library. Downloads add to them while this is open.
  final List<PackInfo> Function() others;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    ShelfScope.of(context);
    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 0, 16, 40),
      children: [
        SectionTitle(tr('Which text shall stand beside it?')),
        for (final o in others())
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_ViewBar.nameOf(o)),
            subtitle: o.shownEdition == null ? null : Text(o.shownEdition!),
            onTap: () => Navigator.pop(context, o.id),
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.translate),
          title: Text(tr('Translate by machine…')),
          onTap: () => Navigator.pop(context, _machine),
        ),
        ReadingAids(
          pack,
          kinds: const {AidKind.translation},
          missing: true,
          onBeside: (id) => Navigator.pop(context, id),
        ),
      ],
    );
  }
}

/// What stands below the words, how a translation is divided, and the way to
/// link its words.
class _OptionsBar extends StatelessWidget {
  const _OptionsBar({
    required this.view,
    required this.open,
    required this.pack,
    required this.beside,
    required this.progress,
    required this.onLink,
    this.onCancel,
  });

  final ReadingView view;

  /// Whether the choices are shown. What is missing is always told.
  final bool open;
  final Pack pack;
  final Pack? beside;

  /// Share of the linking that is done, while it runs.
  final double? progress;
  final void Function([WordLinkModel? model]) onLink;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final theme = Theme.of(context);
    final byWord = view == ReadingView.words, first = pack.start(0);
    final latin =
        byWord &&
        (pack.layerNames.contains('translit') ||
            (pack.tokenCount > 0 &&
                transliterate(pack.layer('text')!.value(first), pack.info.language) != null));
    final glosses = byWord && pack.layerNames.contains('gloss');
    final other = beside;
    final isLinked = other != null && linked(pack, other);
    // The best of the models that this device can hold.
    final better = other == null
        ? null
        : linkModelsFor(pack, other).where(shelf.canHold).firstOrNull;
    final points = [pack, ?other].any((p) => hasAddedMarks(p.info));
    final edition = [pack, ?other].any((p) => p.layerNames.contains(editionLayer));
    final caseEndings = [pack, ?other].any(
      (p) =>
          hasCaseEndings(p.info.language) &&
          (!lacksMarks(p) ||
              (hasAddedMarks(p.info) && shelf.showPoints) ||
              shelf.arabicLetters == ArabicLetters.vowels),
    );
    final arabic = [pack, ?other].any((p) => isArabic(p.info.language));
    final hint = switch (other) {
      null when byWord && !glosses => tr(
        'This text has no glosses. Choose a translation beside it to see it below the words.',
      ),
      final o? when !isLinked && progress == null => tr(
        'The words of {0} are not linked to this text yet.',
        [o.info.shownTitle],
      ),
      final o? when !isLinked => tr('Linking the words of {0}: {1} %', [
        o.info.shownTitle,
        (progress! * 100).floor(),
      ]),
      _ => null,
    };
    if (hint == null &&
        !(open &&
            (latin || glosses || points || edition || caseEndings || arabic || other != null))) {
      return const SizedBox.shrink();
    }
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
          if (open && latin)
            FilterChip(
              label: Text(tr('Transliteration')),
              selected: shelf.showTransliteration,
              onSelected: (v) {
                shelf.showTransliteration = v;
                shelf.saveSettings();
              },
            ),
          if (open && glosses)
            FilterChip(
              label: Text(tr('Glosses')),
              selected: shelf.showGlosses,
              onSelected: (v) {
                shelf.showGlosses = v;
                shelf.saveSettings();
              },
            ),
          if (open && points)
            FilterChip(
              label: Text(tr('Added points and accents')),
              selected: shelf.showPoints,
              onSelected: (v) {
                shelf.showPoints = v;
                shelf.saveSettings();
              },
            ),
          if (open && edition)
            FilterChip(
              label: Text(tr('Edition text')),
              selected: shelf.showEdition,
              onSelected: (v) {
                shelf.showEdition = v;
                shelf.saveSettings();
              },
            ),
          if (open && caseEndings)
            FilterChip(
              label: Text(tr('Case endings')),
              selected: shelf.showCaseEndings,
              onSelected: (v) {
                shelf.showCaseEndings = v;
                shelf.saveSettings();
              },
            ),
          if (open && arabic)
            for (final (letters, label, explanation) in [
              (
                ArabicLetters.vowels,
                tr('Vowel signs by the font'),
                tr(
                  'The font Tashkeel Kitab shows the vowel signs that a text leaves out. It guesses '
                  'them by rules, so some are wrong. They are not added to the text.',
                ),
              ),
              (
                ArabicLetters.metre,
                tr('Metre'),
                tr(
                  'The font Poetry Kitab names the metre of classical verses that have all '
                  'vowel signs, and marks where it breaks.',
                ),
              ),
            ])
              FilterChip(
                label: Text(label),
                tooltip: explanation,
                selected: shelf.arabicLetters == letters,
                onSelected: (v) => shelf.showArabicIn(v ? letters : ArabicLetters.plain),
              ),
          if (open && other != null)
            FilterChip(
              label: Text(tr('Sentence by sentence')),
              tooltip: tr('Sentences that belong together begin on the same line'),
              selected: shelf.bySentence,
              onSelected: (v) {
                shelf.bySentence = v;
                shelf.saveSettings();
              },
            ),
          if (open && other != null)
            FilterChip(
              label: Text(tr('Link words automatically')),
              tooltip: tr(
                'The app finds out which words belong together as soon as a translation stands '
                'beside a text, unless both are very long',
              ),
              selected: shelf.linkAlone,
              onSelected: (v) {
                shelf.linkAlone = v;
                shelf.saveSettings();
              },
            ),
          if (hint != null) Text(hint, style: theme.textTheme.bodyMedium),
          if (other != null && !isLinked)
            progress == null
                ? FilledButton.tonal(onPressed: onLink, child: Text(tr('Link the words')))
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(width: 160, child: LinearProgressIndicator(value: progress)),
                      if (onCancel != null) ...[
                        const SizedBox(width: 6),
                        TextButton(onPressed: onCancel, child: Text(tr('Cancel'))),
                      ],
                    ],
                  )
          else if (progress != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(width: 160, child: LinearProgressIndicator(value: progress)),
                if (onCancel != null) ...[
                  const SizedBox(width: 6),
                  TextButton(onPressed: onCancel, child: Text(tr('Cancel'))),
                ],
              ],
            )
          else if (open && better != null && !isLinkedBy(better, pack.info, other!.info))
            TextButton(onPressed: () => onLink(better), child: Text(tr('Link the words better'))),
        ],
      ),
    );
  }
}
