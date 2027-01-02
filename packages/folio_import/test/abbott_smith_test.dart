import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/abbott_smith.dart';
import 'package:test/test.dart';

final _info = PackInfo(
  id: 'abbott-smith',
  language: 'grc',
  title: 'Abbott-Smith',
  licence: Licence.parse('LicenseRef-Public-Domain'),
  attribution: 'Abbott-Smith, 1922',
  source: 'TEI',
  references: 'lexicon',
);

Pack _read(String xml) => Pack.open(importAbbottSmith(xml, _info).pack.build());

void main() {
  test('nested senses, Strong numbers and inline verse addresses survive packing', () {
    final p = _read('''
    <TEI xmlns="http://www.crosswire.org/2013/TEIOSIS/namespace"><text>
      <body><div>
        <entry n="ἅγιος|G40|G39">
          <note type="occurrencesNT">2</note>
          <form><orth>ἅγιος</orth>, -α, -ον</form>
          <etym>[<foreign n="H6918">קָדוֹשׁ</foreign>]</etym>
          <sense n="I.">Basic meaning
            <sense n="1."><gloss>holy</gloss>:
            <ref osisRef="John.1.1">Jo 1:1</ref>, <ref osisRef="Luke.2.3">Lk 2:3</ref>.</sense>
            <sense n="2.">2. <gloss>sacred</gloss>, <ref osisRef="LXX:Ps.9.4">Ps 9:4</ref>.</sense>
          </sense>
        </entry>
      </div></body><back><entry><form>appendix</form></entry></back>
    </text></TEI>''');
    expect(p.passageCount, 1);
    expect(p.refs[0], 'G0040');
    expect(p.layer('strong')!.value(0), 'G0040 G0039');
    expect(p.layer('lemma')!.value(0), 'ἅγιος');
    expect(p.layer('occurrencesNT')!.value(0), '2');
    expect(p.layer('gloss')!.value(0), 'holy');
    expect(p.layer('xref')!.value(1), 'H6918');
    expect(p.layer('sensePath')!.value(3), 'I. 1.');
    expect(p.layer('sensePath')!.value(4), 'I. 2.');
    final line = p.layer('text')!.value(3);
    expect(line, '1. holy: Jo 1:1, Lk 2:3.');
    final places = readPlaces(p.layer(placesLayer)!.value(3));
    expect(places.map((x) => line.substring(x.start, x.end)), ['Jo 1:1', 'Lk 2:3']);
    expect(places.map((x) => bibleBookOf(x.work)), ['JHN', 'LUK']);
    expect(places.map((x) => x.ref), ['1.1', '2.3']);
    expect(p.layer('osisRef')!.value(4), 'LXX:Ps.9.4');
    expect(p.layer('text')!.value(4), '2. sacred, Ps 9:4.');
  });

  test('distinct labels, missing orthography, variant suffixes and homographs', () {
    final p = _read('''<body>
        <entry n="ἄν_1|G302"><form>ἄν</form></entry>
        <entry n="ἄν_2"><form>ἄν, v. <ref target="#ἐάν">ἐάν</ref></form></entry>
        <entry n="Ἄρειος_Πάγος|G697"><form>Ἄρειος Πάγος</form></entry>
        <entry n="βελόνη|G0956a"><sense>needle</sense></entry>
        <entry n="ἄν|G302"><sense>also</sense></entry>
    </body>''');
    expect(List.generate(p.passageCount, (i) => p.refs[i]), [
      'G0302',
      'ἄν_2',
      'G0697',
      'G0956a',
      'G0302~2',
    ]);
    expect(p.layer('lemma')!.value(p.start(1)), 'ἄν');
    expect(p.layer('lemma')!.value(p.start(2)), 'Ἄρειος Πάγος');
    expect(p.layer('xref')!.value(p.start(1) + 1), '#ἐάν');
    expect(p.layer('n')!.value(p.start(1)), 'ἄν_2');
  });

  test('rejects missing data and invalid classification numbers', () {
    for (final xml in [
      '<TEI/>',
      '<body/>',
      '<body><entry><form>text</form></entry></body>',
      '<body><entry n="φῶς|Gbogus">light</entry></body>',
      '<body><entry n="φῶς"/></body>',
    ]) {
      expect(() => _read(xml), throwsFormatException);
    }
  });

  final path = Platform.environment['ABBOTT_SMITH_TEI'];
  test('the complete pinned body survives a round trip', () {
    final p = _read(File(path!).readAsStringSync());
    expect(p.passageCount, 5896);
    final article = p.find('G3056').single;
    expect(p.layer('lemma')!.value(p.start(article)), 'λόγος');
    expect(p.passageText(article), contains('a word'));
    expect({for (var i = 0; i < p.passageCount; i++) p.refs[i]}, hasLength(5896));
    expect([
      for (var i = 0; i < p.passageCount; i++)
        if (p.layer('strong')!.value(p.start(i)).isNotEmpty) i,
    ], hasLength(5441));
    expect(p.layer('lemma~')!.value(p.start(article)), fold('λογος', 'grc'));
  }, skip: path == null);
}
