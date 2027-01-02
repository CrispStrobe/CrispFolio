part of '../reader_page.dart';

/// Precomputed per-build layout metrics, text styles, and reading flags shared
/// across every visible [_Row] so rows do not repeat [ShelfScope], [MediaQuery],
/// or [readingStyle] lookups on every mount.
class _RowStyle {
  _RowStyle({
    required BuildContext context,
    required this.shelf,
    required Pack pack,
    required ReadingView view,
    required Pack? beside,
    required List<Pack> extraColumns,
    this.selectionRegistrar,
  }) : narrow = MediaQuery.sizeOf(context).width < 600,
       columns = view == ReadingView.columns,
       theme = Theme.of(context),
       textScaler = MediaQuery.textScalerOf(context),
       parentDirection = Directionality.of(context) {
    colors = theme.colorScheme;
    markedColor = markColor(context);
    selectionColor =
        DefaultSelectionStyle.of(context).selectionColor ?? colors.primary.withValues(alpha: 0.3);
    numStyle = theme.textTheme.bodyMedium?.copyWith(color: colors.tertiary);
    otherRefStyle = theme.textTheme.bodySmall?.copyWith(color: colors.tertiary);
    gutter = !narrow
        ? 60.0
        : columns
        ? 38.0
        : 46.0;
    // Two columns on a phone need smaller letters.
    size = shelf.textSize * (narrow && columns ? 0.82 : 1);
    small = size * 0.92;
    showJudaeoArabicScript = shelf.showJudaeoArabicScript;
    TextStyle passageStyle(Pack book, double fontSize, {bool below = false}) {
      final language = book.info.language;
      // Preserve the edition's own vowel signs, including deliberately
      // unvocalized editions. Prose and metre fonts can insert extra marks.
      if (isArabic(language) && isQuran(book)) {
        return readingStyle(context, language, fontSize, typed: true).copyWith(height: 1.95);
      }
      final script = showJudaeoArabicScript && isJudaeoArabic(language) ? 'ar' : language;
      final style = readingStyle(context, script, fontSize);
      return below ? style.copyWith(height: 1.35) : style;
    }

    sourceStyle = passageStyle(pack, size);
    // The number stands on the first line, however high the script makes it.
    line = textScaler.scale(sourceStyle.fontSize!) * sourceStyle.height!;
    rowConstraints = BoxConstraints(maxWidth: columns ? 1200 : 720);
    rowPadding = EdgeInsets.symmetric(horizontal: narrow ? 4 : 20, vertical: 3);
    numberConstraints = BoxConstraints(minWidth: gutter - 8, maxWidth: gutter - 8, minHeight: line);
    numberPadding = EdgeInsets.only(top: math.max(0, (line - 23) / 2));
    columnGapWidget = narrow ? const SizedBox(width: 12) : const SizedBox(width: 32);
    activeNumberDecoration = BoxDecoration(
      color: colors.primaryContainer,
      borderRadius: const BorderRadius.all(Radius.circular(6)),
    );
    inRangeDecoration = BoxDecoration(
      color: colors.primaryContainer.withValues(alpha: 0.22),
      border: BorderDirectional(start: BorderSide(color: colors.primary, width: 3)),
      borderRadius: const BorderRadius.all(Radius.circular(4)),
    );
    final variant = colors.onSurfaceVariant;
    sourceTitleStyle = readingStyle(
      context,
      pack.info.language,
      shelf.textSize,
    ).copyWith(color: variant);
    bySentence = shelf.bySentence;
    showPoints = shelf.showPoints;
    showCaseEndings = shelf.showCaseEndings;
    showEdition = shelf.showEdition;
    showPlaces = shelf.showPlaces;
    showTerms = shelf.showTerms;
    showTransliteration = shelf.showTransliteration;
    showLemmas =
        shelf.showLemmas && (pack.hasLayer('lemma') || familyOf(pack.info.language) == 'latin');
    showMorphology = shelf.showMorphology && _hasForms(pack);
    showSyntax = shelf.showSyntax && hasInlineSyntax(pack);
    estimated = (showLemmas || showMorphology || showSyntax) && isGuessed(pack.info);
    showGlosses = shelf.glossEditions.contains(pack.info.id);
    scoreLimits = shelf.scoreLimits;
    scoreColors = shelf.scoreColors;
    scoreLabels = shelf.scoreLabels;
    arabicMetre = shelf.arabicLetters.scansMetre;
    sourceHasEdition = showEdition && pack.hasLayer(editionLayer);
    sourceDiplomatic = !showEdition && hasDiplomaticAnnotations(pack);
    sourceIsArabic = isArabic(pack.info.language);
    if (arabicMetre && sourceIsArabic) {
      sourceVerseStyle = readingStyle(context, pack.info.language, size, verse: true);
    }
    besideLinked = beside != null && linked(pack, beside);
    if (view == ReadingView.words) {
      interlinearMutedSourceStyle = sourceStyle.copyWith(color: variant);
      interlinearSmallStyle = theme.textTheme.bodySmall!.copyWith(
        fontSize: size * 0.72,
        height: 1.35,
      );
      if (beside != null && besideLinked) {
        final b = passageStyle(beside, size * 0.84, below: true);
        interlinearBelowStyle = b;
        interlinearMutedBelowStyle = b.copyWith(color: variant);
      }
    }
    final below = view != ReadingView.columns;
    for (final p in [?beside, ...extraColumns]) {
      final base = passageStyle(p, small);
      otherStyles[p] = below ? base.copyWith(color: variant) : base;
      otherTitleStyles[p] = readingStyle(
        context,
        p.info.language,
        shelf.textSize,
      ).copyWith(color: variant);
      otherHasEdition[p] = showEdition && p.hasLayer(editionLayer);
      otherDiplomatic[p] = !showEdition && hasDiplomaticAnnotations(p);
      otherHasEditorialAlignment[p] = registeredEditorialAlignment(pack, p) != null;
      final arabic = isArabic(p.info.language);
      otherIsArabic[p] = arabic;
      if (arabicMetre && arabic) {
        final verseBase = readingStyle(context, p.info.language, small, verse: true);
        otherVerseStyles[p] = below ? verseBase.copyWith(color: variant) : verseBase;
      }
    }
  }

