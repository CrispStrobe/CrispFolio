import 'dart:async';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../words/words.dart';

typedef ScoreLimits = ({double mt, double al});

/// Scan only the passages actually paired in the current view. Yield during
/// long runs and stop if the reader changes while a search is pending.
Future<int?> nextReviewPassage(
  Pack pack,
  List<Pack> compared,
  int current,
  ScoreLimits limits,
  bool Function() active,
) async {
  final watch = Stopwatch()..start();
  bool flagged(Pack p, String? source, int from, int to) {
    final reader = WordScoreReader.of(p, source);
    if (reader == null) return false;
    for (var t = from; t < to; t++) {
      if (reader.read(t)?.needsReview(limits) ?? false) return true;
    }
    return false;
  }

  for (var step = 1; step <= pack.passageCount; step++) {
    if (watch.elapsedMilliseconds >= 12) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
      watch.reset();
    }
    if (!active()) return null;
    final i = (current + step) % pack.passageCount;
    if (flagged(pack, compared.firstOrNull?.info.id, pack.start(i), pack.end(i))) return i;
    for (final other in compared) {
      for (final span in partBeside(pack, i, other)) {
        if (flagged(other, pack.info.id, span.from, span.to)) return i;
      }
    }
  }
  return null;
}

/// Decoder probability and link strength are different evidence. Older packs
/// can have a doubtful-link flag without a numeric score.
class WordScore {
  const WordScore(this.translation, this.alignment, this.doubtful, [this.alternative]);
  final String? alternative;
  final double? translation, alignment;
  final bool doubtful;

  static WordScore? read(Pack pack, int token, String? source) =>
      WordScoreReader.of(pack, source)?.read(token);

  String get label => [
    if (translation case final p?) 'MT ${(p * 100).toStringAsFixed(1)}%',
    if (alignment case final a?) 'AL ${a.toStringAsPrecision(2)}',
    if (doubtful) 'AL?',
  ].join(' ');

  String get hint => [
    if (translation case final p?)
      tr('Decoder score (geometric mean) {0}', ['${(p * 100).toStringAsFixed(1)}%']),
    if (alternative case final value? when value.isNotEmpty)
      tr('Alternative reading · {0}', [value]),
    if (alignment case final a?) tr('Weakest alignment score {0}', [a.toStringAsPrecision(4)]),
    if (doubtful) tr('Doubtful alignment'),
    tr('Model evidence only. These scores do not measure correctness.'),
  ].join('\n');

  bool needsReview(ScoreLimits limits) =>
      doubtful ||
      (translation != null && translation! < limits.mt) ||
      (alignment != null && alignment! < limits.al);

  Color color(ColorScheme colors, ScoreLimits limits) {
    if (doubtful) return colors.error;
    // Keep the weaker signal visible. The centre of each scale is its own cutoff.
    double position(double? value, double cutoff) => value == null
        ? 1
        : value < cutoff
        ? .5 * value / cutoff
        : .5 + .5 * (value - cutoff) / (1 - cutoff);
    final mt = position(translation, limits.mt), al = position(alignment, limits.al);
    final level = mt < al ? mt : al;
    return level < .5
        ? Color.lerp(colors.error, colors.tertiary, level * 2)!
        : Color.lerp(colors.tertiary, colors.primary, level * 2 - 1)!;
  }

  TextSpan tag(double size, ColorScheme colors) => TextSpan(
    text: '\u202f$label',
    style: TextStyle(
      fontSize: size * .58,
      fontWeight: FontWeight.w600,
      color: colors.onSurfaceVariant,
    ),
  );
}

/// Hoists layer lookups once per passage so reading [WordScore] across tokens
/// avoids repeated layer-name scans and string interpolations.
class WordScoreReader {
  WordScoreReader._(this._mt, this._corrected, this._link, this._alignment, this._alternative);

  final Layer? _mt, _corrected, _link, _alignment, _alternative;

  static WordScoreReader? of(Pack pack, String? source) {
    final mt = pack.layer('mt-score');
    final link = source == null ? null : pack.layer(linkLayer(source));
    if (mt == null && link == null) return null;
    return WordScoreReader._(
      mt,
      source == null ? null : pack.layer(correctedLinkLayer(source)),
      link,
      source == null ? null : pack.layer('alignment-score:$source'),
      pack.layer('mt-alternative'),
    );
  }

