import 'dart:typed_data';

import 'package:crypto/crypto.dart';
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

  test('leaves, sides and columns of SCTA can be cited', () {
    final r = importScta(
      '''
<TEI><teiHeader><witness xml:id="S">Speyer,
 1487</witness><witness xml:id="V">Vat.</witness><witness xml:id="X">Not cited</witness></teiHeader>
<text><body><pb ed="#S" n="12-r"/><cb ed="#S" n="a"/><p xml:id="p1">Verbum est <pb ed="#V" n="3v"/>
bonum. <cb ed="#S" n="b"/>Et alia ver<pb ed="#S" n="12-v" break="no"/>
ba <cb ed="#V" n="b"/> sunt.</p><pb ed="#S" n="plate"/><cb ed="#S" n="a"/><p xml:id="p2">Finis.</p></body></text></TEI>''',
      info(),
    );
    final p = Pack.open(r.pack.build());
    expect(p.passageText(0), 'Verbum est bonum. Et alia verba sunt.');
    expect(
      [
        for (final a in p.annotations)
          '${a.data['witness']} ${a.data['n']} ${p.layer('text')!.value(a.start)}',
      ],
      ['S 12ra Verbum', 'V 3v bonum', 'S 12rb Et', 'S 12v verba', 'V 3vb sunt'],
    );
    expect(p.info.notes, ['Pages and leaves are those of Speyer, 1487 (S), Vat. (V).']);
    expect([for (final i in p.resolve('fol. 12v')) p.refs[i]], ['p1', 'p2']);
  });

  test('SCTA verifies the pinned reading XML and preserves paragraph ids', () async {
    final collection = collections.firstWhere((c) => c.id == 'scta');
    const revision = '765ef5789e4c38d8638c8d403a0e922d051cee13';
    const path = 'authors/augustine/works/scta-agcmfu/scta-reading/la-tei.xml';
    final xml = Uint8List.fromList(
      '<teiCorpus><TEI><text><body><p xml:id="a-1">Primus paragraphus.</p></body></text></TEI></teiCorpus>'
          .codeUnits,
    );
    final work = Work('scta.test\tla\t1\t\tTest\t\t$path|$revision|${sha256.convert(xml)}');
    final r = await collection.entry(work).build((address, {range}) async {
      expect(
        '$address',
        'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$revision/$path',
      );
      return xml;
    });
    final p = Pack.open(r.pack.build());
    expect(p.info.revision, revision);
    expect([for (var i = 0; i < p.passageCount; i++) p.refs[i]], ['a-1']);
    expect(p.passageText(0), 'Primus paragraphus.');
    await expectLater(
      collection.entry(work).build((address, {range}) async => Uint8List.fromList([...xml, 32])),
      throwsA(
        isA<FormatException>().having((e) => e.message, 'message', contains('verified copy')),
      ),
    );
  });
}
