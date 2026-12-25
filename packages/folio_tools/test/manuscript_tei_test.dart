import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

void main() {
  PackInfo msInfo() => PackInfo(
    id: 'ansbach-ms-lat-62',
    title: 'Quaestiones super Sententiarum II–III',
    author: 'Marsilius of Inghen',
    language: 'la',
    licence: Licence.known.firstWhere((l) => l.id == 'CC0-1.0'),
    attribution: 'Staatliche Bibliothek Ansbach; Bayerische Staatsbibliothek',
    source: 'https://www.digitale-sammlungen.de/de/details/bsb00106067',
    references: 'folio',
  );

  group('MED-09 Diplomatic manuscript TEI import/export', () {
    test('round-trips facsimile surfaces, zones, pb/cb foliation, marginalia, and choice layers', () {
      const fixtureTei = '''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
  <teiHeader>
    <fileDesc>
      <titleStmt><title>Quaestiones super Sententiarum II–III</title><author>Marsilius of Inghen</author></titleStmt>
      <publicationStmt><availability><licence>CC0-1.0</licence></availability></publicationStmt>
      <sourceDesc><msDesc><msIdentifier><idno>Ansbach Ms. lat. 62</idno></msIdentifier></msDesc></sourceDesc>
    </fileDesc>
  </teiHeader>
  <facsimile>
    <surface xml:id="f12r" n="12r" ulx="0" uly="0" lrx="2400" lry="3400">
      <graphic url="https://api.digitale-sammlungen.de/iiif/image/v2/bsb00106067_00012/full/full/0/default.jpg"/>
      <zone xml:id="z_12ra_1" ulx="200" uly="310" lrx="1050" lry="370"/>
      <zone xml:id="z_12rb_1" ulx="1250" uly="310" lrx="2100" lry="370"/>
      <zone xml:id="z_margin_1" ulx="40" uly="320" lrx="180" lry="420"/>
    </surface>
  </facsimile>
  <text xml:lang="la">
    <body>
      <pb n="12r" facs="#f12r"/>
      <cb n="a"/>
      <ab n="12ra.1" facs="#z_12ra_1"><choice><orig>ſcientia</orig><reg>scientia</reg></choice> et <choice><abbr>ꝑfectio</abbr><expan>perfectio</expan></choice><note place="margin_left" hand="#hand_cusanus" resp="ed1" facs="#z_margin_1">Nota bene de intellectu</note></ab>
      <cb n="b"/>
      <ab n="12rb.1" facs="#z_12rb_1"><choice><sic>inprīcipio</sic><corr resp="ed2">in principio</corr></choice> <unclear reason="rubbed">erat</unclear></ab>
    </body>
  </text>
</TEI>''';

      final imported = importTei(fixtureTei, msInfo());
      final pack = Pack.open(imported.pack.build());

      expect(pack.passageCount, 2);
      expect([for (var i = 0; i < pack.passageCount; i++) pack.refs[i]], ['12ra.1', '12rb.1']);
      // Strictly diplomatic primary text preserved unchanged.
      expect(pack.passageText(0), 'ſcientia et ꝑfectio');
      expect(pack.passageText(1), 'inprīcipio erat');

      // Facsimile surface resolved onto page annotation.
      final p0Anns = pack.annotationsOf(0);
      final pageAnn = pack.annotations.firstWhere((a) => a.type == 'page');
      expect(pageAnn.data['n'], '12r');
      expect(
        pageAnn.data['image'],
        'https://api.digitale-sammlungen.de/iiif/image/v2/bsb00106067_00012/full/full/0/default.jpg',
      );
      expect(pageAnn.data['width'], '2400');
      expect(pageAnn.data['height'], '3400');

      // Column and line zone bbox preserved.
      final cols = pack.annotations.where((a) => a.type == 'column').toList();
      expect(cols.map((c) => c.data['n']), ['a', 'b']);
      final line0 = p0Anns.firstWhere((a) => a.type == 'line');
      expect(line0.data['bbox'], '200,310,850,60');

      // Marginalia note keeps place, hand, resp, and bbox.
      final note0 = p0Anns.firstWhere((a) => a.type == 'note');
      expect(note0.data['text'], 'Nota bene de intellectu');
      expect(note0.data['place'], 'margin_left');
      expect(note0.data['hand'], '#hand_cusanus');
      expect(note0.data['by'], 'ed1');
      expect(note0.data['bbox'], '40,320,140,100');

      // Abbreviation/regularisation/correction alternatives preserved.
      final alts0 = p0Anns.where((a) => a.type == 'alternative').toList();
      expect(alts0.map((a) => (a.data['kind'], a.data['text'])), [
        ('reg', 'scientia'),
        ('expan', 'perfectio'),
      ]);
      final p1Anns = pack.annotationsOf(1);
      final corr1 = p1Anns.firstWhere((a) => a.type == 'alternative');
      expect(corr1.data['kind'], 'corr');
      expect(corr1.data['text'], 'in principio');
      expect(corr1.data['resp'], 'ed2');

      // Export via exportManuscriptTei and verify XML + re-import round-trip.
      final exported = exportManuscriptTei(pack, shelfmark: 'Ansbach Ms. lat. 62');
      XmlDocument.parse(exported);
      expect(exported, contains('<idno>Ansbach Ms. lat. 62</idno>'));
      expect(exported, contains('<facsimile>'));
      expect(exported, contains('bsb00106067_00012'));
      expect(exported, contains('<pb n="12r" facs="#f12r"/>'));
      expect(exported, contains('<cb n="a"/>'));
      expect(exported, contains('<cb n="b"/>'));
      expect(exported, contains('<choice><orig>ſcientia</orig><reg>scientia</reg></choice>'));
      expect(exported, contains('<choice><abbr>ꝑfectio</abbr><expan>perfectio</expan></choice>'));
      expect(
        exported,
        contains('<choice><sic>inprīcipio</sic><corr resp="ed2">in principio</corr></choice>'),
      );
      expect(exported, contains('place="margin_left"'));
      expect(exported, contains('hand="#hand_cusanus"'));
      expect(exported, contains('<unclear reason="rubbed">erat</unclear>'));

      // Re-import exported TEI and verify zero loss of diplomatic text or metadata.
      final reimported = Pack.open(importTei(exported, msInfo()).pack.build());
      expect(reimported.passageText(0), 'ſcientia et ꝑfectio');
      expect(reimported.passageText(1), 'inprīcipio erat');
      expect(
        reimported.annotations.firstWhere((a) => a.type == 'page').data['image'],
        pageAnn.data['image'],
      );
      expect(
        reimported.annotationsOf(0).firstWhere((a) => a.type == 'line').data['bbox'],
        '200,310,850,60',
      );
      expect(
        reimported.annotationsOf(0).firstWhere((a) => a.type == 'note').data['hand'],
        '#hand_cusanus',
      );
    });

    test('exports ALTO/HTR pack with expansion layer and proofread corrections via tei-ms', () {
      final page = ManuscriptPage(
        folio: '7v',
        image:
            'https://api.digitale-sammlungen.de/iiif/image/v2/bsb00106067_00007/full/full/0/default.jpg',
        width: 2000,
        height: 3000,
        regions: [
          ManuscriptRegion(
            id: 'col_a',
            type: 'MainZone',
            box: (x: 100, y: 200, width: 800, height: 2000),
            lines: [
              ManuscriptLine(
                id: 'l1',
                text: 'ſcientia ꝑfectio',
                box: (x: 120, y: 220, width: 700, height: 55),
                confidence: 0.95,
              ),
            ],
          ),
          ManuscriptRegion(
            id: 'col_b',
            type: 'MainZone',
            box: (x: 1050, y: 200, width: 800, height: 2000),
            lines: [
              ManuscriptLine(
                id: 'l2',
                text: 'quæſtio prima',
                box: (x: 1070, y: 220, width: 700, height: 55),
                confidence: 0.62,
              ),
            ],
          ),
          ManuscriptRegion(
            id: 'm1',
            type: 'MarginTextZone',
            box: (x: 20, y: 220, width: 70, height: 90),
            lines: [ManuscriptLine(id: 'ml1', text: 'glossa marginalis')],
          ),
        ],
      );

      final rawPack = Pack.open(importManuscriptPages([page], msInfo()).pack.build());
      final expanded = expandDiplomatic(
        rawPack,
        abbreviations: [AbbreviationRule(pattern: 'ꝑ', expansion: 'per', note: 'barred p')],
      );
      final proofread = editPassage(
        expanded.pack,
        1,
        'quaestio secunda',
        status: ProofreadStatus.proofread,
        reviewer: 'scholar1',
      );
      final finalPack = Pack.open(proofread.bytes);

      final xml = utf8.decode(exportText(finalPack, 'tei-ms'));
      XmlDocument.parse(xml);

      expect(xml, contains('<pb n="7v" facs="#f_7v"/>'));
      expect(xml, contains('<cb n="a"/>'));
      expect(xml, contains('<cb n="b"/>'));
      expect(xml, contains('<choice><orig>ſcientia</orig><reg>scientia</reg></choice>'));
      expect(xml, contains('<choice><abbr>ꝑfectio</abbr><expan>perfectio</expan></choice>'));
      expect(xml, contains('<choice><sic>quæſtio prima</sic><corr resp="scholar1">'));
      expect(xml, contains('glossa marginalis'));
      expect(xml, contains('ulx="120" uly="220" lrx="820" lry="275"'));
    });
  });
}
