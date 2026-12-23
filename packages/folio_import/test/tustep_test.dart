import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info(String language) => PackInfo(
  id: 't',
  title: 'T',
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'T',
  source: 'T',
);

Map<String, String> texts(ImportResult r) {
  final p = Pack.open(r.pack.build());
  return {for (var i = 0; i < p.passageCount; i++) p.refs[i]: p.passageText(i)};
}

String decode(String text, {bool converted = false}) =>
    TustepDecoder(TustepCodes(), (w) => fail(w), converted: converted).decode(text);

/// A file as TUSTEP writes it. A letter from ä to Ü stands for its own byte.
Uint8List native(List<(int, int, String)> records) {
  final out = BytesBuilder()
    ..add(latin1.encode('TEXT****RAN+TEST'.padRight(36)))
    ..add(latin1.encode('****\r\x00\r\n****'));
  final head = ByteData(464);
  final body = BytesBuilder();
  var previous = 0, at = 128;
  final starts = <int>[];
  for (final (_, _, text) in records) {
    starts.add(at);
    at += 5 + (text.length + 3) ~/ 4;
  }
  for (final (i, (page, line, text)) in records.indexed) {
    final words = ByteData(20);
    final next = i + 1 < records.length ? starts[i + 1] : 0;
    for (final (j, v) in [next, previous, page, line, text.length].indexed) {
      words.setUint32(j * 4, v, Endian.little);
    }
    body.add(words.buffer.asUint8List());
    const own = {'ä': 0xE1, 'ö': 0xEF, 'ü': 0xF5, 'ß': 0xF3, 'Ä': 0xC1};
    body.add([for (final c in text.split('')) own[c] ?? c.codeUnitAt(0)]);
    body.add(List.filled(-text.length % 4, 0x60));
    previous = starts[i];
  }
  head.setUint32(80 - 48, starts.first, Endian.little);
  head.setUint32(84 - 48, starts.last, Endian.little);
  head.setUint32(96 - 48, records.length, Endian.little);
  return (out
        ..add(head.buffer.asUint8List())
        ..add(body.takeBytes()))
      .takeBytes();
}

