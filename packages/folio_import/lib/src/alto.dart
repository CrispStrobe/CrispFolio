import 'dart:math' as math;

import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tokenise.dart';

/// A pixel point on a manuscript page scan.
typedef Point = ({int x, int y});

/// Axis-aligned bounding box in pixel coordinates.
typedef Box = ({int x, int y, int width, int height});

/// One transcribed line on a manuscript folio.
class ManuscriptLine {
  ManuscriptLine({
    required this.id,
    required this.text,
    this.baseline = const [],
    this.polygon = const [],
    this.box,
    this.confidence,
    this.joinBefore,
    this.joinAfter,
  });

  final String id;

  /// Diplomatic transcription as given by the source, never normalised.
  final String text;
  final List<Point> baseline;
  final List<Point> polygon;
  final Box? box;

  /// Mean recognition confidence in `[0, 1]`, or null if the file gives none.
  final double? confidence;

  /// ALTO word substitutions at the first and last string of this line.
  final String? joinBefore, joinAfter;
}

/// One text region on a folio (main column, marginalia, running title, etc.).
class ManuscriptRegion {
  ManuscriptRegion({required this.id, required this.type, required this.lines, this.box});

  final String id;
  final String type;
  final List<ManuscriptLine> lines;
  final Box? box;

  /// Whether this region stands outside the main text flow (marginal gloss,
  /// running title, folio number, catchword or footnote).
  bool get isMarginal {
    final t = type.toLowerCase();
    return t.contains('margin') ||
        t.contains('gloss') ||
        t.contains('running') ||
        t.contains('header') ||
        t.contains('footer') ||
        t.contains('numbering') ||
        t.contains('page-number') ||
        t.contains('catch') ||
        t.contains('quire') ||
        t.contains('signature') ||
        t.contains('footnote') ||
        t.contains('stamp') ||
        t.contains('decoration');
  }
}

/// One folio (page) read from ALTO or PAGE XML.
class ManuscriptPage {
  ManuscriptPage({
    required this.folio,
    required this.regions,
    this.image = '',
    this.width,
    this.height,
    this.metadata = const {},
  });

  final String folio;
  final String image;
  final int? width, height;
  final List<ManuscriptRegion> regions;
  final Map<String, String> metadata;
}

/// Whether [source] looks like ALTO XML.
bool isAltoXml(String source) => RegExp(r'<(?:\w+:)?alto[\s>]').hasMatch(source);

/// Whether [source] looks like PAGE XML (`PcGts`).
bool isPageXml(String source) => RegExp(r'<(?:\w+:)?PcGts[\s>]').hasMatch(source);

/// Extracts bibliographic and provenance facts (`title`, `edition`, `licence`,
/// `source`) from an ALTO or PAGE XML file.
Map<String, String> describeManuscriptXml(String source) {
  final XmlDocument doc;
  try {
    doc = XmlDocument.parse(source);
  } on XmlException {
    return const {};
  }
  final root = doc.rootElement;
  if (root.localName == 'alto') {
    final fileName = _firstText(root, 'fileName');
    final software = _firstText(root, 'softwareName');
    final version = _firstText(root, 'softwareVersion');
    final edition = [?software, ?version].join(' ').trim();
    return {
      if (fileName != null) 'title': _stem(fileName),
      if (edition.isNotEmpty) 'edition': edition,
    };
  }
  if (root.localName == 'PcGts') {
    final page = _first(root, 'Page');
    final fileName = page?.getAttribute('imageFilename')?.trim();
    final creator = _firstText(root, 'Creator');
    final comments = _firstText(root, 'Comments');
    return {
      if (fileName != null && fileName.isNotEmpty) 'title': _stem(fileName),
      'edition': ?creator,
      'licence': ?comments,
    };
  }
  return const {};
}

/// Where ALTO puts what stands around the text.
const _margins = {'TopMargin', 'LeftMargin', 'RightMargin', 'BottomMargin'};

