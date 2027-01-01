import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show stateMark;
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../words/words.dart';
import 'citations.dart';
import 'word_score.dart';
import 'token_reveal.dart';

/// Wraps an inline editorial or footnote marker with Unicode Left-to-Right
/// Isolate (`U+2066` … `U+2069`) when embedded inside RTL scripts (Arabic,
/// Hebrew, Persian) so brackets, digits, and signs never flip or reorder.
String isolateBidiMarker(String marker, {required bool rtl}) =>
    rtl ? '\u2066$marker\u2069' : marker;

String? _footnoteMarkerLabel(Annotation a) {
  if (a.type != 'footnote' && a.type != 'note') return null;
  final raw = (a.data['marker'] ?? a.data['n'])?.trim();
  if (raw != null && raw.isNotEmpty) return raw;
  return a.type == 'footnote' ? '*' : null;
}

/// Tokens [from] up to [to] of a text, with marked words. Words and verified
/// inline citations can be tapped.
class PassageText extends StatefulWidget {
  const PassageText({
    super.key,
    required this.pack,
    required this.from,
    required this.to,
    required this.style,
    this.lead = '',
    this.marked = const [],
    this.reveal,
    this.selected,
    this.counterparts = const {},
    this.scoreSource,
    this.scoreLimits = const (mt: .5, al: .5),
    this.scoreColors = false,
    this.scoreLabels = false,
    this.learningProfile,
    this.points = false,
    this.caseEndings = true,
    this.edition = false,
    this.diplomatic = false,
    this.judaeoArabicScript = false,
    this.places = false,
    this.suggestedLines = const [],
    this.citations = const [],
    this.termHighlights = const [],
    this.onWord,
    this.onCitation,
    this.cursor = true,
    this.handleTap = true,
    this.passage,
    this.colors,
    this.markedColor,
    this.textScaler,
    this.selectionColor,
    this.selectionRegistrar,
  });

  final Pack pack;
  final int from, to;

  /// Punctuation before the first word.
  final String lead;
  final TextStyle style;

  /// Search matches.
  final List<Span> marked;
  final TokenReveal? reveal;

  /// The word whose explanation is open.
  final (int, int)? selected;

  /// Words that render the selected word of the text beside this one.
  final Set<int> counterparts;

  /// Whether words stand with the points or accents that a program added, the
  /// doubtful ones in grey.
  final String? scoreSource;
  final ScoreLimits scoreLimits;
  final bool scoreColors, scoreLabels;
  final LearningProfile? learningProfile;
  final bool points;

  /// Whether Arabic words keep their final case and mood vowels.
  final bool caseEndings;

  /// Whether to show the `edition` layer instead of the diplomatic `text`.
  final bool edition;

  /// Whether to render EpiDoc/Leiden diplomatic signs (line numbers, gaps,
  /// uncertain underdots, and supplied brackets) from passage annotations.
  final bool diplomatic;

  /// Whether to render Judaeo-Arabic (`jrb`) Hebrew-script tokens in reversible Arabic script.
  final bool judaeoArabicScript;

  /// Whether to show where the columns and leaves of the print begin: `823 B`, `12rb`.
  final bool places;

  /// Unreviewed translation-side boundaries from existing word links.
  final List<LineProjection> suggestedLines;

  /// Verified inline citations in this passage that link to installed texts.
  final List<ResolvedCitation> citations;

  /// Optional character ranges (relative to `pack.passageText(passage)`) of
  /// philosophical terminology matches to render with a subtle dotted underline.
  final List<({int start, int end})> termHighlights;
  final void Function(int token)? onWord;
  final void Function(ResolvedCitation citation)? onCitation;

  /// Whether to wrap interactive text in a [MouseRegion] with a click cursor.
  /// Callers that already provide a row-level [MouseRegion] can set this false.
  final bool cursor;

  /// Whether this widget mounts its own [GestureDetector] for taps. Scrolling
  /// lists with a single list-level tap handler can set this false and dispatch
  /// hits via [dispatchTapAt].
  final bool handleTap;

  /// Optional pre-resolved passage index for [from], avoiding binary search.
  final int? passage;

  /// Optional precomputed theme/layout values from a shared row style so
  /// scrolling rows do not repeat [Theme.of] / [MediaQuery.textScalerOf] lookups.
  final ColorScheme? colors;
  final Color? markedColor;
  final TextScaler? textScaler;
  final Color? selectionColor;
  final SelectionRegistrar? selectionRegistrar;

  @override
  State<PassageText> createState() => _PassageTextState();

  /// Dispatches a tap at [globalPosition] to the first matching [PassageText]
  /// descendant under [root], returning whether a word or citation was hit.
  static bool dispatchTapAt(Element root, Offset globalPosition) {
    var handled = false;
    void visit(Element e) {
      if (handled) return;
      if (e is StatefulElement) {
        final state = e.state;
        if (state is _PassageTextState) {
          handled = state._tapAtGlobal(globalPosition);
          return;
        }
      }
      e.visitChildren(visit);
    }

    visit(root);
    return handled;
  }
}

