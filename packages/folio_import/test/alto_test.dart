import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo _info([String language = 'la']) => PackInfo(
  id: 'ms-test',
  title: 'Test Codex',
  language: language,
  licence: Licence.parse('CC-BY-4.0'),
  attribution: 'Test',
  source: 'test',
);

Map<String, String> _passages(Pack pack) => {
  for (var i = 0; i < pack.passageCount; i++) pack.refs[i]: pack.passageText(i),
};

void main() {
  test('multi-page OCR preserves each scan and its printed number', () {
    final pages = parseAltoPages('''
<alto><Tags>
<OtherTag ID="a" TYPE="CrispFolioImage" LABEL="first.jpg"/>
<OtherTag ID="b" TYPE="CrispFolioImage" LABEL="second.jpg"/>
</Tags><Layout>
<Page PRINTED_IMG_NR="100"><TextBlock TAGREFS="a"/></Page>
<Page PRINTED_IMG_NR="101"><TextBlock TAGREFS="b"/></Page>
</Layout></alto>''');
    expect(pages.map((p) => p.image), ['first.jpg', 'second.jpg']);
    expect(pages.last.metadata['image'], 'second.jpg');
    expect(pages.last.folio, '101');
  });

  group('ALTO XML', () {
    const sampleAlto = '''<?xml version="1.0" encoding="UTF-8"?>
<alto xmlns="http://www.loc.gov/standards/alto/ns-v4#">
  <Description>
    <sourceImageInformation>
      <fileName>ONB_4135_012r.jpg</fileName>
    </sourceImageInformation>
    <OCRProcessing ID="ocr1">
      <ocrProcessingStep>
        <processingSoftware>
          <softwareName>kraken</softwareName>
          <softwareVersion>7.1.0</softwareVersion>
        </processingSoftware>
      </ocrProcessingStep>
    </OCRProcessing>
  </Description>
  <Tags>
    <OtherTag ID="BT1" LABEL="MainZone:column#1"/>
    <OtherTag ID="BT2" LABEL="MainZone:column#2"/>
    <OtherTag ID="BT3" LABEL="MarginTextZone"/>
  </Tags>
  <Layout>
    <Page ID="p1" WIDTH="2000" HEIGHT="3000" PHYSICAL_IMG_NR="12">
      <PrintSpace>
        <TextBlock ID="b1" TAGREFS="BT1" HPOS="100" VPOS="200" WIDTH="700" HEIGHT="400">
          <TextLine ID="l1" BASELINE="100 240 780 242" HPOS="100" VPOS="200" WIDTH="680" HEIGHT="45">
            <Shape><Polygon POINTS="100 200 780 200 780 245 100 245"/></Shape>
            <String CONTENT="In" WC="0.96"/><SP/><String CONTENT="p̄ncipio" WC="0.91"/>
          </TextLine>
          <TextLine ID="l2" BASELINE="100 300 760 300" HPOS="100" VPOS="260" WIDTH="660" HEIGHT="45">
            <String CONTENT="erat" WC="0.62"/><SP/><String CONTENT="uerbū" WC="0.58"/>
          </TextLine>
        </TextBlock>
        <TextBlock ID="b2" TAGREFS="BT2" HPOS="1000" VPOS="200" WIDTH="700" HEIGHT="400">
          <TextLine ID="l3" BASELINE="1000 240 1680 240" HPOS="1000" VPOS="200" WIDTH="680" HEIGHT="45">
            <String CONTENT="⁊" WC="0.95"/><SP/><String CONTENT="dñs" WC="0.92"/><HYP CONTENT="-"/>
          </TextLine>
        </TextBlock>
        <TextBlock ID="b3" TAGREFS="BT3" HPOS="1750" VPOS="290" WIDTH="200" HEIGHT="60">
          <TextLine ID="l4" HPOS="1750" VPOS="290" WIDTH="200" HEIGHT="40">
            <String CONTENT="glossa marginalis"/>
          </TextLine>
        </TextBlock>
      </PrintSpace>
    </Page>
  </Layout>
</alto>''';

    test('encoding damage remains doubtful even at high confidence', () {
      final result = importAlto(sampleAlto.replaceFirst('CONTENT="In"', 'CONTENT="I�n"'), _info());
      final pack = Pack.open(result.pack.build());
      final doubts = pack.annotations.where((a) => a.type == 'doubt');
      expect(doubts.map((a) => a.data['reason']), contains('unreadable character'));
    });

    test('imports two-column diplomatic lines, coordinates, doubts and marginalia', () {
      expect(isAltoXml(sampleAlto), isTrue);
      expect(isPageXml(sampleAlto), isFalse);

      final facts = describeManuscriptXml(sampleAlto);
      expect(facts['title'], 'ONB_4135_012r');
      expect(facts['edition'], 'kraken 7.1.0');

      final res = importAlto(sampleAlto, _info());
      final pack = Pack.open(res.pack.build());

      expect(_passages(pack), {
        '12ra.1': 'In p̄ncipio',
        '12ra.2': 'erat uerbū',
        '12rb.1': '⁊ dñs-',
      });

      final pageMarks = pack.annotations.where((a) => a.type == 'page').toList();
      expect(pageMarks, hasLength(1));
      expect(pageMarks.single.data['n'], '12r');
      expect(pageMarks.single.data['image'], 'ONB_4135_012r.jpg');

      final lines = pack.annotations.where((a) => a.type == 'line').toList();
      expect(lines, hasLength(3));
      expect(lines.first.data['bbox'], '100,200,680,45');
      expect(lines.first.data['baseline'], '100,240 780,242');
      expect(lines.first.data['polygon'], '100,200 780,200 780,245 100,245');

      // Line 2 has mean WC = 0.60 < 0.80 so it is marked doubtful.
      final doubts = pack.annotations.where((a) => a.type == 'doubt').toList();
      expect(doubts, hasLength(1));
      expect(doubts.single.data['conf'], '0.600');

      // Marginal gloss is anchored as a note to line 2 (y=290 closest to y=260).
      final notes = pack.annotations.where((a) => a.type == 'note').toList();
      expect(notes, hasLength(1));
      expect(notes.single.data['kind'], 'MarginTextZone');
      expect(notes.single.data['text'], 'glossa marginalis');
      expect(notes.single.start, pack.start(1));
    });

    test('never drops a folio containing only marginalia', () {
      const marginOnly = '''<?xml version="1.0"?>
<alto xmlns="http://www.loc.gov/standards/alto/ns-v4#">
  <Tags><OtherTag ID="M" LABEL="MarginTextZone"/></Tags>
  <Layout><Page ID="p1" PRINTED_IMG_NR="3v">
    <PrintSpace>
      <TextBlock ID="b1" TAGREFS="M">
        <TextLine ID="l1"><String CONTENT="nota bene"/></TextLine>
      </TextBlock>
    </PrintSpace>
  </Page></Layout>
</alto>''';
      final pack = Pack.open(importAlto(marginOnly, _info()).pack.build());
      expect(_passages(pack), {'3v.1': 'nota bene'});
    });

    test('rejects malformed or wrong-root ALTO XML', () {
      expect(() => importAlto('<alto><broken', _info()), throwsFormatException);
      expect(() => importAlto('<TEI><text/></TEI>', _info()), throwsFormatException);
    });
  });

  group('PAGE XML', () {
    const samplePage = '''<?xml version="1.0" encoding="UTF-8"?>
<PcGts xmlns="http://schema.primaresearch.org/PAGE/gts/pagecontent/2019-07-15">
  <Metadata>
    <Creator>Transkribus</Creator>
    <Comments>CC-BY-4.0</Comments>
  </Metadata>
  <Page imageFilename="melk_546_004v.jpg" imageWidth="2400" imageHeight="3200">
    <ReadingOrder>
      <OrderedGroup id="ro1">
        <RegionRefIndexed index="1" regionRef="r2"/>
        <RegionRefIndexed index="0" regionRef="r1"/>
      </OrderedGroup>
    </ReadingOrder>
    <TextRegion id="r2" custom="structure {type:MainZone-Col2;}">
      <Coords points="1200,100 2200,100 2200,400 1200,400"/>
      <TextLine id="l2">
        <Coords points="1200,120 2100,120 2100,160 1200,160"/>
        <Word id="w1"><TextEquiv><Unicode>secunda</Unicode></TextEquiv></Word>
        <Word id="w2"><TextEquiv><Unicode>columna</Unicode></TextEquiv></Word>
      </TextLine>
    </TextRegion>
    <TextRegion id="r1" type="paragraph">
      <Coords points="100,100 1000,100 1000,400 100,400"/>
      <TextLine id="l1">
        <Coords points="100,120 900,120 900,160 100,160"/>
        <Baseline points="100,155 900,155"/>
        <TextEquiv conf="0.72"><Unicode>prima columna</Unicode></TextEquiv>
      </TextLine>
    </TextRegion>
    <TextRegion id="r3" type="marginalia">
      <Coords points="10,120 80,120 80,180 10,180"/>
      <TextLine id="l3">
        <Coords points="10,125 80,125 80,165 10,165"/>
        <TextEquiv><Unicode>scholion</Unicode></TextEquiv>
      </TextLine>
    </TextRegion>
  </Page>
</PcGts>''';

    test('respects ReadingOrder, word fallback, column numbering, doubts and notes', () {
      expect(isPageXml(samplePage), isTrue);
      expect(isAltoXml(samplePage), isFalse);

      final facts = describeManuscriptXml(samplePage);
      expect(facts['title'], 'melk_546_004v');
      expect(facts['edition'], 'Transkribus');
      expect(facts['licence'], 'CC-BY-4.0');

      final pack = Pack.open(importPageXml(samplePage, _info()).pack.build());
      expect(_passages(pack), {'4va.1': 'prima columna', '4vb.1': 'secunda columna'});

      final doubts = pack.annotations.where((a) => a.type == 'doubt').toList();
      expect(doubts, hasLength(1));
      expect(doubts.single.data['conf'], '0.720');

      final notes = pack.annotations.where((a) => a.type == 'note').toList();
      expect(notes, hasLength(1));
      expect(notes.single.data['text'], 'scholion');
      expect(notes.single.data['kind'], 'marginalia');
    });

    test('rejects malformed or wrong-root PAGE XML', () {
      expect(() => importPageXml('<PcGts><Page', _info()), throwsFormatException);
      expect(() => importPageXml('<alto/>', _info()), throwsFormatException);
    });
  });
}
