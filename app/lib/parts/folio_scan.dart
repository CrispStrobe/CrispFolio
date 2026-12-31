import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/gestures.dart'
    show DragStartBehavior, GestureDisposition, PanGestureRecognizer;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import 'package:url_launcher/url_launcher.dart' show launchUrl;

import '../data/local_scans.dart';
import '../data/shelf.dart';
import '../theme.dart';
import '../words/words.dart';

part 'folio_compare.dart';
part 'line_editor.dart';

/// One transcribed manuscript line with its pixel geometry on a folio scan.
class FolioLine {
  FolioLine({
    required this.passage,
    required this.ref,
    required this.region,
    required this.bbox,
    required this.polygon,
    required this.baseline,
    this.confidence,
    this.doubtful = false,
    this.doubtReason,
  }) : bounds = bbox ?? _boundsOf(polygon) ?? _boundsOf(baseline);

  final int passage;
  final String ref;
  final String region;
  final Rect? bbox;
  final List<Offset> polygon;
  final List<Offset> baseline;
  final double? confidence;
  final bool doubtful;
  final String? doubtReason;

  /// Bounding rectangle derived from [bbox], [polygon], or [baseline].
  final Rect? bounds;

  /// Whether pixel point [point] falls inside this line's polygon or box.
  bool contains(Offset point) {
    if (polygon.length >= 3) return _pointInPolygon(point, polygon);
    final rect = bounds;
    return rect != null && rect.inflate(8).contains(point);
  }
}

/// A marginal note or running title with optional bounding box on a folio scan.
class FolioMargin {
  const FolioMargin({
    required this.passage,
    required this.kind,
    required this.text,
    required this.bbox,
  });

  final int passage;
  final String kind;
  final String text;
  final Rect? bbox;
}

/// One manuscript folio with its scan dimensions, image reference, lines, and marginalia.
class FolioPage {
  FolioPage({
    required this.folio,
    required this.image,
    required this.width,
    required this.height,
    required this.firstPassage,
    required this.lastPassage,
    required this.lines,
    required this.margins,
    this.hasDimensions = true,
  }) : doubtCount = _countDoubts(lines);

  final String folio;
  final String image;
  final double width;
  final double height;
  final int firstPassage;
  final int lastPassage;
  final List<FolioLine> lines;
  final List<FolioMargin> margins;
  final bool hasDimensions;
  final int doubtCount;

  static int _countDoubts(List<FolioLine> lines) {
    var count = 0;
    for (final l in lines) {
      if (l.doubtful) count++;
    }
    return count;
  }

  /// Network URL if [image] is an HTTP(S) URI (such as an IIIF image request).
  Uri? get imageUrl {
    final trimmed = image.trim();
    if (!trimmed.startsWith('https://') && !trimmed.startsWith('http://')) return null;
    return Uri.tryParse(trimmed);
  }
}

final _folioPagesCache = Expando<List<FolioPage>>();
final _whitespace = RegExp(r'\s+');

/// Whether [pack] contains manuscript line coordinates suitable for [FolioScanView].
bool hasFolioGeometry(Pack pack) {
  if (_folioPagesCache[pack] case final cached?) return cached.isNotEmpty;
  if (pack.passageCount == 0) return false;
  for (final a in pack.annotations) {
    if (a.start >= pack.tokenCount) continue;
    if (a.type == 'line') {
      if (_parseRect(a.data['bbox']) != null ||
          _parseOffsets(a.data['polygon']).isNotEmpty ||
          _parseOffsets(a.data['baseline']).isNotEmpty) {
        return true;
      }
    } else if (a.type == 'page') {
      if ((a.data['image'] ?? '').isNotEmpty ||
          (_positiveDimension(a.data['width']) != null &&
              _positiveDimension(a.data['height']) != null)) {
        return true;
      }
    }
  }
  _folioPagesCache[pack] = const <FolioPage>[];
  return false;
}

