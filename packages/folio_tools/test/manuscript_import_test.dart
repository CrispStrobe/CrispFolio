import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

void main() {
  test('CorpusImport auto-detects and imports ALTO and PAGE XML diplomatically', () {
    const alto = '''<?xml version="1.0" encoding="UTF-8"?>
<alto xmlns="http://www.loc.gov/standards/alto/ns-v4#">
  <Description><sourceImageInformation><fileName>ONB_4135_001r.jpg</fileName></sourceImageInformation></Description>
  <Layout><Page ID="p1" WIDTH="1000" HEIGHT="1500">
    <PrintSpace><TextBlock ID="b1">
      <TextLine ID="l1"><String CONTENT="In"/><SP/><String CONTENT="p̄ncipio"/><SP/><String CONTENT="erat"/><SP/><String CONTENT="et"/><SP/><String CONTENT="est"/></TextLine>
    </TextBlock></PrintSpace>
  </Page></Layout>
</alto>''';

    const page = '''<?xml version="1.0" encoding="UTF-8"?>
<PcGts xmlns="http://schema.primaresearch.org/PAGE/gts/pagecontent/2019-07-15">
  <Metadata><Creator>eScriptorium</Creator><Comments>CC-BY-4.0</Comments></Metadata>
  <Page imageFilename="melk_546_002v.jpg" imageWidth="1000" imageHeight="1500">
    <TextRegion id="r1" type="paragraph">
      <TextLine id="l1"><TextEquiv><Unicode>In principio erat et non est quod ad qui</Unicode></TextEquiv></TextLine>
    </TextRegion>
  </Page>
</PcGts>''';

    expect(guessFormat(alto), 'alto');
    expect(guessFormat(page), 'page');

    final lib = MemoryLibrary(const []);
    final importer = CorpusImport(lib, facts: const {'language': 'la'});

    final r1 = importer.add((
      name: 'onb_4135_001r.xml',
      bytes: Uint8List.fromList(utf8.encode(alto)),
    ));
    expect(r1.problem, isNull);
    expect(r1.packs, hasLength(1));
    final p1 = Pack.open(r1.packs.single);
    expect(p1.info.title, 'ONB_4135_001r');
    expect(p1.passageCount, 1);
    expect(p1.refs[0], '1r.1');
    expect(p1.passageText(0), 'In p̄ncipio erat et est');

    final r2 = importer.add((
      name: 'melk_546_002v.xml',
      bytes: Uint8List.fromList(utf8.encode(page)),
    ));
    expect(r2.problem, isNull);
    expect(r2.packs, hasLength(1));
    final p2 = Pack.open(r2.packs.single);
    expect(p2.info.edition, 'eScriptorium');
    expect(p2.info.licence.id, 'CC-BY-4.0');
    expect(p2.passageCount, 1);
    expect(p2.refs[0], '2v.1');
    expect(p2.passageText(0), 'In principio erat et non est quod ad qui');
  });
}
