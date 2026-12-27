part of '../export.dart';

/// Exports saved edits from a line edition. Original recognition and confidence
/// are evidence in the JSON file, never confidence estimates for editorial text.
enum OcrExport {
  json('OCR JSON', 'ocr.json'),
  tei('TEI XML', 'tei.xml'),
  alto('ALTO XML', 'alto.xml'),
  page('PAGE XML (ZIP)', 'page.zip');

  const OcrExport(this.label, this.suffix);
  final String label, suffix;
}

typedef _ScanLine = ({String text, String ref, String status, Map<String, String> evidence});
typedef _ScanPage = ({Map<String, String> data, List<_ScanLine> lines});

List<_ScanPage> _scanPages(Pack pack) {
  final marks = <int, Map<String, String>>{
    for (final a in pack.annotations)
      if (a.type == 'page' && a.start < pack.tokenCount) pack.passageOf(a.start): a.data,
  };
  final pages = <_ScanPage>[];
  for (var p = 0; p < pack.passageCount; p++) {
    if (marks.containsKey(p) || pages.isEmpty) pages.add((data: marks[p] ?? const {}, lines: []));
    final line = pack.annotationsOf(p).where((a) => a.type == 'line').firstOrNull;
    final proof = proofreadStateOf(pack, p);
    pages.last.lines.add((
      text: pack.passageText(p).trim(),
      ref: pack.refs[p],
      status: proof.status.name,
      evidence: {if (proof.rawOcr case final raw?) 'original': raw, ...?line?.data},
    ));
  }
  return pages;
}