/// Extracts folio geometry from [pack]'s `page`, `line`, `doubt`, and marginal `note` annotations.
List<FolioPage> folioPagesOf(Pack pack) {
  if (_folioPagesCache[pack] case final cached?) return cached;
  if (pack.passageCount == 0) return _folioPagesCache[pack] = const <FolioPage>[];
  final pageAnns = [
    for (final a in pack.annotations)
      if (a.type == 'page') a,
  ]..sort((a, b) => a.start.compareTo(b.start));

  final linesByPage = <int, List<FolioLine>>{};
  final marginsByPage = <int, List<FolioMargin>>{};
  final doubtsByPassage = <int, Annotation>{};
  for (final a in pack.annotations) {
    if (a.type != 'doubt' || a.start >= pack.tokenCount) continue;
    doubtsByPassage[pack.passageOf(a.start)] = a;
  }

  int pageIndexForToken(int token) {
    if (pageAnns.isEmpty || pageAnns.first.start > token) return -1;
    var low = 0, high = pageAnns.length - 1;
    while (low < high) {
      final mid = (low + high + 1) >> 1;
      pageAnns[mid].start <= token ? low = mid : high = mid - 1;
    }
    return low;
  }

  for (final a in pack.annotations) {
    if (a.type == 'line' && a.start < pack.tokenCount) {
      final bbox = _parseRect(a.data['bbox']);
      final polygon = _parseOffsets(a.data['polygon']);
      final baseline = _parseOffsets(a.data['baseline']);
      if (bbox == null && polygon.isEmpty && baseline.isEmpty) continue;

      final passage = pack.passageOf(a.start);
      final pageIdx = pageIndexForToken(a.start);
      final doubt = doubtsByPassage[passage];
      final conf = double.tryParse(a.data['conf'] ?? doubt?.data['conf'] ?? '');
      (linesByPage[pageIdx] ??= []).add(
        FolioLine(
          passage: passage,
          ref: pack.refs[passage],
          region: a.data['region'] ?? '',
          bbox: bbox,
          polygon: polygon,
          baseline: baseline,
          confidence: conf,
          doubtful: doubt != null,
          doubtReason: doubt?.data['reason'],
        ),
      );
    } else if (a.type == 'note' && a.data['bbox'] != null && a.start < pack.tokenCount) {
      final bbox = _parseRect(a.data['bbox']);
      if (bbox == null) continue;
      final passage = pack.passageOf(a.start);
      final pageIdx = pageIndexForToken(a.start);
      (marginsByPage[pageIdx] ??= []).add(
        FolioMargin(
          passage: passage,
          kind: a.data['kind'] ?? '',
          text: a.data['text'] ?? '',
          bbox: bbox,
        ),
      );
    }
  }

  final pageKeys = {
    ...linesByPage.keys,
    for (final (i, ann) in pageAnns.indexed)
      if (ann.start < pack.tokenCount &&
          ((ann.data['image'] ?? '').isNotEmpty ||
              (_positiveDimension(ann.data['width']) != null &&
                  _positiveDimension(ann.data['height']) != null)))
        i,
  }.toList()..sort();
  final pages = <FolioPage>[];
  for (final key in pageKeys) {
    final lines = linesByPage[key] ?? const <FolioLine>[];
    if (lines.isNotEmpty) lines.sort((a, b) => a.passage.compareTo(b.passage));
    final margins = marginsByPage[key] ?? const <FolioMargin>[];
    final ann = key >= 0 && key < pageAnns.length ? pageAnns[key] : null;
    final parsedWidth = _positiveDimension(ann?.data['width']);
    final parsedHeight = _positiveDimension(ann?.data['height']);
    var maxX = 0.0, maxY = 0.0;
    for (final l in lines) {
      if (l.bounds case final b?) {
        maxX = math.max(maxX, b.right);
        maxY = math.max(maxY, b.bottom);
      }
    }
    for (final m in margins) {
      if (m.bbox case final b?) {
        maxX = math.max(maxX, b.right);
        maxY = math.max(maxY, b.bottom);
      }
    }
    final width = parsedWidth ?? math.max(maxX * 1.08, 100.0);
    final height = parsedHeight ?? math.max(maxY * 1.08, 100.0);
    final folio = ann?.data['n'] ?? lines.firstOrNull?.ref.split('.').first ?? '${key + 1}';
    final last = key + 1 < pageAnns.length ? pageAnns[key + 1].start : pack.tokenCount;
    pages.add(
      FolioPage(
        folio: folio,
        image: ann?.data['image'] ?? '',
        width: width,
        height: height,
        firstPassage: ann == null ? lines.first.passage : pack.passageOf(ann.start),
        lastPassage: ann == null
            ? lines.last.passage
            : pack.passageOf((last - 1).clamp(0, pack.tokenCount - 1)),
        lines: lines,
        margins: margins,
        hasDimensions: parsedWidth != null && parsedHeight != null,
      ),
    );
  }
  return _folioPagesCache[pack] = List<FolioPage>.unmodifiable(pages);
}

double? _positiveDimension(String? value) {
  final number = double.tryParse(value ?? '');
  return number != null && number.isFinite && number > 0 ? number : null;
}

/// Returns the index in [pages] containing [passage], or the nearest preceding folio.
int folioIndexForPassage(List<FolioPage> pages, int passage) {
  if (pages.isEmpty || passage < pages.first.firstPassage) return 0;
  var low = 0, high = pages.length - 1;
  while (low < high) {
    final mid = (low + high + 1) >> 1;
    pages[mid].firstPassage <= passage ? low = mid : high = mid - 1;
  }
  if (passage <= pages[low].lastPassage) {
    // When consecutive folios share a boundary passage, return the earliest matching folio.
    while (low > 0 && pages[low - 1].lastPassage >= passage) {
      low--;
    }
  }
  return low;
}

