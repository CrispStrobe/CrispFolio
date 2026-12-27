import 'package:flutter/rendering.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show stateMark;
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../words/words.dart';
import 'citations.dart';
import 'word_score.dart';
import 'token_reveal.dart';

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
    this.points = false,
    this.caseEndings = true,
    this.edition = false,
    this.diplomatic = false,
    this.places = false,
    this.suggestedLines = const [],
    this.citations = const [],
    this.onWord,
    this.onCitation,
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
  final bool points;

  /// Whether Arabic words keep their final case and mood vowels.
  final bool caseEndings;

  /// Whether to show the `edition` layer instead of the diplomatic `text`.
  final bool edition;

  /// Whether to render EpiDoc/Leiden diplomatic signs (line numbers, gaps,
  /// uncertain underdots, and supplied brackets) from passage annotations.
  final bool diplomatic;

  /// Whether to show where the columns and leaves of the print begin: `823 B`, `12rb`.
  final bool places;

  /// Unreviewed translation-side boundaries from existing word links.
  final List<LineProjection> suggestedLines;

  /// Verified inline citations in this passage that link to installed texts.
  final List<ResolvedCitation> citations;
  final void Function(int token)? onWord;
  final void Function(ResolvedCitation citation)? onCitation;

  @override
  State<PassageText> createState() => _PassageTextState();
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

class _PassageTextState extends State<PassageText> {
  final _key = GlobalKey();

  /// Where each token starts in the shown text, and its rendered length.
  final _offsets = <int>[];
  final _wordLengths = <int>[];

  /// Rendered character ranges of verified inline citations in this paragraph.
  final _citationRanges = <({int start, int end, ResolvedCitation citation})>[];

  String _word(int token, {int? passage, List<Annotation> annotations = const []}) {
    if (widget.edition) {
      final ed = widget.pack.layer(editionLayer)?.value(token);
      if (ed != null && ed.isNotEmpty) return ed;
    }
    final shown = shownWord(
      widget.pack,
      token,
      marks: widget.points,
      caseEndings: widget.caseEndings,
    );
    if (widget.diplomatic && passage != null && annotations.isNotEmpty) {
      return formatLeidenToken(widget.pack, passage, token, shown, annotations);
    }
    return shown;
  }