/// What to show before the words of [pack] from [from] up to [to] at which a column or a leaf begins.
/// Where the text is that of several books, the siglum of each stands before its place.
Map<int, String> _placesIn(Pack pack, int from, int to) {
  final out = <int, String>{};
  for (final MapEntry(key: book, value: marks) in pack.places.entries) {
    var low = 0, high = marks.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      marks[middle].start < from ? low = middle + 1 : high = middle;
    }
    for (var i = low; i < marks.length && marks[i].start < to; i++) {
      // Of a column and its first part only the last is shown.
      if (i + 1 < marks.length && marks[i + 1].start == marks[i].start) continue;
      final place = shownPlace(marks[i]);
      if (place == null) continue;
      final shown = pack.places.length > 1 && book.isNotEmpty ? '$book $place' : place;
      out.update(marks[i].start, (before) => '$before · $shown', ifAbsent: () => shown);
    }
  }
  return out;
}

final _bekkerLine = RegExp(r'[ab](\d+)$');

/// Bounded cache of plain-text stretch strings so scrolling back through
/// recently visited verses skips re-concatenating tokens.
typedef _PlainKey = (int, int, String, bool, bool, bool, bool, int);
// Let the cache go with its book. A global map keyed by Pack retains all
// of the book's text and indexes after the shelf evicts the book.
final _plainCaches = Expando<Map<_PlainKey, String>>();
const _plainCacheMax = 512;

typedef _HighlightRange = ({int start, int end, Color color});

class _PassageTextState extends State<PassageText> {
  /// Where each token starts in the shown text, and its rendered length.
  final _offsets = <int>[];
  final _wordLengths = <int>[];
  bool _offsetsReady = true;
  int _builtEnd = -1;

  /// Rendered character ranges of verified inline citations in this paragraph.
  final _citationRanges = <({int start, int end, ResolvedCitation citation})>[];

  List<TextSpan> _spans = const [];
  List<(int, int, WordScore)> _ranges = const [];
  List<_HighlightRange> _highlights = const [];
  bool _onPlainPath = false;
  TextSpan? _rootSpan;
  TextStyle? _rootStyle;

  // Cached inputs for [_spans] so unrelated parent rebuilds avoid re-building
  // spans and re-shaping paragraphs.
  Pack? _builtPack;
  int _builtFrom = -1, _builtTo = -1;
  String _builtLead = '';
  double? _builtFontSize;
  ColorScheme? _builtColors;
  Color? _builtMarkedColor;
  (int, int)? _builtSelected;
  List<int>? _builtCounterparts;
  List<Span> _builtMarked = const [];
  String? _builtScoreSource;
  LearningProfile? _builtLearningProfile;
  ScoreLimits _builtScoreLimits = const (mt: .5, al: .5);
  bool _builtScoreColors = false,
      _builtScoreLabels = false,
      _builtPoints = false,
      _builtCaseEndings = true,
      _builtEdition = false,
      _builtDiplomatic = false,
      _builtJudaeoArabicScript = false,
      _builtPlaces = false;
  List<LineProjection> _builtSuggestedLines = const [];
  List<ResolvedCitation> _builtCitations = const [];
  List<({int start, int end})> _builtTermHighlights = const [];
  String _builtLanguage = '';

  List<int>? _counterpartsInStretch() {
    final set = widget.counterparts;
    if (set.isEmpty) return null;
    final from = widget.from, to = widget.to;
    List<int>? hits;
    if (set.length < to - from) {
      for (final t in set) {
        if (t >= from && t < to) (hits ??= []).add(t);
      }
      if (hits != null && hits.length > 1) hits.sort();
    } else {
      for (var t = from; t < to; t++) {
        if (set.contains(t)) (hits ??= []).add(t);
      }
    }
    return hits;
  }

  (int, int)? _selectedInStretch() {
    final s = widget.selected;
    if (s == null || s.$2 <= widget.from || s.$1 >= widget.to) return null;
    return s;
  }

  RenderParagraph? _findParagraph() {
    RenderParagraph? found;
    void visit(Element e) {
      if (found != null) return;
      final ro = e.renderObject;
      if (ro is RenderParagraph) {
        found = ro;
        return;
      }
      e.visitChildren(visit);
    }

    if (mounted) visit(context as Element);
    return found;
  }

  void _ensureOffsets() {
    if (_offsetsReady) return;
    _offsetsReady = true;
    _offsets.clear();
    _wordLengths.clear();
    final pack = widget.pack;
    final rawText = pack.layer('text')!;
    final after = pack.layer('after')!;
    final editionLayerRef = widget.edition ? pack.layer(editionLayer) : null;
    final markedLayerRef = widget.points ? pack.layer(markedLayer) : null;
    final stripCaseEndings = !widget.caseEndings && hasCaseEndings(pack.info.language);
    final toArabicScript = widget.judaeoArabicScript && isJudaeoArabic(pack.info.language);
    final from = widget.from, to = widget.to, end = _builtEnd;
    var length = widget.lead.length;
    for (var t = from; t < to; t++) {
      String shown;
      if (editionLayerRef != null) {
        final ed = editionLayerRef.value(t);
        shown = ed.isNotEmpty ? ed : (markedLayerRef?.value(t) ?? '');
        if (shown.isEmpty) shown = rawText.value(t);
      } else if (markedLayerRef != null) {
        final m = markedLayerRef.value(t);
        shown = m.isEmpty ? rawText.value(t) : m;
      } else {
        shown = rawText.value(t);
      }
      if (stripCaseEndings) shown = withoutArabicCaseEndings(shown);
      if (toArabicScript) shown = judaeoArabicToArabic(shown).rendered;
      _offsets.add(length);
      _wordLengths.add(shown.length);
      length += shown.length;
      var gap = after.value(t);
      if (t + 1 == to) gap = t + 1 == end ? gap.trimRight() : closing(gap);
      length += gap == ' / ' ? 1 : gap.length;
    }
  }

