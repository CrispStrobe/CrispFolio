import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_import/src/vetera_novis.dart';
import 'package:test/test.dart';

String part(String type, int n, String heading, String inner) =>
    '<div type="$type" n="$n"><head>$heading</head>$inner</div>';
String edition(String inner) => '<div type="edition" xml:lang="la">$inner</div>';
String mark(String unit, String n) => '<milestone unit="$unit" n="$n" />';

Pack import(String body) => Pack.open(
  importVeteraNovis(
    '<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>$body</body></text></TEI>',
    PackInfo(
      id: 'x',
      title: 'X',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'x',
      source: 'x',
    ),
  ).pack.build(),
);

Map<String, String> passages(Pack pack) => {
  for (var p = 0; p < pack.passageCount; p++) pack.refs[p]: pack.passageText(p),
};

void main() {
  test('chapters have the numbers of their headings, not of the file', () {
    final pack = import(
      part('caput', 0, 'Caput 1', edition('<p>Primum quidem.</p><p>Et convescens.</p>')) +
          part('caput', 1, 'Caput 2', edition('<p>Et cum complerentur.</p>')),
    );
    expect(passages(pack), {
      '1.1': 'Primum quidem.',
      '1.2': 'Et convescens.',
      '2.1': 'Et cum complerentur.',
    });
    // The heading stands above the text and is no passage.
    final heads = pack.annotationsOf(2).where((a) => a.type == 'head');
    expect(heads.single.data['text'], 'Caput 2');
  });

  test('a heading that says something is text', () {
    final pack = import(
      part('prologus', 0, 'Prologus', edition('<p>Quia doctor.</p>')) +
          part(
            'quaestio',
            1,
            'Quaestio I: De sacra doctrina',
            edition('<p>Et ut intentio.</p>') +
                part('articulus', 0, 'Articulus I: Utrum sit', edition('<p>Ad primum.</p>')),
          ),
    );
    expect(passages(pack), {
      'prologus.1': 'Quia doctor.',
      '1.head1': 'Quaestio I: De sacra doctrina',
      // Its own paragraphs are not taken for its articles.
      '1.p1': 'Et ut intentio.',
      '1.1.head1': 'Articulus I: Utrum sit',
      '1.1.1': 'Ad primum.',
    });
  });

  test('verses and the pages of Stephanus are passages, across paragraphs', () {
    final bible = import(
      part(
        'caput',
        0,
        'Caput 1',
        edition('<p>${mark('verse', '1:1')}Visio Abdiae. ${mark('verse', '1:2')}Ecce.</p>'),
      ),
    );
    expect(passages(bible), {'1.1': 'Visio Abdiae.', '1.2': 'Ecce.'});

    final letters = import(
      part(
            'caput',
            0,
            'Letter 1',
            edition(
              '<p>${mark('section', '309a')}Πλάτων ${mark('section', '310b')}εὖ</p>'
              '<p>πράττειν.</p>',
            ),
          ) +
          part('caput', 1, 'Letter 2', edition('<p>${mark('section', '310b')}ἤκουσα.</p>')),
    );
    expect(passages(letters), {'309a': 'Πλάτων', '310b': 'εὖ πράττειν.', '2.310b': 'ἤκουσα.'});
  });

  test('the lines of Bekker find the paragraph', () {
    final pack = import(
      part(
        'caput',
        0,
        'Chapter 1',
        edition(
          '<p>${mark('line', '402a1')}Τῶν καλῶν ${mark('line', '402a2')}μᾶλλον.</p>'
          '<p>${mark('line', '402a3')}Ἔτι δὲ.</p>',
        ),
      ),
    );
    expect(passages(pack).keys, ['1.1', '1.2']);
    expect(pack.resolve('402a2'), [0]);
    expect(pack.resolve('402a3'), [1]);
  });

  test('a paragraph that has only a footnote gives it to the one before', () {
    final pack = import(
      part(
        'caput',
        0,
        'Caput 1',
        edition(
          '<p>Ecclesia.</p><p><note place="foot" n="7">Quid differant.</note></p><p>Item.</p>',
        ),
      ),
    );
    expect(passages(pack), {'1.1': 'Ecclesia.', '1.3': 'Item.'});
    expect(
      pack.annotationsOf(0).where((a) => a.type == 'note').single.data['text'],
      'Quid differant.',
    );
  });

  test('numbers in headings', () {
    expect(headingNumber('Caput 2'), 2);
    expect(headingNumber('Dist. XLIV'), 44);
    expect(headingNumber('§ 3. De fide'), 3);
    expect(headingNumber('Fr. 110–111'), 110);
    expect(headingNumber('Articulus IV: De gratia'), 4);
    expect(headingNumber('XII.'), 12);
    for (final none in ['C. Plinius', 'De veritate', 'Caput IIX', 'Dialogi', '']) {
      expect(headingNumber(none), isNull, reason: none);
    }
    expect(isOnlyNumber('Caput 2.'), isTrue);
    expect(isOnlyNumber('Caput 2: De Deo'), isFalse);
  });

  test('names of parts beside each other', () {
    List<String> names(List<(String, String)> parts) =>
        nameParts([for (final (kind, heading) in parts) (kind: kind, heading: heading)]);
    expect(names([('liber', 'Liber Primus'), ('liber', 'Liber Secundus')]), ['1', '2']);
    expect(
      names([('meter', 'Meter I'), ('prose', 'Prose I'), ('meter', 'Meter II'), ('prose', 'II')]),
      ['meter1', 'prose1', 'meter2', 'prose2'],
    );
    // One without a number does not move the others.
    expect(names([('disputatio', 'Disputatio proemialis'), ('disputatio', 'Disputatio I')]), [
      'disputatio-proemialis',
      '1',
    ]);
    // The same numbers twice would name two parts alike.
    expect(names([('caput', 'I.'), ('caput', 'II.'), ('caput', 'I.')]), ['1', '2', '3']);
    expect(names([('caput', 'Apology')]), ['1']);
  });
}