/// Parses an ALTO v2/v3/v4 XML document into one or more [ManuscriptPage]s.
List<ManuscriptPage> parseAltoPages(String source, {String? folio}) {
  final doc = _parseXml(source, 'ALTO XML');
  final root = doc.rootElement;
  if (root.localName != 'alto') {
    throw FormatException('Expected <alto> root, found <${root.localName}>');
  }

  final tags = <String, String>{}, images = <String, String>{};
  for (final e in root.descendantElements) {
    if (e.localName == 'OtherTag') {
      final id = e.getAttribute('ID'), label = e.getAttribute('LABEL');
      if (id == null || label == null || label.isEmpty) continue;
      if (e.getAttribute('TYPE') == 'CrispFolioImage') {
        images[id] = label;
      } else {
        tags[id] = label;
      }
    }
  }

  final fileName = _firstText(root, 'fileName') ?? '';
  final software = _firstText(root, 'softwareName');
  final version = _firstText(root, 'softwareVersion');
  final meta = <String, String>{
    'software': ?software,
    'softwareVersion': ?version,
    if (fileName.isNotEmpty) 'image': fileName,
  };

  final pageElements = [
    for (final e in root.descendantElements)
      if (e.localName == 'Page') e,
  ];
  if (pageElements.isEmpty) {
    throw const FormatException('No <Page> element in ALTO XML');
  }

  final pages = <ManuscriptPage>[], folios = <String>{};
  // The name of a file with several pages is that of the book.
  final named = pageElements.length == 1 ? _folioFromFilename(fileName) : null;
  for (var idx = 0; idx < pageElements.length; idx++) {
    final page = pageElements[idx];
    final printed = page.getAttribute('PRINTED_IMG_NR')?.trim();
    final physical = page.getAttribute('PHYSICAL_IMG_NR')?.trim();
    final wanted =
        folio ??
        (printed != null && printed.isNotEmpty ? printed : null) ??
        named ??
        (physical != null && physical.isNotEmpty ? physical : '${idx + 1}');
    var pageFolio = wanted;
    for (var n = 2; !folios.add(pageFolio); n++) {
      pageFolio = '$wanted-$n';
    }

    final regions = <ManuscriptRegion>[];
    var pageImage = fileName;
    var regionIndex = 0;
    for (final block in page.descendantElements) {
      if (block.localName != 'TextBlock') continue;
      regionIndex++;
      final regionId = block.getAttribute('ID') ?? 'b$regionIndex';
      final tagRefs = (block.getAttribute('TAGREFS') ?? '').split(RegExp(r'\s+'));
      for (final tag in tagRefs) {
        pageImage = images[tag] ?? pageImage;
      }
      final regionType =
          tagRefs.map((t) => tags[t]).whereType<String>().firstOrNull ??
          block.ancestorElements.map((e) => e.localName).where(_margins.contains).firstOrNull ??
          'MainZone';
      final lines = <ManuscriptLine>[];
      var lineIndex = 0;
      for (final child in block.childElements) {
        if (child.localName != 'TextLine') continue;
        lineIndex++;
        final buf = StringBuffer();
        var polygon = const <Point>[];
        final confs = <double>[];
        // Some programs leave out the spaces, and then in the whole line.
        final strings = child.childElements.where((e) => e.localName == 'String');
        String? substitution(XmlElement? element, String type) =>
            element?.getAttribute('SUBS_TYPE') == type
            ? element?.getAttribute('SUBS_CONTENT')
            : null;
        final spaced = child.childElements.any((e) => e.localName == 'SP');
        for (final sub in child.childElements) {
          switch (sub.localName) {
            case 'String':
              if (!spaced && buf.isNotEmpty) buf.write(' ');
              buf.write(sub.getAttribute('CONTENT') ?? '');
              final wc = double.tryParse(sub.getAttribute('WC') ?? '');
              if (wc != null && wc >= 0 && wc <= 1) confs.add(wc);
            case 'SP':
              buf.write(' ');
            case 'HYP':
              buf.write(sub.getAttribute('CONTENT') ?? '-');
            case 'Shape':
              final poly = sub.childElements.where((e) => e.localName == 'Polygon').firstOrNull;
              if (poly != null) polygon = _parsePoints(poly.getAttribute('POINTS'));
          }
        }
        final baseline = _parsePoints(child.getAttribute('BASELINE'));
        final box = _boxFromAttrs(child) ?? _boxFromPoints(polygon.isNotEmpty ? polygon : baseline);
        final meanConf = confs.isEmpty ? null : confs.reduce((a, b) => a + b) / confs.length;
        lines.add(
          ManuscriptLine(
            id: child.getAttribute('ID') ?? '${regionId}_l$lineIndex',
            text: buf.toString().trim(),
            joinBefore: substitution(strings.firstOrNull, 'HypPart2'),
            joinAfter: substitution(strings.lastOrNull, 'HypPart1'),
            baseline: baseline,
            polygon: polygon,
            box: box,
            confidence: meanConf,
          ),
        );
      }
      if (lines.isNotEmpty) {
        regions.add(
          ManuscriptRegion(
            id: regionId,
            type: regionType,
            lines: lines,
            box: _boxFromAttrs(block) ?? _boxFromLines(lines),
          ),
        );
      }
    }
    pages.add(
      ManuscriptPage(
        folio: pageFolio,
        image: pageImage,
        width: _intAttr(page, 'WIDTH'),
        height: _intAttr(page, 'HEIGHT'),
        regions: regions,
        metadata: {...meta, if (pageImage.isNotEmpty) 'image': pageImage},
      ),
    );
  }
  return pages;
}

