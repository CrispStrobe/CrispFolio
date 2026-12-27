import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../words/words.dart';

/// Decoder probability and link strength are different evidence. Older packs
/// can have a doubtful-link flag without a numeric score.
class WordScore {
  const WordScore(this.translation, this.alignment, this.doubtful);
  final double? translation, alignment;
  final bool doubtful;

  static WordScore? read(Pack pack, int token, String? source) {
    double? score(String key) {
      final raw = pack.layer(key)?.value(token);
      final v = raw == null ? null : double.tryParse(raw);
      return v != null && v >= 0 && v <= 1 ? v : null;
    }

    final mt = score('mt-score');
    final corrected =
        source == null ||
        (pack.layer(correctedLinkLayer(source))?.value(token).isNotEmpty ?? false);
    final link = corrected ? null : pack.layer(linkLayer(source))?.value(token);
    final doubtful = link?.contains('?') ?? false;
    final alignment = link == null || link.isEmpty ? null : score('alignment-score:$source');
    if (mt == null && alignment == null && !doubtful) return null;
    return WordScore(mt, alignment, doubtful);
  }

  String get label => [
    if (translation case final p?) 'MT ${(p * 100).toStringAsFixed(1)}%',
    if (alignment case final a?) 'AL ${a.toStringAsPrecision(2)}',
    if (doubtful) 'AL?',
  ].join(' ');

  String get hint => [
    if (translation case final p?)
      tr('Decoder score (geometric mean) {0}', ['${(p * 100).toStringAsFixed(1)}%']),
    if (alignment case final a?) tr('Weakest alignment score {0}', [a.toStringAsPrecision(4)]),
    if (doubtful) tr('Doubtful alignment'),
    tr('Model evidence only. These scores do not measure correctness.'),
  ].join('\n');

  Color color(ColorScheme colors) {
    final value = translation;
    // The aligner already applies its own model-dependent thresholds.
    if (doubtful || value != null && value < .5) return colors.error;
    if (value != null && value < .8) return colors.tertiary;
    return colors.primary;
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
  final _paragraph = GlobalKey();
  Timer? _timer;
  WordScore? _active;

  void _hide() {
    _timer?.cancel();
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
    _active = null;
  }

  void _show(Offset pos, bool touch) {
    final render = _paragraph.currentContext?.findRenderObject();
    if (render is! RenderParagraph) return;
    final index = render.getPositionForOffset(pos).offset;
    for (final (start, end, score) in widget.ranges) {
      if (index < start || index > end) continue;
      final boxes = render.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: end),
      );
      if (!boxes.any((box) => box.toRect().contains(pos))) continue;
      if (_active == score && !touch) return;
      _hide();
      _active = score;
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
  void dispose() {
    _hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    onExit: (_) => _hide(),
    onHover: (event) => _show(event.localPosition, false),
    child: GestureDetector(
      onLongPressStart: (event) => _show(event.localPosition, true),
      child: KeyedSubtree(key: _paragraph, child: widget.child),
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