  bool _tapAtGlobal(Offset globalPosition) {
    if (widget.onWord == null && widget.onCitation == null) return false;
    final box = _findParagraph();
    if (box == null || !box.attached || !box.hasSize) return false;
    final local = box.globalToLocal(globalPosition);
    if (!box.size.contains(local)) return false;
    return _tapAtBox(box, local);
  }

  void _tap(TapUpDetails details) {
    final box = _findParagraph();
    if (box == null) return;
    _tapAtBox(box, details.localPosition);
  }

  bool _tapAtBox(RenderParagraph box, Offset localPosition) {
    final offset = box.getPositionForOffset(localPosition).offset;
    if (widget.onCitation != null) {
      for (final range in _citationRanges) {
        if (offset < range.start || offset > range.end) continue;
        final boxes = box.getBoxesForSelection(
          TextSelection(baseOffset: range.start, extentOffset: range.end),
        );
        if (boxes.any((b) => b.toRect().inflate(4).contains(localPosition))) {
          widget.onCitation!(range.citation);
          return true;
        }
      }
    }
    if (widget.onWord == null) return false;
    _ensureOffsets();
    if (_offsets.isEmpty) return false;
    // Binary search for the last token whose start offset <= [offset].
    var lo = 0, hi = _offsets.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (_offsets[mid] <= offset) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    // Check matching tokens backwards in case consecutive zero-length tokens share an offset.
    for (var i = lo - 1; i >= 0; i--) {
      final end = _offsets[i] + _wordLengths[i];
      if (offset > end) break;
      // The end of a line answers for all the empty space behind it.
      final boxes = box.getBoxesForSelection(
        TextSelection(baseOffset: _offsets[i], extentOffset: end),
      );
      if (boxes.any((b) => b.toRect().inflate(6).contains(localPosition))) {
        widget.onWord!(widget.from + i);
        return true;
      }
    }
    return false;
  }

  void _updatePlainHighlights(
    ColorScheme colors,
    Color markedColor,
    (int, int)? effectiveSelected,
    List<int>? effectiveCounterparts,
  ) {
    if (effectiveSelected == null && effectiveCounterparts == null && widget.marked.isEmpty) {
      _highlights = const [];
      return;
    }
    _ensureOffsets();
    final from = widget.from, to = widget.to;
    final hasCounterparts = effectiveCounterparts != null;
    final hasMarked = widget.marked.isNotEmpty;
    Color? colorOf(int token) {
      if (effectiveSelected case final s? when token >= s.$1 && token < s.$2) {
        return colors.primaryContainer;
      }
      if (hasCounterparts && widget.counterparts.contains(token)) return colors.secondaryContainer;
      if (hasMarked && widget.marked.any((m) => token >= m.start && token < m.end)) {
        return markedColor;
      }
      return null;
    }

    final out = <_HighlightRange>[];
    int? runStart;
    int runEnd = 0;
    Color? runColor;
    for (var t = from; t < to; t++) {
      final c = colorOf(t);
      final i = t - from;
      final start = _offsets[i];
      final end = start + _wordLengths[i];
      if (c == null) {
        if (runColor != null) {
          out.add((start: runStart!, end: runEnd, color: runColor));
          runColor = null;
          runStart = null;
        }
      } else if (c == runColor) {
        runEnd = end;
      } else {
        if (runColor != null) {
          out.add((start: runStart!, end: runEnd, color: runColor));
        }
        runColor = c;
        runStart = start;
        runEnd = end;
      }
    }
    if (runColor != null) {
      out.add((start: runStart!, end: runEnd, color: runColor));
    }
    _highlights = out;
  }

