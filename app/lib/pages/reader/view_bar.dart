part of '../reader_page.dart';

bool _hasForms(Pack pack) =>
    pack.hasLayer('pos') || pack.hasLayer('morph') || familyOf(pack.info.language) == 'latin';

Future<void> _analysisOptions(BuildContext context, Pack pack) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(tr('Word analysis')),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(
                'Morphology shows word class and form. Syntax shows the relation and its head. Tap a word for details.',
              ),
            ),
            Text(tr('~ estimated · – unavailable')),
            const SizedBox(height: 12),
            ReadingAids(pack, kinds: const {AidKind.edition, AidKind.analysis}),
          ],
        ),
      ),
    ),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
  ),
);

/// Compact single-row reader toolbar with dropdowns for reading view, parallel
/// comparison (including direct multi-column Bible editions), and display options.
class _ViewBar extends StatelessWidget {
  const _ViewBar({
    required this.pack,
    required this.view,
    required this.compared,
    required this.others,
    required this.suggestedEditions,
    required this.progress,
    this.initialProgress,
    required this.onNextReview,
    required this.onView,
    required this.onBeside,
    required this.onToggleBible,
    required this.onInstall,
    required this.onDownload,
    required this.onGoTo,
    required this.onTranslate,
    required this.onMore,
    required this.onStates,
    required this.onLink,
    required this.onChooseAligner,
    this.onCancelLink,
    this.inTitle = false,
  });

