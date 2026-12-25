import 'package:flutter/rendering.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Tokens [from] up to [to] of a text, with marked words. Words can be tapped.
class PassageText extends StatefulWidget {
  const PassageText({
    super.key,
    required this.pack,
    required this.from,
    required this.to,
    required this.style,
    this.lead = '',
    this.marked = const [],
    this.selected,
    this.counterparts = const {},
    this.points = false,
    this.caseEndings = true,
    this.onWord,
  });

  final Pack pack;
  final int from, to;

  /// Punctuation before the first word.
  final String lead;
  final TextStyle style;

  /// Search matches.
  final List<Span> marked;

  /// The word whose explanation is open.
  final (int, int)? selected;

  /// Words that render the selected word of the text beside this one.
  final Set<int> counterparts;

  /// Whether words stand with the points or accents that a program added, the
  /// doubtful ones in grey.
  final bool points;

  /// Whether Arabic words keep their final case and mood vowels.
  final bool caseEndings;
  final void Function(int token)? onWord;

  @override
  State<PassageText> createState() => _PassageTextState();
}

class _PassageTextState extends State<PassageText> {
  final _key = GlobalKey();

  /// Where each token starts in the shown text, and where the last one ends.
  final _offsets = <int>[];

  String _word(int token) =>
      shownWord(widget.pack, token, marks: widget.points, caseEndings: widget.caseEndings);

  void _tap(TapUpDetails details) {
    final box = _key.currentContext!.findRenderObject()! as RenderParagraph;
    final offset = box.getPositionForOffset(details.localPosition).offset;
    for (var i = 0; i < _offsets.length; i++) {
      final end = _offsets[i] + _word(widget.from + i).length;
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
    final after = pack.layer('after')!;
    final colors = Theme.of(context).colorScheme;
    final markedColor = markColor(context);
    Color? colorOf(int token) {
      if (widget.selected case final s? when token >= s.$1 && token < s.$2) {
        return colors.primaryContainer;
      }
      if (widget.counterparts.contains(token)) return colors.secondaryContainer;
      return widget.marked.any((m) => token >= m.start && token < m.end) ? markedColor : null;
    }

    final end = widget.from < widget.to ? pack.end(pack.passageOf(widget.to - 1)) : widget.to;
    _offsets.clear();
    final spans = <TextSpan>[];
    final run = StringBuffer(widget.lead);
    var length = widget.lead.length;
    final doubted = widget.points && pack.layerNames.contains(marksLayer);
    bool isDoubtful(int token) =>
        doubted && (AddedMarks.of(pack, token, caseEndings: widget.caseEndings)?.doubtful ?? false);
    Color? color;
    var doubtful = false;
    void flush(Color? next, {bool nextDoubtful = false}) {
      if (run.isNotEmpty) {
        spans.add(
          TextSpan(
            text: run.toString(),
            style: color == null && !doubtful
                ? null
                : TextStyle(
                    backgroundColor: color,
                    color: doubtful ? colors.onSurfaceVariant : null,
                  ),
          ),
        );
        run.clear();
      }
      color = next;
      doubtful = nextDoubtful;
    }

    void write(String s) {
      run.write(s);
      length += s.length;
    }

    for (var t = widget.from; t < widget.to; t++) {
      final next = colorOf(t), doubt = isDoubtful(t);
      if (next != color || doubt != doubtful) flush(next, nextDoubtful: doubt);
      _offsets.add(length);
      write(_word(t));
      // Do not mark the space behind the last marked word.
      if (doubtful || color != null && (t + 1 == widget.to || colorOf(t + 1) != color)) {
        flush(color != null && t + 1 < widget.to && colorOf(t + 1) == color ? color : null);
      }
      var gap = after.value(t);
      if (t + 1 == widget.to) gap = t + 1 == end ? gap.trimRight() : closing(gap);
      // Hemistichs are joined by a stroke in the text and stand on lines here.
      write(gap == ' / ' ? '\n' : gap);
    }
    flush(null);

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
    if (widget.onWord == null) return paragraph;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        // Screen readers reach the words through the details of the passage.
        excludeFromSemantics: true,
        onTapUp: _tap,
        child: paragraph,
      ),
    );
  }
}
