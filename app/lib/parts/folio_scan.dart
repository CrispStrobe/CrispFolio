import 'dart:math' as math;
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import 'package:url_launcher/url_launcher.dart' show launchUrl;

import '../theme.dart';
import '../words/words.dart';

/// One transcribed manuscript line with its pixel geometry on a folio scan.
class FolioLine {
  const FolioLine({
    required this.passage,
    required this.ref,
    required this.region,
    required this.bbox,
    required this.polygon,
    required this.baseline,
    this.confidence,
    this.doubtful = false,
    this.doubtReason,
  });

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
  Rect? get bounds => bbox ?? _boundsOf(polygon) ?? _boundsOf(baseline);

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
  const FolioPage({
    required this.folio,
    required this.image,
    required this.width,
    required this.height,
    required this.firstPassage,
    required this.lastPassage,
    required this.lines,
    required this.margins,
  });

  final String folio;
  final String image;
  final double width;
  final double height;
  final int firstPassage;
  final int lastPassage;
  final List<FolioLine> lines;
  final List<FolioMargin> margins;

  int get doubtCount => lines.where((l) => l.doubtful).length;

  /// Network URL if [image] is an HTTP(S) URI (such as an IIIF image request).
  Uri? get imageUrl {
    final trimmed = image.trim();
    if (!trimmed.startsWith('https://') && !trimmed.startsWith('http://')) return null;
    return Uri.tryParse(trimmed);
  }
}

/// Whether [pack] contains manuscript line coordinates suitable for [FolioScanView].
bool hasFolioGeometry(Pack pack) => folioPagesOf(pack).isNotEmpty;

/// Extracts folio geometry from [pack]'s `page`, `line`, `doubt`, and marginal `note` annotations.
List<FolioPage> folioPagesOf(Pack pack) {
  if (pack.passageCount == 0) return const [];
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
          (ann.data['image'] ?? '').isNotEmpty &&
          (int.tryParse(ann.data['width'] ?? '') ?? 0) > 0 &&
          (int.tryParse(ann.data['height'] ?? '') ?? 0) > 0)
        i,
  }.toList()..sort();
  final pages = <FolioPage>[];
  for (final key in pageKeys) {
    final lines = linesByPage[key] ?? const <FolioLine>[];
    if (lines.isNotEmpty) lines.sort((a, b) => a.passage.compareTo(b.passage));
    final margins = marginsByPage[key] ?? const <FolioMargin>[];
    final ann = key >= 0 && key < pageAnns.length ? pageAnns[key] : null;
    final parsedWidth = double.tryParse(ann?.data['width'] ?? '');
    final parsedHeight = double.tryParse(ann?.data['height'] ?? '');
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
    final width = (parsedWidth != null && parsedWidth > 0)
        ? parsedWidth
        : math.max(maxX * 1.08, 100.0);
    final height = (parsedHeight != null && parsedHeight > 0)
        ? parsedHeight
        : math.max(maxY * 1.08, 100.0);
    final folio = ann?.data['n'] ?? lines.firstOrNull?.ref.split('.').first ?? '${key + 1}';
    final last = key + 1 < pageAnns.length ? pageAnns[key + 1].start : pack.tokenCount;
    pages.add(
      FolioPage(
        folio: folio,
        image: ann?.data['image'] ?? '',
        width: width,
        height: height,
        firstPassage: lines.firstOrNull?.passage ?? pack.passageOf(ann!.start),
        lastPassage:
            lines.lastOrNull?.passage ?? pack.passageOf((last - 1).clamp(0, pack.tokenCount - 1)),
        lines: lines,
        margins: margins,
      ),
    );
  }
  return pages;
}

/// Returns the index in [pages] containing [passage], or the nearest preceding folio.
int folioIndexForPassage(List<FolioPage> pages, int passage) {
  if (pages.isEmpty) return 0;
  for (var i = 0; i < pages.length; i++) {
    if (passage >= pages[i].firstPassage && passage <= pages[i].lastPassage) return i;
  }
  var best = 0;
  for (var i = 0; i < pages.length; i++) {
    if (pages[i].firstPassage <= passage) best = i;
  }
  return best;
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
    this.onClose,
    this.onExpand,
    this.expanded = false,
    this.imageProviderBuilder,
  });

  final Pack pack;
  final List<FolioPage> pages;
  final int currentPassage;
  final int? selectedPassage;
  final void Function(int passage) onSelectPassage;
  final Map<String, Uint8List> localImages;
  final Future<void> Function(String folio)? onAttachImage;
  final VoidCallback? onClose, onExpand;
  final bool expanded;

  /// Optional override for resolving a folio's [ImageProvider] (used in tests).
  final ImageProvider? Function(FolioPage page, Uint8List? localBytes)? imageProviderBuilder;

  @override
  State<FolioScanView> createState() => _FolioScanViewState();
}