  Future<void> _limits(BuildContext context, Shelf shelf) async {
    var mt = shelf.scoreLimits.mt, al = shelf.scoreLimits.al;
    final result = await showDialog<ScoreLimits>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(tr('Word review thresholds')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(tr('Review words below either threshold and all doubtful links.')),
                Text('${tr('Translation')} · MT ${(mt * 100).round()}%'),
                Slider(
                  min: .05,
                  max: .95,
                  divisions: 18,
                  value: mt,
                  onChanged: (v) => update(() => mt = (v * 100).round() / 100),
                ),
                Text('${tr('Alignment')} · AL ${al.toStringAsFixed(2)}'),
                Slider(
                  min: .05,
                  max: .95,
                  divisions: 18,
                  value: al,
                  onChanged: (v) => update(() => al = (v * 100).round() / 100),
                ),
                Text(tr('Model evidence only. These scores do not measure correctness.')),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => update(() {
                mt = .5;
                al = .5;
              }),
              child: Text(tr('Reset')),
            ),
            TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
            FilledButton(
              onPressed: () => Navigator.pop(context, (mt: mt, al: al)),
              child: Text(tr('Save')),
            ),
          ],
        ),
      ),
    );
    if (result != null && context.mounted) {
      shelf.scoreLimits = result;
      await shelf.saveSettings();
    }
  }

  final Pack pack;
  final ReadingView view;

  /// Active parallel editions shown beside [pack] (first is primary `beside`).
  final List<Pack> compared;

  /// Texts of the library that might stand beside this one.
  final List<PackInfo> others;

  /// Available downloads at the current position when the menu opens.
  final List<CatalogueEntry> Function() suggestedEditions;

  /// Live progress of active word linking, if running.
  final ValueListenable<double?>? progress;

  /// Fallback progress value already recorded on [Shelf.linking].
  final double? initialProgress;

  final VoidCallback onNextReview;
  final ValueChanged<ReadingView> onView;
  final ValueChanged<String?> onBeside;
  final ValueChanged<String> onToggleBible;
  final ValueChanged<CatalogueEntry> onInstall;

  /// Downloads the text of the same work with this id, and shows it.
  final ValueChanged<String> onDownload;
  final VoidCallback onGoTo, onTranslate, onMore, onStates, onChooseAligner;
  final void Function([WordLinkModel? model]) onLink;
  final VoidCallback? onCancelLink;

  /// Whether it stands in the bar with the title, not in a row of its own.
  final bool inTitle;

  /// What tells [info] from [beside]: texts of one work often have one title, and
  /// then language and edition say which it is.
  static String nameOf(PackInfo info, PackInfo beside) => Shelf.isMachine(info.id)
      ? tr('{0} (machine translation)', [info.shownTitle])
      : authorGroupOf(info) == quranAuthor
      ? info.shownEdition ?? info.author ?? info.shownTitle
      : stateOfId(info.id) != null && info.title == beside.title
      ? stateLabel(stateOfId(info.id)!.$2, info.edition!)
      : info.shownEdition != null && info.shownTitle == beside.shownTitle
      ? '${trLanguage(info.language)} · ${info.shownEdition}'
      : info.shownTitle;

  static String _viewLabel(ReadingView view) => switch (view) {
    ReadingView.text => tr('Text'),
    ReadingView.words => tr('Word by word'),
    ReadingView.lines => tr('Line by line'),
    ReadingView.columns => tr('Side by side'),
  };

  static IconData _viewIcon(ReadingView view) => switch (view) {
    ReadingView.text => Icons.notes,
    ReadingView.words => Icons.table_rows_outlined,
    ReadingView.lines => Icons.format_line_spacing,
    ReadingView.columns => Icons.vertical_split_outlined,
  };

  /// What opens a menu. With [short] it is only the icon, for want of room.
  Widget _dropdownChip(
    BuildContext context, {
    required IconData icon,
    required String label,
    required double maxWidth,
    bool active = false,
    bool short = false,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      constraints: BoxConstraints(maxWidth: maxWidth, minHeight: 34),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: active ? colors.secondaryContainer : colors.surface,
        border: Border.all(color: active ? colors.secondaryContainer : colors.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: active ? colors.onSecondaryContainer : colors.onSurfaceVariant,
            semanticLabel: short ? label : null,
          ),
          if (!short) ...[
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: active ? colors.onSecondaryContainer : colors.onSurface,
                ),
              ),
            ),
          ],
          const SizedBox(width: 2),
          Icon(
            Icons.arrow_drop_down,
            size: 18,
            color: active ? colors.onSecondaryContainer : colors.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  PopupMenuItem<T> _checkItem<T>(T value, String label, bool selected, {String? badge}) =>
      PopupMenuItem<T>(
        value: value,
        height: 40,
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: selected ? Icon(Icons.check, size: 18, semanticLabel: tr('Chosen')) : null,
            ),
            // Where there is no room beside the name, the badge stands below it.
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(label),
                  if (badge != null) Text(badge, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      );

  PopupMenuItem<String> _actionItem(String value, IconData icon, String label) =>
      PopupMenuItem<String>(
        value: value,
        height: 40,
        child: Row(
          children: [
            SizedBox(width: 28, child: Icon(icon, size: 18)),
            Expanded(child: Text(label)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final theme = Theme.of(context);
    final isBible = pack.info.references == 'bible';
    final activeCompared = view == ReadingView.text
        ? const <Pack>[]
        : view == ReadingView.words
        ? compared.take(1).toList()
        : compared;
    final primary = activeCompared.firstOrNull;
    final activeIds = {for (final p in activeCompared) p.info.id};

    // Determine applicable display options for the compact Display dropdown.
    final byWord = view == ReadingView.words;
    final first = pack.passageCount > 0 ? pack.start(0) : 0;
    final latin =
        byWord &&
        (pack.hasLayer('translit') ||
            primary != null && rendersWordsOf(pack, primary) ||
            (pack.tokenCount > 0 &&
                transliterate(pack.layer('text')!.value(first), pack.info.language) != null));
    final glosses = byWord && (pack.hasLayer('gloss') || familyOf(pack.info.language) == 'latin');
    final isLinked = primary != null && linked(pack, primary);
    final fittingLinkModels = primary == null
        ? const <WordLinkModel>[]
        : linkModelsFor(pack, primary).where(shelf.canHold).toList();
    final better = fittingLinkModels.firstOrNull;
    final allOpen = [pack, ...activeCompared];
    final points = allOpen.any((p) => hasAddedMarks(p.info));
    final edition = allOpen.any((p) => p.hasLayer(editionLayer) || hasDiplomaticAnnotations(p));
    final aristotle = allOpen.any(hasBekkerColumns);
    final places = aristotle || allOpen.any((p) => p.places.isNotEmpty);
    final caseEndings = allOpen.any(
      (p) =>
          !isQuran(p) &&
          (hasCaseEndings(p.info.language) ||
              (shelf.showJudaeoArabicScript && isJudaeoArabic(p.info.language))) &&
          (!lacksMarks(p) ||
              (hasAddedMarks(p.info) && shelf.showPoints) ||
              shelf.arabicLetters.addsVowels),
    );
    final arabic = allOpen.any(
      (p) =>
          (isArabic(p.info.language) && !isQuran(p)) ||
          (shelf.showJudaeoArabicScript && isJudaeoArabic(p.info.language)),
    );
    final hebrew = allOpen.any((p) => isHebrew(p.info.language));
    final judaeoArabic = allOpen.any((p) => isJudaeoArabic(p.info.language));
    final greek = allOpen.any((p) => isAncientGreek(p.info.language));
    double? currentProgress() => progress?.value ?? initialProgress;
    final hasScores = allOpen.any(
      (p) => p.hasLayer('mt-score') || p.layerNames.any((n) => n.startsWith('link:')),
    );
    final hasLetterScores = allOpen.any((p) => p.hasLayer(markScoreLayer));
    final hasOptions =
        hasScores ||
        hasLetterScores ||
        byWord ||
        glosses ||
        points ||
        edition ||
        places ||
        caseEndings ||
        arabic ||
        hebrew ||
        judaeoArabic ||
        greek ||
        primary != null;
    final compareLabel = activeCompared.isEmpty
        ? (isBible && !byWord ? tr('Compare') : tr('Translation'))
        : activeCompared.length == 1
        ? nameOf(activeCompared.single.info, pack.info)
        : '${nameOf(activeCompared.first.info, pack.info)} +${activeCompared.length - 1}';

    return Container(
      width: double.infinity,
      alignment: Alignment.center,
      padding: inTitle ? EdgeInsets.zero : const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: inTitle
          ? null
          : BoxDecoration(
              border: Border(bottom: BorderSide(color: theme.dividerTheme.color!)),
            ),
      // Everything has to be in sight: who does not see the options cannot know
      // that there are any.
      child: LayoutBuilder(
        builder: (context, room) {
          final short = room.maxWidth < (inTitle ? 420 : 560);
          return Row(
            children: [
              if (isQuran(pack))
                if (room.maxWidth >= 740)
                  TextButton.icon(
                    onPressed: onGoTo,
                    icon: const Icon(Icons.format_list_numbered),
                    label: Text(tr('Suras')),
                  )
                else
                  IconButton(
                    onPressed: onGoTo,
                    tooltip: tr('Suras'),
                    icon: const Icon(Icons.format_list_numbered),
                  ),
              // 1. View mode dropdown
              PopupMenuButton<ReadingView>(
                tooltip: tr('Reading view'),
                onSelected: onView,
                itemBuilder: (_) => [
                  for (final v in const [
                    ReadingView.text,
                    ReadingView.words,
                    ReadingView.lines,
                    ReadingView.columns,
                  ])
                    _checkItem(v, _viewLabel(v), v == view),
                ],
                child: _dropdownChip(
                  context,
                  icon: _viewIcon(view),
                  label: _viewLabel(view),
                  maxWidth: 165,
                  short: short,
                ),
              ),
              const SizedBox(width: 8),

              // 2. Parallel text / Bible edition comparison dropdown
              Flexible(
                child: PopupMenuButton<String>(
                  tooltip: tr('Show another text beside this one'),
                  onSelected: (id) async {
                    if (id == _findEdition) {
                      final entry = await findScriptureEdition(context, suggestedEditions());
                      if (context.mounted && entry != null) onInstall(entry);
                    } else if (id == _machine) {
                      onTranslate();
                    } else if (id == _more) {
                      onMore();
                    } else if (id == _states) {
                      onStates();
                    } else if (id.startsWith(_installPrefix)) {
                      final targetId = id.substring(_installPrefix.length);
                      final entry = suggestedEditions()
                          .where((e) => e.info().id == targetId)
                          .firstOrNull;
                      if (entry != null) onInstall(entry);
                    } else if (id.startsWith(_downloadPrefix)) {
                      onDownload(id.substring(_downloadPrefix.length));
                    } else if (id.isEmpty) {
                      onBeside(null);
                    } else if (byWord) {
                      onBeside(id);
                    } else {
                      onToggleBible(id);
                    }
                  },
                  itemBuilder: (_) => [
                    _checkItem('', tr('Only this text'), activeIds.isEmpty),
                    for (final o in others)
                      _checkItem(
                        o.id,
                        nameOf(o, pack.info),
                        activeIds.contains(o.id),
                        badge: o.language,
                      ),
                    if (TextStates.mayBeIn(pack)) ...[
                      for (final c in compared)
                        if (stateOfId(c.info.id) != null)
                          _checkItem(c.info.id, nameOf(c.info, pack.info), true),
                      PopupMenuItem<String>(
                        value: _states,
                        child: Row(
                          children: [
                            const SizedBox(width: 28, child: Icon(Icons.history_edu, size: 18)),
                            Expanded(child: Text(tr('Manuscripts, hands and stages…'))),
                          ],
                        ),
                      ),
                    ],
                    if (!isBible)
                      _OtherLanguages(pack.info, {
                        for (final o in others) o.id,
                        if (isQuran(pack))
                          for (final entry in quranEditions) entry.info().id,
                      }),
                    const PopupMenuDivider(),
                    PopupMenuItem<String>(
                      value: _machine,
                      child: Row(
                        children: [
                          const SizedBox(width: 28, child: Icon(Icons.translate, size: 18)),
                          Expanded(child: Text(tr('Translate by machine…'))),
                        ],
                      ),
                    ),
                    PopupMenuItem<String>(
                      value: _more,
                      child: Row(
                        children: [
                          const SizedBox(
                            width: 28,
                            child: Icon(Icons.library_add_outlined, size: 18),
                          ),
                          Expanded(child: Text(tr('All translations and editions…'))),
                        ],
                      ),
                    ),
                    ..._editionDownloads(suggestedEditions(), pack.info),
                  ],
                  child: _dropdownChip(
                    context,
                    icon: isBible && !byWord ? Icons.compare_arrows : Icons.translate,
                    label: compareLabel,
                    active: activeCompared.isNotEmpty,
                    maxWidth: 230,
                  ),
                ),
              ),

              if (byWord && primary != null)
                if (progress case final listenable?)
                  ValueListenableBuilder<double?>(
                    valueListenable: listenable,
                    builder: (_, value, child) =>
                        (value ?? initialProgress) == null ? child! : const SizedBox.shrink(),
                    child: IconButton(
                      tooltip: tr('Choose word aligner'),
                      icon: const Icon(Icons.link, size: 18),
                      onPressed: onChooseAligner,
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                else if (initialProgress == null)
                  IconButton(
                    tooltip: tr('Choose word aligner'),
                    icon: const Icon(Icons.link, size: 18),
                    onPressed: onChooseAligner,
                    visualDensity: VisualDensity.compact,
                  ),
              // 3. Display options dropdown (consolidates all former option chips)
              if (hasOptions) ...[
                const SizedBox(width: 8),
                PopupMenuButton<String>(
                  tooltip: tr('Options'),
                  onSelected: (action) {
                    switch (action) {
                      case 'nextReview':
                        onNextReview();
                      case 'limits':
                        unawaited(_limits(context, shelf));
                      case 'scoreColors':
                        shelf.scoreColors = !shelf.scoreColors;
                        unawaited(shelf.saveSettings());
                      case 'scoreLabels':
                        shelf.scoreLabels = !shelf.scoreLabels;
                        unawaited(shelf.saveSettings());
                      case 'analysisOptions':
                        unawaited(_analysisOptions(context, pack));
                      case 'inlineLemmas':
                        shelf.showLemmas = !shelf.showLemmas;
                        unawaited(shelf.saveSettings());
                      case 'inlineMorphology':
                        shelf.showMorphology = !shelf.showMorphology;
                        unawaited(shelf.saveSettings());
                      case 'inlineSyntax':
                        shelf.showSyntax = !shelf.showSyntax;
                        unawaited(shelf.saveSettings());
                      case 'latin':
                        shelf.showTransliteration = !shelf.showTransliteration;
                        unawaited(shelf.saveSettings());
                      case 'glosses':
                        if (!shelf.glossEditions.remove(pack.info.id)) {
                          shelf.glossEditions.add(pack.info.id);
                        }
                        unawaited(shelf.saveSettings());
                      case 'points':
                        shelf.showPoints = !shelf.showPoints;
                        unawaited(shelf.saveSettings());
                      case 'edition':
                        shelf.showEdition = !shelf.showEdition;
                        unawaited(shelf.saveSettings());
                      case 'places':
                        shelf.showPlaces = !shelf.showPlaces;
                        unawaited(shelf.saveSettings());
                      case 'terms':
                        shelf.showTerms = !shelf.showTerms;
                        if (shelf.showTerms && !terminologyLoaded) {
                          unawaited(shelf.ensureTerminologyReady());
                        }
                        unawaited(shelf.saveSettings());
                      case 'judaeoArabic':
                        shelf.showJudaeoArabicScript = !shelf.showJudaeoArabicScript;
                        unawaited(shelf.saveSettings());
                      case 'case':
                        shelf.showCaseEndings = !shelf.showCaseEndings;
                        unawaited(shelf.saveSettings());
                      case 'vowels':
                        unawaited(
                          shelf.showArabicIn(
                            shelf.arabicLetters == ArabicLetters.vowels
                                ? ArabicLetters.plain
                                : ArabicLetters.vowels,
                          ),
                        );
                      case 'arabicProse':
                        unawaited(
                          shelf.showArabicIn(
                            shelf.arabicLetters == ArabicLetters.prose
                                ? ArabicLetters.plain
                                : ArabicLetters.prose,
                          ),
                        );
                      case 'metre':
                        unawaited(
                          shelf.showArabicIn(
                            shelf.arabicLetters == ArabicLetters.metre
                                ? ArabicLetters.plain
                                : ArabicLetters.metre,
                          ),
                        );
                      case 'arabicArud':
                        unawaited(
                          shelf.showArabicIn(
                            shelf.arabicLetters == ArabicLetters.arud
                                ? ArabicLetters.plain
                                : ArabicLetters.arud,
                          ),
                        );
                      case 'niqqud':
                        unawaited(
                          shelf.showHebrewIn(
                            shelf.hebrewLetters == HebrewLetters.niqqud
                                ? HebrewLetters.plain
                                : HebrewLetters.niqqud,
                          ),
                        );
                      case 'heNoDagesh':
                        shelf.hebrewNoDagesh = !shelf.hebrewNoDagesh;
                        unawaited(shelf.saveSettings());
                      case 'heKnownOnly':
                        shelf.hebrewKnownOnly = !shelf.hebrewKnownOnly;
                        unawaited(shelf.saveSettings());
                      case 'heBareYhwh':
                        shelf.hebrewBareYhwh = !shelf.hebrewBareYhwh;
                        unawaited(shelf.saveSettings());
                      case 'heDotsOnly':
                        shelf.hebrewDotsOnly = !shelf.hebrewDotsOnly;
                        unawaited(shelf.saveSettings());
                      case 'heMishnah':
                        shelf.hebrewMishnah = !shelf.hebrewMishnah;
                        unawaited(shelf.saveSettings());
                      case 'polytonic':
                        unawaited(
                          shelf.showGreekIn(
                            shelf.greekLetters == GreekLetters.polytonic
                                ? GreekLetters.plain
                                : GreekLetters.polytonic,
                          ),
                        );
                      case 'grcBreathingsOnly':
                        shelf.greekBreathingsOnly = !shelf.greekBreathingsOnly;
                        unawaited(shelf.saveSettings());
                      case 'grcAcuteOnly':
                        shelf.greekAcuteOnly = !shelf.greekAcuteOnly;
                        unawaited(shelf.saveSettings());
                      case 'grcBareOnly':
                        shelf.greekBareOnly = !shelf.greekBareOnly;
                        unawaited(shelf.saveSettings());
                      case 'sentence':
                        shelf.bySentence = !shelf.bySentence;
                        unawaited(shelf.saveSettings());
                      case 'linkAlone':
                        shelf.linkAlone = !shelf.linkAlone;
                        unawaited(shelf.saveSettings());
                      case 'link':
                        onLink();
                      case 'linkBetter':
                        if (better != null) onLink(better);
                      case 'chooseAligner':
                        onChooseAligner();
                    }
                  },
                  itemBuilder: (_) {
                    final activeProgress = currentProgress();
                    final needsLink = primary != null && !isLinked && activeProgress == null;
                    final canLinkBetter =
                        primary != null &&
                        hasLinks(pack, primary) &&
                        activeProgress == null &&
                        better != null &&
                        !isLinkedBy(better, pack.info, primary.info);
                    return [
                      if (hasScores) ...[
                        _actionItem(
                          'nextReview',
                          Icons.arrow_forward,
                          tr('Next passage to review'),
                        ),
                        _actionItem('limits', Icons.tune, tr('Word review thresholds')),
                      ],
                      if (hasScores || hasLetterScores)
                        _checkItem(
                          'scoreColors',
                          tr('Color words by model confidence'),
                          shelf.scoreColors,
                        ),
                      if (hasScores)
                        _checkItem('scoreLabels', tr('Show word scores inline'), shelf.scoreLabels),
                      if (latin)
                        _checkItem('latin', tr('Transliteration'), shelf.showTransliteration),
                      if (byWord) ...[
                        if (pack.hasLayer('lemma') || familyOf(pack.info.language) == 'latin')
                          _checkItem('inlineLemmas', tr('Lemma'), shelf.showLemmas),
                        if (_hasForms(pack))
                          _checkItem('inlineMorphology', tr('Morphology'), shelf.showMorphology),
                        if (pack.hasLayer('relation'))
                          _checkItem('inlineSyntax', tr('Syntax'), shelf.showSyntax),
                        _actionItem('analysisOptions', Icons.manage_search, tr('Word analysis')),
                      ],
                      if (glosses)
                        _checkItem(
                          'glosses',
                          "${tr('Glosses')} · ${pack.info.shownTitle}",
                          shelf.glossEditions.contains(pack.info.id),
                        ),
                      if (points)
                        _checkItem('points', tr('Added points and accents'), shelf.showPoints),
                      if (edition) _checkItem('edition', tr('Edition text'), shelf.showEdition),
                      if (places)
                        _checkItem(
                          'places',
                          tr(aristotle ? 'Citation marks' : 'Columns and leaves'),
                          shelf.showPlaces,
                        ),
                      _checkItem('terms', tr('Philosophical terms'), shelf.showTerms),
                      if (judaeoArabic)
                        _checkItem(
                          'judaeoArabic',
                          tr('Arabic script view'),
                          shelf.showJudaeoArabicScript,
                        ),
                      if (caseEndings)
                        _checkItem('case', tr('Case endings'), shelf.showCaseEndings),
                      if (arabic) ...[
                        _checkItem(
                          'vowels',
                          tr('Vowel signs by the font'),
                          shelf.arabicLetters == ArabicLetters.vowels,
                          badge: 'Tashkeel Kitab',
                        ),
                        _checkItem(
                          'arabicProse',
                          tr('Classical prose vowels by the font'),
                          shelf.arabicLetters == ArabicLetters.prose,
                          badge: 'Crisp Tashkeel Prose',
                        ),
                        _checkItem(
                          'metre',
                          tr('Metre'),
                          shelf.arabicLetters == ArabicLetters.metre,
                          badge: 'Poetry Kitab',
                        ),
                        _checkItem(
                          'arabicArud',
                          tr('Metre (# separator)'),
                          shelf.arabicLetters == ArabicLetters.arud,
                          badge: 'Crisp Arud',
                        ),
                      ],
                      if (hebrew) ...[
                        _checkItem(
                          'niqqud',
                          tr('Niqqud by the font'),
                          shelf.hebrewLetters == HebrewLetters.niqqud,
                          badge: 'Niqqud Noto',
                        ),
                        if (shelf.hebrewLetters == HebrewLetters.niqqud) ...[
                          _checkItem(
                            'heNoDagesh',
                            tr('Vowels only (hide dagesh)'),
                            shelf.hebrewNoDagesh,
                            badge: 'ss01',
                          ),
                          _checkItem(
                            'heKnownOnly',
                            tr('Known lexicon words only'),
                            shelf.hebrewKnownOnly,
                            badge: 'ss03',
                          ),
                          _checkItem(
                            'heBareYhwh',
                            tr('Leave YHWH bare'),
                            shelf.hebrewBareYhwh,
                            badge: 'ss04',
                          ),
                          _checkItem(
                            'heDotsOnly',
                            tr('Dagesh and shin dots only'),
                            shelf.hebrewDotsOnly,
                            badge: 'ss05',
                          ),
                          _checkItem(
                            'heMishnah',
                            tr('Mishnah as in the Kaufmann manuscript'),
                            shelf.hebrewMishnah,
                            badge: 'ss06',
                          ),
                        ],
                      ],
                      if (greek) ...[
                        _checkItem(
                          'polytonic',
                          tr('Polytonic accents by the font'),
                          shelf.greekLetters == GreekLetters.polytonic,
                          badge: 'Polytonic Gentium',
                        ),
                        if (shelf.greekLetters == GreekLetters.polytonic) ...[
                          _checkItem(
                            'grcBreathingsOnly',
                            tr('Breathings and iota only'),
                            shelf.greekBreathingsOnly,
                            badge: 'ss02',
                          ),
                          _checkItem(
                            'grcAcuteOnly',
                            tr('Acute instead of grave'),
                            shelf.greekAcuteOnly,
                            badge: 'ss06',
                          ),
                          _checkItem(
                            'grcBareOnly',
                            tr('Leave accented words as they are'),
                            shelf.greekBareOnly,
                            badge: 'ss08',
                          ),
                        ],
                      ],
                      if (primary != null) ...[
                        _checkItem('sentence', tr('Sentence by sentence'), shelf.bySentence),
                        _checkItem('linkAlone', tr('Link words automatically'), shelf.linkAlone),
                      ],
                      if (needsLink || canLinkBetter || primary != null && activeProgress == null)
                        const PopupMenuDivider(),
                      if (needsLink) _actionItem('link', Icons.link, tr('Link the words')),
                      if (canLinkBetter)
                        _actionItem('linkBetter', Icons.auto_awesome, tr('Link the words better')),
                      if (primary != null && activeProgress == null)
                        _actionItem('chooseAligner', Icons.tune, tr('Choose word aligner…')),
                    ];
                  },
                  child: _dropdownChip(
                    context,
                    icon: Icons.tune,
                    label: tr('Display'),
                    maxWidth: 130,
                    short: short,
                  ),
                ),
              ],

              // Inline linking status (only while linking runs)
              if (progress != null || initialProgress != null)
                if (progress case final listenable?)
                  ValueListenableBuilder<double?>(
                    valueListenable: listenable,
                    builder: (_, value, _) {
                      final active = value ?? initialProgress;
                      if (active == null) return const SizedBox.shrink();
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(width: 10),
                          SizedBox(
                            width: short ? 32 : 80,
                            child: LinearProgressIndicator(value: active),
                          ),
                          if (onCancelLink != null)
                            IconButton(
                              tooltip: tr('Cancel'),
                              icon: const Icon(Icons.close, size: 18),
                              visualDensity: VisualDensity.compact,
                              onPressed: onCancelLink,
                            ),
                        ],
                      );
                    },
                  )
                else ...[
                  const SizedBox(width: 10),
                  SizedBox(
                    width: short ? 32 : 80,
                    child: LinearProgressIndicator(value: initialProgress),
                  ),
                  if (onCancelLink != null)
                    IconButton(
                      tooltip: tr('Cancel'),
                      icon: const Icon(Icons.close, size: 18),
                      visualDensity: VisualDensity.compact,
                      onPressed: onCancelLink,
                    ),
                ],
            ],
          );
        },
      ),
    );
  }
}

List<PopupMenuEntry<String>> _editionDownloads(List<CatalogueEntry> entries, PackInfo base) {
  if (entries.isEmpty) return const [];
  final options = entries.map((entry) => entry.info()).toList();
  final titles = <String>{}, duplicate = <String>{};
  for (final option in options) {
    if (!titles.add(option.shownTitle)) duplicate.add(option.shownTitle);
  }
  String label(PackInfo option) {
    if (authorGroupOf(option) == quranAuthor) {
      return '${option.shownEdition ?? option.author ?? option.shownTitle} (${option.language})';
    }
    final title = '${option.shownTitle} (${option.language})';
    if (duplicate.contains(option.shownTitle) || option.shownTitle == base.shownTitle) {
      return '$title · ${option.shownEdition ?? option.id}';
    }
    return title;
  }

  PopupMenuItem<String> item(String value, Icon icon, String label) => PopupMenuItem(
    value: value,
    child: Row(
      children: [
        SizedBox(width: 28, child: icon),
        Expanded(child: Text(label, maxLines: 3, overflow: TextOverflow.ellipsis)),
      ],
    ),
  );
  return [
    const PopupMenuDivider(),
    item(
      _findEdition,
      const Icon(Icons.search, size: 18),
      '${tr('Find editions')} (${entries.length})',
    ),
    const PopupMenuDivider(),
    for (final option in options)
      item(
        '$_installPrefix${option.id}',
        localQuranSource(option.id) == null
            ? Icon(Icons.download, size: 18, semanticLabel: tr('Download'))
            : Icon(Icons.file_open_outlined, size: 18, semanticLabel: tr('Open local file')),
        label(option),
      ),
  ];
}

const _findEdition = '\x00findBible';
const _installPrefix = '\x00install:', _downloadPrefix = '\x00download:';

/// Part of the menu of translations: what can be downloaded of the same work, by
/// language, with those first that the reader reads. The lists of all texts are
/// read when the menu opens.
class _OtherLanguages extends PopupMenuEntry<String> {
  const _OtherLanguages(this.info, this.listed);

  final PackInfo info;

  /// What the menu has above this, which the texts alone tell to be of the work.
  final Set<String> listed;

  @override
  double get height => 48;

  @override
  bool represents(String? value) => false;

  @override
  State<_OtherLanguages> createState() => _OtherLanguagesState();
}

class _OtherLanguagesState extends State<_OtherLanguages> {
  Future<CorpusWork?>? _work;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _work ??= workWith(ShelfScope.of(context), widget.info);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _work,
    builder: (context, found) {
      if (found.connectionState != ConnectionState.done) {
        return const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: LinearProgressIndicator(),
        );
      }
      final work = found.data;
      if (work == null) return const SizedBox.shrink();
      final shelf = ShelfScope.of(context), theme = Theme.of(context);
      final here = widget.info.language.split('-').first;
      final source = work.variants.where((t) => t.id == widget.info.id).firstOrNull?.collection?.id;
      bool wanted(CorpusText t) =>
          !t.isScan &&
          t.id != widget.info.id &&
          !widget.listed.contains(t.id) &&
          // Another book of the same work is no translation of this one.
          !work.areApart(t.id, widget.info.id);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final group in work.languagesFor(shelf, last: here))
            if ([
                  // From the same source it is divided in the same way.
                  for (final t in group.variants)
                    if (wanted(t) && t.collection?.id == source) t,
                  for (final t in group.variants)
                    if (wanted(t) && t.collection?.id != source) t,
                ]
                case final texts when texts.isNotEmpty) ...[
              const PopupMenuDivider(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Text(trLanguage(group.language), style: theme.textTheme.labelMedium),
              ),
              for (final t in texts)
                PopupMenuItem<String>(
                  value: shelf.has(t.id) ? t.id : '$_downloadPrefix${t.id}',
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 28,
                        child: shelf.has(t.id)
                            ? null
                            : Icon(Icons.download, size: 18, semanticLabel: tr('Download')),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              work.partOf(t.id) == null ? t.shownVariant : t.info.shownTitle,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              [
                                if (group.translatorOf(t) case final name?) shownTranslator(name),
                                t.shownSource,
                                t.licence.name,
                                decimal(t.entry.size),
                              ].join(' · '),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
        ],
      );
    },
  );
}