  void _tap(TapUpDetails details) {
    final box = _key.currentContext!.findRenderObject()! as RenderParagraph;
    final offset = box.getPositionForOffset(details.localPosition).offset;
    if (widget.onCitation != null) {
      for (final range in _citationRanges) {
        if (offset < range.start || offset > range.end) continue;
        final boxes = box.getBoxesForSelection(
          TextSelection(baseOffset: range.start, extentOffset: range.end),
        );
        if (boxes.any((b) => b.toRect().inflate(4).contains(details.localPosition))) {
          widget.onCitation!(range.citation);
          return;
        }
      }
    }
    if (widget.onWord == null) return;
    for (var i = 0; i < _offsets.length; i++) {
      final end = _offsets[i] + _wordLengths[i];
      if (offset < _offsets[i] || offset > end) continue;
      // The end of a line answers for all the empty space behind it.
      final boxes = box.getBoxesForSelection(
        TextSelection(baseOffset: _offsets[i], extentOffset: end),
      );
      if (boxes.any((b) => b.toRect().inflate(6).contains(details.localPosition))) {
        widget.onWord!(widget.from + i);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pack = widget.pack;
    final rawText = pack.layer('text')!;
    final after = pack.layer('after')!;
    final colors = Theme.of(context).colorScheme;
    final markedColor = markColor(context);
    // In the text of a manuscript or a stage: where it is not that of the edition, and where nobody knows.
    final differing = <int>{}, unrecorded = <int>{}, without = <int, String>{};
    Color? colorOf(int token) {
      if (widget.selected case final s? when token >= s.$1 && token < s.$2) {
        return colors.primaryContainer;
      }
      if (widget.counterparts.contains(token)) return colors.secondaryContainer;
      if (widget.marked.any((m) => token >= m.start && token < m.end)) return markedColor;
      return differing.contains(token) ? colors.tertiaryContainer : null;
    }

    final passage = widget.from < widget.to ? pack.passageOf(widget.from) : null;
    final end = widget.from < widget.to ? pack.end(pack.passageOf(widget.to - 1)) : widget.to;
    final annotations = passage == null ? const <Annotation>[] : pack.annotationsOf(passage);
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
    final isAristotle = hasBekkerColumns(pack);
    final lineAt = <int, List<String>>{};
    final storedLines = <String>{};
    bool shownLine(String n) {
      final line = int.tryParse(RegExp(r'[ab](\d+)$').firstMatch(n)?[1] ?? '');
      return line != null && (line == 1 || line % 5 == 0);
    }

    if (widget.places && isAristotle) {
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
    final places = widget.places && passage != null
        ? _placesIn(pack, widget.from, widget.to)
        : null;
    final refPrefix = passage == null ? '' : '${pack.refs[passage]}.';
    _offsets.clear();
    _wordLengths.clear();
    _citationRanges.clear();
    final hasCitations = widget.citations.isNotEmpty && passage != null;
    var rawPos = 0;
    if (hasCitations) {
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
    final doubted = widget.points && pack.layerNames.contains(marksLayer);
    bool isDoubtful(int token) =>
        unrecorded.contains(token) ||
        doubted && (AddedMarks.of(pack, token, caseEndings: widget.caseEndings)?.doubtful ?? false);
    Color? color;
    var doubtful = false;
    ResolvedCitation? activeCitation;
    void flush(Color? next, {bool nextDoubtful = false, ResolvedCitation? nextCitation}) {
      if (run.isNotEmpty) {
        final linkColor = activeCitation == null
            ? null
            : citationColor(context, activeCitation!.citation.kind);
        spans.add(
          TextSpan(
            text: run.toString(),
            style: color == null && !doubtful && linkColor == null && scoreColor == null
                ? null
                : TextStyle(
                    backgroundColor: color,
                    color: linkColor ?? scoreColor ?? (doubtful ? colors.onSurfaceVariant : null),
                    decoration: linkColor == null ? null : TextDecoration.underline,
                    decorationColor: linkColor?.withValues(alpha: 0.7),
                  ),
          ),
        );
        run.clear();
      }
      color = next;
      doubtful = nextDoubtful;
      activeCitation = nextCitation;
    }

    void writePlain(String s, Color? bg, bool doubt, ResolvedCitation? citation) {
      if (s.isEmpty) return;
      if (bg != color || doubt != doubtful || !identical(citation, activeCitation)) {
        flush(bg, nextDoubtful: doubt, nextCitation: citation);
      }
      if (citation != null) {
        citationStarts.putIfAbsent(citation, () => length);
        citationEnds[citation] = length + s.length;
      }
      run.write(s);
      length += s.length;
    }

    void writePiece(String shown, int rawLen, Color? bg, bool doubt) {
      if (!hasCitations || shown.isEmpty) {
        writePlain(shown, bg, doubt, null);
        rawPos += rawLen;
        return;
      }
      final pieceRawStart = rawPos;
      final pieceRawEnd = rawPos + rawLen;
      var cursor = 0;
      for (final r in widget.citations) {
        final c = r.citation;
        if (c.end <= pieceRawStart || c.start >= pieceRawEnd) continue;
        final s = (c.start - pieceRawStart).clamp(0, shown.length);
        final e = (c.end - pieceRawStart).clamp(0, shown.length);
        if (e <= s) continue;
        if (s > cursor) writePlain(shown.substring(cursor, s), bg, doubt, null);
        writePlain(shown.substring(s, e), bg, doubt, r);
        cursor = e;
      }
      if (cursor < shown.length) writePlain(shown.substring(cursor), bg, doubt, null);
      rawPos = pieceRawEnd;
    }

    writePiece(widget.lead, widget.lead.length, null, false);

    for (var t = widget.from; t < widget.to; t++) {
      if (places?[t] case final place?) {
        flush(null);
        // With spaces that do not end a line within it.
        final shown = '${place.replaceAll(' ', '\u00a0')}\u2002';
        spans.add(
          TextSpan(
            text: shown,
            style: TextStyle(
              color: colors.primary,
              fontSize: (widget.style.fontSize ?? 16) * .7,
              fontFeatures: const [FontFeature.liningFigures()],
              fontStyle: FontStyle.normal,
            ),
          ),
        );
        length += shown.length;
      }
      if (without[t] case final sign?) writePlain('$sign ', colors.tertiaryContainer, false, null);
      for (final label in lineAt[t] ?? const <String>[]) {
        writePlain('$label ', null, true, null);
      }
      if (passageNotes.isNotEmpty) {
        for (final a in passageNotes) {
          if (a.start != t || a.end != t) continue;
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
      final rendered = _word(t, passage: passage, annotations: passageNotes);
      _offsets.add(length);
      _wordLengths.add(rendered.length);
      final score = WordScore.read(pack, t, widget.scoreSource);
      if (score != null && widget.scoreColors) {
        flush(null);
        scoreColor = score.color(colors, widget.scoreLimits);
      }
      writePiece(rendered, rawText.value(t).length, next, doubt);
      if (score != null) {
        if (widget.scoreColors || widget.scoreLabels) flush(null);
        scoreColor = null;
        if (widget.scoreLabels) {
          final tag = score.tag(widget.style.fontSize ?? 16, colors);
          spans.add(tag);
          length += tag.text!.length;
        }
        ranges.add((_offsets.last, length, score));
      }
      final gapColor = next != null && t + 1 < widget.to && colorOf(t + 1) == next ? next : null;
      final rawGap = after.value(t);
      var gap = rawGap;
      if (t + 1 == widget.to) gap = t + 1 == end ? gap.trimRight() : closing(gap);
      // Hemistichs are joined by a stroke in the text and stand on lines here.
      writePiece(gap == ' / ' ? '\n' : gap, rawGap.length, gapColor, false);
    }
    if (widget.to == end && without[end] != null) {
      writePlain(' ${without[end]}', colors.tertiaryContainer, false, null);
    }
    if (passageNotes.isNotEmpty && widget.to == end) {
      for (final a in passageNotes) {
        if (a.type == 'gap' && a.start == end && a.end == end) {
          writePlain(' ${formatLeidenGap(a.data)}', null, true, null);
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

    final registrar = SelectionContainer.maybeOf(context);
    final paragraph = RichText(
      key: _key,
      text: TextSpan(style: widget.style, children: spans),
      textDirection: pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      selectionRegistrar: registrar,
      selectionColor: registrar == null
          ? null
          : DefaultSelectionStyle.of(context).selectionColor ??
                colors.primary.withValues(alpha: 0.3),
    );
    if (widget.reveal case final request?
        when request.pending && request.token >= widget.from && request.token < widget.to) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !identical(widget.reveal, request) || !request.pending) return;
        final box = _key.currentContext?.findRenderObject();
        final index = request.token - widget.from;
        if (box is! RenderParagraph ||
            index < 0 ||
            index >= _offsets.length ||
            _wordLengths[index] == 0) {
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
    final content = ranges.isEmpty ? paragraph : ScoreHints(ranges: ranges, child: paragraph);
    if (widget.onWord == null && widget.onCitation == null) return content;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        // Screen readers reach the words through the details of the passage.
        excludeFromSemantics: true,
        onTapUp: _tap,
        child: content,
      ),
    );
  }
}
