part of 'folio_scan.dart';

enum _LineTool { select, split, order, add }

/// The kinds of regions of PAGE XML that a line can belong to.
Map<String, String> get _regionKinds => {
  'paragraph': tr('Paragraph'),
  'heading': tr('Heading'),
  'header': tr('Running title'),
  'marginalia': tr('Margin'),
  'footnote': tr('Footnote'),
  'caption': tr('Caption'),
  'page-number': tr('Page number'),
  'catch-word': tr('Catchword'),
  'footer': tr('Footer'),
  'other': tr('Other'),
};

/// Follows the finger from the first pixel on. The zoomable page around it would
/// otherwise wait until it is clear who is meant, and small corrections get lost.
class _DirectDrag extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

Widget _directDrag({
  Key? key,
  GestureDragStartCallback? onStart,
  required GestureDragUpdateCallback onUpdate,
  VoidCallback? onEnd,
  required Widget child,
}) => RawGestureDetector(
  key: key,
  behavior: HitTestBehavior.opaque,
  gestures: {
    _DirectDrag: GestureRecognizerFactoryWithHandlers<_DirectDrag>(
      _DirectDrag.new,
      (drag) => drag
        ..dragStartBehavior = DragStartBehavior.down
        ..onStart = onStart
        ..onUpdate = onUpdate
        ..onEnd = onEnd == null ? null : ((_) => onEnd()),
    ),
  },
  child: child,
);

/// Corrects where the lines of one page stand, how they are divided and in
/// which order they are read. Gives back the new lines, or nothing.
class LineEditorPage extends StatefulWidget {
  const LineEditorPage({
    super.key,
    required this.pack,
    required this.page,
    required this.image,
    this.selectedPassage,
  });

  final Pack pack;
  final FolioPage page;
  final Widget image;
  final int? selectedPassage;

  @override
  State<LineEditorPage> createState() => _LineEditorPageState();
}

class _LineEditorPageState extends State<LineEditorPage> {
  final _transform = TransformationController();
  late List<PageLine> _lines = pageLinesOf(
    widget.pack,
    widget.page.firstPassage,
    widget.page.lastPassage,
  );
  late int _selected = _lines.indexWhere((l) => l.passages.contains(widget.selectedPassage));
  final _undo = <(List<PageLine>, int)>[];
  var _tool = _LineTool.select;
  bool _outline = false, _dragging = false;
  Offset? _drawFrom, _drawTo;

  FolioPage get _page => widget.page;
  PageLine? get _line => _selected < 0 ? null : _lines[_selected];

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  String _textOf(PageLine line) =>
      line.text ?? line.passages.map((p) => widget.pack.passageText(p).trim()).join(' ');

  void _remember() => _undo.add((_lines, _selected));

  void _change(List<PageLine> lines, int selected) => setState(() {
    _remember();
    _lines = lines;
    _selected = selected;
  });

  void _undoLast() {
    if (_undo.isEmpty) return;
    final (lines, selected) = _undo.removeLast();
    setState(() {
      _lines = lines;
      _selected = selected;
    });
  }

  List<PageLine> _with(int index, List<PageLine> replacement, {int count = 1}) => [
    ..._lines.take(index),
    ...replacement,
    ..._lines.skip(index + count),
  ];

  PageLine _copy(PageLine line, {LineShape? shape, String? region}) => PageLine(
    passages: line.passages,
    text: line.text,
    region: region ?? line.region,
    shape: shape ?? line.shape,
  );

  int _at(Offset point) {
    // The smallest of overlapping lines, so that none is out of reach.
    var best = -1;
    var size = double.infinity;
    for (final (i, line) in _lines.indexed) {
      final box = line.shape.bounds;
      if (box == null) continue;
      final rect = Rect.fromLTRB(box.left, box.top, box.right, box.bottom);
      final outline = [for (final p in line.shape.polygon) Offset(p.x, p.y)];
      final hit = outline.length >= 3
          ? _pointInPolygon(point, outline)
          : rect.inflate(8).contains(point);
      if (hit && rect.width * rect.height < size) (best, size) = (i, rect.width * rect.height);
    }
    return best;
  }

  void _tap(Offset point) {
    final hit = _at(point);
    switch (_tool) {
      case _LineTool.add:
        break;
      case _LineTool.select:
        setState(() => _selected = hit);
      case _LineTool.split:
        if (hit >= 0) _split(hit, point.dx);
      case _LineTool.order:
        if (hit < 0 || hit == _selected) return;
        if (_line == null) {
          setState(() => _selected = hit);
        } else {
          _moveTo(hit, hit < _selected ? _selected : _selected + 1);
        }
    }
  }