  final Shelf shelf;
  final ThemeData theme;
  final TextScaler textScaler;
  final TextDirection parentDirection;
  final SelectionRegistrar? selectionRegistrar;
  final bool narrow;
  final bool columns;
  late final ColorScheme colors;
  late final Color markedColor, selectionColor;
  late final TextStyle? numStyle, otherRefStyle;
  late final BoxConstraints rowConstraints, numberConstraints;
  late final EdgeInsets rowPadding, numberPadding;
  late final Widget columnGapWidget;
  late final BoxDecoration activeNumberDecoration, inRangeDecoration;
  late final double gutter, size, small, line;
  late final TextStyle sourceStyle, sourceTitleStyle;
  TextStyle? sourceVerseStyle;
  TextStyle? interlinearMutedSourceStyle,
      interlinearSmallStyle,
      interlinearBelowStyle,
      interlinearMutedBelowStyle;
  final otherStyles = <Pack, TextStyle>{};
  final otherVerseStyles = <Pack, TextStyle>{};
  final otherTitleStyles = <Pack, TextStyle>{};
  final otherHasEdition = <Pack, bool>{};
  final otherDiplomatic = <Pack, bool>{};
  final otherHasEditorialAlignment = <Pack, bool>{};
  final otherIsArabic = <Pack, bool>{};
  late final bool bySentence,
      showPoints,
      showCaseEndings,
      showEdition,
      showPlaces,
      showTerms,
      showTransliteration,
      showLemmas,
      showMorphology,
      showSyntax,
      estimated,
      showJudaeoArabicScript,
      showGlosses,
      scoreColors,
      scoreLabels,
      arabicMetre,
      sourceHasEdition,
      sourceDiplomatic,
      sourceIsArabic,
      besideLinked;
  late final ScoreLimits scoreLimits;

  static final _termHighlightCaches =
      Expando<({int conceptCount, Map<int, List<({int start, int end})>> byPassage})>();

  List<({int start, int end})> termHighlightsOf(Pack pack, int passage) {
    if (!showTerms) return const [];
    final concordance = shelf.terminology;
    final count = concordance.concepts.length;
    var cache = _termHighlightCaches[pack];
    if (cache == null || cache.conceptCount != count) {
      cache = (conceptCount: count, byPassage: <int, List<({int start, int end})>>{});
      _termHighlightCaches[pack] = cache;
    }
    return cache.byPassage.putIfAbsent(passage, () {
      final hits = concordance.conceptsInPassage(pack, passage);
      if (hits.isEmpty) return const [];
      return [
        for (final h in hits)
          if (h.end > h.start) (start: h.start, end: h.end),
      ];
    });
  }

  bool hasEditionOf(Pack pack, bool isSource) => isSource
      ? sourceHasEdition
      : (otherHasEdition[pack] ?? (showEdition && pack.hasLayer(editionLayer)));