void main() {
  group('characters', () {
    test('single codes', () {
      expect(decode(r'%/el%/eve %<a%:u gro^s %>a #.o#.L #.<x#.>'), 'éléve âü groß ǎ øŁ «x»');
      expect(decode('x%-%..r %-#.i %>#.^a'), 'xṝ ı\u0304 æ\u030C');
      expect(decode('ge%;be 5 % 100 ^% #(PLM) #(plm) #;eo'), 'geb\u0327e 5 % 100 % ± ± o\u0364');
      expect(decode('^<x^> a ^- b #[A76F] m^2 %1%2'), '⟨x⟩ a – b ꝯ m² ¹²');
    });
    test('Greek accents, iota below and capitals', () {
      expect(
        decode(r'#G+m%?hnin %)/aeide ue%/a P%(\on %)_En t%?^v %/:i xvr%/i#G- et'),
        'μῆνιν ἄειδε θεά Πὃν Ἐν τῷ ΐ χωρί et',
      );
      expect(decode('#g+a<b n="ab">b#g- b</b>'), 'α<b n="ab">β b</b>');
    });
    test('Hebrew, Arabic, Coptic, Syriac, Cyrillic, phonetic', () {
      expect(decode('#H+w#"8l#"4u#"7^m#H-'), 'שׁלָוֹם');
      expect(decode('#A+#?k%/#?t#A-'), 'كتَ');
      expect(decode('#T+pnoute S#T-'), 'ⲡⲛⲟⲑⲧⲉ ϣ');
      expect(decode('#Y+mlkg#Y-'), 'ܡܠܟܓ');
      expect(decode('#R+voina i mir#R-'), 'воина и мир');
      expect(decode('#P+S%?ET#P-'), 'ʃɛ̃θ');
    });
    test('what plain text cannot show is reported', () {
      final seen = <String>[];
      final d = TustepDecoder(TustepCodes(), seen.add);
      expect(d.decode(r"#/+om#/-. f. 2#'r m#'2 be\kannt @Z %§a"), 'om. f. 2r m² bekannt @Z %§a');
      expect(seen, [
        'type style #/ left out',
        'superscript set as an ordinary character',
        'optional hyphen left out',
        'unknown TUSTEP code %§',
      ]);
    });
    test('a table adds codes, marks and tags', () {
      final codes = TustepCodes.parse('// remark\n%§\tU+0302\n@Z\t\n<gr>\t#g+\n</gr>\t#g-\n');
      final r = importTustep('@Z%/%§a <gr>lOgos</gr>', info('la'), codes: codes);
      expect(texts(r), {'1': '\u1EA5 λΟγοσ'});
      expect(r.warnings, isEmpty);
    });
  });

  group('files', () {
    final file = native([
      (0, 100, r'&&&#F+Von der Gnade#F-&&&{'),
      (3, 7000, r'$$$ Die Güte &xx100_Güte] Gute A&xx{ ist gro-'),
      (3, 8000, r'ß und &xx20-0_und ... wahr cf. Io. 1&xx{ sehr'),
      (3, 8300, r'wahr.&xx2&xx{ $$$ Neu &!H+a&!H. @=Titel@{ und'),
      (4, 1000, 'mehr'),
    ]);

    test('a native file: paragraphs, record numbers, apparatus', () {
      expect(isTustepFile(file), isTrue);
      final r = importTustep(tustepExchange(file), info('de'));
      expect(texts(r), {
        '1': 'Von der Gnade',
        '3.7': 'Die Güte ist groß und sehr wahr.',
        '3.8/3': 'Neu a und mehr',
      });
      final p = Pack.open(r.pack.build());
      String on(Annotation a) => p.text(a.start, a.end);
      final notes = p.annotations.where((a) => a.type == 'note').toList();
      expect(notes.map((a) => a.data['text']), ['Güte] Gute A', 'und ... wahr cf. Io. 1']);
      expect(notes.map(on), ['Güte', 'und sehr wahr.']);
      expect(p.page(p.tokenCount - 1), '4');
      expect(p.resolve('3.8').map((i) => p.refs[i]), ['3.7']);
      expect(r.warnings, {
        'type style #F left out': 1,
        'word divided at the end of a line joined': 1,
        'typesetting instruction &!H left out': 2,
        'running title left out': 1,
      });
    });

    test('the exchange format in lines of 80, which may have lost their ends', () {
      final stream = "12#1.1=in principio5#.2= erat3#/500=ver14#2.1=${'b' * 14}";
      final long = "95#3.1=${'x ' * 47}y";
      final all = '$stream$long'.padRight(240);
      final lines = [for (var i = 0; i < 240; i += 80) all.substring(i, i + 80).trimRight()];
      final source = '^TUSTEP[X]:N=X,#=5'.padRight(80);
      final r = importTustep('$source\r\n${lines.join('\r\n')}\r\n^*EOF', info('la'));
      expect(texts(r)['1.1'], startsWith('in principio erat ver bbbbbbbbbbbbbb x x'));
      expect(texts(r)['1.1'], endsWith('x y'));
    });

    test('damage is noticed', () {
      expect(() => tustepExchange(file.sublist(0, file.length - 40)), throwsFormatException);
      final broken = Uint8List.fromList(file)..[96] = 9;
      expect(() => tustepExchange(broken), throwsFormatException);
      expect(() => importTustep('^TUSTEP[X]:#=2\n5#1.1=salve', info('la')), throwsFormatException);
    });

    test('segments and tags name the passages', () {
      final r = importTustep(
        tustepExchange(
          native([
            (0, 100, '#=  GEN'),
            (1, 0, '#=: GEN'),
            (1, 100, '<v ref="Gn 1,1"/>in principio'),
            (1, 200, '<v ref="Gn 1,1"/>creavit <i>Deus</i>'),
            (1, 300, '<v ref="Gn 1,2"/>terra'),
          ]),
        ),
        info('la'),
      );
      expect(texts(r), {'GEN.1.1': 'in principio creavit Deus', 'GEN.1.2': 'terra'});
      expect(r.warnings, {'tag <i> left out': 1});
    });
  });

  test('an export to Unicode writes codes as ^# and printed signs plainly', () {
    final r = importTustep(
      'Nr. #5 & 10 % λόγος ^#G+ἀρχή^#G- ^#/+x^#/- a\u00ADb ^^ ^&!H+c',
      info('la'),
    );
    expect(texts(r), {'1': 'Nr. #5 & 10 % λόγος ἀρχή x ab ^ c'});
  });

  test('tagged text is read as TEI', () {
    final r = importTustep(
      '<TEI><text><body><p n="4">%/a ^& b &lt; #g+a#g-</p></body></text></TEI>',
      info('fr'),
    );
    expect(texts(r), {'4': 'á & b < α'});
  });

  test('lines with numbers, and blank lines without', () {
    expect(texts(importTustep('1.1  %/a\n1.2  b\n2.1/5  c', info('fr'))), {'1.1': 'á b c'});
    expect(texts(importTustep('eins\nzwei\n\ndrei', info('de'))), {'1': 'eins zwei', '2': 'drei'});
  });
}
