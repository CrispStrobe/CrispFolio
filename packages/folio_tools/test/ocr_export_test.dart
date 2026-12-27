import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

void main() {
  test('edited line export keeps the original evidence separate and never invents boxes', () {
    final b = PackBuilder(
      PackInfo(
        id: 'sample',
        title: 'OCR & edits',
        language: 'de',
        references: 'plain',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'source',
        source: 'sample',
      ),
    );
    for (final i in [0, 1]) {
      b.passage('${i + 1}.1');
      b.token('source$i', after: '');
      b.annotations.add(
        Annotation('page', i, i, {
          'image': 'A & B $i.png',
          'n': '${i + 1}',
          'width': '100',
          'height': '80',
          'ocr': '{"regions":[]}',
        }),
      );
      b.annotations.add(
        Annotation('line', i, i + 1, {
          'id': 'line-$i',
          'original': 'source$i',
          'alternative': 'second$i',
          if (i == 0) ...{
            'bbox': '1.0,2.0,18.0,9.0',
            'baseline': '2.0,10.0 18.0,10.0',
            'polygon': '1,2 19,2 19,11 1,11',
          },
        }),
      );
    }
    const edited = 'ſalut & <hi>';
    final pack = Pack.open(
      editPassage(Pack.open(b.build()), 0, edited, status: ProofreadStatus.proofread).bytes,
    );
    String xml(OcrExport format) => utf8.decode(exportOcr(pack, format));
    final data = jsonDecode(xml(OcrExport.json)) as Map;
    final row = data['pages'][0]['lines'][0];
    expect(row['text'], edited);
    expect(row['evidence']['original'], 'source0');
    expect(row['evidence']['alternative'], 'second0');
    expect(row['status'], 'proofread');
    expect(data['pages'][0]['ocr']['regions'], isEmpty);
    final tei = XmlDocument.parse(xml(OcrExport.tei));
    expect(
      tei.descendantElements.where((e) => e.localName == 'zone').single.getAttribute('lrx'),
      '19',
    );
    final alto = parseAltoPages(xml(OcrExport.alto));
    expect(alto, hasLength(2));
    expect(alto.first.image, 'A & B 0.png');
    final archive = ZipDecoder().decodeBytes(exportOcr(pack, OcrExport.page));
    expect(archive, hasLength(2));
    final pages = archive.map((f) => parsePageXml(utf8.decode(f.content))).toList();
    for (final scans in [alto, pages]) {
      final line = scans.first.regions.single.lines.single;
      expect(line.text, edited);
      expect(line.baseline, [(x: 2, y: 10), (x: 18, y: 10)]);
      expect(line.polygon, hasLength(4));
      final unlocated = scans.last.regions.single.lines.single;
      expect(unlocated.text, 'source1');
      expect(unlocated.box, isNull);
    }
  });
}