/// Keep both selectors visible when a comparison stacks on a phone or the
/// reader switches to an interlinear view. In columns, align them with the text.
class _EditionSelectors extends StatelessWidget {
  const _EditionSelectors({
    required this.view,
    required this.base,
    required this.compared,
    this.onRemove,
    this.onIndependent,
    required this.others,
    required this.downloads,
    required this.onChoose,
  });

  final ReadingView view;
  final PackInfo base;
  final List<Pack> compared;
  final ValueChanged<String>? onRemove;
  final ValueChanged<Pack>? onIndependent;
  final List<PackInfo> others;
  final List<CatalogueEntry> Function() downloads;
  final void Function(String column, String selection) onChoose;

  static const _independent = '\x00independent';
  static const _close = '\x00closeColumn';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final columns = view == ReadingView.columns;
    final gutter = narrow ? 38.0 : 60.0;
    final all = [base, for (final p in compared) p.info];
    final gap = narrow || !columns
        ? 12.0
        : all.length == 2
        ? 32.0
        : 24.0;
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(color: theme.dividerTheme.color ?? theme.colorScheme.outlineVariant),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: columns ? 1200 : 720),
          child: Padding(
            padding: EdgeInsets.fromLTRB(narrow ? 4 : 20, 4, narrow ? 14 : 20, 4),
            child: LayoutBuilder(
              builder: (context, room) {
                final labelSize = MediaQuery.textScalerOf(context)
                    .scale(theme.textTheme.labelLarge?.fontSize ?? 14);
                final inset = columns ? gutter : 0.0;
                final slot = (room.maxWidth - inset - gap * (all.length - 1)) / all.length;
                // Leave room for the arrow and several letters even at large
                // text scales. Keep the text columns aligned whenever they fit.
                final minimum = 36.0 + labelSize * 5.5;
                final scroll = slot < minimum;
                final width = scroll ? math.min(room.maxWidth, minimum + 40) : slot;
                final compact = width < 40 + labelSize * 10;
                final row = FocusTraversalGroup(
                  policy: WidgetOrderTraversalPolicy(),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    textDirection: TextDirection.ltr,
                    children: [
                      if (!scroll) SizedBox(width: inset),
                      for (var i = 0; i < all.length; i++) ...[
                        if (i > 0) SizedBox(width: scroll ? 8 : gap),
                        SizedBox(
                          width: width,
                          child: _selector(context, all, i, compact: compact),
                        ),
                      ],
                    ],
                  ),
                );
                return scroll ? _ScrollingSelectors(child: row) : row;
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _selector(BuildContext context, List<PackInfo> all, int i, {required bool compact}) {
    final selected = all[i];
    final partner = i > 0
        ? compared[i - 1]
        : compared.length == 1
        ? compared.single
        : null;
    final theme = Theme.of(context), colors = theme.colorScheme;
    final duplicate = all.any((o) => o.id != selected.id && o.shownTitle == selected.shownTitle);
    final title = Shelf.isMachine(selected.id)
        ? tr('Machine translation')
        : authorGroupOf(selected) == quranAuthor
        ? selected.shownEdition ?? selected.author ?? selected.shownTitle
        : duplicate
        ? selected.shownEdition ?? selected.shownTitle
        : selected.shownTitle;
    final label = '$title (${selected.language})';
    final full = title == selected.shownTitle ? label : '${selected.shownTitle} · $label';
    final choose = tr('Choose edition for column {0}', [i + 1]);
    final close = '${tr('Close')} · $full';
    return Row(
      children: [
        Expanded(
          // A separate Material keeps keyboard focus and hover ink visible
          // above the opaque header background.
          child: Material(
            color: colors.surface,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: colors.outline),
              borderRadius: BorderRadius.circular(8),
            ),
            clipBehavior: Clip.antiAlias,
            child: PopupMenuButton<String>(
              key: ValueKey('column-${selected.id}'),
              tooltip: choose,
              position: PopupMenuPosition.under,
              onSelected: (id) async {
                if (id == _close) {
                  onRemove?.call(selected.id);
                } else if (id == _independent && partner != null) {
                  onIndependent?.call(partner);
                } else if (id == _findEdition) {
                  final entry = await findScriptureEdition(context, downloads());
                  if (context.mounted && entry != null) {
                    onChoose(selected.id, '$_installPrefix${entry.info().id}');
                  }
                } else {
                  onChoose(selected.id, id);
                }
              },
              itemBuilder: (_) => [
                // Keep closing a column reachable even on a large shelf.
                if (i > 0 && compact && onRemove != null) ...[
                  PopupMenuItem<String>(
                    value: _close,
                    child: Row(
                      children: [
                        const Icon(Icons.close, size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(close, maxLines: 2, overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                ],
                if (partner != null && onIndependent != null)
                  PopupMenuItem<String>(
                    value: _independent,
                    child: Row(
                      children: [
                        const Icon(Icons.view_column_outlined, size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(tr('Independent parallel panes'))),
                      ],
                    ),
                  ),
                for (final option in {
                  for (final o in [...all, ...others]) o.id: o,
                }.values)
                  CheckedPopupMenuItem<String>(
                    value: option.id,
                    checked: option.id == selected.id,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('${_ViewBar.nameOf(option, base)} (${option.language})'),
                        ),
                        if (option.id != selected.id && all.any((o) => o.id == option.id))
                          Icon(Icons.swap_horiz, size: 18, semanticLabel: tr('Swap columns')),
                      ],
                    ),
                  ),
                ..._editionDownloads(downloads(), base),
                if (base.references != 'bible')
                  _OtherLanguages(base, {
                    for (final o in [...others, ...all]) o.id,
                    if (authorGroupOf(base) == quranAuthor)
                      for (final entry in quranEditions) entry.info().id,
                  }),
              ],
              child: Semantics(
                button: true,
                label: '$choose, $full',
                excludeSemantics: true,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge,
                        ),
                      ),
                      Icon(Icons.arrow_drop_down, size: 22, color: colors.primary),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (i > 0 && !compact && onRemove != null)
          IconButton(
            tooltip: close,
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => onRemove!(selected.id),
          ),
      ],
    );
  }
}

/// Let touch, mouse and keyboard users reach editions outside the viewport.
class _ScrollingSelectors extends StatefulWidget {
  const _ScrollingSelectors({required this.child});
  final Widget child;

  @override
  State<_ScrollingSelectors> createState() => _ScrollingSelectorsState();
}

class _ScrollingSelectorsState extends State<_ScrollingSelectors> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
    child: Scrollbar(
      controller: _scroll,
      thumbVisibility: true,
      interactive: true,
      child: SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        // The text columns always run left to right, including in an RTL UI.
        reverse: Directionality.of(context) == TextDirection.rtl,
        padding: const EdgeInsets.only(bottom: 8),
        child: widget.child,
      ),
    ),
  );
}