/// Parses a PRImA PAGE XML (`PcGts`) document into a [ManuscriptPage].
ManuscriptPage parsePageXml(String source, {String? folio}) {
  final doc = _parseXml(source, 'PAGE XML');
  final root = doc.rootElement;
  if (root.localName != 'PcGts') {
    throw FormatException('Expected <PcGts> root, found <${root.localName}>');
  }
  final page = _first(root, 'Page');
  if (page == null) throw const FormatException('No <Page> element in PAGE XML');

  final fileName = page.getAttribute('imageFilename')?.trim() ?? '';
  final creator = _firstText(root, 'Creator');
  final meta = <String, String>{'creator': ?creator, if (fileName.isNotEmpty) 'image': fileName};

  final order = _readingOrder(page);
  int? place(XmlElement e) =>
      order[e.getAttribute('id')] ??
      e.ancestorElements.map((a) => order[a.getAttribute('id')]).nonNulls.firstOrNull;
  final rawRegions = [
    for (final e in page.descendantElements)
      if ((e.localName == 'TextRegion' || e.localName == 'TableRegion') &&
          !e.ancestorElements.any((a) => a.localName == 'TableRegion'))
        e,
  ].indexed.toList();
  rawRegions.sort((a, b) {
    // Regions that the order leaves out come last, as they stand in the file.
    final byOrder = (place(a.$2) ?? 1 << 30).compareTo(place(b.$2) ?? 1 << 30);
    return byOrder != 0 ? byOrder : a.$1.compareTo(b.$1);
  });

  final regions = <ManuscriptRegion>[];
  for (final (rIdx, (_, r)) in rawRegions.indexed) {
    final regionId = r.getAttribute('id') ?? 'r${rIdx + 1}';
    var regionType = r.getAttribute('type')?.trim() ?? '';
    if (regionType.isEmpty) {
      final custom = r.getAttribute('custom') ?? '';
      regionType =
          RegExp(r'structure\s*\{(?:[^}]*[;\s])?type:\s*([^;}\s]+)').firstMatch(custom)?[1] ??
          'MainZone';
    }
    final regionCoords = r.childElements.where((e) => e.localName == 'Coords').firstOrNull;
    final lines = r.localName == 'TableRegion'
        ? [for (final (i, cell) in _cells(r).indexed) ..._pageLines(cell, '${regionId}_c${i + 1}')]
        : _pageLines(r, regionId);
    if (lines.isNotEmpty) {
      regions.add(
        ManuscriptRegion(
          id: regionId,
          type: regionType,
          lines: lines,
          box:
              _boxFromPoints(_parsePoints(regionCoords?.getAttribute('points'))) ??
              _boxFromLines(lines),
        ),
      );
    }
  }

  return ManuscriptPage(
    folio: folio ?? _folioFromFilename(fileName) ?? '1r',
    image: fileName,
    width: _intAttr(page, 'imageWidth'),
    height: _intAttr(page, 'imageHeight'),
    regions: regions,
    metadata: meta,
  );
}

bool _isRegion(XmlElement e) => e.localName == 'TextRegion' || e.localName == 'TableCell';