  void _split(int index, double x) {
    final line = _lines[index];
    final parts = line.shape.split(x);
    if (parts == null) return;
    final rtl = widget.pack.info.rightToLeft;
    final box = line.shape.bounds!;
    var share = (x - box.left) / (box.right - box.left);
    if (rtl) share = 1 - share;
    final text = _textOf(line), wanted = (text.length * share).round();
    // Between the two words that are nearest to the place.
    final gaps = [0, for (final m in RegExp(r'\s+').allMatches(text)) m.end, text.length];
    final cut = gaps.reduce((a, b) => (a - wanted).abs() <= (b - wanted).abs() ? a : b);
    final (left, right) = parts;
    _change(
      _with(index, [
        PageLine(
          passages: line.passages,
          text: text.substring(0, cut).trim(),
          region: line.region,
          shape: rtl ? right : left,
        ),
        PageLine(text: text.substring(cut).trim(), region: line.region, shape: rtl ? left : right),
      ]),
      index,
    );
    setState(() => _tool = _LineTool.select);
  }

  void _join() {
    final a = _line!, b = _lines[_selected + 1];
    _change(
      _with(_selected, [
        PageLine(
          passages: [...a.passages, ...b.passages],
          text: a.text == null && b.text == null && a.passages.isNotEmpty && b.passages.isNotEmpty
              ? null
              : [_textOf(a), _textOf(b)].where((t) => t.isNotEmpty).join(' '),
          region: a.region,
          shape: a.shape.joined(b.shape),
        ),
      ], count: 2),
      _selected,
    );
  }

  void _delete() {
    if (_line == null || _lines.length < 2) return;
    _change(_with(_selected, const []), -1);
  }

  void _moveTo(int from, int to) {
    final lines = [..._lines]..removeAt(from);
    _change(lines..insert(to, _lines[from]), to);
  }

  double get _typicalHeight {
    final heights = [
      for (final line in _lines)
        if (line.shape.bounds case final b?) b.bottom - b.top,
    ]..sort();
    return heights.isEmpty ? _page.height / 40 : heights[heights.length ~/ 2];
  }

  void _add() {
    var (from, to) = (_drawFrom, _drawTo);
    setState(() => _drawFrom = _drawTo = null);
    if (from == null || to == null || (to.dx - from.dx).abs() < 5) return;
    if (from.dx > to.dx) (from, to) = (to, from);
    final shape = LineShape.around([
      (x: from.dx, y: from.dy),
      (x: to.dx, y: to.dy),
    ], _typicalHeight).clamped(_page.width, _page.height);
    // Without a selected line, before the first one that stands lower.
    final index = _line != null
        ? _selected + 1
        : _lines.indexWhere((l) => (l.shape.bounds?.top ?? 0) > from!.dy);
    final at = index < 0 ? _lines.length : index;
    _change([
      ..._lines.take(at),
      PageLine(text: '', region: _line?.region ?? 'paragraph', shape: shape),
      ..._lines.skip(at),
    ], at);
    setState(() => _tool = _LineTool.select);
  }

  void _dragPoint(int index, Offset delta) {
    final line = _line!;
    final shape = line.shape;
    final from = _outline ? shape.polygon[index] : shape.baseline[index];
    final to = (x: from.x + delta.dx, y: from.y + delta.dy);
    setState(
      () => _lines = _with(_selected, [
        _copy(
          line,
          shape: (_outline ? shape.movePolygonPoint(index, to) : shape.moveBaselinePoint(index, to))
              .clamped(_page.width, _page.height),
        ),
      ]),
    );
  }

  void _toggleOutline() {
    final line = _line;
    setState(() {
      _outline = !_outline;
      // Outlines traced from the ink have hundreds of points.
      if (_outline && line != null) {
        final box = line.shape.bounds;
        final tolerance = box == null ? 2.0 : (box.bottom - box.top) * .06;
        final simple = line.shape.simplified(tolerance);
        if (simple.polygon.length < line.shape.polygon.length) {
          _remember();
          _lines = _with(_selected, [_copy(line, shape: simple)]);
        }
      }
    });
  }