  void _rebuildSpans(
    BuildContext context,
    ColorScheme colors,
    Color markedColor,
    (int, int)? effectiveSelected,
    List<int>? effectiveCounterparts,
  ) {
    final pack = widget.pack;
    final rawText = pack.layer('text')!;
    final after = pack.layer('after')!;
    final editionLayerRef = widget.edition ? pack.layer(editionLayer) : null;
    final markedLayerRef = widget.points ? pack.layer(markedLayer) : null;
    final stripCaseEndings = !widget.caseEndings && hasCaseEndings(pack.info.language);
    final toArabicScript = widget.judaeoArabicScript && isJudaeoArabic(pack.info.language);
    final checkScores = widget.scoreColors || widget.scoreLabels;
    final scoreReader = checkScores ? WordScoreReader.of(pack, widget.scoreSource) : null;

    String wordOf(int token, {int? passage, List<Annotation> annotations = const []}) {
      if (editionLayerRef != null) {
        final ed = editionLayerRef.value(token);
        if (ed.isNotEmpty) return toArabicScript ? judaeoArabicToArabic(ed).rendered : ed;
      }
      final marked = markedLayerRef?.value(token) ?? '';
      var shown = marked.isEmpty ? rawText.value(token) : marked;
      if (stripCaseEndings) shown = withoutArabicCaseEndings(shown);
      if (toArabicScript) shown = judaeoArabicToArabic(shown).rendered;
      if (widget.diplomatic && passage != null && annotations.isNotEmpty) {
        return formatLeidenToken(pack, passage, token, shown, annotations);
      }
      return shown;
    }

    final passage =
        widget.passage ?? (widget.from < widget.to ? pack.passageOf(widget.from) : null);
    final passageEnd = passage == null ? widget.to : pack.end(passage);
    final end = passage == null
        ? widget.to
        : widget.to <= passageEnd
        ? passageEnd
        : pack.end(pack.passageOf(widget.to - 1));
    final annotations = passage == null ? const <Annotation>[] : pack.annotationsOf(passage);
    final pageLabels = <int, Set<String>>{};
    for (final a in pack.pagesIn(widget.from, widget.to)) {
      final label = (a.data['printed_folio'] ?? a.data['n'] ?? '').trim();
      if (label.isNotEmpty) (pageLabels[a.start] ??= {}).add(label);
    }
    final isAristotle = widget.places && hasBekkerColumns(pack);
    final hasPlaces = widget.places && passage != null && pack.places.isNotEmpty;
    final hasCitations = widget.citations.isNotEmpty && passage != null;
    final hasTermHighlights = widget.termHighlights.isNotEmpty && passage != null;
    final doubted = widget.points && pack.hasLayer(marksLayer);
    var hasSpecialAnnotation = false;
    for (final a in annotations) {
      if (a.type == stateMark || isStruckOut(a) || _footnoteMarkerLabel(a) != null) {
        hasSpecialAnnotation = true;
        break;
      }
    }

    if (pageLabels.isEmpty &&
        !hasSpecialAnnotation &&
        !hasCitations &&
        !hasTermHighlights &&
        !widget.diplomatic &&
        scoreReader == null &&
        widget.learningProfile == null &&
        !isAristotle &&
        !hasPlaces &&
        !doubted) {
      // Fast plain-text path: keep a single TextSpan and paint selection,
      // counterpart, and search highlights behind the paragraph so tapping a
      // word avoids TextSpan/RenderParagraph relayout and SelectionContainer
      // fragment churn.
      if (_citationRanges.isNotEmpty) _citationRanges.clear();
      _offsetsReady = false;
      _builtEnd = end;
      final from = widget.from, to = widget.to;
      final cache = _plainCaches[pack] ??= <_PlainKey, String>{};
      final cacheKey = (
        from,
        to,
        widget.lead,
        widget.edition,
        widget.points,
        widget.caseEndings,
        toArabicScript,
        end,
      );
      var plain = cache[cacheKey];
      if (plain == null) {
        final buf = StringBuffer();
        if (widget.lead.isNotEmpty) buf.write(widget.lead);
        for (var t = from; t < to; t++) {
          String shown;
          if (editionLayerRef != null) {
            final ed = editionLayerRef.value(t);
            shown = ed.isNotEmpty ? ed : (markedLayerRef?.value(t) ?? '');
            if (shown.isEmpty) shown = rawText.value(t);
          } else if (markedLayerRef != null) {
            final m = markedLayerRef.value(t);
            shown = m.isEmpty ? rawText.value(t) : m;
          } else {
            shown = rawText.value(t);
          }
          if (stripCaseEndings) shown = withoutArabicCaseEndings(shown);
          if (toArabicScript) shown = judaeoArabicToArabic(shown).rendered;
          buf.write(shown);
          var gap = after.value(t);
          if (t + 1 == to) gap = t + 1 == end ? gap.trimRight() : closing(gap);
          buf.write(gap == ' / ' ? '\n' : gap);
        }
        plain = buf.toString();
        if (cache.length >= _plainCacheMax) {
          cache.remove(cache.keys.first);
        }
        cache[cacheKey] = plain;
      }
      _onPlainPath = true;
      _spans = [TextSpan(text: plain)];
      _ranges = const [];
      _rootSpan = null;
      _rootStyle = null;
      _updatePlainHighlights(colors, markedColor, effectiveSelected, effectiveCounterparts);
      _builtPack = pack;
      _builtFrom = from;
      _builtTo = to;
      _builtLead = widget.lead;
      _builtFontSize = widget.style.fontSize;
      _builtColors = colors;
      _builtMarkedColor = markedColor;
      _builtSelected = effectiveSelected;
      _builtCounterparts = effectiveCounterparts;
      _builtMarked = widget.marked.isEmpty ? const [] : List.of(widget.marked);
      _builtScoreSource = widget.scoreSource;
      _builtLearningProfile = widget.learningProfile;
      _builtScoreLimits = widget.scoreLimits;
      _builtScoreColors = widget.scoreColors;
      _builtScoreLabels = widget.scoreLabels;
      _builtPoints = widget.points;
      _builtCaseEndings = widget.caseEndings;
      _builtEdition = widget.edition;
      _builtDiplomatic = widget.diplomatic;
      _builtJudaeoArabicScript = widget.judaeoArabicScript;
      _builtPlaces = widget.places;
      _builtSuggestedLines = widget.suggestedLines.isEmpty
          ? const []
          : List.of(widget.suggestedLines);
      _builtCitations = const [];
      _builtTermHighlights = const [];
      _builtLanguage = appLanguage;
      return;
    }

    _onPlainPath = false;
    _highlights = const [];
    _offsetsReady = true;
    _builtEnd = end;
    // In the text of a manuscript or a stage: where it is not that of the edition, and where nobody knows.
    final differing = <int>{}, unrecorded = <int>{}, without = <int, String>{};
    final hasCounterparts = effectiveCounterparts != null;
    final hasMarked = widget.marked.isNotEmpty;
    Color? colorOf(int token) {
      if (effectiveSelected case final s? when token >= s.$1 && token < s.$2) {
        return colors.primaryContainer;
      }
      if (hasCounterparts && widget.counterparts.contains(token)) return colors.secondaryContainer;
      if (hasMarked && widget.marked.any((m) => token >= m.start && token < m.end)) {
        return markedColor;
      }
      if (differing.isNotEmpty && differing.contains(token)) return colors.tertiaryContainer;
      final profile = widget.learningProfile;
      if (profile == null) return null;
      final status = profile.status(LearningKey.at(pack, token));
      return switch (status) {
        LearningStatus.mastered => Colors.green.withValues(alpha: .18),
        LearningStatus.declared => Colors.blue.withValues(alpha: .18),
        LearningStatus.learning => Colors.amber.withValues(alpha: .25),
        LearningStatus.unknown => Colors.grey.withValues(alpha: .20),
        LearningStatus.unanalysed => null,
      };
    }

    for (final a in annotations) {
      // What the editor holds to be spurious stands back, too.
      if (isStruckOut(a)) {
        unrecorded.addAll([for (var t = a.start; t < a.end; t++) t]);
      }
      if (a.type != stateMark) continue;
      final lost = a.data['basis'] == StateBasis.lacking.name;
      if (a.end == a.start) {
        // A sign for the words that it leaves out, or that are lost.
        without[a.start] = lost ? '[…]' : '‸';
      } else {
        (a.data['basis'] == StateBasis.unrecorded.name ? unrecorded : differing).addAll([
          for (var t = a.start; t < a.end; t++) t,
        ]);
      }
    }
    final passageNotes = widget.diplomatic ? annotations : const <Annotation>[];
    // For ordinary prose keep the citation gutter inline rather than forcing
    // artificial source line breaks. Never suppress the stored full anchors.
    final lineAt = <int, List<String>>{};
    final storedLines = <String>{};
    bool shownLine(String n) {
      final line = int.tryParse(_bekkerLine.firstMatch(n)?[1] ?? '');
      return line != null && (line == 1 || line % 5 == 0);
    }

    if (isAristotle) {
      for (final a in annotations) {
        if (a.type != 'milestone' || a.data['unit'] != 'line') continue;
        final n = a.data['n'];
        if (n == null) continue;
        storedLines.add(n);
        if (!widget.diplomatic && shownLine(n)) {
          final estimated =
              const {'aligned', 'approximate'}.contains(a.data['placement']) ||
              a.data['placement'] == null && pack.info.language != 'grc';
          (lineAt[a.start] ??= []).add(estimated ? '≈$n' : n);
        }
      }
      for (final suggestion in widget.suggestedLines) {
        if (!storedLines.contains(suggestion.ref) && shownLine(suggestion.ref)) {
          (lineAt[suggestion.targetToken] ??= []).add('≈${suggestion.ref}');
        }
      }
      // Keep edition line starts distinct from actual chapter word boundaries.
      // A projected or aligned translation marker always retains its ≈ label.
      if (passage != null && !widget.diplomatic) {
        for (final anchor in aristotleChapterAnchors(
          pack,
          passage,
          projections: widget.suggestedLines,
        )) {
          final estimated = const {'aligned', 'approximate', 'projected'}.contains(anchor.evidence);
          final label = tr('Ch. {0} · {1}', [
            aristotleChapterLabel(pack, anchor.chapter),
            anchor.chapter.line,
          ]);
          (lineAt[anchor.token] ??= []).add(estimated ? '≈$label' : label);
        }
      }
    }
    final places = hasPlaces ? _placesIn(pack, widget.from, widget.to) : <int, String>{};
    for (final MapEntry(key: token, value: labels) in pageLabels.entries) {
      places.update(token, (mark) {
        return {...labels, mark}.join(' · ');
      }, ifAbsent: () => labels.join(' · '));
    }
    final refPrefix = passage == null ? '' : '${pack.refs[passage]}.';
    _offsets.clear();
    _wordLengths.clear();
    _citationRanges.clear();
    var rawPos = 0;
    final trackRawPos = hasCitations || hasTermHighlights;
    if (trackRawPos) {
      final passageStart = pack.start(passage);
      rawPos = widget.from == passageStart
          ? 0
          : pack.lead(passage).length +
                // Not the length of [Pack.text], which leaves out the last space.
                [
                  for (var i = passageStart; i < widget.from; i++)
                    rawText.value(i).length + after.value(i).length,
                ].fold<int>(0, (a, b) => a + b) -
                widget.lead.length;
    }
    final citationStarts = <ResolvedCitation, int>{};
    final citationEnds = <ResolvedCitation, int>{};

    final spans = <TextSpan>[];
    final ranges = <(int, int, WordScore)>[];
    Color? scoreColor;
    final run = StringBuffer();
    var length = 0;
    final hasUnrecorded = unrecorded.isNotEmpty;
    bool isDoubtful(int token) =>
        (hasUnrecorded && unrecorded.contains(token)) ||
        (doubted &&
            (AddedMarks.of(pack, token, caseEndings: widget.caseEndings)?.doubtful ?? false));
    Color? color;
    var doubtful = false;
    ResolvedCitation? activeCitation;
    var activeTerm = false;
    void flush(
      Color? next, {
      bool nextDoubtful = false,
      ResolvedCitation? nextCitation,
      bool nextTerm = false,
    }) {
      if (run.isNotEmpty) {
        final linkColor = activeCitation == null
            ? null
            : citationColor(context, activeCitation!.citation.kind);
        final termUnderline = linkColor == null && activeTerm;
        spans.add(
          TextSpan(
            text: run.toString(),
            style:
                color == null &&
                    !doubtful &&
                    linkColor == null &&
                    !termUnderline &&
                    scoreColor == null
                ? null
                : TextStyle(
                    backgroundColor: color,
                    color: linkColor ?? scoreColor ?? (doubtful ? colors.onSurfaceVariant : null),
                    decoration: linkColor != null || termUnderline
                        ? TextDecoration.underline
                        : null,
                    decorationStyle: termUnderline ? TextDecorationStyle.dotted : null,
                    decorationColor: linkColor != null
                        ? linkColor.withValues(alpha: 0.7)
                        : termUnderline
                        ? colors.tertiary.withValues(alpha: 0.85)
                        : null,
                    decorationThickness: termUnderline ? 1.6 : null,
                  ),
          ),
        );
        run.clear();
      }
      color = next;
      doubtful = nextDoubtful;
      activeCitation = nextCitation;
      activeTerm = nextTerm;
    }

    void writePlain(
      String s,
      Color? bg,
      bool doubt,
      ResolvedCitation? citation, [
      bool isTerm = false,
    ]) {
      if (s.isEmpty) return;
      if (bg != color ||
          doubt != doubtful ||
          !identical(citation, activeCitation) ||
          isTerm != activeTerm) {
        flush(bg, nextDoubtful: doubt, nextCitation: citation, nextTerm: isTerm);
      }
      if (citation != null) {
        citationStarts.putIfAbsent(citation, () => length);
        citationEnds[citation] = length + s.length;
      }
      run.write(s);
      length += s.length;
    }

    void writePiece(String shown, int rawLen, Color? bg, bool doubt) {
      if (!trackRawPos || shown.isEmpty) {
        writePlain(shown, bg, doubt, null);
        rawPos += rawLen;
        return;
      }
      final pieceRawStart = rawPos;
      final pieceRawEnd = rawPos + rawLen;
      final points = <int>{0, shown.length};
      var hasOverlap = false;
      if (hasCitations) {
        for (final r in widget.citations) {
          final c = r.citation;
          if (c.end <= pieceRawStart || c.start >= pieceRawEnd) continue;
          hasOverlap = true;
          points.add((c.start - pieceRawStart).clamp(0, shown.length));
          points.add((c.end - pieceRawStart).clamp(0, shown.length));
        }
      }
      if (hasTermHighlights) {
        for (final h in widget.termHighlights) {
          if (h.end <= pieceRawStart || h.start >= pieceRawEnd) continue;
          hasOverlap = true;
          points.add((h.start - pieceRawStart).clamp(0, shown.length));
          points.add((h.end - pieceRawStart).clamp(0, shown.length));
        }
      }
      if (!hasOverlap) {
        writePlain(shown, bg, doubt, null);
        rawPos = pieceRawEnd;
        return;
      }
      final sorted = points.toList()..sort();
      for (var i = 0; i + 1 < sorted.length; i++) {
        final s = sorted[i], e = sorted[i + 1];
        if (e <= s) continue;
        final rawAt = pieceRawStart + s;
        ResolvedCitation? cite;
        if (hasCitations) {
          for (final r in widget.citations) {
            if (rawAt >= r.citation.start && rawAt < r.citation.end) {
              cite = r;
              break;
            }
          }
        }
        var isTerm = false;
        if (cite == null && hasTermHighlights) {
          for (final h in widget.termHighlights) {
            if (rawAt >= h.start && rawAt < h.end) {
              isTerm = true;
              break;
            }
          }
        }
        writePlain(shown.substring(s, e), bg, doubt, cite, isTerm);
      }
      rawPos = pieceRawEnd;
    }

    writePiece(widget.lead, widget.lead.length, null, false);

    final hasWithout = without.isNotEmpty;
    final hasLineAt = lineAt.isNotEmpty;
    final hasPassageNotes = passageNotes.isNotEmpty;
    Map<int, List<Annotation>>? pointNotes;
    if (hasPassageNotes) {
      for (final a in passageNotes) {
        if (a.start == a.end) ((pointNotes ??= {})[a.start] ??= []).add(a);
      }
    }
    final fontSize = widget.style.fontSize ?? 16;

    for (var t = widget.from; t < widget.to; t++) {
      if (places[t] case final place?) {
        flush(null);
        // With spaces that do not end a line within it.
        final shown = '${place.replaceAll(' ', '\u00a0')}\u2002';
        spans.add(
          TextSpan(
            text: shown,
            style: TextStyle(
              color: colors.primary,
              fontSize: fontSize * .7,
              fontFeatures: const [FontFeature.liningFigures()],
              fontStyle: FontStyle.normal,
            ),
          ),
        );
        length += shown.length;
      }
      if (hasWithout) {
        if (without[t] case final sign?) {
          writePlain('$sign ', colors.tertiaryContainer, false, null);
        }
      }
      if (hasLineAt) {
        if (lineAt[t] case final labels?) {
          for (final label in labels) {
            writePlain('$label ', null, true, null);
          }
        }
      }
      if (pointNotes?[t] case final notesAt?) {
        for (final a in notesAt) {
          if (a.type == 'milestone' && a.data['unit'] == 'line' && a.data['at'] == null) {
            var n = a.data['n'] ?? '';
            if (n.startsWith(refPrefix)) n = n.substring(refPrefix.length);
            if (n.isNotEmpty) {
              final approximate =
                  const {'aligned', 'approximate'}.contains(a.data['placement']) ||
                  isAristotle && a.data['placement'] == null && pack.info.language != 'grc';
              final label = approximate ? '≈$n' : n;
              writePlain(
                t > widget.from && !approximate ? '\n$label ' : '$label ',
                null,
                true,
                null,
              );
            }
          } else if (a.type == 'gap') {
            writePlain('${formatLeidenGap(a.data)} ', null, true, null);
          }
        }
      }
      final next = colorOf(t), doubt = isDoubtful(t);
      final rendered = wordOf(t, passage: passage, annotations: passageNotes);
      _offsets.add(length);
      _wordLengths.add(rendered.length);
      final score = scoreReader?.read(t);
      if (score != null && widget.scoreColors) {
        flush(null);
        scoreColor = score.color(colors, widget.scoreLimits);
      }
      writePiece(rendered, trackRawPos ? rawText.value(t).length : 0, next, doubt);
      if (score != null) {
        if (widget.scoreColors || widget.scoreLabels) flush(null);
        scoreColor = null;
        if (widget.scoreLabels) {
          final tag = score.tag(fontSize, colors);
          spans.add(tag);
          length += tag.text!.length;
        }
        ranges.add((_offsets.last, length, score));
      }
      final gapColor = next != null && t + 1 < widget.to && colorOf(t + 1) == next ? next : null;
      if (annotations.isNotEmpty) {
        for (final a in annotations) {
          final label = _footnoteMarkerLabel(a);
          if (label == null) continue;
          final anchorToken = a.end > a.start ? a.end - 1 : a.start;
          if (anchorToken == t) {
            writePlain(isolateBidiMarker('[$label]', rtl: pack.info.rightToLeft), null, true, null);
          }
        }
      }
      final rawGap = after.value(t);
      var gap = rawGap;
      if (t + 1 == widget.to) gap = t + 1 == end ? gap.trimRight() : closing(gap);
      // Hemistichs are joined by a stroke in the text and stand on lines here.
      writePiece(gap == ' / ' ? '\n' : gap, rawGap.length, gapColor, false);
    }
    if (hasWithout && widget.to == end && without[end] != null) {
      writePlain(
        ' ${isolateBidiMarker(without[end]!, rtl: pack.info.rightToLeft)}',
        colors.tertiaryContainer,
        false,
        null,
      );
    }
    if (widget.to == end) {
      if (pointNotes?[end] case final notesAtEnd?) {
        for (final a in notesAtEnd) {
          if (a.type == 'gap') {
            writePlain(
              ' ${isolateBidiMarker(formatLeidenGap(a.data), rtl: pack.info.rightToLeft)}',
              null,
              true,
              null,
            );
          }
        }
      }
    }
    flush(null);

    for (final r in widget.citations) {
      final s = citationStarts[r], e = citationEnds[r];
      if (s != null && e != null && e > s) {
        _citationRanges.add((start: s, end: e, citation: r));
      }
    }

    _spans = spans;
    _ranges = ranges;
    _rootSpan = null;
    _rootStyle = null;
    _builtPack = pack;
    _builtFrom = widget.from;
    _builtTo = widget.to;
    _builtLead = widget.lead;
    _builtFontSize = widget.style.fontSize;
    _builtColors = colors;
    _builtMarkedColor = markedColor;
    _builtSelected = effectiveSelected;
    _builtCounterparts = effectiveCounterparts;
    _builtMarked = widget.marked.isEmpty ? const [] : List.of(widget.marked);
    _builtScoreSource = widget.scoreSource;
    _builtLearningProfile = widget.learningProfile;
    _builtScoreLimits = widget.scoreLimits;
    _builtScoreColors = widget.scoreColors;
    _builtScoreLabels = widget.scoreLabels;
    _builtPoints = widget.points;
    _builtCaseEndings = widget.caseEndings;
    _builtEdition = widget.edition;
    _builtDiplomatic = widget.diplomatic;
    _builtJudaeoArabicScript = widget.judaeoArabicScript;
    _builtPlaces = widget.places;
    _builtSuggestedLines = widget.suggestedLines.isEmpty
        ? const []
        : List.of(widget.suggestedLines);
    _builtCitations = widget.citations.isEmpty ? const [] : List.of(widget.citations);
    _builtTermHighlights = widget.termHighlights.isEmpty
        ? const []
        : List.of(widget.termHighlights);
    _builtLanguage = appLanguage;
  }