/// The place of each region in the reading order. Groups may stand in groups
/// and count from 0 again. Regions in a group without order share a place.
Map<String, int> _readingOrder(XmlElement page) {
  final places = <String, int>{};
  void read(XmlElement group) {
    int? index(XmlElement e) => int.tryParse(e.getAttribute('index') ?? '');
    final parts = group.childElements.indexed.toList()
      ..sort((a, b) {
        final byIndex = (index(a.$2) ?? 0).compareTo(index(b.$2) ?? 0);
        return byIndex != 0 ? byIndex : a.$1.compareTo(b.$1);
      });
    final place = places.length;
    for (final (_, part) in parts) {
      if (part.getAttribute('regionRef') case final ref?) {
        places.putIfAbsent(ref, () => index(part) == null ? place : places.length);
      }
      read(part);
    }
  }

  page.childElements.where((e) => e.localName == 'ReadingOrder').forEach(read);
  return places;
}

/// The cells of a table row by row, or as they stand in the file if it does
/// not count them.
List<XmlElement> _cells(XmlElement table) {
  int at(XmlElement cell, String name) => int.tryParse(cell.getAttribute(name) ?? '') ?? 0;
  final cells = table.descendantElements.where(_isRegion).indexed.toList()
    ..sort((a, b) {
      for (final name in const ['row', 'col']) {
        final order = at(a.$2, name).compareTo(at(b.$2, name));
        if (order != 0) return order;
      }
      return a.$1.compareTo(b.$1);
    });
  return [for (final (_, cell) in cells) cell];
}

/// The lines that stand directly in [region]. If it has only a text of its own,
/// these are the lines of that text, without a place on the page.
List<ManuscriptLine> _pageLines(XmlElement region, String regionId) {
  final lines = <ManuscriptLine>[];
  for (final child in region.childElements) {
    if (child.localName != 'TextLine') continue;
    var polygon = const <Point>[], baseline = const <Point>[];
    final words = <String>[];
    for (final sub in child.childElements) {
      switch (sub.localName) {
        case 'Coords':
          polygon = _parsePoints(sub.getAttribute('points'));
        case 'Baseline':
          baseline = _parsePoints(sub.getAttribute('points'));
        case 'Word':
          if (_bestReading(sub) case (final text, _)) words.add(text);
      }
    }
    final (text, confidence) = _bestReading(child) ?? (words.join(' '), null);
    lines.add(
      ManuscriptLine(
        id: child.getAttribute('id') ?? '${regionId}_l${lines.length + 1}',
        text: text,
        baseline: baseline,
        polygon: polygon,
        box: _boxFromPoints(polygon.isNotEmpty ? polygon : baseline),
        confidence: confidence,
      ),
    );
  }
  if (lines.any((l) => l.text.isNotEmpty) || region.descendantElements.any(_isRegion)) return lines;
  final (text, confidence) = _bestReading(region) ?? ('', null);
  if (text.isEmpty) return lines;
  return [
    for (final (i, line) in text.split(RegExp(r'\s*\n\s*')).indexed)
      ManuscriptLine(id: '${regionId}_t${i + 1}', text: line, confidence: confidence),
  ];
}

/// What [element] itself reads. A file can give several readings, the best one
/// with the lowest index.
(String, double?)? _bestReading(XmlElement element) {
  (String, double?)? best;
  var bestIndex = 0;
  for (final e in element.childElements) {
    if (e.localName != 'TextEquiv') continue;
    final text = e.childElements.where((c) => c.localName == 'Unicode').firstOrNull;
    final reading = text?.innerText.trim() ?? '';
    final index = int.tryParse(e.getAttribute('index') ?? '') ?? 0;
    if (reading.isEmpty || best != null && index >= bestIndex) continue;
    final conf = double.tryParse(e.getAttribute('conf') ?? '');
    best = (reading, conf != null && conf >= 0 && conf <= 1 ? conf : null);
    bestIndex = index;
  }
  return best;
}

/// Imports an ALTO XML transcription into a diplomatic CrispFolio pack.
ImportResult importAlto(
  String source,
  PackInfo info, {
  String? folio,
  double doubtThreshold = 0.80,
}) => importManuscriptPages(
  parseAltoPages(source, folio: folio),
  info,
  doubtThreshold: doubtThreshold,
);

