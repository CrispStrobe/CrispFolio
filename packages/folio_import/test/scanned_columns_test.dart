import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info() => PackInfo(
  id: 'scan',
  title: 'Scan',
  language: 'la',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'nobody',
  source: 'test',
);

/// A line of print from [left] at the height [y], each letter 20 wide and 40 high.
String line(int left, int y, String text, {String tag = '<LINE>'}) {
  final out = StringBuffer(tag);
  var x = left;
  for (final w in text.split(' ')) {
    final right = x + w.length * 20;
    out.write('<WORD coords="$x,${y + 40},$right,$y" x-confidence="90">$w</WORD>');
    x = right + 20;
  }
  return '$out</LINE>';
}

String page(List<String> lines) =>
    '<OBJECT data="x" width="2000" height="3000">${lines.join()}</OBJECT>';

/// Sixteen lines of a column that fill it, in which the first word names the place.
List<String> column(int left, String name, {int from = 0, int to = 16}) => [
  for (var i = from; i < to; i++)
    line(left, 300 + i * 60, '$name$i verba quae sunt in hoc loco posita'),
];

List<String> texts(Pack pack) => [for (var i = 0; i < pack.passageCount; i++) pack.passageText(i)];

const nowhere = (left: 0, top: 0, right: 0, bottom: 0);