  @override
  Widget build(BuildContext context) {
    final pack = widget.pack;
    final colors = widget.colors ?? Theme.of(context).colorScheme;
    final markedColor = widget.markedColor ?? markColor(context);
    final effectiveSelected = _selectedInStretch();
    final effectiveCounterparts = _counterpartsInStretch();

    final textCacheHit =
        identical(_builtPack, pack) &&
        _builtFrom == widget.from &&
        _builtTo == widget.to &&
        _builtLead == widget.lead &&
        _builtFontSize == widget.style.fontSize &&
        _builtScoreSource == widget.scoreSource &&
        identical(_builtLearningProfile, widget.learningProfile) &&
        _builtScoreLimits == widget.scoreLimits &&
        _builtScoreColors == widget.scoreColors &&
        _builtScoreLabels == widget.scoreLabels &&
        _builtPoints == widget.points &&
        _builtCaseEndings == widget.caseEndings &&
        _builtEdition == widget.edition &&
        _builtDiplomatic == widget.diplomatic &&
        _builtJudaeoArabicScript == widget.judaeoArabicScript &&
        _builtPlaces == widget.places &&
        listEquals(_builtSuggestedLines, widget.suggestedLines) &&
        listEquals(_builtCitations, widget.citations) &&
        listEquals(_builtTermHighlights, widget.termHighlights) &&
        _builtLanguage == appLanguage;

    final highlightCacheHit =
        _builtColors == colors &&
        _builtMarkedColor == markedColor &&
        _builtSelected == effectiveSelected &&
        listEquals(_builtCounterparts, effectiveCounterparts) &&
        listEquals(_builtMarked, widget.marked);

    if (!textCacheHit) {
      _rebuildSpans(context, colors, markedColor, effectiveSelected, effectiveCounterparts);
    } else if (!highlightCacheHit) {
      if (_onPlainPath) {
        _updatePlainHighlights(colors, markedColor, effectiveSelected, effectiveCounterparts);
        _builtColors = colors;
        _builtMarkedColor = markedColor;
        _builtSelected = effectiveSelected;
        _builtCounterparts = effectiveCounterparts;
        _builtMarked = widget.marked.isEmpty ? const [] : List.of(widget.marked);
      } else {
        _rebuildSpans(context, colors, markedColor, effectiveSelected, effectiveCounterparts);
      }
    }

    if (_rootSpan == null || _rootStyle != widget.style) {
      _rootStyle = widget.style;
      _rootSpan = _spans.length == 1 && _spans.single.style == null
          ? TextSpan(text: _spans.single.text, style: widget.style)
          : TextSpan(style: widget.style, children: _spans);
    }

    final registrar = widget.selectionRegistrar ?? SelectionContainer.maybeOf(context);
    final Widget paragraph = _HighlightParagraph(
      highlights: _highlights,
      child: RichText(
        text: _rootSpan!,
        textDirection: pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
        textScaler: widget.textScaler ?? MediaQuery.textScalerOf(context),
        selectionRegistrar: registrar,
        selectionColor: registrar == null
            ? null
            : widget.selectionColor ??
                  DefaultSelectionStyle.of(context).selectionColor ??
                  colors.primary.withValues(alpha: 0.3),
      ),
    );
    if (widget.reveal case final request?
        when request.pending && request.token >= widget.from && request.token < widget.to) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !identical(widget.reveal, request) || !request.pending) return;
        _ensureOffsets();
        final box = _findParagraph();
        final index = request.token - widget.from;
        if (box == null || index < 0 || index >= _offsets.length || _wordLengths[index] == 0) {
          return;
        }
        final boxes = box.getBoxesForSelection(
          TextSelection(
            baseOffset: _offsets[index],
            extentOffset: _offsets[index] + _wordLengths[index],
          ),
        );
        if (boxes.isNotEmpty) request.show(context, box, boxes.first.toRect());
      });
    }
    final content = _ranges.isEmpty ? paragraph : ScoreHints(ranges: _ranges, child: paragraph);
    if (!widget.handleTap || (widget.onWord == null && widget.onCitation == null)) return content;
    final tappable = GestureDetector(
      // Screen readers reach the words through the details of the passage.
      excludeFromSemantics: true,
      onTapUp: _tap,
      child: content,
    );
    return widget.cursor
        ? MouseRegion(cursor: SystemMouseCursors.click, child: tappable)
        : tappable;
  }
}

