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

  test('empty sourceDoc fails and regular text takes precedence', () {
    const empty = '<sourceDoc><surface/></sourceDoc>';
    expect(() => importTei('<TEI>$empty</TEI>', info), throwsFormatException);
    final xml = '<TEI>$empty<text><body><p>Verbum.</p></body></text></TEI>';
    final pack = Pack.open(importTei(xml, info, paragraphs: true).pack.build());
    expect(pack.passageText(0), 'Verbum.');
  });
}