/// Imports a PAGE XML transcription into a diplomatic CrispFolio pack.
ImportResult importPageXml(
  String source,
  PackInfo info, {
  String? folio,
  double doubtThreshold = 0.80,
}) => importManuscriptPages(
  [parsePageXml(source, folio: folio)],
  info,
  doubtThreshold: doubtThreshold,
);

/// Builds a diplomatic CrispFolio pack from one or more [ManuscriptPage]s.
///
/// Main-text lines become passages numbered `<folio>.<line>` on single-column
/// pages (`12r.1`) and `<folio><col>.<line>` on multi-column pages (`12ra.1`,
/// `12rb.1`), counted through all regions of a column. Marginalia, running titles and glosses are preserved as `note`
/// annotations anchored to the nearest main-text line so reading order stays
/// intact and nothing is dropped silently. Line coordinates are kept as `line`
/// annotations, and lines below [doubtThreshold] receive `doubt` annotations.
ImportResult importManuscriptPages(
  Iterable<ManuscriptPage> pages,
  PackInfo info, {
  double doubtThreshold = 0.80,
}) {
  final result = ImportResult(PackBuilder(info));
  final pack = result.pack;

  for (final page in pages) {
    final mainRegions = <ManuscriptRegion>[];
    final marginRegions = <ManuscriptRegion>[];
    for (final region in page.regions) {
      if (region.isMarginal) {
        marginRegions.add(region);
      } else {
        mainRegions.add(region);
      }
    }

    // Never drop a page that contains only marginalia/notes.
    if (mainRegions.isEmpty && marginRegions.isNotEmpty) {
      mainRegions.addAll(marginRegions);
      marginRegions.clear();
    }

    final columns = _columnsOf(mainRegions), lineNumbers = <int, int>{};
    final multiColumn = columns.toSet().length > 1;
    final pageStart = pack.tokenCount;
    final lineAnchors = <({int token, int y})>[];
    var emittedPageMark = false;

    void ensurePageMark() {
      if (emittedPageMark) return;
      emittedPageMark = true;
      pack.annotations.add(
        Annotation('page', pageStart, pageStart, {
          'n': page.folio,
          if (page.image.isNotEmpty) 'image': page.image,
          if (page.width != null) 'width': '${page.width}',
          if (page.height != null) 'height': '${page.height}',
          'canvas': ?page.metadata['canvas'],
          'scan': ?page.metadata['scan'],
          'printed_folio': ?page.metadata['printed_folio'],
          'layout_repair': ?page.metadata['layout_repair'],
        }),
      );
    }

    for (final (i, region) in mainRegions.indexed) {
      final col = columns[i];
      final colLabel = multiColumn ? _columnLetters(col) : '';
      for (final line in region.lines) {
        if (line.text.isEmpty) {
          result.warn('empty text line left out');
          continue;
        }
        final lineNo = lineNumbers[col] = (lineNumbers[col] ?? 0) + 1;
        ensurePageMark();
        final ref = '${page.folio}$colLabel.$lineNo';
        final from = pack.tokenCount;
        addPassage(pack, ref, line.text);
        final to = pack.tokenCount;
        if (to == from) {
          result.warn('line without legible tokens');
          continue;
        }
        final y = line.box?.y ?? (line.baseline.isNotEmpty ? line.baseline.first.y : 0);
        lineAnchors.add((token: from, y: y));
        pack.annotations.add(
          Annotation('line', from, to, {
            'id': line.id,
            'region': region.type,
            'joinBefore': ?line.joinBefore,
            'joinAfter': ?line.joinAfter,
            if (line.box case final b?) 'bbox': '${b.x},${b.y},${b.width},${b.height}',
            if (line.baseline.isNotEmpty) 'baseline': _formatPoints(line.baseline),
            if (line.polygon.isNotEmpty) 'polygon': _formatPoints(line.polygon),
            if (line.confidence case final c?) 'conf': c.toStringAsFixed(3),
          }),
        );
        final damaged = line.text.contains('�');
        final confidence = line.confidence;
        if (damaged || (confidence != null && confidence < doubtThreshold)) {
          pack.annotations.add(
            Annotation('doubt', from, to, {
              if (confidence != null) 'conf': confidence.toStringAsFixed(3),
              'reason': damaged ? 'unreadable character' : 'low recognition confidence',
            }),
          );
        }
      }
    }

    // Anchor marginalia/glosses/headers to the vertically closest main-text line.
    for (final margin in marginRegions) {
      final text = [
        for (final l in margin.lines)
          if (l.text.isNotEmpty) l.text,
      ].join('\n');
      if (text.isEmpty) continue;
      final my = margin.box?.y ?? margin.lines.first.box?.y ?? 0;
      final anchor = _nearestToken(lineAnchors, my, fallback: pageStart);
      pack.annotations.add(
        Annotation('note', anchor, anchor, {
          'kind': margin.type,
          'folio': page.folio,
          'text': text,
          if (margin.box case final b?) 'bbox': '${b.x},${b.y},${b.width},${b.height}',
        }),
      );
    }
  }
  return result;
}