  Future<void> _leave() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Discard the changes to the lines?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Discard'))),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.of(context).pop();
  }

  Widget _handle(int index, PagePoint at, Size size, double scale, ColorScheme colors) {
    final reach = 28 / scale, dot = 10 / scale;
    return Positioned(
      left: at.x * size.width / _page.width - reach / 2,
      top: at.y * size.height / _page.height - reach / 2,
      width: reach,
      height: reach,
      child: _directDrag(
        key: ValueKey('point-$index'),
        onStart: (_) => _dragging = false,
        onUpdate: (d) {
          if (d.delta == Offset.zero) return;
          if (!_dragging) _remember();
          _dragging = true;
          _dragPoint(
            index,
            Offset(d.delta.dx * _page.width / size.width, d.delta.dy * _page.height / size.height),
          );
        },
        child: Center(
          child: Container(
            width: dot,
            height: dot,
            decoration: BoxDecoration(
              color: colors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: colors.primary, width: 2 / scale),
            ),
          ),
        ),
      ),
    );
  }

  Widget _canvas(Size size, ColorScheme colors) {
    Offset toPage(Offset p) =>
        Offset(p.dx * _page.width / size.width, p.dy * _page.height / size.height);
    final drawing = ListenableBuilder(
      listenable: _transform,
      child: widget.image,
      builder: (_, image) {
        final scale = _transform.value.getMaxScaleOnAxis();
        final shape = _line?.shape;
        final points = _outline ? shape?.polygon : shape?.baseline;
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            image!,
            CustomPaint(
              painter: _LineEditorPainter(
                lines: _lines,
                selected: _selected,
                page: Size(_page.width, _page.height),
                scale: scale,
                rtl: widget.pack.info.rightToLeft,
                draw: _drawFrom == null || _drawTo == null ? null : (_drawFrom!, _drawTo!),
                colors: colors,
              ),
            ),
            if (_tool == _LineTool.select && points != null)
              for (final (i, p) in points.indexed) _handle(i, p, size, scale, colors),
          ],
        );
      },
    );
    if (_tool == _LineTool.add) {
      return _directDrag(
        onStart: (d) => setState(() => _drawFrom = toPage(d.localPosition)),
        onUpdate: (d) => setState(() => _drawTo = toPage(d.localPosition)),
        onEnd: _add,
        child: drawing,
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) => _tap(toPage(d.localPosition)),
      child: drawing,
    );
  }

  Widget _toolButton(_LineTool tool, IconData icon, String label) => IconButton(
    tooltip: label,
    icon: Icon(icon),
    isSelected: _tool == tool,
    onPressed: () => setState(() => _tool = _tool == tool ? _LineTool.select : tool),
  );

  Widget _controls(ThemeData theme) {
    final line = _line;
    final kinds = _regionKinds;
    final hint = switch (_tool) {
      _LineTool.split => tr('Tap the line where it is to be divided.'),
      _LineTool.order => tr('Tap the lines one after the other in reading order.'),
      _LineTool.add => tr('Draw along the foot of the letters.'),
      _LineTool.select =>
        line == null ? tr('Tap a line to change it.') : '${_selected + 1} · ${_textOf(line)}',
    };
    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection:
                    _tool == _LineTool.select && line != null && widget.pack.info.rightToLeft
                    ? TextDirection.rtl
                    : null,
                style: _tool == _LineTool.select && line != null
                    ? readingStyle(context, widget.pack.info.language, 15)
                    : theme.textTheme.bodyMedium,
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _toolButton(_LineTool.add, Icons.add, tr('Add a line')),
                  _toolButton(_LineTool.split, Icons.content_cut, tr('Divide a line')),
                  _toolButton(_LineTool.order, Icons.format_list_numbered, tr('Set the order')),
                  IconButton(
                    tooltip: tr('Change the outline'),
                    icon: const Icon(Icons.polyline_outlined),
                    isSelected: _outline,
                    onPressed: line == null ? null : _toggleOutline,
                  ),
                  IconButton(
                    tooltip: tr('Join with the next line'),
                    icon: const Icon(Icons.merge),
                    onPressed: line == null || _selected + 1 >= _lines.length ? null : _join,
                  ),
                  IconButton(
                    tooltip: tr('Read earlier'),
                    icon: const Icon(Icons.arrow_upward),
                    onPressed: _selected < 1 ? null : () => _moveTo(_selected, _selected - 1),
                  ),
                  IconButton(
                    tooltip: tr('Read later'),
                    icon: const Icon(Icons.arrow_downward),
                    onPressed: line == null || _selected + 1 >= _lines.length
                        ? null
                        : () => _moveTo(_selected, _selected + 1),
                  ),
                  IconButton(
                    tooltip: tr('Delete the line'),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: line == null || _lines.length < 2 ? null : _delete,
                  ),
                  if (line != null)
                    DropdownButton<String>(
                      value: line.region,
                      underline: const SizedBox.shrink(),
                      items: [
                        for (final MapEntry(:key, :value) in {
                          if (!kinds.containsKey(line.region))
                            line.region: line.region.isEmpty ? tr('No kind') : line.region,
                          ...kinds,
                        }.entries)
                          DropdownMenuItem(value: key, child: Text(value)),
                      ],
                      onChanged: (kind) {
                        if (kind == null || kind == line.region) return;
                        _change(_with(_selected, [_copy(line, region: kind)]), _selected);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    final theme = Theme.of(context);
    final adding = _tool == _LineTool.add;
    return PopScope(
      canPop: _undo.isEmpty,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) unawaited(_leave());
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyZ, control: true): _undoLast,
          const SingleActivator(LogicalKeyboardKey.keyZ, meta: true): _undoLast,
          const SingleActivator(LogicalKeyboardKey.delete): _delete,
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            appBar: AppBar(
              title: Text(tr('Lines of folio {0}', [_page.folio])),
              actions: [
                IconButton(
                  tooltip: tr('Undo'),
                  icon: const Icon(Icons.undo),
                  onPressed: _undo.isEmpty ? null : _undoLast,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: FilledButton(
                    onPressed: _undo.isEmpty ? null : _save,
                    child: Text(tr('Save')),
                  ),
                ),
              ],
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ColoredBox(
                    color: theme.colorScheme.surfaceContainerLowest,
                    child: LayoutBuilder(
                      builder: (_, constraints) {
                        final viewport = constraints.biggest;
                        final size = applyBoxFit(
                          BoxFit.contain,
                          Size(_page.width, _page.height),
                          Size(math.max(1, viewport.width - 24), math.max(1, viewport.height - 24)),
                        ).destination;
                        return InteractiveViewer(
                          transformationController: _transform,
                          minScale: .8,
                          maxScale: 16,
                          panEnabled: !adding,
                          boundaryMargin: const EdgeInsets.all(80),
                          child: SizedBox.fromSize(
                            size: viewport,
                            child: Center(
                              child: SizedBox.fromSize(
                                size: size,
                                child: _canvas(size, theme.colorScheme),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                _controls(theme),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _save() {
    final lines = _lines;
    setState(_undo.clear);
    // After the frame in which leaving needs no question any more.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(lines);
    });
  }
}

class _LineEditorPainter extends CustomPainter {
  const _LineEditorPainter({
    required this.lines,
    required this.selected,
    required this.page,
    required this.scale,
    required this.rtl,
    required this.draw,
    required this.colors,
  });

  final List<PageLine> lines;
  final int selected;
  final Size page;
  final double scale;
  final bool rtl;
  final (Offset, Offset)? draw;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / page.width, sy = size.height / page.height;
    Path path(List<PagePoint> points, {required bool close}) =>
        Path()..addPolygon([for (final p in points) Offset(p.x * sx, p.y * sy)], close);
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width / scale;

    for (final (i, line) in lines.indexed) {
      final active = i == selected;
      final color = active ? colors.primary : colors.tertiary;
      final outline = path(line.shape.polygon, close: true);
      canvas
        ..drawPath(outline, Paint()..color = color.withValues(alpha: active ? .22 : .08))
        ..drawPath(outline, stroke(color.withValues(alpha: active ? .9 : .45), 1))
        ..drawPath(path(line.shape.baseline, close: false), stroke(color, active ? 2.5 : 1.5));
      if (line.shape.bounds case final box?) {
        final number = TextPainter(
          text: TextSpan(
            text: '${i + 1}',
            style: TextStyle(
              fontSize: 11 / scale,
              color: active ? colors.onPrimary : colors.onTertiary,
              background: Paint()..color = color,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final x = rtl ? box.right * sx + 3 / scale : box.left * sx - number.width - 3 / scale;
        number
          ..paint(canvas, Offset(x, (box.top + box.bottom) / 2 * sy - number.height / 2))
          ..dispose();
      }
    }
    if (draw case (final from, final to)) {
      canvas.drawLine(from.scale(sx, sy), to.scale(sx, sy), stroke(colors.error, 2));
    }
  }

  @override
  bool shouldRepaint(_LineEditorPainter old) =>
      old.lines != lines ||
      old.selected != selected ||
      old.scale != scale ||
      old.draw != draw ||
      old.colors != colors;
}
