import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info() => PackInfo(
  id: 'scta.test',
  title: 'Test',
  language: 'la',
  licence: Licence.parse('CC-BY-NC-SA-4.0'),
  attribution: 'SCTA',
  source: 'https://scta.info',
);

void main() {
  test('SCTA paragraphs keep their xml:id and headings stay passages', () {
    final xml = '''
<teiCorpus xmlns="http://www.tei-c.org/ns/1.0">
  <TEI><text><body>
    <div xml:id="work1">
      <head xml:id="work1-Hd1">Proemium</head>
      <p xml:id="work1-d1">Verbum <hi>istiud</hi> est.</p>
      <p xml:id="work1-d2">Circa <name ref="#A">Augustinum</name> <quote>dixit</quote>.</p>
    </div>
  </body></text></TEI>
  <TEI><text><body>
    <div xml:id="work2"><p xml:id="work1-d2">Duplicate id gets a suffix.</p></div>
  </body></text></TEI>
</teiCorpus>''';
    final r = importScta(xml, info());
    final p = Pack.open(r.pack.build());
    expect(
      [for (var i = 0; i < p.passageCount; i++) p.refs[i]],
      ['work1-Hd1', 'work1-d1', 'work1-d2', 'work1-d2-2'],
    );
    expect(p.passageText(0), 'Proemium');
    expect(p.passageText(1), 'Verbum istiud est.');
    expect(p.passageText(2), 'Circa Augustinum dixit.');
    expect(p.annotationsOf(0).any((a) => a.type == 'head'), isTrue);
  });

  test('SCTA words go on after a line, and the chosen reading is in the text', () {
    final r = importScta(
      '''
<TEI><text><body><p>Utrum di<lb ed="#V"/>stingueretur er <lb break="no"/>
 go de <app><lem>Deo</lem><rdg wit="#U">eo</rdg></app> <lb/>ut
 <app><rdg>subiecto</rdg><rdg>obiecto</rdg></app>.<app type="om"><rdg/></app></p></body></text></TEI>''',
      info(),
    );
    final p = Pack.open(r.pack.build());
    expect(p.passageText(0), 'Utrum distingueretur ergo de Deo ut subiecto.');
  });

  test('the SCTA collection fetches the reading XML and cites paragraph ids', () async {
    final collection = collections.firstWhere((c) => c.id == 'scta');
    final work = Work('scta.test\tla\t1\t\tTest\t\tAgCMfu');
    final r = await collection.entry(work).build((address, {range}) async {
      expect('$address', 'https://scta.info/api/corpus/v1/texts/AgCMfu?format=xml');
      return Uint8List.fromList(
        '<teiCorpus><TEI><text><body><p xml:id="a-1">Primus paragraphus.</p></body></text></TEI></teiCorpus>'
            .codeUnits,
      );
    });
    final p = Pack.open(r.pack.build());
    expect([for (var i = 0; i < p.passageCount; i++) p.refs[i]], ['a-1']);
    expect(p.passageText(0), 'Primus paragraphus.');
  });
}