void main() {
  test('Greek that was read with Latin letters is left out', () {
    // The Greek column is the left one. Its number leads to the translation.
    String greek(int page) => [
      for (var i = 0; i < 16; i++)
        line(150, 300 + i * 60, 'xal thy rov Oeov tH $page$i; Goa aut6v dt'),
    ].join();
    List<String> latin(String name) => [
      for (var i = 0; i < 16; i++)
        line(1050, 300 + i * 60, 'et $name quae Dominus locutus est nobis'),
    ];
    final xml = [
      for (final (i, name) in ['primo', 'secundo', 'tertio', 'quarto'].indexed)
        page([
          line(150, 100, '${201 + 2 * i}'),
          line(1700, 100, '${202 + 2 * i}'),
          greek(i),
          ...latin(name),
        ]),
    ].join();
    final pack = Pack.open(
      importColumns(xml, info(), volumes: ['160'], legible: 'la').pack.build(),
    );
    expect(texts(pack).join(' '), isNot(contains('xal')));
    // The translation runs on over the pages.
    expect(texts(pack).join(' '), contains('nobis et secundo quae'));
    final marks = [
      for (final a in pack.annotations)
        if (a.type == 'milestone') ('${a.data['unit']} ${a.data['n']}', a.start),
    ];
    // The number of a column that is left out does not stand for the words beside it.
    expect(
      [for (final (n, _) in marks) n],
      [for (var n = 201; n < 209; n++) n.isOdd ? 'PG beside 160.$n' : 'PG 160.$n'],
    );
    expect(marks[2].$2, marks[3].$2);
    expect(pack.resolve('PG 160, 203'), pack.resolve('PG 160, 204'));
    expect(citedPlace(pack, marks[2].$2, marks[2].$2 + 1), 'PG 160, 204');
    final all = Pack.open(importColumns(xml, info(), volumes: ['160']).pack.build());
    expect(texts(all).join(' '), contains('xal'));
  });

  test('the lines of illegible Greek are found, with their columns', () {
    final xml = [
      for (var i = 0; i < 4; i++)
        page([
          line(150, 100, '${201 + 2 * i}'),
          line(1700, 100, '${202 + 2 * i}'),
          for (var k = 0; k < 16; k++)
            line(150, 300 + k * 60, 'xal thy rov Oeov tH $i$k; Goa aut6v dt'),
          for (var k = 0; k < 16; k++)
            line(1050, 300 + k * 60, 'et primo quae Dominus locutus est nobis'),
        ]),
    ].join();
    final found = illegibleLines(xml).toList();
    expect([for (final p in found) p.lines.length], [16, 16, 16, 16]);
    expect((found.first.width, found.first.height), (2000, 3000));
    expect((found.first.lines.first.left, found.first.lines.first.top), (150, 300));
    expect(found.first.lines.every((l) => l.right < 1050), isTrue);
    final places = greekPlaces(xml, '160');
    expect([for (final p in places) p.rows.length], [16, 16, 16, 16]);
    expect(places[1].marks, [(at: 0, n: '160.203')]);
    expect(places[1].rows.first, startsWith('xal thy rov'));
  });

  test('where the program knew Greek, the lines of the Greek are found', () {
    final xml = [
      for (var i = 0; i < 4; i++)
        page([
          for (var k = 0; k < 16; k++)
            line(150, 300 + k * 60, 'εἰ ρτἱπιο αυαθ Ὀοπιΐπυ8 ΙοοιΓιι5 681 πορ18'),
          for (var k = 0; k < 16; k++)
            line(1050, 300 + k * 60, 'καὶ τὴν τοῦ θεοῦ ἀλήθειαν λέγει πρὸς αὐτόν'),
        ]),
    ].join();
    for (final p in illegibleLines(xml)) {
      expect([for (final l in p.lines) l.left], List.filled(16, 1050));
    }
  });

  test('a few lines in columns are found below a page of other text', () {
    String numbers(int i) => line(150, 100, '${201 + 2 * i}') + line(1700, 100, '${202 + 2 * i}');
    // The program that read the scan took what stands side by side for one line.
    String both(int i, int y) =>
        '${line(150, y, 'xal thy rov Oeov tH $i; Goa aut6v dt').replaceFirst('</LINE>', '')}'
        '${line(1050, y, 'et primo quae Dominus locutus est nobis', tag: '')}';
    String contents({required int columns}) => page([
      numbers(3),
      for (var k = 0; k < 24; k++)
        line(
          150,
          300 + k * 60,
          [for (var w = 0; w < 14; w++) 'imperator'.substring((k * 5 + w * w) % 7)].join(' '),
        ),
      for (var k = 0; k < columns; k++) both(3, 1900 + k * 60),
    ]);
    List<int> lines(String last) => [
      for (final p in illegibleLines(
        [
          for (var i = 0; i < 3; i++)
            page([numbers(i), for (var k = 0; k < 16; k++) both(i, 300 + k * 60)]),
          last,
          for (var i = 4; i < 7; i++)
            page([numbers(i), for (var k = 0; k < 16; k++) both(i, 300 + k * 60)]),
        ].join(),
      ))
        p.lines.where((l) => l.right < 1050).length,
    ];
    expect(lines(contents(columns: 5)), [16, 16, 16, 5, 16, 16, 16]);
    expect(lines(contents(columns: 0)), [16, 16, 16, 0, 16, 16, 16]);
  });

  test('Latin that was read with Greek letters is left out', () {
    const greek = [
      'καὶ θρασὺς ἄχνυτο Πέτρος ὅτι τρίτον εἶπεν Ἰησοῦς',
      'λέγειν τὸ εἰωθὸς ἐν τῇ Γραφῇ λέγεσθαι, ἐν τῷ ἀν-',
    ];
    const latin = [
      '1εαἰα ἰοειις, αὐ ηώεπι εουαπηείϊοί τοερεχεγιιπί, 86',
      'Ετ φϑρ}8 ἀρβίαγϑθί! ; οἱ αἰνὶπἰβ ἃ μοι ΐθυ8 ΠΟ586',
    ];
    List<String> kept(List<String> rows) => [
      for (final r in legibleRows([
        for (final r in rows) (text: r, starts: false, y: 0, box: nowhere),
      ], 'grc'))
        r.text,
    ];
    expect(kept([...greek, ...greek]), [...greek, ...greek]);
    expect(kept([...latin, ...latin]), isEmpty);
    expect(kept([...greek, ...latin, ...latin, ...greek]), [...greek, ...greek]);
    expect(kept([...greek, '1710.', ...greek]), hasLength(5));
  });

  test('a line alone does not tell whether a column is Greek', () {
    List<String> kept(List<String> rows) => [
      for (final r in legibleRows([
        for (final r in rows) (text: r, starts: false, y: 0, box: nowhere),
      ], 'la'))
        r.text,
    ];
    const latin = ['sed et Isaias sic ait ad populum', 'ejus qui est Dominus in terra'];
    const greek = ['xal thy rov Kvplov & tH 795', 'pov tk xat 6 Beo\\; huov td'];
    // A Greek word that is quoted, a number, a Latin word that chance made.
    expect(kept([...latin, 'xal rob 1ov', ...latin]), hasLength(5));
    expect(kept([...latin, '559', ...latin]), hasLength(5));
    expect(kept([...greek, ...greek, 'et in', ...greek]), isEmpty);
    expect(kept([...latin, ...greek, ...greek, ...latin]), [...latin, ...latin]);
    expect(kept([]), isEmpty);
  });

  test('columns below text that runs across the page are read one by one', () {
    // More of the page is wide text than columns.
    final xml = page([
      line(150, 100, '173 COMMENTARIUS 174'),
      for (var i = 0; i < 24; i++)
        line(150, 200 + i * 60, 'wide$i ${List.filled(15, 'quae').join(' ')} finis$i'),
      for (var i = 0; i < 12; i++) ...[
        line(150, 1700 + i * 60, 'left$i verba quae sunt in hoc loco posita'),
        line(1050, 1700 + i * 60, 'right$i verba quae sunt in hoc loco posita'),
      ],
    ]);
    final pack = Pack.open(importColumns(xml, info(), volumes: ['150']).pack.build());
    expect(RegExp(r'\b(?:wide|left|right)\d+').allMatches(texts(pack).join(' ')).map((m) => m[0]), [
      for (var i = 0; i < 24; i++) 'wide$i',
      for (var i = 0; i < 12; i++) 'left$i',
      for (var i = 0; i < 12; i++) 'right$i',
    ]);
  });

  test('what is seen of the page beside it does not belong to a page', () {
    final xml = page([
      ...column(200, 'a'),
      ...column(1050, 'b'),
      // Ends of its lines, beside each line of ours.
      for (var i = 0; i < 16; i++) line(10, 300 + i * 60, i.isEven ? 'rum' : 'zz'),
    ]);
    final all = texts(
      Pack.open(importColumns(xml, info(), volumes: ['150']).pack.build()),
    ).join(' ');
    expect(all, isNot(contains('rum')));
    expect(all, isNot(contains('zz')));
    expect(all, contains('a0 verba quae sunt in hoc loco posita a1 verba'));
    // Words that begin a line further out belong to the text.
    final own = page([
      ...column(200, 'a'),
      ...column(1050, 'b'),
      for (var i = 0; i < 3; i++) line(152, 300 + i * 300, '$i.'),
    ]);
    final kept = Pack.open(importColumns(own, info(), volumes: ['150']).pack.build());
    expect(texts(kept).join(' '), contains('2.'));
  });

  test('the letters between the columns divide them', () {
    // Forty lines to a column, a letter every ten. Some letters were misread, others not at all.
    List<String> lines(int left, String name) => [
      for (var i = 0; i < 40; i++)
        line(left, 300 + i * 60, '$name$i verba quae sunt in hoc loco posita'),
    ];
    String letter(int at, String text) => line(985, 300 + at * 60, text);
    final xml = [
      for (var p = 0; p < 12; p++)
        page([
          line(150, 100, '${821 + 2 * p}'),
          line(1700, 100, '${822 + 2 * p}'),
          ...lines(150, 'left${'abcdefghijkl'[p]}'),
          ...lines(1050, 'right${'abcdefghijkl'[p]}'),
          letter(0, 'A'),
          ...switch (p) {
            3 => [letter(10, '8'), letter(20, 'C')],
            4 => [letter(30, 'D'), letter(24, 'c')],
            5 => const <String>[],
            _ => [letter(10, 'B'), letter(20, 'C'), letter(30, 'D')],
          },
        ]),
    ].join();
    final pack = Pack.open(importColumns(xml, info(), volumes: ['199']).pack.build());
    String at(String n) {
      final a = pack.annotations.firstWhere((a) => a.data['n'] == n);
      return pack.text(a.start, a.start + 3);
    }

    for (final (page, column) in [('a', 821), ('d', 827), ('e', 829)]) {
      expect(at('199.$column'), 'left${page}0 verba quae');
      expect(at('199.${column}B'), 'left${page}10 verba quae');
      expect(at('199.${column}C'), 'left${page}20 verba quae');
      expect(at('199.${column}D'), 'left${page}30 verba quae');
      expect(at('199.${column + 1}C'), 'right${page}20 verba quae');
    }
    // Of a page without any other letter, the A tells where they are.
    expect(at('199.831C'), 'leftf20 verba quae');
    expect(texts(pack).join(' '), isNot(contains(RegExp(r'\b[A-D8c]\b'))));
  });

  test('columns are read one after another, with their numbers as marks', () {
    final xml = [
      page([
        line(150, 100, '821'),
        line(700, 100, 'JOANNIS SARESBERIENSIS', tag: '<LINE x-struct="header">'),
        line(1700, 100, '822'),
        ...column(150, 'a'),
        // The letter between the columns, and a sliver of the next page.
        line(985, 540, 'B'),
        line(1970, 600, 'x'),
        ...column(1050, 'b'),
      ]),
      page([
        // Misread, as the pages around tell.
        line(150, 100, '323 METALOGICUS. 8Z4'),
        ...column(150, 'c'),
        ...column(1050, 'd'),
      ]),
      page([line(150, 100, '825 METALOGICUS. 826'), ...column(150, 'e'), ...column(1050, 'f')]),
      page([line(150, 100, '827 METALOGICUS. 828'), ...column(150, 'g'), ...column(1050, 'h')]),
    ].join();
    final pack = Pack.open(importColumns(xml, info(), volumes: ['199']).pack.build());
    final words = texts(pack).join(' ').split(' ');
    expect(
      [
        for (final w in words)
          if (RegExp(r'^[a-z]\d+$').hasMatch(w)) w,
      ],
      [
        for (final c in 'abcdefgh'.split(''))
          for (var i = 0; i < 16; i++) '$c$i',
      ],
    );
    expect(words, isNot(contains('METALOGICUS.')));
    expect(words, isNot(contains('B')));
    expect(words, isNot(contains('x')));
    final marks = {
      for (final a in pack.annotations)
        if (a.type == 'milestone') a.data['n']: pack.layer('text')!.value(a.start),
    };
    expect(marks, {
      '199.821': 'a0',
      '199.822': 'b0',
      '199.823': 'c0',
      '199.824': 'd0',
      '199.825': 'e0',
      '199.826': 'f0',
      '199.827': 'g0',
      '199.828': 'h0',
    });
    expect(pack.marked('199.823'), isNotEmpty);
  });

  test('a heading across both columns divides the page', () {
    final xml = [
      for (var p = 0; p < 4; p++)
        page([
          line(150, 100, '${2 * p + 1} CONTRA FAUSTUM. ${2 * p + 2}'),
          ...column(150, 'a$p.', to: 7),
          ...column(1050, 'b$p.', to: 7),
          line(700, 740, 'LIBER VIGESIMUSNONUS SECUNDUS'),
          ...column(150, 'c$p.', from: 9),
          ...column(1050, 'd$p.', from: 9),
        ]),
    ].join();
    final pack = Pack.open(importColumns(xml, info(), volumes: ['42']).pack.build());
    final all = texts(pack).join(' ');
    final order = [
      for (final s in ['a0.6', 'b0.0', 'b0.6', 'LIBER', 'c0.9', 'c0.15', 'd0.9', 'd0.15', 'a1.0'])
        all.indexOf(s),
    ];
    expect(order, everyElement(greaterThanOrEqualTo(0)));
    expect(order, [...order]..sort());
    expect(texts(pack), contains('LIBER VIGESIMUSNONUS SECUNDUS'));
  });

  test('notes below both columns wait for the end of the paragraph', () {
    String notes(int p) => [
      for (var i = 0; i < 4; i++)
        line(
          150,
          1300 + 60 * i,
          'nota$p.$i ${'a' * (2 * i + 1)} ${List.filled(13, 'lectio').join(' ')}',
        ),
    ].join();
    final xml = [
      for (var p = 0; p < 4; p++)
        page([
          line(150, 100, '${2 * p + 1} DE NATURA. ${2 * p + 2}'),
          ...column(150, 'a$p.'),
          ...column(1050, 'b$p.'),
          notes(p),
        ]),
    ].join();
    final found = texts(Pack.open(importColumns(xml, info(), volumes: ['122']).pack.build()));
    expect(found.first, allOf(startsWith('a0.0'), contains('b0.15 '), contains(' a1.0 ')));
    expect(found.first, isNot(contains('nota')));
    expect(found.where((t) => t.startsWith('nota')), hasLength(4));
  });

  test('a word broken at the end of a column is whole, and the mark comes after it', () {
    final xml = [
      for (var p = 0; p < 4; p++)
        page([
          line(150, 100, '${2 * p + 1} DE NATURA. ${2 * p + 2}'),
          ...column(150, 'a$p.', to: 15),
          line(150, 1200, 'finis huius columnae est in verbo divi-'),
          line(1050, 300, 'sione${p}x naturae quod sequitur in columna altera'),
          ...column(1050, 'b$p.', from: 1),
        ]),
    ].join().replaceAll(RegExp(r'sione\dx'), 'sione');
    final pack = Pack.open(importColumns(xml, info(), volumes: ['122']).pack.build());
    expect(texts(pack).join(' '), contains('verbo divisione naturae'));
    final mark = pack.annotations.firstWhere((a) => a.data['n'] == '122.2');
    expect(pack.layer('text')!.value(mark.start), 'naturae');
  });

  test('a page without columns stays as it is', () {
    final xml = page([
      for (var i = 0; i < 20; i++)
        line(150, 300 + 60 * i, 'p$i ${List.filled(12, 'praefatio').join(' ')}'),
    ]);
    final pack = Pack.open(importColumns(xml, info(), volumes: ['1']).pack.build());
    expect(texts(pack).single, allOf(startsWith('p0 '), contains(' p19 ')));
    expect(pack.annotations.where((a) => a.type == 'milestone'), isEmpty);
  });

  group('column numbers', () {
    test('come from the pages around where they are misread or missing', () {
      expect(
        columnNumbers([
          [],
          [101, 102],
          [103, 184],
          [],
          [7],
          [109, 110],
          [411, 112],
          [],
        ]),
        [null, 101, 103, 105, 107, 109, 111, null],
      );
    });

    test('go on from another where the book leaves some out', () {
      expect(
        columnNumbers([
          for (var i = 0; i < 8; i++) [2 * i + 1, 2 * i + 2],
          for (var i = 0; i < 8; i++) [2 * i + 101, 2 * i + 102],
        ]),
        [for (var i = 0; i < 8; i++) 2 * i + 1, for (var i = 0; i < 8; i++) 2 * i + 101],
      );
    });

    test('do not begin again within a volume', () {
      // `$01` for 501, or a digit that was not read, looks like a new beginning.
      final read = [
        for (var i = 0; i < 20; i++) [2 * i + 461, 2 * i + 462],
        for (var i = 0; i < 9; i++) [2 * i + 1, 2 * i + 2],
        for (var i = 29; i < 40; i++) [2 * i + 461, 2 * i + 462],
      ];
      expect(columnNumbers(read), [for (var i = 0; i < 40; i++) 2 * i + 461]);
      expect(columnNumbers(read.sublist(0, 29)), [
        for (var i = 0; i < 20; i++) 2 * i + 461,
        for (var i = 0; i < 9; i++) null,
      ]);
      expect(columnNumbers(read.sublist(0, 29), volumes: 2), [
        for (var i = 0; i < 20; i++) 2 * i + 461,
        for (var i = 0; i < 9; i++) 2 * i + 1,
      ]);
    });

    test('stay where a digit of the hundreds is misread on every page', () {
      // 301 to 399 read as 501 to 599, then as they are.
      List<int> page(int n, {int off = 0}) => [n + off, n + 1 + off];
      List<List<int>> book(int off, int to) => [
        for (var n = 201; n < to; n += 2) page(n, off: n > 300 && n < 400 ? off : 0),
      ];
      List<int> numbers(int to) => [for (var n = 201; n < to; n += 2) n];
      expect(columnNumbers(book(200, 500)), numbers(500));
      expect(columnNumbers(book(-100, 500)), numbers(500));
      // At the end of a book as well, and the empty pages after it have none.
      expect(columnNumbers([...book(200, 380), [], [], []]), [...numbers(380), null, null, null]);
      // Two such mistakes, one after the other.
      expect(
        columnNumbers([
          for (var n = 201; n < 500; n += 2)
            page(n, off: n < 301 || n > 399 ? 0 : (n < 390 ? 200 : 100)),
        ]),
        numbers(500),
      );
      // More pages than a hundred has are no such mistake: the book leaves some out.
      expect(
        columnNumbers([
          for (var n = 1; n < 100; n += 2) page(n),
          for (var n = 301; n < 500; n += 2) page(n),
        ]),
        [for (var n = 1; n < 100; n += 2) n, for (var n = 301; n < 500; n += 2) n],
      );
    });

    test('stand on two pages each where a page of Latin faces one of Greek', () {
      // As in most volumes of Chrysostom, after pages with both languages.
      final book = [
        for (var n = 1; n < 40; n += 2) [n, n + 1],
        for (var n = 41; n < 80; n += 2) ...[
          [n, n + 1],
          [n, n + 1],
        ],
      ];
      expect(columnNumbers(book), [for (final p in book) p.first]);
      // Beginning at an odd place, with pages that say nothing.
      expect(columnNumbers([[], ...book.skip(20).take(9), [], [], ...book.skip(31)]), [
        null,
        for (final p in book.skip(20)) p.first,
      ]);
    });

    test('are none where there are too few', () {
      expect(
        columnNumbers([
          [3],
          [],
          [9],
        ]),
        [null, null, null],
      );
      expect(columnNumbers([]), isEmpty);
    });
  });

  test('signs that are written as numbers are read', () {
    final xml = page([line(150, 300, 'ἀλλ&#x27; ἐπ&#39; &quot;ἐμὲ&quot; &#xFFFFFFF;')]);
    final pack = Pack.open(importColumns(xml, info(), volumes: ['160']).pack.build());
    expect(texts(pack).join(), "ἀλλ' ἐπ' \"ἐμὲ\" &#xFFFFFFF;");
  });

  test(r'a 5 of old type is read as $ and £', () {
    final xml = [
      for (var n = 501; n < 520; n += 2)
        page([
          line(150, 100, '${'$n'.replaceFirst('5', n % 4 == 1 ? r'$' : '£')} OPERA. OMNIA'),
          ...column(150, 'k$n.a'),
          ...column(1050, 'k$n.b'),
        ]),
    ].join();
    final pack = Pack.open(importColumns(xml, info(), volumes: ['65']).pack.build());
    expect(
      [
        for (final a in pack.annotations)
          if (a.type == 'milestone') a.data['n'],
      ],
      [for (var n = 501; n <= 520; n++) '65.$n'],
    );
  });

  test('a scan of two volumes counts each from its beginning', () {
    String part(String name, int pages) => [
      for (var p = 0; p < pages; p++)
        page([
          line(150, 100, '${2 * p + 1} OPERA. ${2 * p + 2}'),
          ...column(150, '$name$p.a'),
          ...column(1050, '$name$p.b'),
        ]),
    ].join();
    Set<String?> marks(List<String> volumes) => {
      for (final a in Pack.open(
        importColumns('${part('k', 60)}${part('l', 55)}', info(), volumes: volumes).pack.build(),
      ).annotations)
        if (a.type == 'milestone') a.data['n'],
    };
    expect(marks(['42', '43']), {
      for (var i = 1; i <= 120; i++) '42.$i',
      for (var i = 1; i <= 110; i++) '43.$i',
    });
    // The shorter part has none, so that no number means two places.
    expect(marks(['42']), {for (var i = 1; i <= 120; i++) '42.$i'});
  });
}
