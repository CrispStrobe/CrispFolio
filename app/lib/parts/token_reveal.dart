import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// A one-shot scroll request for a rendered token, not a row or estimated
/// fraction of a paragraph. A newer navigation can cancel the old request.
class TokenReveal {
  TokenReveal(this.token);
  final int token;
  bool _completed = false;

  bool get pending => !_completed;
  void cancel() => _completed = true;

  void show(BuildContext context, RenderBox box, Rect rect) {
    if (!pending || !context.mounted || !box.attached || !box.hasSize || rect.isEmpty) return;
    final position = Scrollable.maybeOf(context)?.position;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (position == null || viewport == null || !position.hasContentDimensions) return;
    final offset = viewport.getOffsetToReveal(box, .15, rect: rect).offset;
    if (!offset.isFinite) return;
    _completed = true;
    position.jumpTo(offset.clamp(position.minScrollExtent, position.maxScrollExtent).toDouble());
  }
}
