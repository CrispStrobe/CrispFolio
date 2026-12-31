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
  }) : narrow = MediaQuery.sizeOf(context).width < 600,
       columns = view == ReadingView.columns,
       theme = Theme.of(context) {
    gutter = !narrow
        ? 60.0
        : columns
        ? 38.0
        : 46.0;
    // Two columns on a phone need smaller letters.
    size = shelf.textSize * (narrow && columns ? 0.82 : 1);
    small = size * 0.92;
    sourceStyle = readingStyle(context, pack.info.language, size);
    // The number stands on the first line, however high the script makes it.
    line = MediaQuery.textScalerOf(context).scale(sourceStyle.fontSize!) * sourceStyle.height!;
    final variant = theme.colorScheme.onSurfaceVariant;
    sourceTitleStyle = readingStyle(
      context,
      pack.info.language,
      shelf.textSize,
    ).copyWith(color: variant);
    final below = view != ReadingView.columns;
    for (final p in [?beside, ...extraColumns]) {
      final base = readingStyle(context, p.info.language, small);
      otherStyles[p] = below ? base.copyWith(color: variant) : base;
      otherTitleStyles[p] = readingStyle(
        context,
        p.info.language,
        shelf.textSize,
      ).copyWith(color: variant);
    }
    bySentence = shelf.bySentence;
    showPoints = shelf.showPoints;
    showCaseEndings = shelf.showCaseEndings;
    showEdition = shelf.showEdition;
    showPlaces = shelf.showPlaces;
    showTransliteration = shelf.showTransliteration;
    showGlosses = shelf.glossEditions.contains(pack.info.id);
    scoreLimits = shelf.scoreLimits;
    scoreColors = shelf.scoreColors;
    scoreLabels = shelf.scoreLabels;
    arabicMetre = shelf.arabicLetters == ArabicLetters.metre;
  }

  final Shelf shelf;
  final ThemeData theme;
  final bool narrow;
  final bool columns;
  late final double gutter, size, small, line;
  late final TextStyle sourceStyle, sourceTitleStyle;
  final otherStyles = <Pack, TextStyle>{};
  final otherTitleStyles = <Pack, TextStyle>{};
  late final bool bySentence,
      showPoints,
      showCaseEndings,
      showEdition,
      showPlaces,
      showTransliteration,
      showGlosses,
      scoreColors,
      scoreLabels,
      arabicMetre;
  late final ScoreLimits scoreLimits;

  TextStyle styleOf(BuildContext context, Pack pack, bool isSource, {required bool verse}) {
    if (verse) {
      final base = readingStyle(context, pack.info.language, isSource ? size : small, verse: true);
      return !isSource && !columns
          ? base.copyWith(color: theme.colorScheme.onSurfaceVariant)
          : base;
    }
    return isSource
        ? sourceStyle
        : (otherStyles[pack] ?? readingStyle(context, pack.info.language, small));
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
});

/// Bounded cache of arranged parallel rows keyed by passage index, cleared
/// whenever the open pack, parallel pack, reading view, or sentence mode changes.
class _RowLayoutCache {
  static const _maxEntries = 512;

  (Pack, Pack?, ReadingView, bool)? _key;
  final _entries = <int, _RowArrangement>{};

  _RowArrangement get(
    Pack pack,
    int passage,
    Pack? beside,
    ReadingView view,
    bool bySentence,
  ) {
    final key = (pack, beside, view, bySentence);
    if (key != _key) {
      _key = key;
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
    final otherTitles = <String>[
      if (beside != null)
        for (final q in beginningBeside(pack, passage, beside)) ..._RowState._titles(beside, q),
    ];
    final units = view == ReadingView.words
        ? interlinear(pack, passage, beside != null && linked(pack, beside) ? beside : null)
        : const <InterlinearUnit>[];
    final originals = view == ReadingView.words && beside != null && rendersWordsOf(pack, beside)
        ? OriginalWords(pack, passage, beside)
        : null;

    if (_entries.length >= _maxEntries) {
      _entries.remove(_entries.keys.first);
    }
    return _entries[passage] = (
      lines: lines,
      only: only,
      otherTitles: otherTitles,
      units: units,
      originals: originals,
    );
  }

  void clear() {
    _key = null;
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
    required this.pack,
    required this.passage,
    required this.view,
    required this.beside,
    this.extraColumns = const [],
    required this.marked,
    this.reveal,
    required this.selected,
    required this.counterparts,
    required this.active,
    this.inRange = false,
    required this.onWord,
    required this.onPassage,
    this.citations = const [],
    this.onCitation,
  });

  final Map<int, BuildContext> rows;
  final _RowLayoutCache layoutCache;
  final _RowStyle rowStyle;
  final Pack pack;
  final int passage;
  final ReadingView view;
  final Pack? beside;
  final List<Pack> extraColumns;
  final List<Span> marked;
  final TokenReveal? reveal;
  final (Pack, int, int)? selected;
  final (Pack, Set<int>)? counterparts;
  final bool active;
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