class _FolioScanViewState extends State<FolioScanView> {
  final _transform = TransformationController();
  final _viewport = GlobalKey();

  void _zoom(double factor) {
    final center = _viewport.currentContext!.size!.center(Offset.zero);
    final old = _transform.value.getMaxScaleOnAxis();
    final ratio = (old * factor).clamp(1.0, 8.0) / old;
    _transform.value = Matrix4.identity()
      ..translateByDouble(center.dx * (1 - ratio), center.dy * (1 - ratio), 0, 1)
      ..scaleByDouble(ratio, ratio, 1, 1)
      ..multiply(_transform.value);
  }

  bool _showLines = true;
  bool _showDoubts = true;
  late int _pageIndex = folioIndexForPassage(
    widget.pages,
    widget.selectedPassage ?? widget.currentPassage,
  );

  @override
  void didUpdateWidget(FolioScanView old) {
    super.didUpdateWidget(old);
    final oldTarget = old.selectedPassage ?? old.currentPassage;
    final newTarget = widget.selectedPassage ?? widget.currentPassage;
    if (old.pages != widget.pages || oldTarget != newTarget) {
      final next = folioIndexForPassage(widget.pages, newTarget);
      if (next != _pageIndex) {
        _pageIndex = next;
        _transform.value = Matrix4.identity();
      }
    }
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  FolioPage get _page => widget.pages[_pageIndex.clamp(0, widget.pages.length - 1)];

  void _step(int delta) {
    final next = (_pageIndex + delta).clamp(0, widget.pages.length - 1);
    if (next == _pageIndex) return;
    setState(() {
      _pageIndex = next;
      _transform.value = Matrix4.identity();
    });
    widget.onSelectPassage(widget.pages[next].firstPassage);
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
        _transform.value = Matrix4.identity();
      });
    }
    widget.onSelectPassage(target.line.passage);
  }

  ImageProvider? _resolveImage(FolioPage page) {
    final local = widget.localImages[page.folio];
    if (widget.imageProviderBuilder != null) {
      return widget.imageProviderBuilder!(page, local);
    }
    if (local != null) return MemoryImage(local);
    if (page.imageUrl case final url?) return NetworkImage(url.toString());
    return null;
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

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final page = _page;
    final activePassage = widget.selectedPassage ?? widget.currentPassage;
    final activeLine = page.lines.where((l) => l.passage == activePassage).firstOrNull;
    final hasAnyDoubts = widget.pages.any((p) => p.doubtCount > 0);
    final image = _resolveImage(page);

    return ColoredBox(
      color: colors.surfaceContainerLowest,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(bottom: BorderSide(color: theme.dividerTheme.color!)),
            ),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (widget.pages.length > 1) ...[
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    tooltip: tr('Previous folio'),
                    visualDensity: VisualDensity.compact,
                    onPressed: _pageIndex > 0 ? () => _step(-1) : null,
                  ),
                  Text(tr('Folio {0}', [page.folio]), style: theme.textTheme.titleSmall),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    tooltip: tr('Next folio'),
                    visualDensity: VisualDensity.compact,
                    onPressed: _pageIndex < widget.pages.length - 1 ? () => _step(1) : null,
                  ),
                ] else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(tr('Folio {0}', [page.folio]), style: theme.textTheme.titleSmall),
                  ),
                if (widget.onExpand != null)
                  IconButton(
                    tooltip: widget.expanded ? tr('Exit full screen') : tr('Full screen'),
                    icon: Icon(widget.expanded ? Icons.fullscreen_exit : Icons.fullscreen),
                    onPressed: widget.onExpand,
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
                  onPressed: () => _transform.value = Matrix4.identity(),
                  visualDensity: VisualDensity.compact,
                ),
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
                if (hasAnyDoubts)
                  IconButton(
                    icon: Icon(Icons.report_problem_outlined, size: 20, color: colors.error),
                    tooltip: tr('Next doubt'),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _nextDoubt(activePassage),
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
          ),
          Expanded(
            child: InteractiveViewer(
              key: _viewport,
              transformationController: _transform,
              minScale: 0.6,
              maxScale: 8.0,
              boundaryMargin: const EdgeInsets.all(40),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: AspectRatio(
                    aspectRatio: page.width / page.height,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final size = Size(constraints.maxWidth, constraints.maxHeight);
                        return GestureDetector(
                          onTapUp: (d) => _handleTap(d.localPosition, size),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.surface,
                              border: Border.all(color: colors.outlineVariant),
                              boxShadow: [
                                BoxShadow(
                                  color: colors.shadow.withValues(alpha: 0.08),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (image != null)
                                  Image(
                                    image: image,
                                    fit: BoxFit.fill,
                                    errorBuilder: (_, _, _) =>
                                        _SchematicBackground(label: page.image, theme: theme),
                                  )
                                else
                                  _SchematicBackground(label: page.image, theme: theme),
                                CustomPaint(
                                  painter: _FolioOverlayPainter(
                                    page: page,
                                    activePassage: activePassage,
                                    showLines: _showLines,
                                    showDoubts: _showDoubts,
                                    colors: colors,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(top: BorderSide(color: theme.dividerTheme.color!)),
            ),
            child: activeLine != null
                ? Row(
                    children: [
                      Text(
                        activeLine.ref,
                        style: theme.textTheme.labelMedium?.copyWith(color: colors.tertiary),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.pack.passageText(activeLine.passage),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: readingStyle(context, widget.pack.info.language, 14),
                        ),
                      ),
                      if (activeLine.confidence case final conf?) ...[
                        const SizedBox(width: 8),
                        Text(
                          '${(conf * 100).round()} %',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: activeLine.doubtful ? colors.error : colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  )
                : Text(
                    (image == null || page.lines.isEmpty) && page.image.isNotEmpty
                        ? tr('Scan image: {0}', [page.image])
                        : tr('Select a line on the folio to jump to it'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SchematicBackground extends StatelessWidget {
  const _SchematicBackground({required this.label, required this.theme});

  final String label;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topRight,
    child: Padding(
      padding: const EdgeInsets.all(6),
      child: label.isEmpty
          ? const SizedBox.shrink()
          : Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.65),
              ),
            ),
    ),
  );
}

class _FolioOverlayPainter extends CustomPainter {
  const _FolioOverlayPainter({
    required this.page,
    required this.activePassage,
    required this.showLines,
    required this.showDoubts,
    required this.colors,
  });

  final FolioPage page;
  final int activePassage;
  final bool showLines;
  final bool showDoubts;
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

    if (showLines) {
      final marginPaint = Paint()
        ..color = colors.secondary.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      for (final margin in page.margins) {
        if (margin.bbox case final r?) canvas.drawRect(scaleRect(r), marginPaint);
      }
    }

    for (final line in page.lines) {
      final isActive = line.passage == activePassage;
      final isDoubt = showDoubts && line.doubtful;
      if (!isActive && !isDoubt && !showLines) continue;
      final path = pathFor(line);
      if (path != null) {
        if (isActive) {
          canvas.drawPath(
            path,
            Paint()
              ..color = colors.primary.withValues(alpha: 0.22)
              ..style = PaintingStyle.fill,
          );
          canvas.drawPath(
            path,
            Paint()
              ..color = colors.primary
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.0,
          );
        } else if (isDoubt) {
          canvas.drawPath(
            path,
            Paint()
              ..color = colors.errorContainer.withValues(alpha: 0.45)
              ..style = PaintingStyle.fill,
          );
          canvas.drawPath(
            path,
            Paint()
              ..color = colors.error.withValues(alpha: 0.85)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5,
          );
        } else if (showLines) {
          canvas.drawPath(
            path,
            Paint()
              ..color = colors.outline.withValues(alpha: 0.4)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0,
          );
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
          Paint()
            ..color = isActive
                ? colors.primary
                : isDoubt
                ? colors.error.withValues(alpha: 0.8)
                : colors.tertiary.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = isActive ? 2.0 : 1.0,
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
  if (x == null || y == null || w == null || h == null || w <= 0 || h <= 0) return null;
  return Rect.fromLTWH(x, y, w, h);
}

List<Offset> _parseOffsets(String? raw) {
  if (raw == null || raw.trim().isEmpty) return const [];
  final out = <Offset>[];
  for (final pair in raw.trim().split(RegExp(r'\s+'))) {
    final parts = pair.split(',');
    if (parts.length != 2) continue;
    final x = double.tryParse(parts[0]), y = double.tryParse(parts[1]);
    if (x != null && y != null) out.add(Offset(x, y));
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