/// Interactive folio scan viewer with line-polygon/baseline overlays and doubt inspection.
class FolioScanView extends StatefulWidget {
  const FolioScanView({
    super.key,
    required this.pack,
    required this.pages,
    required this.currentPassage,
    this.selectedPassage,
    required this.onSelectPassage,
    this.localImages = const {},
    this.onAttachImage,
    this.onEditLines,
    this.onClose,
    this.onExpand,
    this.expanded = false,
    this.highlightRegion,
    this.imageProviderBuilder,
  }) : _onViewChange = null,
       _isComparison = false,
       _focusOnOpen = false,
       _initialPosition = null;

  const FolioScanView._comparison({
    super.key,
    required this.pack,
    required this.pages,
    required this.currentPassage,
    required this.onSelectPassage,
    required this.localImages,
    required this.imageProviderBuilder,
    required this._onViewChange,
    required this._focusOnOpen,
    this._initialPosition,
  }) : _isComparison = true,
       selectedPassage = null,
       onAttachImage = null,
       onEditLines = null,
       onClose = null,
       onExpand = null,
       expanded = true,
       highlightRegion = null;

  final Pack pack;
  final List<FolioPage> pages;
  final int currentPassage;
  final int? selectedPassage;
  final void Function(int passage) onSelectPassage;
  final Map<String, Uint8List> localImages;
  final Future<void> Function(String folio)? onAttachImage;

  /// Takes the lines of a page after their layout was edited. Without it they
  /// cannot be edited.
  final Future<void> Function(FolioPage page, List<PageLine> lines)? onEditLines;
  final VoidCallback? onClose, onExpand;
  final bool expanded;

  /// Optional IIIF scan pixel region highlighted and focused on open (`MED-32`).
  final Rect? highlightRegion;
  final void Function(_ScanPosition)? _onViewChange;
  final bool _isComparison;
  final bool _focusOnOpen;
  final _ScanPosition? Function()? _initialPosition;

  /// Optional override for resolving a folio's [ImageProvider] (used in tests).
  final ImageProvider? Function(FolioPage page, Uint8List? localBytes)? imageProviderBuilder;

  @override
  State<FolioScanView> createState() => _FolioScanViewState();
}

/// Zoom relative to fit, with the point at the viewport center in fractions of the image.
typedef _ScanPosition = ({double zoom, Offset point});
typedef _ScanLayout = ({Size viewport, Rect image});

class _FolioScanViewState extends State<FolioScanView> {
  static const _fit = (zoom: 1.0, point: Offset(.5, .5));
  final _transform = TransformationController();
  _ScanLayout? _layout;
  bool _applyingPosition = false;
  bool _showLines = true, _showDoubts = true, _showMagnifier = false;
  bool? _showEdition;
  int _rotation = 0;
  Future<Uint8List?>? _storedImage;
  (Shelf?, Pack, String)? _storedSource;
  late int _pageIndex = folioIndexForPassage(widget.pages, _activePassage);