  @override
  void initState() {
    super.initState();
    widget.rows[widget.passage] = context;
  }

  @override
  void dispose() {
    if (widget.rows[widget.passage] == context) widget.rows.remove(widget.passage);
    super.dispose();
  }

  static String? _parent(String ref) {
    final dot = ref.lastIndexOf('.');
    return dot < 0 ? null : ref.substring(0, dot);
  }

  Set<int> _counterparts(Pack pack) =>
      identical(widget.counterparts?.$1, pack) ? widget.counterparts!.$2 : const {};

  (int, int)? _selected(Pack pack) => switch (widget.selected) {
    (final p, final from, final to) when identical(p, pack) => (from, to),
    _ => null,
  };

  /// What stands together, worked out anew only if something else is shown.
  late _RowArrangement _arranged;
  (Pack, Pack?, ReadingView, bool)? _shown;

  void _arrange(bool bySentence) {
    final pack = widget.pack, beside = widget.beside;
    final now = (pack, beside, widget.view, bySentence);
    if (now == _shown) return;
    _shown = now;
    _lineSuggestions.clear();
    _arranged = widget.layoutCache.get(pack, widget.passage, beside, widget.view, bySentence);
  }

  static bool _isHeading(Pack pack, int passage) => pack
      .annotationsOf(passage)
      .any((a) => a.type == 'head' && a.end == pack.end(passage) && a.end > a.start);

  /// Headings that an edition prints above a passage.
  static List<String> _titles(Pack pack, int passage) => [
    for (final a in pack.annotationsOf(passage))
      if (a.type == 'head' && a.end == a.start) a.data['text'] ?? '',
    // The Quran does not come with the names of its chapters.
    if (isQuran(pack) && pack.refs[passage].endsWith('.1')) _named(suraOf(pack, passage)),
  ];

  static String _named(Sura s) => '${s.number} ${s.name} · ${s.arabic}';