  bool isDiplomaticOf(Pack pack, bool isSource) => isSource
      ? sourceDiplomatic
      : (otherDiplomatic[pack] ?? (!showEdition && hasDiplomaticAnnotations(pack)));

  bool hasEditorialAlignmentOf(Pack pack, Pack other) =>
      otherHasEditorialAlignment[other] ?? registeredEditorialAlignment(pack, other) != null;

  bool isArabicOf(Pack pack, bool isSource) =>
      isSource ? sourceIsArabic : (otherIsArabic[pack] ?? isArabic(pack.info.language));

  TextStyle styleOf(BuildContext context, Pack pack, bool isSource, {required bool verse}) {
    final displayLanguage = showJudaeoArabicScript && isJudaeoArabic(pack.info.language)
        ? 'ar'
        : pack.info.language;
    if (verse) {
      final cached = isSource ? sourceVerseStyle : otherVerseStyles[pack];
      if (cached != null) return cached;
      final base = readingStyle(context, displayLanguage, isSource ? size : small, verse: true);
      return !isSource && !columns
          ? base.copyWith(color: theme.colorScheme.onSurfaceVariant)
          : base;
    }
    return isSource
        ? sourceStyle
        : (otherStyles[pack] ?? readingStyle(context, displayLanguage, small));
  }

  TextStyle titleStyleOf(BuildContext context, Pack pack, bool isSource) => isSource
      ? sourceTitleStyle
      : (otherTitleStyles[pack] ??
            readingStyle(
              context,
              pack.info.language,
              shelf.textSize,
            ).copyWith(color: theme.colorScheme.onSurfaceVariant));
}

typedef _RowArrangement = ({
  List<AlignedLine> lines,
  ({List<int> before, List<int> after}) only,
  List<String> otherTitles,
  List<InterlinearUnit> units,
  OriginalWords? originals,
  Map<Pack, List<Stretch>> extraParts,
});

/// Bounded cache of arranged parallel rows keyed by passage index, cleared
/// whenever the open pack, parallel pack, reading view, or sentence mode changes.
class _RowLayoutCache {
  static const _maxEntries = 512;

  (Pack, Pack?, ReadingView, bool)? _key;
  List<Pack> _extraColumns = const [];
  final _entries = <int, _RowArrangement>{};

  _RowArrangement get(
    Pack pack,
    int passage,
    Pack? beside,
    ReadingView view,
    bool bySentence, {
    required bool besideLinked,
    List<Pack> extraColumns = const [],
  }) {
    final key = (pack, beside, view, bySentence);
    if (key != _key || !listEquals(extraColumns, _extraColumns)) {
      _key = key;
      _extraColumns = extraColumns.isEmpty ? const [] : List.of(extraColumns);
      _entries.clear();
    }
    final existing = _entries[passage];
    if (existing != null) return existing;

    var lines = bySentence && beside != null
        ? alignedLines(pack, passage, beside)
        : [
            AlignedLine((
              from: pack.start(passage),
              to: pack.end(passage),
            ), beside == null ? const [] : partBeside(pack, passage, beside)),
          ];
    if (lines.isEmpty) {
      lines = [AlignedLine((from: pack.start(passage), to: pack.end(passage)), const [])];
    }
    final only = beside == null
        ? const (before: <int>[], after: <int>[])
        : onlyBeside(pack, passage, beside);
    final otherTitles = beside == null || (beside.annotations.isEmpty && !isQuran(beside))
        ? const <String>[]
        : <String>[
            for (final q in beginningBeside(pack, passage, beside)) ..._RowState._titles(beside, q),
          ];
    final units = view == ReadingView.words
        ? interlinear(pack, passage, besideLinked ? beside : null)
        : const <InterlinearUnit>[];
    final originals = view == ReadingView.words && beside != null && rendersWordsOf(pack, beside)
        ? OriginalWords(pack, passage, beside)
        : null;
    final extraParts = extraColumns.isEmpty
        ? const <Pack, List<Stretch>>{}
        : <Pack, List<Stretch>>{
            ?beside: partBeside(pack, passage, beside),
            for (final extra in extraColumns) extra: partBeside(pack, passage, extra),
          };

    if (_entries.length >= _maxEntries) {
      _entries.remove(_entries.keys.first);
    }
    return _entries[passage] = (
      lines: lines,
      only: only,
      otherTitles: otherTitles,
      units: units,
      originals: originals,
      extraParts: extraParts,
    );
  }

  void clear() {
    _key = null;
    _extraColumns = const [];
    _entries.clear();
  }
}