/// Which column each of [regions] belongs to. A column can have many regions,
/// such as paragraphs. What goes over several columns belongs to the first.
List<int> _columnsOf(List<ManuscriptRegion> regions) {
  final named = RegExp(r'col(?:umn)?\s*#?0*([1-9]\d?)(?!\d)', caseSensitive: false);
  final columns = [
    for (final r in regions)
      if (named.firstMatch(r.type) case final m?) int.parse(m[1]!) - 1 else null,
  ];
  // The widest region of each column.
  final spans = <int, Box>{};
  void widen(int column, Box box) {
    if (box.width > (spans[column]?.width ?? -1)) spans[column] = box;
  }

  for (final (i, r) in regions.indexed) {
    if ((columns[i], r.box) case (final column?, final box?)) widen(column, box);
  }

  if (columns.every((c) => c == null)) {
    final boxes = [
      for (final (i, r) in regions.indexed)
        if (r.box case final b?) (i, b),
    ];
    bool goesOverSeveral(Box box) {
      // An initial or a number beside the lines is not a column.
      final under = [
        for (final (_, b) in boxes)
          if (b.width >= box.width * 0.15 && !_beside(box, b)) b,
      ];
      if (under.isEmpty) return false;
      final left = under.reduce((a, b) => b.x + b.width < a.x + a.width ? b : a);
      final right = under.reduce((a, b) => b.x > a.x ? b : a);
      return _beside(left, right);
    }

    final widest = [
      for (final (i, b) in boxes)
        if (!goesOverSeveral(b)) (i, b),
    ]..sort((a, b) => a.$2.width != b.$2.width ? b.$2.width - a.$2.width : a.$1 - b.$1);
    for (final (i, box) in widest) {
      final column = _nearestColumn(spans, box) ?? spans.length;
      columns[i] = column;
      widen(column, box);
    }
    // The column that is read first is the first one, also from right to left.
    final order = {...columns.nonNulls}.toList();
    for (final (i, column) in columns.indexed) {
      if (column != null) columns[i] = order.indexOf(column);
    }
    return [for (final c in columns) c ?? 0];
  }
  return [
    for (final (i, r) in regions.indexed)
      columns[i] ?? (r.box == null ? null : _nearestColumn(spans, r.box!)) ?? 0,
  ];
}

/// Whether [a] and [b] hardly share any of the width of the page.
bool _beside(Box a, Box b) {
  final narrower = math.min(a.width, b.width);
  return narrower > 0 && _shared(a, b) < narrower * 0.2;
}

int _shared(Box a, Box b) => math.min(a.x + a.width, b.x + b.width) - math.max(a.x, b.x);

/// The column of [spans] that [box] stands in, or null if it stands beside all.
int? _nearestColumn(Map<int, Box> spans, Box box) {
  int? best;
  for (final MapEntry(key: column, value: span) in spans.entries) {
    if (_beside(span, box)) continue;
    if (best == null || _shared(span, box) > _shared(spans[best]!, box)) best = column;
  }
  return best;
}

String _columnLetters(int index) {
  var n = index;
  final chars = <int>[];
  do {
    chars.add(0x61 + (n % 26));
    n = (n ~/ 26) - 1;
  } while (n >= 0);
  return String.fromCharCodes(chars.reversed);
}

