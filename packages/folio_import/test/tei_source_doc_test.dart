import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final info = PackInfo(
    id: 'leipzig.test',
    title: 'Transcription',
    language: 'gmh',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Faithful Transcriptions',
    source: 'https://lab.sbb.berlin/',
  );

  test('documentary TEI keeps folios, line numbers, punctuation and diplomatic spelling', () {
    const source = '''
<TEI xmlns="http://www.tei-c.org/ns/1.0">
  <sourceDoc>
    <surface source="https://example.org/canvas/1">
      <zone type="page" xml:id="Ms687_006v">
        <zone type="fw"><line><w>folio</w></line></zone>
        <line n="3"><note><w>editor</w></note><w><hi>V</hi>erbum</w><w>eſt</w><pc>.</pc></line>
        <line n="3"><w>Iterum</w></line>
      </zone>
    </surface>
    <surface><zone type="page" xml:id="Ms687_150r">
      <line n="1"><w>Finis</w></line>
    </zone></surface>
  </sourceDoc>
</TEI>''';
    final pack = Pack.open(importTei(source, info).pack.build());
    expect(pack.passageCount, 3);
    expect([for (var i = 0; i < 3; i++) pack.refs[i]], ['6v.3', '6v.3-2', '150r.1']);
    expect(pack.passageText(0), 'Verbum eſt.');
    expect(pack.annotations.first.data['canvas'], 'https://example.org/canvas/1');
    expect(pack.annotations.last.data['n'], '150r');
  });

  test('a two-page canvas retains both leaves and inline word boundaries', () {
    const source = '''
<TEI><sourceDoc><surface source="canvas-7">
  <zone type="page" xml:id="folio_003v">
    <line n="1">In <hi>principio</hi> erat</line>
  </zone>
  <zone type="page" xml:id="folio_004r">
    <line n="1"><w>uerbum</w> <w>eſt</w><pc>.</pc></line>
  </zone>
</surface></sourceDoc></TEI>''';
    final pack = Pack.open(importTei(source, info).pack.build());
    expect(pack.passageCount, 2);
    expect(pack.refs[0], '3v.1');
    expect(pack.refs[1], '4r.1');
    expect(pack.passageText(0), 'In principio erat');
    expect(pack.passageText(1), 'uerbum eſt.');
    expect(pack.annotations.map((a) => a.data['canvas']), ['canvas-7', 'canvas-7']);
  });

  test('a IIIF surface maps line coordinates to the whole image', () {
    const xml =
        '<sourceDoc><surface facs="https://example.org/page.jpg" lrx="3840" lry="5760">'
        '<zone type="page" n="23r"><line ulx="286" uly="556" lrx="1691" lry="697">Verbum</line>'
        '<line>Finis</line></zone></surface></sourceDoc>';
    final pack = Pack.open(importTei(xml, info).pack.build());
    final page = pack.annotations.singleWhere((a) => a.type == 'page');
    expect(page.data['image'], 'https://example.org/page.jpg');
    expect(page.data['width'], '3840');
    expect(pack.annotations.singleWhere((a) => a.type == 'line').data['bbox'], '286,556,1405,141');
  });

  test('empty sourceDoc fails and regular text takes precedence', () {
    const empty = '<sourceDoc><surface/></sourceDoc>';
    expect(() => importTei('<TEI>$empty</TEI>', info), throwsFormatException);
    final xml = '<TEI>$empty<text><body><p>Verbum.</p></body></text></TEI>';
    final pack = Pack.open(importTei(xml, info, paragraphs: true).pack.build());
    expect(pack.passageText(0), 'Verbum.');
  });
}