  Widget _title(BuildContext context, Pack pack, String title) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Text(
      title,
      textDirection: pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
      style: widget.rowStyle.titleStyleOf(context, pack, identical(pack, widget.pack)),
    ),
  );

  Widget _text(BuildContext context, Stretch part) {
    final rs = widget.rowStyle, pack = widget.pack;
    if (widget.view == ReadingView.words) {
      final beside = widget.beside;
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: InterlinearText(
          pack: pack,
          units: unitsOf(_arranged.units, part),
          size: rs.size,
          translation: beside != null && linked(pack, beside) ? beside : null,
          originals: _arranged.originals,
          transliteration: rs.showTransliteration,
          scoreLimits: rs.scoreLimits,
          scoreColors: rs.scoreColors,
          scoreLabels: rs.scoreLabels,
          glosses: rs.showGlosses,
          points: rs.showPoints,
          caseEndings: rs.showCaseEndings,
          marked: widget.marked,
          reveal: widget.reveal,
          selected: _selected(pack),
          counterparts: _counterparts(pack),
          onWord: (token) => widget.onWord(pack, token),
        ),
      );
    }
    return _words(context, pack, part, isSource: true, marked: widget.marked);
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

  Widget _words(
    BuildContext context,
    Pack pack,
    Stretch part, {
    required bool isSource,
    List<Span> marked = const [],
  }) {
    final rs = widget.rowStyle;
    final passage = isSource && part.from == part.to
        ? widget.passage
        : pack.passageOf(part.from);
    final verse =
        rs.arabicMetre &&
        isArabic(pack.info.language) &&
        hasVowelSigns(markedText(pack, part.from, part.to, marks: rs.showPoints));
    final style = rs.styleOf(context, pack, isSource, verse: verse);
    return PassageText(
      pack: pack,
      from: part.from,
      to: part.to,
      lead: part.from == pack.start(passage) ? pack.lead(passage) : leadBefore(pack, part.from),
      style: _isHeading(pack, passage) ? style.copyWith(fontSize: style.fontSize! * 1.2) : style,
      marked: marked,
      reveal: isSource ? widget.reveal : null,
      selected: _selected(pack),
      counterparts: _counterparts(pack),
      points: rs.showPoints,
      scoreLimits: rs.scoreLimits,
      scoreColors: rs.scoreColors,
      scoreLabels: rs.scoreLabels,
      scoreSource: isSource ? widget.beside?.info.id : widget.pack.info.id,
      caseEndings: verse || rs.showCaseEndings,
      edition: rs.showEdition && pack.layer(editionLayer) != null,
      diplomatic: !rs.showEdition && hasDiplomaticAnnotations(pack),
      places: rs.showPlaces,
      suggestedLines: rs.showPlaces ? _suggestedLines(pack, passage) : const [],
      citations: isSource ? widget.citations : const [],
      onWord: (token) => widget.onWord(pack, token),
      onCitation: isSource ? widget.onCitation : null,
    );
  }

  /// A stretch of a parallel edition, with its number if that differs from the base.
  Widget _otherOf(
    BuildContext context,
    Pack otherPack,
    Stretch part, {
    bool alone = false,
  }) {
    final passage = otherPack.passageOf(part.from);
    final ref = otherPack.refs[passage], theme = widget.rowStyle.theme;
    return Directionality(
      textDirection: otherPack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (part.from == otherPack.start(passage) &&
              (alone ||
                  otherPack.info.references == 'bible' && ref != widget.pack.refs[widget.passage]))
            SelectionContainer.disabled(
              child: Text(
                shownRef(ref, otherPack.info.references),
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.tertiary),
              ),
            ),
          _words(context, otherPack, part, isSource: false),
          if (part.to == otherPack.end(passage)) ?_doubt(theme, otherPack, passage),
        ],
      ),
    );
  }

  /// A stretch of the primary text beside this one, with its number if that is another.
  Widget _other(BuildContext context, Stretch part, {bool alone = false}) =>
      _otherOf(context, widget.beside!, part, alone: alone);

  /// Why a machine translation or diplomatic transcription may be wrong here.
  static Widget? _doubt(ThemeData theme, Pack pack, int passage) {
    final why = pack.annotationsOf(passage).where((a) => a.type == Doubt.mark).firstOrNull;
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
    _arrange(rs.bySentence);
    final lines = _arranged.lines;
    final onlyPassages = _arranged.only;
    final columns = rs.columns;
    final direction = pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr;

    final narrow = rs.narrow;
    final gutter = rs.gutter;
    final line = rs.line;

    final marked = shelf.markAt(pack.info.id, ref);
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
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onPassage,
            child: Container(
              width: gutter - 8,
              constraints: BoxConstraints(minHeight: line),
              padding: EdgeInsets.only(top: math.max(0, (line - 23) / 2)),
              alignment: Alignment.topCenter,
              decoration: widget.active
                  ? BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(6),
                    )
                  : null,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${ref.split('.').last.replaceFirst(_headRef, '¶')}${marks ? ' †' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.tertiary),
                  ),
                  if (marked != null)
                    Icon(
                      marked.note.isEmpty ? Icons.bookmark : Icons.sticky_note_2_outlined,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    // What belongs together: on one line in two columns, or one below the other.
    Widget pair(Widget? first, List<Widget> second) => columns
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first ?? const SizedBox.shrink()),
              SizedBox(width: narrow ? 12 : 32),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: second),
              ),
            ],
          )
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
        _other(context, (from: beside.start(q), to: beside.end(q)), alone: true),
      ]),
    );
    final titles = _titles(pack, widget.passage);
    final otherTitles = _arranged.otherTitles;
    final direct = columns ? TextDirection.ltr : direction;
    final gap = beside == null || columns && lines.length == 1 ? 0.0 : 8.0;
    Widget inset(Widget child) => Padding(
      padding: EdgeInsetsDirectional.only(start: gutter, end: narrow ? 10 : 0),
      child: child,
    );

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: columns ? 1200 : 720),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: narrow ? 4 : 20, vertical: 3),
          child: Directionality(
            textDirection: direct,
            child: Column(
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
                Container(
                  decoration: widget.inRange
                      ? BoxDecoration(
                          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.22),
                          border: BorderDirectional(
                            start: BorderSide(color: theme.colorScheme.primary, width: 3),
                          ),
                          borderRadius: BorderRadius.circular(4),
                        )
                      : null,
                  padding: widget.inRange ? const EdgeInsets.symmetric(vertical: 4) : null,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      number,
                      const SizedBox(width: 8),
                      Expanded(
                        child: columns && widget.extraColumns.isNotEmpty
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        _text(context, (
                                          from: pack.start(widget.passage),
                                          to: pack.end(widget.passage),
                                        )),
                                        ?_doubt(theme, pack, widget.passage),
                                      ],
                                    ),
                                  ),
                                  for (final otherPack in [?beside, ...widget.extraColumns]) ...[
                                    SizedBox(width: narrow ? 12 : 24),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          for (final s in partBeside(
                                            pack,
                                            widget.passage,
                                            otherPack,
                                          ))
                                            _otherOf(context, otherPack, s),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final l in lines)
                                    Padding(
                                      padding: EdgeInsets.only(bottom: gap),
                                      child: pair(
                                        l.source == null ? null : _text(context, l.source!),
                                        [for (final s in l.other) _other(context, s)],
                                      ),
                                    ),
                                  ?_doubt(theme, pack, widget.passage),
                                ],
                              ),
                      ),
                      SizedBox(width: narrow ? 10 : 0),
                    ],
                  ),
                ),
                for (final q in onlyPassages.after) inset(only(q)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
