import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo _info(String id, {String lang = 'syr'}) => PackInfo(
  id: id,
  title: id,
  language: lang,
  licence: Licence.parse('CC-BY-4.0'),
  attribution: 'Test',
  source: 'test://$id',
  references: 'plain',
);

void main() {
  test('sniffs, parses, and imports Corpus Coranicum TUK TEI-XML with double-entity decoding', () {
    const tukXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0" xml:id="tuk_doi">
  <teiHeader>
    <fileDesc>
      <titleStmt><title>Jesaja 58:1-14</title></titleStmt>
      <publicationStmt><idno type="tuk_DOI">askxxx</idno></publicationStmt>
      <sourceDesc>
        <msDesc xml:id="tuk_5">
          <msIdentifier><idno>5</idno></msIdentifier>
          <msContents>
            <summary>Tugendkatalog als Gegenst&amp;uuml;ck zu Q 90: 5–7 und T&amp;ouml;tung (7:127: &amp;#702;abn&amp;#257;&amp;#702;ahum).</summary>
            <msItem><title>Jesaja 58:1-14</title><textLang mainLang="heb">Hebräisch</textLang></msItem>
          </msContents>
          <history><origin><origDate>vor 2. Jh. v. Chr.</origDate><origPlace>Palästina</origPlace></origin></history>
        </msDesc>
      </sourceDesc>
    </fileDesc>
  </teiHeader>
  <text><body>
    <div type="transcription" xml:lang="heb"><p>קרא בגרון אל תחשך</p></div>
    <div type="translation" xml:lang="deu"><p>Rufe aus voller Kehle</p></div>
  </body></text>
</TEI>''';

    expect(isCorpusCoranicumTukTei(tukXml), isTrue);
    final entry = parseCorpusCoranicumTukTei(tukXml);
    expect(entry.tukId, equals('5'));
    expect(entry.language, equals('hbo'));
    expect(entry.terminusAnteQuem, equals(-100));
    expect(entry.summary, contains('Gegenstück'));
    expect(entry.summary, contains('Tötung'));
    expect(entry.quranRefs, containsAll(['90:5-7', '7:127']));

    final graph = entry.toIntertextGraph();
    expect(graph.edges.length, equals(2));
    expect(graph.nodes['tuk:5']!.datingStratum, equals(DatingStratum.preQuranic));

    final pack = Pack.open(
      importCorpusCoranicumTukTei(tukXml, _info('tuk-5', lang: 'hbo')).pack.build(),
    );
    expect(pack.passageCount, equals(3));
  });

  test('parses Sefaria Open Data links CSV and JSON with dating strata', () {
    const csv = '''Citation 1,Citation 2,Conection Type
Genesis 4:10,Mishnah Sanhedrin 4:5,midrash
Pirkei DeRabbi Eliezer 21,Genesis 4:8,commentary
''';
    final gCsv = parseSefariaLinks(csv);
    expect(gCsv.edges.length, equals(2));
    expect(
      gCsv.nodes['sefaria:Mishnah_Sanhedrin_4:5']?.datingStratum,
      equals(DatingStratum.preQuranic),
    );
    expect(
      gCsv.nodes['sefaria:Pirkei_DeRabbi_Eliezer_21']?.datingStratum,
      equals(DatingStratum.postQuranic),
    );

    final jsonStr = jsonEncode([
      {
        'refs': ['Psalms 37:29', 'Rashi on Psalms 37:29'],
        'type': 'commentary',
      },
    ]);
    final gJson = parseSefariaLinks(jsonStr);
    expect(gJson.edges.length, equals(1));
    expect(gJson.edges.first.kind, equals(IntertextEdgeKind.exegeticalReception));
  });

  test('sniffs and imports Oxford-BYU Digital Syriac Corpus TEI-XML', () {
    const syrXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
  <teiHeader><fileDesc><titleStmt>
    <title level="a" ref="http://syriaca.org/work/8503">Demonstration 1: On Faith</title>
    <title level="s">Digital Syriac Corpus</title>
    <author ref="http://syriaca.org/person/10">Aphrahat</author>
  </titleStmt></fileDesc></teiHeader>
  <text><body>
    <div type="section" n="1"><p>ܡܛܠ ܗܝܡܢܘܬܐ ܘܨܠܘܬܐ ܘܡܠܟܘܬܐ</p></div>
    <div type="section" n="2"><p>ܩܪܝܢܐ ܕܟܬܒܐ ܩܕܝܫܐ</p></div>
  </body></text>
</TEI>''';

    expect(isSyriacaTei(syrXml), isTrue);
    final meta = extractSyriacaMetadata(syrXml);
    expect(meta['workUri'], equals('http://syriaca.org/work/8503'));
    expect(meta['author'], equals('Aphrahat'));

    final pack = Pack.open(importSyriacaTei(syrXml, _info('aphrahat-1')).pack.build());
    expect(pack.passageCount, equals(2));
    expect(pack.passageText(0), contains('ܗܝܡܢܘܬܐ'));
  });

  test('parses BIBLINDEX patristic quotations & allusions CSV', () {
    const csv =
        '''biblindex_id,patristic_ref,biblical_ref,relation,language,author,date_start,date_end,motif
b1,urn:cts:greekLit:tlg2042.tlg001:1.1,Gen 1:1,direct_quotation,grc,Origen,220,248,Creation in the beginning
b2,urn:cts:syriacLit:ephrem.hymns:3.2,Isa 58:6,allusion,syr,Ephrem the Syrian,350,373,True fasting
''';
    final g = parseBiblindexCsv(csv);
    expect(g.edges.length, equals(2));
    expect(g.edges.first.kind, equals(IntertextEdgeKind.directQuotation));
    expect(
      g.nodes['urn:cts:syriacLit:ephrem.hymns:3.2']!.tradition,
      equals(IntertextTradition.syriac),
    );
  });
}