/// One passage with its number, and the same passage of the text beside it.
class _Row extends StatefulWidget {
  const _Row({
    super.key,
    required this.rows,
    required this.layoutCache,
    required this.rowStyle,
    required this.controller,
    required this.pack,
    required this.passage,
    required this.view,
    required this.beside,
    this.extraColumns = const [],
    required this.marked,
    this.recitedWord,
    this.reveal,
    this.inRange = false,
    required this.onWord,
    required this.onPassage,
    this.citations = const [],
    this.onCitation,
  });

  final Map<int, BuildContext> rows;
  final _RowLayoutCache layoutCache;
  final _RowStyle rowStyle;
  final ReaderController controller;
  final Pack pack;
  final int passage;
  final ReadingView view;
  final Pack? beside;
  final List<Pack> extraColumns;
  final List<Span> marked;
  final ValueListenable<int?>? recitedWord;
  final TokenReveal? reveal;
  final bool inRange;
  final void Function(Pack pack, int token) onWord;
  final VoidCallback onPassage;
  final List<ResolvedCitation> citations;
  final void Function(ResolvedCitation citation)? onCitation;

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  static final _headRef = RegExp(r'^head\d*$');

  bool _wasHighlighted = false;
  int? _recited;

  int? get _currentWord {
    final token = widget.recitedWord?.value;
    if (token == null ||
        token < widget.pack.start(widget.passage) ||
        token >= widget.pack.end(widget.passage)) {
      return null;
    }
    return token;
  }

  void _wordChanged() {
    final token = _currentWord;
    if (_recited != token) setState(() => _recited = token);
  }

  List<Span> get _marks {
    final token = _recited;
    if (token == null) return widget.marked;
    return [...widget.marked, (start: token, end: token + 1)]
      ..sort((a, b) => a.start.compareTo(b.start));
  }

  bool _isHighlighted() {
    final d = widget.controller.detail;
    if (d == null) return false;
    if (d.word == null && widget.passage >= d.passage && widget.passage <= d.lastPassage) {
      return true;
    }
    final word = d.word;
    if (word != null) {
      final (p, from, to) = word;
      if (identical(p, widget.pack) &&
          to > widget.pack.start(widget.passage) &&
          from < widget.pack.end(widget.passage)) {
        return true;
      }
      if (widget.beside != null && identical(p, widget.beside)) {
        for (final s in _arranged.lines) {
          for (final part in s.other) {
            if (to > part.from && from < part.to) return true;
          }
        }
        for (final q in _arranged.only.before) {
          if (to > widget.beside!.start(q) && from < widget.beside!.end(q)) return true;
        }
        for (final q in _arranged.only.after) {
          if (to > widget.beside!.start(q) && from < widget.beside!.end(q)) return true;
        }
      }
      for (final extra in widget.extraColumns) {
        if (identical(p, extra)) {
          final parts =
              _arranged.extraParts[extra] ?? partBeside(widget.pack, widget.passage, extra);
          for (final part in parts) {
            if (to > part.from && from < part.to) return true;
          }
        }
      }
    }
    final cp = widget.beside == null ? null : widget.controller.counterparts;
    if (cp != null && cp.$2.isNotEmpty) {
      final (cpPack, tokens) = cp;
      if (identical(cpPack, widget.pack)) {
        final start = widget.pack.start(widget.passage), end = widget.pack.end(widget.passage);
        for (final t in tokens) {
          if (t >= start && t < end) return true;
        }
      } else if (widget.beside != null && identical(cpPack, widget.beside)) {
        for (final s in _arranged.lines) {
          for (final part in s.other) {
            for (final t in tokens) {
              if (t >= part.from && t < part.to) return true;
            }
          }
        }
      }
    }
    return false;
  }