int _nearestToken(List<({int token, int y})> anchors, int y, {required int fallback}) {
  if (anchors.isEmpty) return fallback;
  var best = anchors.first;
  var bestDist = (best.y - y).abs();
  for (final a in anchors.skip(1)) {
    final d = (a.y - y).abs();
    if (d < bestDist) {
      best = a;
      bestDist = d;
    }
  }
  return best.token;
}

XmlDocument _parseXml(String source, String formatName) {
  try {
    return XmlDocument.parse(source);
  } on XmlException catch (e) {
    throw FormatException('Malformed $formatName: ${e.message}');
  }
}

XmlElement? _first(XmlElement root, String localName) =>
    root.descendantElements.where((e) => e.localName == localName).firstOrNull;

String? _firstText(XmlElement root, String localName) {
  final t = _first(root, localName)?.innerText.replaceAll(RegExp(r'\s+'), ' ').trim();
  return t == null || t.isEmpty ? null : t;
}

int? _intAttr(XmlElement e, String name) {
  final raw = e.getAttribute(name);
  if (raw == null) return null;
  return double.tryParse(raw)?.round();
}

Box? _boxFromAttrs(XmlElement e) {
  final x = _intAttr(e, 'HPOS');
  final y = _intAttr(e, 'VPOS');
  final w = _intAttr(e, 'WIDTH');
  final h = _intAttr(e, 'HEIGHT');
  if (x == null || y == null || w == null || h == null) return null;
  return (x: x, y: y, width: w, height: h);
}

List<Point> _parsePoints(String? raw) {
  if (raw == null || raw.trim().isEmpty) return const [];
  final s = raw.trim();
  final out = <Point>[];
  if (s.contains(',')) {
    for (final token in s.split(RegExp(r'\s+'))) {
      final parts = token.split(',');
      if (parts.length != 2) continue;
      final x = double.tryParse(parts[0]), y = double.tryParse(parts[1]);
      if (x != null && y != null) out.add((x: x.round(), y: y.round()));
    }
  } else {
    final nums = s.split(RegExp(r'\s+'));
    for (var i = 0; i + 1 < nums.length; i += 2) {
      final x = double.tryParse(nums[i]), y = double.tryParse(nums[i + 1]);
      if (x != null && y != null) out.add((x: x.round(), y: y.round()));
    }
  }
  return out;
}

String _formatPoints(List<Point> pts) => [for (final p in pts) '${p.x},${p.y}'].join(' ');

Box? _boxFromPoints(List<Point> pts) {
  if (pts.isEmpty) return null;
  var minX = pts.first.x, maxX = pts.first.x, minY = pts.first.y, maxY = pts.first.y;
  for (final p in pts.skip(1)) {
    if (p.x < minX) minX = p.x;
    if (p.x > maxX) maxX = p.x;
    if (p.y < minY) minY = p.y;
    if (p.y > maxY) maxY = p.y;
  }
  return (x: minX, y: minY, width: maxX - minX, height: maxY - minY);
}

Box? _boxFromLines(List<ManuscriptLine> lines) {
  final boxes = [for (final l in lines) ?l.box];
  if (boxes.isEmpty) return null;
  var minX = boxes.first.x, minY = boxes.first.y;
  var maxX = boxes.first.x + boxes.first.width, maxY = boxes.first.y + boxes.first.height;
  for (final b in boxes.skip(1)) {
    if (b.x < minX) minX = b.x;
    if (b.y < minY) minY = b.y;
    if (b.x + b.width > maxX) maxX = b.x + b.width;
    if (b.y + b.height > maxY) maxY = b.y + b.height;
  }
  return (x: minX, y: minY, width: maxX - minX, height: maxY - minY);
}

String _stem(String filename) =>
    filename.split('/').last.split(r'\').last.replaceFirst(RegExp(r'\.[^.]*$'), '');

String? _folioFromFilename(String filename) {
  if (filename.isEmpty) return null;
  final stem = _stem(filename);
  final m = RegExp(
    r'(?:^|[_.\-\s]f?(?:ol)?\.?\s*)0*(\d+[rv])(?=$|[_.\-\s])',
    caseSensitive: false,
  ).firstMatch(stem);
  if (m != null) return m[1]!.toLowerCase();
  return stem.isEmpty ? null : stem;
}
