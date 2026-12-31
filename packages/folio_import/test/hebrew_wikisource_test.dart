import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final books = collections.singleWhere((c) => c.id == 'hebrew-wikisource');

  // Rows 7 to 9 and 40, in the order for reading.
  const texts = {
    40: ('ספר/הקדמה', 'הקדמה\n\nפתח דבר:\nהערות\nספר'),
    8: ('ספר/שער א/סימן א', 'סימן א\nראשון  (שם):\nתוכן הספר\n סימן ב'),
    9: ('ספר/שער א/סימן ב', '../\nשני, <small>קטן</small>:\n\n***\nספר על דברים'),
    7: ('ספר/שער ב/א', 'אבלות'),
  };
  String placeOf(Map<int, (String, String)> texts) {
    final all = [for (final (title, text) in texts.values) '$title\n$text\n'].join();
    return '${sha256.convert(utf8.encode(all))};Introduction=40|Gate 1=8:1*2|Gate 2=7:1';
  }

  String answer(Iterable<int> rows) => jsonEncode({
    'rows': [
      for (final row in rows)
        {
          'row_idx': row,
          'row': {'title': texts[row]?.$1 ?? 'אחר', 'text': texts[row]?.$2 ?? 'אחר'},
        },
    ],
  });

  test('the pages of a book are in the order for reading', () async {
    final pages = WikisourcePages(placeOf(texts));
    expect(pages.pages.map((p) => (p.row, p.place.join('.'))), [
      (40, 'Introduction'),
      (8, 'Gate-1.1'),
      (9, 'Gate-1.2'),
      (7, 'Gate-2.1'),
    ]);
    expect(
      pages.addresses.map((a) => '${a.queryParameters['offset']} ${a.queryParameters['length']}'),
      ['7 3', '40 1'],
    );
    final info = books.entry((await worksOf(books)).first).info();
    final result = pages.read([
      answer([7, 8, 9]),
      answer([40]),
    ], info);
    final pack = Pack.open(result.pack.build());
    expect(
      {for (var i = 0; i < pack.passageCount; i++) pack.refs[i]: pack.passageText(i)},
      {'Introduction.1': 'פתח דבר:', 'Gate-1.1.1': 'ראשון (שם):', 'Gate-1.2.1': 'שני, קטן:'},
    );
    expect(
      [for (final a in result.pack.annotations) (a.start, a.data['text'])],
      [(0, 'הקדמה'), (2, 'שער א'), (2, 'סימן א'), (4, 'סימן ב')],
    );
    expect(result.warnings, {
      'category left out': 4,
      'line of a table of contents left out': 2,
      'reference that the source lacks': 1,
      'part without words left out': 1,
    });
    expect(
      () => pages.read([
        answer([7, 8]),
        answer([40]),
      ], info),
      throwsFormatException,
    );
  });

  test('each book has its pages once', () async {
    final works = await worksOf(books);
    expect(works, hasLength(59));
    for (final work in works) {
      final pages = WikisourcePages(work.place);
      expect(pages.digest, matches(RegExp(r'^[0-9a-f]{64}$')), reason: work.id);
      expect({for (final p in pages.pages) p.row}, hasLength(pages.pages.length), reason: work.id);
      for (final address in pages.addresses) {
        expect(
          int.parse(address.queryParameters['length']!),
          lessThanOrEqualTo(100),
          reason: work.id,
        );
      }
      expect(books.entry(work).info().source, startsWith('https://he.wikisource.org/wiki/'));
    }
    expect(WikisourcePages(works.first.place).pages, hasLength(2020));
  });

  test('a book whose pages have no path', () async {
    final info = books.entry((await worksOf(books)).first).info();
    String read(List<(String, String)> texts) {
      final all = [for (final (title, text) in texts) '$title\n$text\n'].join();
      final place = '${sha256.convert(utf8.encode(all))};Genesis=1:1*${texts.length}';
      final result = WikisourcePages(place).read([
        jsonEncode({
          'rows': [
            for (final (i, (title, text)) in texts.indexed)
              {
                'row_idx': i + 1,
                'row': {'title': title, 'text': text},
              },
          ],
        }),
      ], info);
      final pack = Pack.open(result.pack.build());
      return [
        for (var i = 0; i < pack.passageCount; i++) '${pack.refs[i]} ${pack.passageText(i)}',
        for (final a in result.pack.annotations) a.data['text'] ?? '${a.start}-${a.end}',
        '${result.warnings}',
      ].join('\n');
    }

    expect(
      read([
        ('אברבנאל על בראשית א', 'פסוק א\n{{דה מפרש|בראשית}} ברא:\nאברבנאל על בראשית'),
        ('אברבנאל על בראשית ב', 'ויכלו\nב\nקישורים חיצוניים\nראו באתר אחר'),
      ]),
      'Genesis.1.1 פסוק א\nGenesis.1.2 בראשית ברא:\nGenesis.2.1 ויכלו\n'
      'בראשית א\n0-2\nבראשית ב\n{category left out: 4}',
    );
    expect(
      read([('ספר ברית מנוחה הקדמה', 'צריך כל\nאיש\n\nלנהוג')]),
      'Genesis.1.1 צריך כל איש\nGenesis.1.2 לנהוג\nהקדמה\n{}',
    );
  });

  test('of a poem only the pointed lines are taken', () async {
    const title = 'שיר';
    const text =
        'מחבר: רבי יהודה הלוי\nלִבִּי בְמִזְרָח / וְאָנֹכִי\n\nבְּסוֹף מַעֲרָב:קישורים חיצוניים\n|\nשירי חשק';
    final work = (await worksOf(books)).singleWhere((w) => w.id.endsWith('poems-judah-halevi'));
    final place = '${sha256.convert(utf8.encode('$title\n$text\n'))};=5:1';
    final result = WikisourcePages(place, poems: true).read([
      jsonEncode({
        'rows': [
          {
            'row_idx': 5,
            'row': {'title': title, 'text': text},
          },
        ],
      }),
    ], books.entry(work).info());
    final pack = Pack.open(result.pack.build());
    expect(
      {for (var i = 0; i < pack.passageCount; i++) pack.refs[i]: pack.passageText(i)},
      {'1.1': 'לִבִּי בְמִזְרָח / וְאָנֹכִי', '1.2': 'בְּסוֹף מַעֲרָב:'},
    );
    expect(result.pack.annotations.single.data['text'], 'שיר');
    expect(result.warnings, {'note without vowel points left out': 2});
  });

  test('[ص: 62] is a page of Ibn Kathīr, and sura 38 in other books', () async {
    final arabic = collections.singleWhere((c) => c.id == 'arabic-wikisource');
    final info = arabic.entry((await worksOf(arabic)).first).info();
    const text = 'قال رسول الله[ص:401] نعم.\nما لها من فواق [ص:15] قال.\nأبو بكر الصديق';
    List<String> read(String title) {
      final place = '${sha256.convert(utf8.encode('$title\n$text\n'))};=3:1';
      final result = WikisourcePages(place, language: 'ar').read([
        jsonEncode({
          'rows': [
            {
              'row_idx': 3,
              'row': {'title': title, 'text': text},
            },
          ],
        }),
      ], info);
      final pack = Pack.open(result.pack.build());
      return [for (var i = 0; i < pack.passageCount; i++) pack.passageText(i)];
    }

    expect(read('البداية والنهاية/كتاب الفتن والملاحم/فصل'), [
      'قال رسول الله نعم.',
      'ما لها من فواق [ص:15] قال.',
    ]);
    expect(read('كتاب'), text.split('\n'));
  });

  test('an Arabic book keeps its text without the marks of the typists', () async {
    final arabic = collections.singleWhere((c) => c.id == 'arabic-wikisource');
    final works = await worksOf(arabic);
    expect(works, hasLength(259));
    for (final work in works) {
      final pages = WikisourcePages(work.place, language: 'ar');
      expect({for (final p in pages.pages) p.row}, hasLength(pages.pages.length), reason: work.id);
      expect(arabic.entry(work).info().source, startsWith('https://ar.wikisource.org/wiki/'));
    }

    const title = 'كتاب - الجزء الأول';
    const text =
        '__لافهرس__\nنبذة: جاء أبوابًا في أربعة أجزاء\n3*كتاب الوضوء.\n@-قال النبي  نعم.\n(1/204)\nقفا نبك\tمن ذكرى\n'
        'بَابُ الْفَاعِل\nباب الدار مفتوح ... وقلبي\n***\nقول الله تعالى\n12\nلغة\n\nكتاب\n5';
    final place = '${sha256.convert(utf8.encode('$title\n$text\n'))};=3:1';
    final pages = WikisourcePages(place, language: 'ar');
    expect(pages.addresses.single.queryParameters['config'], '20231201.ar');
    final result = pages.read([
      jsonEncode({
        'rows': [
          {
            'row_idx': 3,
            'row': {'title': title, 'text': text},
          },
        ],
      }),
    ], arabic.entry(works.first).info());
    final pack = Pack.open(result.pack.build());
    expect(
      [for (var i = 0; i < pack.passageCount; i++) pack.passageText(i)],
      [
        'كتاب الوضوء.',
        'قال النبي نعم.',
        'قفا نبك \u2003من ذكرى',
        'بَابُ الْفَاعِل',
        'باب الدار مفتوح ... وقلبي',
        'قول الله تعالى',
      ],
    );
    expect(
      [for (final a in result.pack.annotations) (a.start, a.end, a.data['text'])],
      [(0, 0, 'الجزء الأول'), (0, 2, null), (9, 11, null)],
    );
    expect(result.warnings, {
      'number of a printed page left out': 1,
      'category left out': 4,
      'remark of today left out': 1,
      'blessing that the source lacks': 1,
      'part without words left out': 2,
    });
  });

  test('the Persian books are whole, without what someone put for a translation', () async {
    final persian = collections.singleWhere((c) => c.id == 'persian-wikisource');
    final works = await worksOf(persian);
    expect(
      [for (final work in works) WikisourcePages(work.place).pages.length],
      [90, 14, 13, 97, 19, 1, 8, 5, 5, 6, 3, 1, 7],
    );
    const title = 'تحفه/باب دوم';
    const text =
        'باب دوم در مکاید\nفقال لا. ترجمه [...] و پسر او\nترجمه [...]\nکید اول\nکید او این است.';
    final place = '${sha256.convert(utf8.encode('$title\n$text\n'))};=3:1';
    final pages = WikisourcePages(place, language: 'fa');
    expect(pages.addresses.single.queryParameters['config'], '20231201.fa');
    final result = pages.read([
      jsonEncode({
        'rows': [
          {
            'row_idx': 3,
            'row': {'title': title, 'text': text},
          },
        ],
      }),
    ], persian.entry(works.last).info());
    final pack = Pack.open(result.pack.build());
    expect(
      [for (var i = 0; i < pack.passageCount; i++) pack.passageText(i)],
      ['باب دوم در مکاید', 'فقال لا. و پسر او', 'کید اول', 'کید او این است.'],
    );
    expect([for (final a in result.pack.annotations) a.start], [0, 0, pack.start(2)]);
    expect(result.warnings, {'remark of today left out': 2});
  });

  test('a Latin work keeps the additions of its editor, not what Wikisource has around it', () async {
    final latin = collections.singleWhere((c) => c.id == 'latin-wikisource');
    final works = await worksOf(latin);
    expect(works, hasLength(115));
    for (final work in works) {
      final pages = WikisourcePages(work.place, language: 'la');
      expect({for (final p in pages.pages) p.row}, hasLength(pages.pages.length), reason: work.id);
      expect(latin.entry(work).info().source, startsWith('https://la.wikisource.org/wiki/'));
    }
    (List<String>, List<(int, int, Object?)>, Map<String, int>) read(
      String title,
      String text, {
      bool poems = false,
    }) {
      final place = '${sha256.convert(utf8.encode('$title\n$text\n'))};=3:1';
      final pages = WikisourcePages(place, language: 'la', poems: poems);
      expect(pages.addresses.single.queryParameters['config'], '20231201.la');
      final result = pages.read([
        jsonEncode({
          'rows': [
            {
              'row_idx': 3,
              'row': {'title': title, 'text': text},
            },
          ],
        }),
      ], latin.entry(works.first).info());
      final pack = Pack.open(result.pack.build());
      return (
        [for (var i = 0; i < pack.passageCount; i++) pack.passageText(i)],
        [for (final a in result.pack.annotations) (a.start, a.end, a.data['text'])],
        result.warnings,
      );
    }

    var (lines, heads, warnings) = read(
      'Summa/Liber II',
      'Philosophia\nLiber II\n<center>CAP. III. De rebus\nQuod <non> est, [est] quo\u00adque.\n***\nIV. De aliis\n12\n'
          'Saeculi quinti decimi opera\n\nen:Summa/Book 2',
    );
    expect(lines, ['CAP. III. De rebus', 'Quod <non> est, [est] quoque.', 'IV. De aliis', '12']);
    expect(heads.first, (0, 0, 'Liber II'));
    expect(heads, hasLength(4));
    expect(warnings, {
      'category or link to another language left out': 3,
      'part without words left out': 1,
    });
    // The numbers of the verses stand in the margin or on lines of their own.
    (lines, heads, warnings) = read(
      'Eridanus/1.2',
      '<poem>LIBER PRIMUS\nArma cano    5\n10\nLiber eram quondam',
      poems: true,
    );
    expect(lines, ['LIBER PRIMUS', 'Arma cano', 'Liber eram quondam']);
    expect(heads, hasLength(1));
    expect(warnings, {'number of a verse left out': 2});
    // Lines of a print, with the marks of its pages.
    (lines, heads, warnings) = read(
      'De sphaera',
      '[Cap. 1.]\n\nTerra est ro-\ntunda /13/\net grauis.\n\nCaelum',
    );
    expect(lines, ['[Cap. 1.]', 'Terra est rotunda et grauis.', 'Caelum']);
    expect(warnings, {'number of a printed page left out': 1});
  });

  test('a Greek translation has the numbers of Homer, and a play its speakers', () async {
    final greek = collections.singleWhere((c) => c.id == 'greek-wikisource');
    final works = await worksOf(greek);
    expect(works, hasLength(62));
    for (final work in works) {
      final pages = WikisourcePages(work.place, language: 'el');
      expect({for (final p in pages.pages) p.row}, hasLength(pages.pages.length), reason: work.id);
      expect(greek.entry(work).info().source, startsWith('https://el.wikisource.org/wiki/'));
    }
    (Pack, List<String>, Map<String, int>) read(
      List<(String, String)> parts, {
      String numbers = '',
      bool hasFront = false,
    }) {
      final digest = sha256.convert(utf8.encode([for (final (a, b) in parts) '$a\n$b\n'].join()));
      final place = hasFront
          ? '$digest;Περιεχόμενα=3|=4:1*${parts.length - 1}'
          : '$digest;=3:1$numbers';
      final pages = WikisourcePages(place, language: 'el');
      expect(pages.addresses.first.queryParameters['config'], '20231201.el');
      final result = pages.read([
        jsonEncode({
          'rows': [
            for (final (i, (title, text)) in parts.indexed)
              {
                'row_idx': 3 + i,
                'row': {'title': title, 'text': text},
              },
          ],
        }),
      ], greek.entry(works.first).info());
      return (
        Pack.open(result.pack.build()),
        [
          for (final a in result.pack.annotations)
            if (a.type == 'head') a.data['text'] ?? '${a.start}-${a.end}',
        ],
        result.warnings,
      );
    }

    List<String> lines(Pack pack) => [
      for (var i = 0; i < pack.passageCount; i++) '${pack.refs[i]} ${pack.passageText(i)}',
    ];

    // The translator lacks verse 2 and has two lines for verse 3.
    var (pack, heads, warnings) = read([
      ('Ιλιάδα (Πολυλάς)/α', 'Ψάλλε, θεά,\n\nπού ανδράγαθες\nκαι σκύλους\nαφού εχωρίσθηκαν'),
    ], numbers: '~2+3');
    expect(lines(pack), [
      '1.1 Ψάλλε, θεά,',
      '1.3 πού ανδράγαθες \u2003και σκύλους',
      '1.4 αφού εχωρίσθηκαν',
    ]);
    expect(heads, ['α']);
    expect(warnings, isEmpty);

    (pack, heads, warnings) = read([
      (
        'Αμλέτος/Πράξις Πρώτη',
        "ΣΚΗΝΗ Α'.\nΑΜΛΕΤΟΣ (μόνος)\n   Να είναι κανείς\n   [Εξέρχεται]\nΟΦΗΛΙΑ\n   Κύριε!\n\nΤραγωδίες\nen:Hamlet",
      ),
    ]);
    expect(heads, ['Πράξις Πρώτη', '0-2']);
    expect(
      [for (var i = 0; i < pack.tokenCount; i++) pack.layer(speakerLayer)!.value(i)].join(','),
      ',,,,ΑΜΛΕΤΟΣ,ΑΜΛΕΤΟΣ,ΑΜΛΕΤΟΣ,,,ΟΦΗΛΙΑ',
    );
    expect(warnings, {'category or link to another language left out': 2});

    // The page of the book names its chapters.
    (pack, heads, warnings) = read([
      ('Για την πατρίδα', "Α'. Έλληνες\nΒ'. Σκλαβιά"),
      ('Για την πατρίδα/Κεφάλαιο Α', 'Ήταν <τί> νύχτα.'),
      ('Για την πατρίδα/Κεφάλαιο Β', 'Το πρωί έφυ-\nγαν όλοι.'),
    ], hasFront: true);
    expect(heads, ['Έλληνες', 'Σκλαβιά']);
    expect(lines(pack), ['1.1 Ήταν <τί> νύχτα.', '2.1 Το πρωί έφυγαν όλοι.']);
    expect(warnings, {'word over two lines joined': 1});
  });

  test('headings and remarks of today are left out, and a missing verse is told', () async {
    final arabic = collections.singleWhere((c) => c.id == 'arabic-wikisource');
    final works = await worksOf(arabic);
    (List<String>, Map<String, int>) read(String title, String text) {
      final place = '${sha256.convert(utf8.encode('$title\n$text\n'))};=3:1';
      final result = WikisourcePages(place, language: 'ar').read([
        jsonEncode({
          'rows': [
            {
              'row_idx': 3,
              'row': {'title': title, 'text': text},
            },
          ],
        }),
      ], arabic.entry(works.first).info());
      final pack = Pack.open(result.pack.build());
      return ([for (var i = 0; i < pack.passageCount; i++) pack.passageText(i)], result.warnings);
    }

    var (lines, warnings) = read(
      'فصل المقال فيما بين الحكمة والشريعة من الاتصال',
      'بسم الله الرحمن الرحيم\nهل أوجب الشرع الفلسفة؟\nفإن الغرض من هذا القول أن نفحص.\nالمسألة التي ذكرها الشيخ',
    );
    expect(lines, [
      'بسم الله الرحمن الرحيم',
      'فإن الغرض من هذا القول أن نفحص.',
      'المسألة التي ذكرها الشيخ',
    ]);
    expect(warnings, {'heading of a modern editor left out': 1});
    (lines, warnings) = read('رسالة', 'نبذة عن الرسالة\nبعثت إلى علي\nنص الرسالة\nحاطك الله');
    expect(lines, ['حاطك الله']);
    expect(warnings, {'remark of today left out': 1});
    (lines, warnings) = read('كتاب', 'قال الشاعر:\nوقال آخر:\nقفا نبك');
    expect(lines, ['قال الشاعر:', 'وقال آخر:', 'قفا نبك']);
    expect(warnings, {'verse missing in the source': 1});
  });

  test('the number of a printed page within a sentence is not read as text', () async {
    final arabic = collections.singleWhere((c) => c.id == 'arabic-wikisource');
    final works = await worksOf(arabic);
    (List<String>, Map<String, int>) read(String title, String text) {
      final place = '${sha256.convert(utf8.encode('$title\n$text\n'))};=3:1';
      final result = WikisourcePages(place, language: 'ar').read([
        jsonEncode({
          'rows': [
            {
              'row_idx': 3,
              'row': {'title': title, 'text': text},
            },
          ],
        }),
      ], arabic.entry(works.first).info());
      final pack = Pack.open(result.pack.build());
      return ([for (var i = 0; i < pack.passageCount; i++) pack.passageText(i)], result.warnings);
    }

    const left = 'number of a printed page left out';
    var (lines, warnings) = read(
      'موافقات الشاطبي - الجزء الأول',
      'المباح هو\n158\tأكل كذا\nوله 3 شروط',
    );
    expect(lines, ['المباح هو', 'أكل كذا', 'وله 3 شروط']);
    expect(warnings, {left: 1});
    (lines, warnings) = read('مبسوط السرخسي - الجزء الأول', 'كلها ثم أدخلها\n[ 80 ]\nفي الخابية');
    expect(lines, ['كلها ثم أدخلها', 'في الخابية']);
    expect(warnings, {left: 1});
    (lines, warnings) = read('كتاب الورع', '1 - قال رسول الله Y كن ورعا [ ص 44 ] 46\n[ ص 45 ] نعم');
    expect(lines, ['1 - قال رسول الله كن ورعا', 'نعم']);
    expect(warnings, {left: 2, 'mark of a typist left out': 1});
    // In another book such a number may be part of the text.
    (lines, warnings) = read('كتاب', 'قال\n158\tأكل كذا');
    expect(lines.join(), contains('158'));
    expect(warnings, isEmpty);
  });
}