  static double? _parse(Layer? layer, int token) {
    final raw = layer?.value(token);
    if (raw == null || raw.isEmpty) return null;
    final v = double.tryParse(raw);
    return v != null && v >= 0 && v <= 1 ? v : null;
  }

  WordScore? read(int token) {
    final mt = _parse(_mt, token);
    final corrected = _link == null || (_corrected?.value(token).isNotEmpty ?? false);
    final link = corrected ? null : _link.value(token);
    final doubtful = link != null && link.contains('?');
    final alignment = link == null || link.isEmpty ? null : _parse(_alignment, token);
    if (mt == null && alignment == null && !doubtful) return null;
    return WordScore(mt, alignment, doubtful, _alternative?.value(token));
  }
}

/// Hit-test actual glyph boxes so line breaks, RTL and selection still work.
class ScoreHints extends StatefulWidget {
  const ScoreHints({super.key, required this.ranges, required this.child});
  final List<(int, int, WordScore)> ranges;
  final Widget child;
  @override
  State<ScoreHints> createState() => _ScoreHintsState();
}

class _ScoreHintsState extends State<ScoreHints> {
  OverlayEntry? _entry;
  Timer? _timer;
  WordScore? _active;
  List<Rect>? _activeRects;
  RenderParagraph? _paragraph;

  RenderParagraph? _findParagraph() {
    final cached = _paragraph;
    if (cached != null && cached.attached) return cached;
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
    return _paragraph = found;
  }

  void _hide() {
    _timer?.cancel();
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
    _active = null;
    _activeRects = null;
  }

  void _show(Offset pos, bool touch) {
    if (!touch && Scrollable.recommendDeferredLoadingForContext(context)) return;
    if (!touch && _active != null && _activeRects != null) {
      for (final rect in _activeRects!) {
        if (rect.contains(pos)) return;
      }
    }
    final render = _findParagraph();
    if (render == null) return;
    final ranges = widget.ranges;
    if (ranges.isEmpty) return;
    final index = render.getPositionForOffset(pos).offset;
    // Binary search sorted ranges for the last range with start <= index.
    var lo = 0, hi = ranges.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (ranges[mid].$1 <= index) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    for (var i = lo - 1; i >= 0; i--) {
      final (start, end, score) = ranges[i];
      if (index > end) break;
      final boxes = render.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: end),
      );
      final rects = [for (final box in boxes) box.toRect()];
      if (!rects.any((rect) => rect.contains(pos))) continue;
      if (_active == score && !touch) {
        _activeRects = rects;
        return;
      }
      _hide();
      _active = score;
      _activeRects = rects;
      final overlay = Overlay.of(context);
      final point = render.localToGlobal(pos, ancestor: overlay.context.findRenderObject());
      _entry = OverlayEntry(
        builder: (context) => Positioned.fill(
          child: IgnorePointer(
            child: CustomSingleChildLayout(
              delegate: _Position(point),
              child: Material(
                color: Theme.of(context).colorScheme.inverseSurface,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    score.hint,
                    style: TextStyle(color: Theme.of(context).colorScheme.onInverseSurface),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      overlay.insert(_entry!);
      _timer = Timer(const Duration(seconds: 5), _hide);
      return;
    }
    _hide();
  }

  @override
  void didUpdateWidget(ScoreHints oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.child, widget.child)) _paragraph = null;
  }

  @override
  void dispose() {
    _hide();
    _paragraph = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    onExit: (_) => _hide(),
    onHover: (event) => _show(event.localPosition, false),
    child: GestureDetector(
      onLongPressStart: (event) => _show(event.localPosition, true),
      child: widget.child,
    ),
  );
}

class _Position extends SingleChildLayoutDelegate {
  _Position(this.point);
  final Offset point;
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().enforce(const BoxConstraints(maxWidth: 310));
  @override
  Offset getPositionForChild(Size size, Size childSize) => positionDependentBox(
    size: size,
    childSize: childSize,
    target: point,
    preferBelow: false,
    verticalOffset: 22,
  );
  @override
  bool shouldRelayout(_Position oldDelegate) => point != oldDelegate.point;
}
