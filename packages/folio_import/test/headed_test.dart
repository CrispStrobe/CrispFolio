import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

/// The references that a body gets with `headed`, without those of headings.
List<String> refs(String body) {
  final info = PackInfo(
    id: 'x',
    title: 'Test',
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'none',
    source: 'none',
  );
  final r = importTei(
    '<TEI><text><body>$body</body></text></TEI>',
    info,
    cited: true,
    headed: true,
  );
  final p = Pack.open(r.pack.build());
  return [
    for (var i = 0; i < p.passageCount; i++)
      if (!p.refs[i].contains('head')) p.refs[i],
  ];
}

String div(String type, Object n, String head, [String inside = '<p>Verbum.</p>']) =>
    '<div type="$type" n="$n"><head>$head</head>$inside</div>';

void main() {
  test('questions have the number of their heading', () {
    expect(
      refs(
        div('prologus', 1, 'Prologus') +
            div(
              'quaestio',
              10,
              'Quaestio I: De sacra doctrina',
              div('articulus', 1, 'Articulus I'),
            ) +
            div(
              'quaestio',
              20,
              'Quaestio II',
              div('articulus', 3, 'Articulus III: Utrum Deus sit'),
            ),
      ),
      ['prologus', '1.1', '2.3'],
    );
  });

  test('chapters that begin anew in each book beside them get its number', () {
    expect(
      refs(
        div('liber', 0, 'Liber primus') +
            div('caput', 1, 'Caput I') +
            div('caput', 2, 'Caput II') +
            div('liber', 3, 'Liber secundus') +
            div('caput', 4, 'Caput I'),
      ),
      ['1', '1.1', '1.2', '2', '2.1'],
    );
  });

  test('two kinds of about the same number are both named', () {
    expect(
      refs(
        div('meter', 0, 'Meter 1') +
            div('prose', 1, 'Prose 1') +
            div('meter', 2, 'Meter 2') +
            div('prose', 3, 'Prose 2'),
      ),
      ['meter1', 'prose1', 'meter2', 'prose2'],
    );
  });

  test('divisions without a number are counted from one', () {
    expect(refs(div('sermo', 0, 'De morte') + div('sermo', 1, 'De vita')), ['1', '2']);
    expect(refs(div('subsection', 3, 'Obiectio') + div('subsection', 3, 'Solutio')), ['1', '2']);
    // Two with the same number in the heading tell nothing apart.
    expect(refs(div('caput', 4, 'Caput I') + div('caput', 5, 'Caput I')), ['4', '5']);
  });

  test('sections and verses are passages, but not inside a note', () {
    expect(
      refs(
        div(
          'caput',
          0,
          'Caput 1',
          '<div type="edition"><p><milestone unit="verse" n="1:1"/>In principio<note>vide '
              '<milestone unit="verse" n="9:9"/>ibi</note> <milestone unit="verse" n="1:2"/>terra '
              '<milestone unit="line" n="3"/>autem</p></div>',
        ),
      ),
      ['1.1', '1.2'],
    );
  });

  test('a very long chapter is divided at its paragraphs', () {
    final long = '<p>${'verbum ' * 4000}</p>';
    expect(refs(div('caput', 0, 'Caput I', long + long)), ['1.p1', '1.p2']);
  });
}