Uint8List exportOcr(Pack pack, OcrExport format) {
  if (format == OcrExport.tei) return utf8.encode(exportManuscriptTei(pack));
  final pages = _scanPages(pack);
  if (pages.isEmpty) throw const FormatException('No OCR pages to export.');
  if (format == OcrExport.json) {
    return utf8.encode(
      jsonEncode({
        'edition': pack.info.id,
        'title': pack.info.title,
        'language': pack.info.language,
        'licence': pack.info.licence.id,
        'attribution': pack.info.attribution,
        'pages': [
          for (final page in pages)
            {
              ...page.data,
              if (page.data['ocr'] case final raw?) 'ocr': jsonDecode(raw),
              if (page.data['comparison'] case final raw?) 'comparison': jsonDecode(raw),
              'lines': [
                for (final line in page.lines)
                  {
                    'ref': line.ref,
                    'text': line.text,
                    'status': line.status,
                    'evidence': line.evidence,
                  },
              ],
            },
        ],
      }),
    );
  }
  const header = '<?xml version="1.0" encoding="UTF-8"?>';
  if (format == OcrExport.alto) {
    final out = StringBuffer(
      '$header<alto xmlns="http://www.loc.gov/standards/alto/ns-v4#"><Description><MeasurementUnit>pixel</MeasurementUnit></Description><Tags>',
    );
    for (final (i, page) in pages.indexed) {
      out.write(
        '<OtherTag ID="img$i" TYPE="CrispFolioImage" LABEL="${_attribute(page.data['image'] ?? 'page-${i + 1}')}"/>',
      );
    }
    out.write('</Tags><Layout>');
    for (final (i, page) in pages.indexed) {
      final (width, height) = _dimensions(page);
      final size = 'WIDTH="$width" HEIGHT="$height"';
      out.write(
        '<Page ID="p$i" PHYSICAL_IMG_NR="${i + 1}" PRINTED_IMG_NR="${_attribute(page.data['n'] ?? '${i + 1}')}" $size>'
        '<PrintSpace HPOS="0" VPOS="0" $size><TextBlock ID="b$i" TAGREFS="img$i" HPOS="0" VPOS="0" $size>',
      );
      for (final (j, line) in page.lines.indexed) {
        final box = _parseBbox(line.evidence['bbox']);
        final position = box == null
            ? ''
            : ' HPOS="${box.ulx}" VPOS="${box.uly}" WIDTH="${box.lrx - box.ulx}" HEIGHT="${box.lry - box.uly}"';
        final baseline = _points(line.evidence['baseline'], 2);
        final polygon = _points(line.evidence['polygon'], 3);
        out.write('<TextLine ID="l${i}_$j"$position');
        if (baseline != null) out.write(' BASELINE="$baseline"');
        out.write('>');
        if (polygon != null) out.write('<Shape><Polygon POINTS="$polygon"/></Shape>');
        out.write('<String CONTENT="${_attribute(line.text)}"/></TextLine>');
      }
      out.write('</TextBlock></PrintSpace></Page>');
    }
    return utf8.encode('${out.toString()}</Layout></alto>');
  }
  final archive = Archive();
  final now = DateTime.now().toUtc().toIso8601String();
  for (final (i, page) in pages.indexed) {
    final (width, height) = _dimensions(page);
    final image = _attribute(page.data['image'] ?? 'page-${i + 1}');
    final out = StringBuffer(
      '$header<PcGts xmlns="http://schema.primaresearch.org/PAGE/gts/pagecontent/2019-07-15">'
      '<Metadata><Creator>CrispFolio</Creator><Created>$now</Created><LastChange>$now</LastChange></Metadata>'
      '<Page imageFilename="$image" imageWidth="$width" imageHeight="$height">',
    );
    final full = '0,0 $width,0 $width,$height 0,$height';
    // PAGE requires line coordinates. Consecutive unlocated VLM rows belong
    // in the region transcript, never in artificial full-width line boxes.
    for (var j = 0; j < page.lines.length;) {
      final located = _outline(page.lines[j]) != null;
      out.write('<TextRegion id="r$j"><Coords points="$full"/>');
      final text = <String>[];
      do {
        final line = page.lines[j];
        final outline = _outline(line);
        text.add(line.text);
        if (outline != null) {
          out.write('<TextLine id="l$j"><Coords points="$outline"/>');
          if (_points(line.evidence['baseline'], 2) case final base?) {
            out.write('<Baseline points="$base"/>');
          }
          out.write('<TextEquiv><Unicode>${_x(line.text)}</Unicode></TextEquiv></TextLine>');
        }
        j++;
      } while (j < page.lines.length && (_outline(page.lines[j]) != null) == located);
      out.write('<TextEquiv><Unicode>${_x(text.join('\n'))}</Unicode></TextEquiv></TextRegion>');
    }
    final bytes = utf8.encode('${out.toString()}</Page></PcGts>');
    archive.addFile(
      ArchiveFile('page-${(i + 1).toString().padLeft(5, '0')}.xml', bytes.length, bytes),
    );
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

(int, int) _dimensions(_ScanPage page) {
  final width = int.tryParse(page.data['width'] ?? '') ?? 0;
  final height = int.tryParse(page.data['height'] ?? '') ?? 0;
  if (width <= 0 || height <= 0) {
    throw const FormatException('Missing page dimensions. Export TEI or JSON instead.');
  }
  return (width, height);
}

String? _outline(_ScanLine line) {
  final polygon = _points(line.evidence['polygon'], 3);
  if (polygon != null) return polygon;
  final box = _parseBbox(line.evidence['bbox']);
  if (box == null) return null;
  return '${box.ulx},${box.uly} ${box.lrx},${box.uly} ${box.lrx},${box.lry} ${box.ulx},${box.lry}';
}

String? _points(String? raw, int min) {
  if (raw == null) return null;
  final parts = raw.trim().split(RegExp(r'[,\s]+')).map(double.tryParse).toList();
  if (parts.length < min * 2 || parts.length.isOdd || parts.any((v) => v == null || !v.isFinite)) {
    return null;
  }
  return [
    for (var i = 0; i < parts.length; i += 2) '${parts[i]!.round()},${parts[i + 1]!.round()}',
  ].join(' ');
}