/// Offers what can stand beside a text: what is there already, what can be
/// downloaded, and a machine translation. Closes with the id of the choice.
class _BesideChoice extends StatefulWidget {
  const _BesideChoice({required this.pack, required this.others, required this.controller});

  final Pack pack;

  /// Texts of the library. Downloads add to them while this is open.
  final List<PackInfo> Function() others;
  final ScrollController controller;

  @override
  State<_BesideChoice> createState() => _BesideChoiceState();
}

class _BesideChoiceState extends State<_BesideChoice> {
  Future<ReaderCatalogue>? _catalogue;

  /// The volumes of Migne with the columns beside those of this text.
  Future<List<CorpusText>>? _facing;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shelf = ShelfScope.of(context), info = widget.pack.info;
    _catalogue ??= readerCatalogue(shelf);
    _facing ??= () async {
      return [
        for (final id in sameVolume(info.id))
          if (await knownText(shelf, id) case (_, final text?)
              when text.language != info.language && text.hasColumns)
            text,
      ];
    }();
  }

  @override
  Widget build(BuildContext context) {
    ShelfScope.of(context);
    final others = widget.others();
    final offers = isQuran(widget.pack)
        ? availableQuranEditions(ShelfScope.read(context), widget.pack.info)
        : const <CatalogueEntry>[];
    return ListView(
      controller: widget.controller,
      padding: const EdgeInsets.fromLTRB(20, 0, 16, 40),
      children: [
        SectionTitle(tr('Which text shall stand beside it?')),
        for (final o in others)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_ViewBar.nameOf(o, widget.pack.info)),
            subtitle: o.shownEdition == null ? null : Text(o.shownEdition!),
            onTap: () => Navigator.pop(context, o.id),
          ),
        FutureBuilder(
          future: _facing,
          builder: (context, found) {
            final facing = [
              for (final t in found.data ?? const <CorpusText>[])
                if (others.every((o) => o.id != t.id)) t,
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (facing.isNotEmpty) SectionTitle(tr('The columns beside it in Migne')),
                for (final t in facing)
                  OfferTile(
                    t.entry,
                    onRead: () => Navigator.pop(context, t.id),
                    onGet: () => Navigator.pop(context, '$_downloadPrefix${t.id}'),
                  ),
              ],
            );
          },
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.translate),
          title: Text(tr('Translate by machine…')),
          onTap: () => Navigator.pop(context, _machine),
        ),
        for (final entry in offers)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_ViewBar.nameOf(entry.info(), widget.pack.info)),
            subtitle: Text(trLanguage(entry.info().language)),
            trailing: localQuranSource(entry.info().id) != null
                ? Icon(Icons.file_open_outlined, semanticLabel: tr('Import'))
                : Icon(Icons.download, semanticLabel: tr('Download')),
            onTap: () => Navigator.pop(context, '$_installPrefix${entry.info().id}'),
          ),
        FutureBuilder(
          future: _catalogue,
          builder: (context, found) {
            if (found.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final info = widget.pack.info;
            final work = found.data?.corpus.workOf(factsOf(info));
            final without = {
              info.id,
              for (final o in others) o.id,
              for (final entry in offers) entry.info().id,
            };
            final editions = work == null
                ? null
                : WorkTexts(
                    work,
                    reading: info,
                    without: without,
                    onRead: (id) => Navigator.pop(context, id),
                    onGet: (id) => Navigator.pop(context, '$_downloadPrefix$id'),
                  );
            final available = editions != null && editions.work.variants.any(editions.shows);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (found.hasError || found.data?.partial == true)
                  ListTile(
                    title: Text(tr('Some editions could not be loaded.')),
                    trailing: TextButton(
                      onPressed: () =>
                          setState(() => _catalogue = readerCatalogue(ShelfScope.read(context))),
                      child: Text(tr('Retry')),
                    ),
                  )
                else if (!available && others.isEmpty && offers.isEmpty)
                  Message(tr('No other texts of this work are known.')),
                ?editions,
              ],
            );
          },
        ),
      ],
    );
  }
}