/// Paints background highlight rectangles behind a [RenderParagraph] without
/// altering its [TextSpan] tree, avoiding relayout, reshaping, and
/// [SelectionContainer] fragment churn when selection or counterparts change.
class _HighlightParagraph extends SingleChildRenderObjectWidget {
  const _HighlightParagraph({required this.highlights, required super.child});

  final List<_HighlightRange> highlights;

  @override
  _RenderHighlightParagraph createRenderObject(BuildContext context) =>
      _RenderHighlightParagraph(highlights);

  @override
  void updateRenderObject(BuildContext context, _RenderHighlightParagraph renderObject) {
    renderObject.highlights = highlights;
  }
}

class _RenderHighlightParagraph extends RenderProxyBox {
  _RenderHighlightParagraph(this._highlights);

  List<_HighlightRange> _highlights;
  set highlights(List<_HighlightRange> value) {
    if (listEquals(_highlights, value)) return;
    _highlights = value;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final c = child;
    if (c == null) return;
    if (_highlights.isNotEmpty && c is RenderParagraph) {
      final canvas = context.canvas;
      final paint = Paint();
      for (final h in _highlights) {
        paint.color = h.color;
        final boxes = c.getBoxesForSelection(
          TextSelection(baseOffset: h.start, extentOffset: h.end),
        );
        for (final b in boxes) {
          canvas.drawRect(b.toRect().shift(offset), paint);
        }
      }
    }
    context.paintChild(c, offset);
  }
}