  int get _activePassage => widget.selectedPassage ?? widget.currentPassage;
  FolioPage get _page => widget.pages[_pageIndex.clamp(0, widget.pages.length - 1)];
  FolioLine? get _activeLine => _page.lines.where((l) => l.passage == _activePassage).firstOrNull;
  Rect? get _magnifierRegion => widget.highlightRegion ?? _activeLine?.bounds;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_viewChanged);
    if (widget._focusOnOpen || widget._initialPosition != null || widget.highlightRegion != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget._focusOnOpen || widget.highlightRegion != null) {
          _centerLine(notify: false);
        } else if (widget._initialPosition?.call() case final position?) {
          _setPosition(position, notify: false);
        }
      });
    }
  }

  @override
  void didUpdateWidget(FolioScanView old) {
    super.didUpdateWidget(old);
    final oldTarget = old.selectedPassage ?? old.currentPassage;
    if (old.pages != widget.pages || oldTarget != _activePassage) {
      final next = folioIndexForPassage(widget.pages, _activePassage);
      if (next != _pageIndex) {
        _pageIndex = next;
        if (!widget._isComparison) _setPosition(_fit, notify: false);
      }
    }
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  _ScanPosition get _position {
    final layout = _layout;
    if (layout == null || layout.image.isEmpty) return _fit;
    final scene = _transform.toScene(layout.viewport.center(Offset.zero)) - layout.image.topLeft;
    return (
      zoom: _transform.value.getMaxScaleOnAxis(),
      point: Offset(scene.dx / layout.image.width, scene.dy / layout.image.height),
    );
  }

  void _viewChanged() {
    if (!_applyingPosition) widget._onViewChange?.call(_position);
  }

  void _setPosition(_ScanPosition position, {bool notify = true}) {
    final layout = _layout;
    if (layout == null || layout.image.isEmpty) return;
    final image = layout.image;
    final point =
        image.topLeft + Offset(image.width * position.point.dx, image.height * position.point.dy);
    final shift = layout.viewport.center(Offset.zero) - point * position.zoom;
    _applyingPosition = !notify;
    _transform.value = Matrix4.identity()
      ..translateByDouble(shift.dx, shift.dy, 0, 1)
      ..scaleByDouble(position.zoom, position.zoom, position.zoom, 1);
    _applyingPosition = false;
  }

  void _zoom(double factor) {
    final position = _position;
    _setPosition((zoom: (position.zoom * factor).clamp(1.0, 8.0), point: position.point));
  }

  void _centerLine({bool notify = true}) {
    final layout = _layout;
    final bounds = widget.highlightRegion ?? _activeLine?.bounds;
    if (layout == null || layout.image.isEmpty || bounds == null) return;
    final page = _page;
    final x = (bounds.center.dx / page.width).clamp(0.0, 1.0);
    final y = (bounds.center.dy / page.height).clamp(0.0, 1.0);
    final point = switch (_rotation) {
      1 => Offset(1 - y, x),
      2 => Offset(1 - x, 1 - y),
      3 => Offset(y, 1 - x),
      _ => Offset(x, y),
    };
    final normalWidth = bounds.width / page.width;
    final normalHeight = bounds.height / page.height;
    final rotated = _rotation.isOdd;
    final width = (rotated ? normalHeight : normalWidth) * layout.image.width;
    final height = (rotated ? normalWidth : normalHeight) * layout.image.height;
    final zoom = math.min(layout.viewport.width / width, layout.viewport.height / height);
    _setPosition((zoom: (zoom * .8).clamp(1.0, 8.0), point: point), notify: notify);
  }

  void _rotate() => setState(() => _rotation = (_rotation + 1) % 4);

  void _goToFolio(int next) {
    if (next == _pageIndex) return;
    setState(() {
      _pageIndex = next;
      if (!widget._isComparison) _setPosition(_fit);
    });
    widget.onSelectPassage(widget.pages[next].firstPassage);
  }

  Future<void> _selectFolio() async {
    final next = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Select folio')),
        content: SizedBox(
          width: 320,
          height: 300,
          child: ListView.builder(
            itemCount: widget.pages.length,
            itemBuilder: (_, index) => ListTile(
              title: Text(tr('Folio {0}', [widget.pages[index].folio])),
              selected: index == _pageIndex,
              onTap: () => Navigator.pop(context, index),
            ),
          ),
        ),
      ),
    );
    if (next != null && mounted) _goToFolio(next);
  }

  List<({int pageIndex, FolioLine line})> get _allDoubts => [
    for (var i = 0; i < widget.pages.length; i++)
      for (final line in widget.pages[i].lines)
        if (line.doubtful) (pageIndex: i, line: line),
  ];

  void _nextDoubt(int activePassage) {
    final doubts = _allDoubts;
    if (doubts.isEmpty) return;
    final target = doubts.firstWhere(
      (d) => d.line.passage > activePassage,
      orElse: () => doubts.first,
    );
    if (target.pageIndex != _pageIndex) {
      setState(() {
        _pageIndex = target.pageIndex;
        if (!widget._isComparison) _setPosition(_fit);
      });
    }
    widget.onSelectPassage(target.line.passage);
  }

  Future<Uint8List?>? _storedScan(Shelf? shelf, FolioPage page) {
    if (shelf == null || LocalScans.base(widget.pack.info.id) == null) return null;
    final source = (shelf, widget.pack, page.folio);
    if (source != _storedSource) {
      _storedSource = source;
      _storedImage = () async {
        final proof = await shelf.scans.index(widget.pack);
        return proof == null ? null : await shelf.scans.read(proof, page.folio);
      }();
    }
    return _storedImage;
  }

  Widget _scanImage(FolioPage page, Shelf? shelf) {
    final missing = _SchematicBackground(label: page.image);
    Widget showImage(Uint8List? bytes) {
      final builder = widget.imageProviderBuilder;
      final ImageProvider? image = builder != null
          ? builder(page, bytes)
          : bytes != null
          ? MemoryImage(bytes)
          : page.imageUrl == null || (shelf?.offlineOnly ?? false)
          ? null
          : NetworkImage(page.imageUrl.toString());
      return image == null
          ? missing
          : Image(
              image: image,
              fit: page.hasDimensions || page.lines.isNotEmpty ? BoxFit.fill : BoxFit.contain,
              errorBuilder: (_, _, _) => missing,
            );
    }

    final attached = widget.localImages[page.folio];
    final stored = attached == null ? _storedScan(shelf, page) : null;
    if (stored == null) return showImage(attached);
    return FutureBuilder<Uint8List?>(
      // Do not display a completed read for the previous folio while loading the next one.
      key: ValueKey(stored),
      future: stored,
      builder: (_, snapshot) => snapshot.connectionState == ConnectionState.done
          ? showImage(snapshot.data)
          : const Center(child: CircularProgressIndicator()),
    );
  }

  void _handleTap(Offset localPosition, Size renderedSize) {
    if (renderedSize.width <= 0 || renderedSize.height <= 0) return;
    final page = _page;
    final point = Offset(
      localPosition.dx * page.width / renderedSize.width,
      localPosition.dy * page.height / renderedSize.height,
    );
    for (final line in page.lines) {
      if (line.contains(point)) {
        widget.onSelectPassage(line.passage);
        return;
      }
    }
  }

  void _openComparison() {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => FolioComparisonPage(
            pack: widget.pack,
            pages: widget.pages,
            passage: _activePassage,
            localImages: widget.localImages,
            imageProviderBuilder: widget.imageProviderBuilder,
          ),
        ),
      ),
    );
  }

  Future<void> _editLines(Shelf? shelf) async {
    final page = _page;
    final lines = await Navigator.of(context).push<List<PageLine>>(
      MaterialPageRoute(
        builder: (_) => LineEditorPage(
          pack: widget.pack,
          page: page,
          image: _scanImage(page, shelf),
          selectedPassage: _activeLine?.passage,
        ),
      ),
    );
    if (lines != null && mounted) await widget.onEditLines?.call(page, lines);
  }

  Widget _scanMenu() => PopupMenuButton<VoidCallback>(
    tooltip: tr('Scan controls'),
    onSelected: (action) => action(),
    itemBuilder: (_) => [
      if (widget._isComparison) ...[
        PopupMenuItem(value: () => _zoom(1.5), child: Text(tr('Zoom in'))),
        PopupMenuItem(value: () => _zoom(1 / 1.5), child: Text(tr('Zoom out'))),
        PopupMenuItem(value: () => _setPosition(_fit), child: Text(tr('Fit page'))),
      ],
      if (widget.onEditLines != null && _page.hasDimensions && _page.lines.isNotEmpty)
        PopupMenuItem(
          value: () => unawaited(_editLines(ShelfScope.maybeOf(context))),
          child: Text(tr('Edit lines')),
        ),
      PopupMenuItem(value: _rotate, child: Text(tr('Rotate clockwise'))),
      if (_activeLine != null)
        PopupMenuItem(value: () => _centerLine(), child: Text(tr('Center selected line'))),
      if (_magnifierRegion != null)
        CheckedPopupMenuItem(
          value: () => setState(() => _showMagnifier = !_showMagnifier),
          checked: _showMagnifier,
          child: Text(tr('Line magnifier')),
        ),
      if (widget._isComparison && _page.lines.isNotEmpty)
        CheckedPopupMenuItem(
          value: () => setState(() => _showLines = !_showLines),
          checked: _showLines,
          child: Text(tr('Lines')),
        ),
      if (widget._isComparison && _page.doubtCount > 0)
        CheckedPopupMenuItem(
          value: () => setState(() => _showDoubts = !_showDoubts),
          checked: _showDoubts,
          child: Text(tr('Doubts ({0})', [_page.doubtCount])),
        ),
      if (_page.imageUrl case final url? when widget._isComparison)
        PopupMenuItem(value: () => unawaited(launchUrl(url)), child: Text(tr('Source'))),
    ],
  );

  Widget _toolbar(ThemeData theme) {
    final page = _page;
    final previous = IconButton(
      icon: const Icon(Icons.chevron_left),
      tooltip: tr('Previous folio'),
      visualDensity: VisualDensity.compact,
      onPressed: _pageIndex > 0 ? () => _goToFolio(_pageIndex - 1) : null,
    );
    final next = IconButton(
      icon: const Icon(Icons.chevron_right),
      tooltip: tr('Next folio'),
      visualDensity: VisualDensity.compact,
      onPressed: _pageIndex < widget.pages.length - 1 ? () => _goToFolio(_pageIndex + 1) : null,
    );
    final folio = Text(
      tr('Folio {0}', [page.folio]),
      style: theme.textTheme.titleSmall,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final folioChoice = widget.pages.length > 1
        ? Tooltip(
            message: tr('Select folio'),
            child: TextButton(onPressed: _selectFolio, child: folio),
          )
        : Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: folio);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: widget._isComparison ? 4 : 10, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant)),
      ),
      child: widget._isComparison
          ? Row(
              children: [
                if (widget.pages.length > 1) previous,
                Expanded(child: Center(child: folioChoice)),
                if (widget.pages.length > 1) next,
                _scanMenu(),
              ],
            )
          : Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (widget.pages.length > 1) previous,
                folioChoice,
                if (widget.pages.length > 1) next,
                if (widget.onExpand != null)
                  IconButton(
                    tooltip: widget.expanded ? tr('Exit full screen') : tr('Full screen'),
                    icon: Icon(widget.expanded ? Icons.fullscreen_exit : Icons.fullscreen),
                    onPressed: widget.onExpand,
                    visualDensity: VisualDensity.compact,
                  ),
                IconButton(
                  tooltip: tr('Compare folio scans'),
                  icon: const Icon(Icons.compare_outlined),
                  onPressed: _openComparison,
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  tooltip: tr('Zoom in'),
                  icon: const Icon(Icons.zoom_in),
                  onPressed: () => _zoom(1.5),
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  tooltip: tr('Zoom out'),
                  icon: const Icon(Icons.zoom_out),
                  onPressed: () => _zoom(1 / 1.5),
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  tooltip: tr('Fit page'),
                  icon: const Icon(Icons.fit_screen),
                  onPressed: () => _setPosition(_fit),
                  visualDensity: VisualDensity.compact,
                ),
                if (_magnifierRegion != null)
                  IconButton(
                    tooltip: tr('Line magnifier'),
                    icon: Icon(
                      _showMagnifier ? Icons.loupe : Icons.loupe_outlined,
                      color: _showMagnifier ? theme.colorScheme.primary : null,
                    ),
                    onPressed: () => setState(() => _showMagnifier = !_showMagnifier),
                    visualDensity: VisualDensity.compact,
                  ),
                _scanMenu(),
                if (page.imageUrl case final url?)
                  IconButton(
                    tooltip: tr('Source'),
                    icon: const Icon(Icons.open_in_new),
                    onPressed: () => launchUrl(url),
                    visualDensity: VisualDensity.compact,
                  ),
                if (page.lines.isNotEmpty)
                  FilterChip(
                    label: Text(tr('Lines')),
                    selected: _showLines,
                    visualDensity: VisualDensity.compact,
                    onSelected: (v) => setState(() => _showLines = v),
                  ),
                if (page.doubtCount > 0)
                  FilterChip(
                    label: Text(tr('Doubts ({0})', [page.doubtCount])),
                    selected: _showDoubts,
                    visualDensity: VisualDensity.compact,
                    onSelected: (v) => setState(() => _showDoubts = v),
                  ),
                if (widget.pages.any((p) => p.doubtCount > 0))
                  IconButton(
                    icon: Icon(
                      Icons.report_problem_outlined,
                      size: 20,
                      color: theme.colorScheme.error,
                    ),
                    tooltip: tr('Next doubt'),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _nextDoubt(_activePassage),
                  ),
                if (widget.onAttachImage != null)
                  IconButton(
                    icon: const Icon(Icons.add_photo_alternate_outlined, size: 20),
                    tooltip: tr('Choose scan image'),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => widget.onAttachImage!(page.folio),
                  ),
                if (widget.onClose != null)
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    tooltip: tr('Close'),
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onClose,
                  ),
              ],
            ),
    );
  }

  Widget _viewer(Shelf? shelf, ColorScheme colors) {
    final page = _page;
    return LayoutBuilder(
      builder: (_, constraints) {
        final viewport = constraints.biggest;
        final pageSize = _rotation.isOdd
            ? Size(page.height, page.width)
            : Size(page.width, page.height);
        final available = Size(
          math.max(0.0, viewport.width - 24),
          math.max(0.0, viewport.height - 24),
        );
        final fitted = !page.hasDimensions && page.lines.isEmpty
            ? available
            : applyBoxFit(BoxFit.contain, pageSize, available).destination;
        final imageBounds = Alignment.center.inscribe(fitted, Offset.zero & viewport);
        final layout = (viewport: viewport, image: imageBounds);
        if (_layout != layout) {
          final hadLayout = _layout != null;
          final position = _position;
          _layout = layout;
          if (hadLayout && position != _fit) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _layout == layout) _setPosition(position, notify: false);
            });
          }
        }
        return InteractiveViewer(
          transformationController: _transform,
          minScale: 0.6,
          maxScale: 8.0,
          boundaryMargin: const EdgeInsets.all(40),
          child: SizedBox.fromSize(
            size: viewport,
            child: Stack(
              children: [
                Positioned.fromRect(
                  rect: imageBounds,
                  child: RotatedBox(
                    quarterTurns: _rotation,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) => _handleTap(
                        details.localPosition,
                        _rotation.isOdd ? Size(fitted.height, fitted.width) : fitted,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          border: Border.all(color: colors.outlineVariant),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _scanImage(page, shelf),
                            CustomPaint(
                              painter: _FolioOverlayPainter(
                                page: page,
                                activePassage: _activePassage,
                                showLines: _showLines,
                                showDoubts: _showDoubts,
                                highlightRegion: widget.highlightRegion,
                                colors: colors,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _transcription(int passage, bool showEdition) {
    final pack = widget.pack;
    final edition = showEdition ? pack.layer(editionLayer) : null;
    if (edition == null) return pack.passageText(passage);
    final text = pack.layer('text')!, after = pack.layer('after')!;
    final result = StringBuffer(pack.lead(passage));
    for (var token = pack.start(passage); token < pack.end(passage); token++) {
      final form = edition.value(token);
      result
        ..write(form.isEmpty ? text.value(token) : form)
        ..write(after.value(token));
    }
    return result.toString().trimRight();
  }

  Widget _footer(BuildContext context, ThemeData theme, Shelf? shelf) {
    final colors = theme.colorScheme;
    final line = _activeLine;
    final hasPassage = _activePassage >= _page.firstPassage && _activePassage <= _page.lastPassage;
    final pack = widget.pack;
    final showEdition = _showEdition ?? shelf?.showEdition ?? false;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: hasPassage
          ? Row(
              children: [
                Flexible(
                  child: Text(
                    line?.ref ?? pack.refs[_activePassage],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(color: colors.tertiary),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: Text(
                    _transcription(_activePassage, showEdition),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                    style: readingStyle(context, pack.info.language, 14),
                  ),
                ),
                if (line?.confidence case final conf?) ...[
                  const SizedBox(width: 8),
                  Text(
                    '${(conf * 100).round()} %',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: line!.doubtful ? colors.error : colors.onSurfaceVariant,
                    ),
                  ),
                ],
                if (pack.hasLayer(editionLayer))
                  IconButton(
                    tooltip: tr(showEdition ? 'Diplomatic text' : 'Edition text'),
                    icon: Icon(showEdition ? Icons.history_edu_outlined : Icons.text_fields),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _showEdition = !showEdition),
                  ),
              ],
            )
          : Text(
              _page.image.isNotEmpty && _page.lines.isEmpty
                  ? tr('Scan image: {0}', [_page.image])
                  : tr('Select a line on the folio to jump to it'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
    );
  }

  Widget _lineMagnifier(ThemeData theme, Shelf? shelf) {
    final region = _magnifierRegion;
    if (!_showMagnifier || region == null) return const SizedBox.shrink();
    final page = _page;
    final colors = theme.colorScheme;
    final rotated = _rotation.isOdd;
    final rotWidth = rotated ? page.height : page.width;
    final rotHeight = rotated ? page.width : page.height;
    final center = switch (_rotation) {
      1 => Offset(page.height - region.center.dy, region.center.dx),
      2 => Offset(page.width - region.center.dx, page.height - region.center.dy),
      3 => Offset(region.center.dy, page.width - region.center.dx),
      _ => region.center,
    };
    final lineRef = _activeLine?.ref ?? '';

    return Container(
      key: const ValueKey('folio-line-magnifier'),
      height: 88,
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: LayoutBuilder(
        builder: (_, constraints) {
          final vw = constraints.maxWidth;
          final vh = constraints.maxHeight;
          final dx = vw / 2 - center.dx;
          final dy = vh / 2 - center.dy;
          return ClipRect(
            child: Stack(
              children: [
                Positioned.fill(
                  child: OverflowBox(
                    alignment: Alignment.topLeft,
                    minWidth: rotWidth,
                    maxWidth: rotWidth,
                    minHeight: rotHeight,
                    maxHeight: rotHeight,
                    child: Transform.translate(
                      offset: Offset(dx, dy),
                      child: RotatedBox(
                        quarterTurns: _rotation,
                        child: SizedBox(
                          width: page.width,
                          height: page.height,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              _scanImage(page, shelf),
                              CustomPaint(
                                painter: _FolioOverlayPainter(
                                  page: page,
                                  activePassage: _activePassage,
                                  showLines: false,
                                  showDoubts: _showDoubts,
                                  highlightRegion: widget.highlightRegion,
                                  colors: colors,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 8,
                  top: 6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surface.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Text(
                        lineRef.isEmpty ? '1:1' : '1:1 · $lineRef',
                        style: theme.textTheme.labelSmall?.copyWith(color: colors.primary),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 4,
                  top: 2,
                  child: IconButton(
                    icon: const Icon(Icons.close, size: 16),
                    tooltip: tr('Close'),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _showMagnifier = false),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    final theme = Theme.of(context);
    final shelf = ShelfScope.maybeOf(context);
    if (widget.pages.isEmpty) return Center(child: Text(tr('No folio scans available')));
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerLowest,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _toolbar(theme),
          Expanded(child: _viewer(shelf, theme.colorScheme)),
          _lineMagnifier(theme, shelf),
          _footer(context, theme, shelf),
        ],
      ),
    );
  }
}

class _SchematicBackground extends StatelessWidget {
  const _SchematicBackground({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(6),
    child: Text(
      label.isEmpty ? tr('Scan unavailable') : '${tr('Scan unavailable')} · $label',
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.labelSmall,
    ),
  );
}

class _FolioOverlayPainter extends CustomPainter {
  const _FolioOverlayPainter({
    required this.page,
    required this.activePassage,
    required this.showLines,
    required this.showDoubts,
    this.highlightRegion,
    required this.colors,
  });

  final FolioPage page;
  final int activePassage;
  final bool showLines;
  final bool showDoubts;
  final Rect? highlightRegion;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final sx = size.width / page.width;
    final sy = size.height / page.height;

    Offset scale(Offset p) => Offset(p.dx * sx, p.dy * sy);
    Rect scaleRect(Rect r) => Rect.fromLTWH(r.left * sx, r.top * sy, r.width * sx, r.height * sy);

    Path? pathFor(FolioLine line) {
      if (line.polygon.length >= 3) {
        final p = Path()..moveTo(line.polygon.first.dx * sx, line.polygon.first.dy * sy);
        for (final pt in line.polygon.skip(1)) {
          p.lineTo(pt.dx * sx, pt.dy * sy);
        }
        return p..close();
      }
      if (line.bounds case final r?) return Path()..addRect(scaleRect(r));
      return null;
    }

    if (highlightRegion case final region?) {
      final scaled = scaleRect(region);
      canvas
        ..drawRect(
          scaled,
          Paint()
            ..color = colors.tertiary.withValues(alpha: 0.22)
            ..style = PaintingStyle.fill,
        )
        ..drawRect(
          scaled,
          Paint()
            ..color = colors.tertiary
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
    }

    if (showLines) {
      final marginPaint = Paint()
        ..color = colors.secondary.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      for (final margin in page.margins) {
        if (margin.bbox case final r?) canvas.drawRect(scaleRect(r), marginPaint);
      }
    }

    final activeFillPaint = Paint()
      ..color = colors.primary.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;
    final activeStrokePaint = Paint()
      ..color = colors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final doubtFillPaint = showDoubts
        ? (Paint()
            ..color = colors.errorContainer.withValues(alpha: 0.45)
            ..style = PaintingStyle.fill)
        : null;
    final doubtStrokePaint = showDoubts
        ? (Paint()
            ..color = colors.error.withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5)
        : null;
    final doubtBaselinePaint = showDoubts
        ? (Paint()
            ..color = colors.error.withValues(alpha: 0.8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0)
        : null;
    final lineStrokePaint = showLines
        ? (Paint()
            ..color = colors.outline.withValues(alpha: 0.4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0)
        : null;
    final lineBaselinePaint = showLines
        ? (Paint()
            ..color = colors.tertiary.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0)
        : null;

    for (final line in page.lines) {
      final isActive = line.passage == activePassage;
      final isDoubt = showDoubts && line.doubtful;
      if (!isActive && !isDoubt && !showLines) continue;
      final path = pathFor(line);
      if (path != null) {
        if (isActive) {
          canvas
            ..drawPath(path, activeFillPaint)
            ..drawPath(path, activeStrokePaint);
        } else if (isDoubt) {
          canvas
            ..drawPath(path, doubtFillPaint!)
            ..drawPath(path, doubtStrokePaint!);
        } else if (showLines) {
          canvas.drawPath(path, lineStrokePaint!);
        }
      }
      if (line.baseline.length >= 2 && (isActive || showLines)) {
        final bp = Path()..moveTo(line.baseline.first.dx * sx, line.baseline.first.dy * sy);
        for (final pt in line.baseline.skip(1)) {
          final s = scale(pt);
          bp.lineTo(s.dx, s.dy);
        }
        canvas.drawPath(
          bp,
          isActive
              ? activeStrokePaint
              : isDoubt
              ? doubtBaselinePaint!
              : lineBaselinePaint!,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_FolioOverlayPainter old) =>
      old.page != page ||
      old.activePassage != activePassage ||
      old.showLines != showLines ||
      old.showDoubts != showDoubts ||
      old.highlightRegion != highlightRegion ||
      old.colors != colors;
}

Rect? _parseRect(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final parts = raw.split(',');
  if (parts.length != 4) return null;
  final x = double.tryParse(parts[0]);
  final y = double.tryParse(parts[1]);
  final w = double.tryParse(parts[2]);
  final h = double.tryParse(parts[3]);
  if (x == null ||
      y == null ||
      w == null ||
      h == null ||
      !x.isFinite ||
      !y.isFinite ||
      !w.isFinite ||
      !h.isFinite ||
      w <= 0 ||
      h <= 0) {
    return null;
  }
  return Rect.fromLTWH(x, y, w, h);
}

List<Offset> _parseOffsets(String? raw) {
  if (raw == null || raw.trim().isEmpty) return const [];
  final out = <Offset>[];
  for (final pair in raw.trim().split(_whitespace)) {
    final parts = pair.split(',');
    if (parts.length != 2) continue;
    final x = double.tryParse(parts[0]), y = double.tryParse(parts[1]);
    if (x != null && y != null && x.isFinite && y.isFinite) out.add(Offset(x, y));
  }
  return out;
}

Rect? _boundsOf(List<Offset> points) {
  if (points.isEmpty) return null;
  var minX = points.first.dx, maxX = points.first.dx;
  var minY = points.first.dy, maxY = points.first.dy;
  for (final p in points.skip(1)) {
    if (p.dx < minX) minX = p.dx;
    if (p.dx > maxX) maxX = p.dx;
    if (p.dy < minY) minY = p.dy;
    if (p.dy > maxY) maxY = p.dy;
  }
  return Rect.fromLTRB(minX, minY, maxX, maxY);
}

bool _pointInPolygon(Offset point, List<Offset> polygon) {
  var inside = false;
  for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    final xi = polygon[i].dx, yi = polygon[i].dy;
    final xj = polygon[j].dx, yj = polygon[j].dy;
    final intersects =
        ((yi > point.dy) != (yj > point.dy)) &&
        (point.dx < (xj - xi) * (point.dy - yi) / (yj - yi) + xi);
    if (intersects) inside = !inside;
  }
  return inside;
}