  void _onDetailChanged() {
    final now = _shown != null && _isHighlighted();
    if (now || _wasHighlighted) {
      _wasHighlighted = now;
      if (mounted) setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    widget.rows[widget.passage] = context;
    _recited = _currentWord;
    widget.recitedWord?.addListener(_wordChanged);
    widget.controller.detailChanges.addListener(_onDetailChanged);
  }

  @override
  void didUpdateWidget(_Row oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.recitedWord != widget.recitedWord) {
      oldWidget.recitedWord?.removeListener(_wordChanged);
      widget.recitedWord?.addListener(_wordChanged);
    }
    _recited = _currentWord;
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.detailChanges.removeListener(_onDetailChanged);
      widget.controller.detailChanges.addListener(_onDetailChanged);
    }
  }

  @override
  void dispose() {
    widget.recitedWord?.removeListener(_wordChanged);
    widget.controller.detailChanges.removeListener(_onDetailChanged);
    if (widget.rows[widget.passage] == context) widget.rows.remove(widget.passage);
    super.dispose();
  }

  static String? _parent(String ref) {
    final dot = ref.lastIndexOf('.');
    return dot < 0 ? null : ref.substring(0, dot);
  }

  Set<int> _counterparts(Pack pack) {
    final cp = widget.beside == null ? null : widget.controller.counterparts;
    return cp != null && identical(cp.$1, pack) ? cp.$2 : const {};
  }

  (int, int)? _selected(Pack pack) => switch (widget.controller.detail?.word) {
    (final p, final from, final to) when identical(p, pack) => (from, to),
    _ => null,
  };

  bool get _active {
    final d = widget.controller.detail;
    return d != null &&
        d.word == null &&
        widget.passage >= d.passage &&
        widget.passage <= d.lastPassage;
  }

  /// What stands together, worked out anew only if something else is shown.
  late _RowArrangement _arranged;
  (Pack, Pack?, ReadingView, bool)? _shown;
  List<Pack> _shownExtra = const [];

  void _arrange(bool bySentence, {required bool besideLinked}) {
    final pack = widget.pack, beside = widget.beside, extra = widget.extraColumns;
    final now = (pack, beside, widget.view, bySentence);
    if (now == _shown && listEquals(extra, _shownExtra)) return;
    _shown = now;
    _shownExtra = extra.isEmpty ? const [] : List.of(extra);
    _lineSuggestions.clear();
    _arranged = widget.layoutCache.get(
      pack,
      widget.passage,
      beside,
      widget.view,
      bySentence,
      besideLinked: besideLinked,
      extraColumns: extra,
    );
  }

  static bool _isHeading(Pack pack, int passage, [List<Annotation>? notes]) {
    final anns = notes ?? pack.annotationsOf(passage);
    if (anns.isEmpty) return false;
    final end = pack.end(passage);
    for (final a in anns) {
      if (a.type == 'head' && a.end == end && a.end > a.start) return true;
    }
    return false;
  }

  /// Headings that an edition prints above a passage.
  static List<String> _titles(Pack pack, int passage, [List<Annotation>? notes]) {
    final anns = notes ?? pack.annotationsOf(passage);
    List<String>? out;
    for (final a in anns) {
      if (a.type == 'head' && a.end == a.start) (out ??= []).add(a.data['text'] ?? '');
    }
    // The Quran does not come with the names of its chapters.
    if (isQuran(pack) && pack.refs[passage].endsWith('.1')) {
      (out ??= []).add(_named(suraOf(pack, passage)));
    }
    return out ?? const [];
  }

  static String _named(Sura s) => '${s.number} ${s.name} · ${s.arabic}';

  Widget _title(BuildContext context, Pack pack, String title) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Text(
      title,
      textDirection: pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
      textScaler: widget.rowStyle.textScaler,
      style: widget.rowStyle.titleStyleOf(context, pack, identical(pack, widget.pack)),
    ),
  );

  Widget _text(BuildContext context, Stretch part, List<Annotation> sourceNotes) {
    final rs = widget.rowStyle, pack = widget.pack;
    // Keep word mode selected so Display can restore the aids. With no
    // second line the word grid would still pad every word and wrapped run.
    final needsGrid =
        rs.besideLinked ||
        rs.showLemmas ||
        rs.showMorphology ||
        rs.showSyntax ||
        rs.showTransliteration ||
        (rs.showGlosses && (pack.hasLayer('gloss') || familyOf(pack.info.language) == 'latin'));
    if (widget.view == ReadingView.words && needsGrid) {
      final beside = widget.beside;
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: InterlinearText(
          pack: pack,
          units: unitsOf(_arranged.units, part),
          size: rs.size,
          translation: rs.besideLinked ? beside : null,
          originals: _arranged.originals,
          transliteration: rs.showTransliteration,
          lemmas: rs.showLemmas,
          morphology: rs.showMorphology,
          syntax: rs.showSyntax,
          estimated: rs.estimated,
          scoreLimits: rs.scoreLimits,
          scoreColors: rs.scoreColors,
          scoreLabels: rs.scoreLabels,
          glosses: rs.showGlosses,
          points: rs.showPoints,
          caseEndings: rs.showCaseEndings || isQuran(pack),
          marked: _marks,
          reveal: widget.reveal,
          selected: _selected(pack),
          counterparts: _counterparts(pack),
          cursor: false,
          colors: rs.colors,
          markedColor: rs.markedColor,
          textScaler: rs.textScaler,
          sourceStyle: rs.sourceStyle,
          mutedSourceStyle: rs.interlinearMutedSourceStyle,
          smallStyle: rs.interlinearSmallStyle,
          belowStyle: rs.interlinearBelowStyle,
          mutedBelowStyle: rs.interlinearMutedBelowStyle,
          learningProfile: rs.shelf.learningOverlay ? rs.shelf.learningProfile : null,
          onWord: (token) => widget.onWord(pack, token),
        ),
      );
    }
    return _words(
      context,
      pack,
      part,
      isSource: true,
      knownPassage: widget.passage,
      notes: sourceNotes,
      marked: _marks,
    );
  }

  final _lineSuggestions = <(Pack, Pack, int), List<LineProjection>>{};

  List<LineProjection> _suggestedLines(Pack target, int passage) {
    if (target.info.language == 'grc' || !hasBekkerColumns(target)) return const [];
    final ref = target.refs[passage];
    for (final source in [widget.pack, ?widget.beside, ...widget.extraColumns]) {
      if (source.info.language != 'grc' || !hasBekkerColumns(source) || !linked(source, target)) {
        continue;
      }
      final found = source.find(ref);
      if (found.length != 1 || source.refs[found.single] != ref) continue;
      return _lineSuggestions.putIfAbsent((
        source,
        target,
        found.single,
      ), () => projectLineMarkers(source, found.single, target));
    }
    return const [];
  }

  static bool _stretchHasVowelSigns(Pack pack, int from, int to, {required bool marks}) {
    final text = pack.layer('text')!;
    final marked = marks ? pack.layer(markedLayer) : null;
    for (var t = from; t < to; t++) {
      final m = marked?.value(t);
      if (hasVowelSigns(m != null && m.isNotEmpty ? m : text.value(t))) return true;
    }
    return false;
  }

  Widget _words(
    BuildContext context,
    Pack pack,
    Stretch part, {
    required bool isSource,
    int? knownPassage,
    List<Annotation>? notes,
    List<Span> marked = const [],
  }) {
    final rs = widget.rowStyle;
    final passage =
        knownPassage ??
        (isSource && part.from == part.to ? widget.passage : pack.passageOf(part.from));
    final verse =
        rs.arabicMetre &&
        rs.isArabicOf(pack, isSource) &&
        !isQuran(pack) &&
        _stretchHasVowelSigns(pack, part.from, part.to, marks: rs.showPoints);
    final style = rs.styleOf(context, pack, isSource, verse: verse);
    return PassageText(
      pack: pack,
      from: part.from,
      to: part.to,
      passage: passage,
      colors: rs.colors,
      markedColor: rs.markedColor,
      textScaler: rs.textScaler,
      selectionColor: rs.selectionColor,
      selectionRegistrar: rs.selectionRegistrar,
      lead: part.from == pack.start(passage)
          ? pack.lead(passage)
          : leadBefore(pack, part.from, passage: passage),
      style: _isHeading(pack, passage, notes)
          ? style.copyWith(fontSize: style.fontSize! * 1.2)
          : style,
      marked: marked,
      reveal: isSource ? widget.reveal : null,
      selected: _selected(pack),
      counterparts: _counterparts(pack),
      points: rs.showPoints,
      scoreLimits: rs.scoreLimits,
      scoreColors: rs.scoreColors,
      scoreLabels: rs.scoreLabels,
      learningProfile: isSource && rs.shelf.learningOverlay ? rs.shelf.learningProfile : null,
      scoreSource: isSource ? widget.beside?.info.id : widget.pack.info.id,
      caseEndings: verse || rs.showCaseEndings || isQuran(pack),
      edition: rs.hasEditionOf(pack, isSource),
      diplomatic: rs.isDiplomaticOf(pack, isSource),
      judaeoArabicScript: rs.showJudaeoArabicScript,
      places: rs.showPlaces,
      suggestedLines: rs.showPlaces ? _suggestedLines(pack, passage) : const [],
      citations: isSource ? widget.citations : const [],
      termHighlights: rs.termHighlightsOf(pack, passage),
      onWord: (token) => widget.onWord(pack, token),
      onCitation: isSource ? widget.onCitation : null,
      cursor: false,
      handleTap: false,
    );
  }

  /// A stretch of a parallel edition, with its number if that differs from the base.
  Widget _otherOf(
    BuildContext context,
    Pack otherPack,
    Stretch part, {
    required TextDirection parentDirection,
    bool alone = false,
  }) {
    final passage = otherPack.passageOf(part.from);
    final ref = otherPack.refs[passage], rs = widget.rowStyle;
    final notes = otherPack.annotationsOf(passage);
    final showRef =
        part.from == otherPack.start(passage) &&
        (alone ||
            rs.hasEditorialAlignmentOf(widget.pack, otherPack) ||
            otherPack.info.references == 'bible' && ref != widget.pack.refs[widget.passage]);
    final doubt = part.to == otherPack.end(passage)
        ? _doubt(rs.theme, otherPack, passage, notes)
        : null;
    final words = _words(
      context,
      otherPack,
      part,
      isSource: false,
      knownPassage: passage,
      notes: notes,
    );
    final Widget body = !showRef && doubt == null
        ? words
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showRef)
                SelectionContainer.disabled(
                  child: Text(
                    shownRef(ref, otherPack.info.references),
                    style: rs.otherRefStyle,
                    textScaler: rs.textScaler,
                  ),
                ),
              words,
              ?doubt,
            ],
          );
    final dir = otherPack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr;
    return dir == parentDirection ? body : Directionality(textDirection: dir, child: body);
  }

  /// A stretch of the primary text beside this one, with its number if that is another.
  Widget _other(
    BuildContext context,
    Stretch part, {
    required TextDirection parentDirection,
    bool alone = false,
  }) => _otherOf(context, widget.beside!, part, parentDirection: parentDirection, alone: alone);

  /// Why a machine translation or diplomatic transcription may be wrong here.
  static Widget? _doubt(ThemeData theme, Pack pack, int passage, [List<Annotation>? notes]) {
    final anns = notes ?? pack.annotationsOf(passage);
    if (anns.isEmpty) return null;
    Annotation? why;
    for (final a in anns) {
      if (a.type == Doubt.mark) {
        why = a;
        break;
      }
    }
    if (why == null) return null;
    final parts = <String>[
      for (final d in Doubt.parse(why.data['why'] ?? '')) trMessage(d.reason),
      if (why.data['reason'] case final reason? when reason.isNotEmpty) trMessage(reason),
      if (double.tryParse(why.data['conf'] ?? '') case final conf?) '${(conf * 100).round()} %',
    ];
    if (parts.isEmpty) return null;
    return SelectionContainer.disabled(
      child: Text(
        tr('Perhaps wrong: {0}', [parts.join(', ')]),
        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pack = widget.pack, beside = widget.beside;
    final rs = widget.rowStyle, theme = rs.theme, shelf = rs.shelf;
    final ref = pack.refs[widget.passage];
    final parent = _parent(ref);
    final startsSection =
        parent != null && (widget.passage == 0 || _parent(pack.refs[widget.passage - 1]) != parent);
    final notes = pack.annotationsOf(widget.passage);
    final marks = notes.any((a) => a.type != 'head' && a.type != 'milestone' && a.type != 'line');
    _arrange(rs.bySentence, besideLinked: rs.besideLinked);
    _wasHighlighted = _isHighlighted();
    final lines = _arranged.lines;
    final onlyPassages = _arranged.only;
    final columns = rs.columns;
    final direction = pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr;

    final narrow = rs.narrow;
    final gutter = rs.gutter;

    final marked = shelf.markAt(pack.info.id, ref);
    final dot = ref.lastIndexOf('.');
    final rawTail = dot < 0 ? ref : ref.substring(dot + 1);
    final tail = rawTail.startsWith('head') ? rawTail.replaceFirst(_headRef, '¶') : rawTail;
    final numLabel = Text(
      marks ? '$tail †' : tail,
      maxLines: 1,
      overflow: TextOverflow.fade,
      softWrap: false,
      textScaler: rs.textScaler,
      style: rs.numStyle,
    );
    Widget numberBox = Padding(
      padding: rs.numberPadding,
      child: Align(
        alignment: Alignment.topCenter,
        child: marked == null
            ? numLabel
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  numLabel,
                  Icon(
                    marked.note.isEmpty ? Icons.bookmark : Icons.sticky_note_2_outlined,
                    size: 16,
                    color: rs.colors.primary,
                  ),
                ],
              ),
      ),
    );
    if (_active) {
      numberBox = DecoratedBox(decoration: rs.activeNumberDecoration, child: numberBox);
    }
    final number = SelectionContainer.disabled(
      child: Semantics(
        // Its own stop for screen readers, apart from the verse.
        container: true,
        button: true,
        label: marked == null
            ? tr('Details of {0}', [shownRef(ref, pack.info.references)])
            : tr('Details of {0}, marked', [shownRef(ref, pack.info.references)]),
        excludeSemantics: true,
        onTap: widget.onPassage,
        child: ConstrainedBox(constraints: rs.numberConstraints, child: numberBox),
      ),
    );

    final direct = columns ? TextDirection.ltr : direction;

    // What belongs together: on one line in two columns, or one below the other.
    Widget pair(Widget? first, List<Widget> second) => columns
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first ?? const SizedBox.shrink()),
              rs.columnGapWidget,
              Expanded(
                child: second.length == 1
                    ? second.single
                    : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: second),
              ),
            ],
          )
        : second.isEmpty && first != null
        ? first
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?first,
              for (final s in second) Padding(padding: const EdgeInsets.only(top: 2), child: s),
            ],
          );
    Widget only(int q) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: pair(null, [
        for (final t in _titles(beside!, q)) _title(context, beside, t),
        _other(
          context,
          (from: beside.start(q), to: beside.end(q)),
          parentDirection: direct,
          alone: true,
        ),
      ]),
    );
    final titles = _titles(pack, widget.passage, notes);
    final otherTitles = _arranged.otherTitles;
    final gap = beside == null || columns && lines.length == 1 ? 0.0 : 8.0;
    Widget inset(Widget child) => Padding(
      padding: EdgeInsetsDirectional.only(start: gutter, end: narrow ? 10 : 0),
      child: child,
    );

    final sourceDoubt = _doubt(theme, pack, widget.passage, notes);
    Widget lineRow(AlignedLine l) {
      final child = pair(l.source == null ? null : _text(context, l.source!, notes), [
        for (final s in l.other) _other(context, s, parentDirection: direct),
      ]);
      return gap == 0.0
          ? child
          : Padding(
              padding: EdgeInsets.only(bottom: gap),
              child: child,
            );
    }

    final Widget content = columns && widget.extraColumns.isNotEmpty
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: sourceDoubt == null
                    ? _text(context, (
                        from: pack.start(widget.passage),
                        to: pack.end(widget.passage),
                      ), notes)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _text(context, (
                            from: pack.start(widget.passage),
                            to: pack.end(widget.passage),
                          ), notes),
                          sourceDoubt,
                        ],
                      ),
              ),
              for (final otherPack in [?beside, ...widget.extraColumns]) ...[
                SizedBox(width: narrow ? 12 : 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final s
                          in _arranged.extraParts[otherPack] ??
                              partBeside(pack, widget.passage, otherPack))
                        _otherOf(context, otherPack, s, parentDirection: direct),
                    ],
                  ),
                ),
              ],
            ],
          )
        : lines.length == 1 && sourceDoubt == null
        ? lineRow(lines.single)
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final l in lines) lineRow(l), ?sourceDoubt],
          );

    final Widget verseRow = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        number,
        const SizedBox(width: 8),
        Expanded(child: content),
        if (narrow) const SizedBox(width: 10),
      ],
    );
    final Widget mainRow = widget.inRange
        ? DecoratedBox(
            decoration: rs.inRangeDecoration,
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: verseRow),
          )
        : verseRow;

    final shared = {
      for (final c in widget.citations)
        if (c.targetPassages.isNotEmpty) (c.targetPackId, c.targetRef, c.targetPassages.last): c,
    };
    final hasExtras =
        shared.isNotEmpty ||
        startsSection ||
        onlyPassages.before.isNotEmpty ||
        onlyPassages.after.isNotEmpty ||
        titles.isNotEmpty ||
        otherTitles.isNotEmpty;
    final Widget body = !hasExtras
        ? mainRow
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (startsSection)
                SelectionContainer.disabled(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(gutter, 28, gutter, 8),
                    child: Semantics(
                      header: true,
                      child: Text(
                        shownRef(parent, pack.info.references),
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                  ),
                ),
              for (final q in onlyPassages.before) inset(only(q)),
              if (titles.isNotEmpty || otherTitles.isNotEmpty)
                inset(
                  pair(
                    titles.isEmpty
                        ? null
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [for (final t in titles) _title(context, pack, t)],
                          ),
                    [for (final t in otherTitles) _title(context, beside!, t)],
                  ),
                ),
              mainRow,
              if (shared.isNotEmpty)
                inset(
                  SelectionContainer.disabled(
                    child: Wrap(
                      children: [
                        for (final c in shared.values)
                          TextButton(
                            onPressed: () => unawaited(
                              _showSharedCitations(context, shelf, pack, widget.passage, c),
                            ),
                            child: Text('${tr('Cited by')} · ${c.citation.display}'),
                          ),
                      ],
                    ),
                  ),
                ),
              for (final q in onlyPassages.after) inset(only(q)),
            ],
          );

    final Widget aligned = direct == rs.parentDirection
        ? body
        : Directionality(textDirection: direct, child: body);
    return Center(
      child: ConstrainedBox(
        constraints: rs.rowConstraints,
        child: Padding(padding: rs.rowPadding, child: aligned),
      ),
    );
  }
}
