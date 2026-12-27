import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_import/src/church.dart';
import 'package:test/test.dart';

void main() {
  final entries = catalogue.where((e) => e.info().id.startsWith('church.')).toList();
  Pack read(String format, String text, {String id = 'church.friedberg-ii'}) {
    final bytes = utf8.encode(text);
    final info = entries.singleWhere((e) => e.info().id == id).info();
    return Pack.open(
      importChurch(
        info,
        bytes,
        sha256.convert(bytes).toString(),
        format,
        divisions: ['iii'],
      ).pack.build(),
    );
  }

  test('church editions pin sources and keep NC-SA out of the store', () async {
    expect(entries.length, storeBuild ? 24 : 29);
    for (final entry in entries) {
      final i = entry.info();
      expect(i.source, contains('/${i.revision}/'));
      expect(i.revision, matches(r'^[0-9a-f]{40}$'));
      expect(i.licence.openCorpus, isTrue);
      expect(
        i.licence.storeSafe,
        !i.id.startsWith('church.lila-') &&
            !{'church.trent-la', 'church.trent-chanut-fr'}.contains(i.id),
      );
      await expectLater(entry.build((url, {range}) async => Uint8List(0)), throwsFormatException);
    }
  });

  test('CIC verifies all five books and keeps headings outside the text', () {
    final rows = [
      for (final (book, start, end) in [
        (1, 1, 86),
        (2, 87, 725),
        (3, 726, 1551),
        (4, 1552, 2194),
        (5, 2195, 2414),
      ])
        for (var n = start; n <= end; n++)
          {
            'canon': n,
            'book': book,
            'page': book + 2,
            'text': 'Lex',
            if (n == start) 'heading': 'Liber',
          },
    ];
    Pack build() => read('cic1917', rows.map(jsonEncode).join('\n'), id: 'church.cic1917');
    final p = build();
    expect(p.tokenCount, 2414);
    expect(p.annotations[86].data['heading'], 'Liber');
    expect(p.annotations[87].data.containsKey('heading'), isFalse);
    expect(p.find('2414').single, 2413);
    final original = rows[87];
    for (final change in [
      {'canon': 87},
      {'canon': 89},
      {'book': 1},
      {'text': ' '},
      {'page': 3},
      {'page': 578},
    ]) {
      rows[87] = {...original, ...change};
      expect(build, throwsFormatException);
    }
    rows[87] = original;
    rows.removeLast();
    expect(build, throwsFormatException);
  });

  test('Friedberg citation and editorial evidence stay separate from base words', () {
    final row = jsonEncode({
      'id': 'X 3.5.12',
      'text': 'Verbum est',
      'summarium': 'Editorial',
      'umbrueche': [
        {'spalte': 468},
      ],
      'korrekturen': <Object>[],
      'unsicher': [1],
      'kursiv': <Object>[],
    });
    final p = read('friedberg', row);
    expect(p.refs[0], 'X.3.5.12');
    expect(p.annotations.single.data['parallel'], contains('decretales-03.txt#L'));
    for (final pair in {
      'X 1.9.1': 1769,
      'X 2.28.46': 3180,
      'X 2.28.57': 3268,
      'X 5.17.2': 2994,
    }.entries) {
      final linked = read('friedberg', row.replaceFirst('X 3.5.12', pair.key));
      expect(linked.annotations.single.data['parallel'], endsWith('#L${pair.value}'));
    }
    final sixth = read('friedberg', row.replaceFirst('X 3.5.12', 'VI 3.5.12'));
    expect(sixth.annotations.single.data['parallel'], isNull);
    expect(p.tokenCount, 2);
    expect(p.annotations.single.data['umbrueche'], contains('468'));
    expect(p.annotations.single.data['unsicher'], '[1]');
    expect(() => read('friedberg', '$row\n$row'), throwsFormatException);
  });

  test('CIC extracts preserve canon and paragraph numbers', () {
    final p = read(
      'canon',
      '<TEI><body><div n="864"><head>Can.</head><p>Unum</p><p>Duo</p></div></body></TEI>',
    );
    expect(p.refs[1], '864.2');
    expect(p.tokenCount, 2);
  });

  test('ThML notes and unrelated divisions do not inflate concordance counts', () {
    const xml =
        '<ThML><DC.Rights>Public Domain</DC.Rights><div1 id="ii"><p>skip</p></div1>'
        '<div1 id="iii"><p id="iii-p1">One<note><p>note</p></note> <i>two</i></p></div1></ThML>';
    final p = read('schaff', xml);
    expect(p.passageCount, 1);
    expect(p.tokenCount, 2);
    expect(p.annotations.single.data['notes'], contains('note'));
    expect(
      () => read('schaff', xml.replaceFirst('Public Domain', 'Unknown')),
      throwsFormatException,
    );
  });

  test('Greek contents and supplied Strong guesses do not enter the base text', () {
    final p = read(
      'osis',
      '<osis><div><p>index</p><div type="section" osisID="I"><p><w lemma="strong:G1">λόγος</w> .</p></div></div></osis>',
      id: 'church.eusebius-grc',
    );
    expect(p.passageText(0), 'λόγος.');
    expect(p.layer('strong'), isNull);
  });

  test('LiLa parent terminals are counted once and keep component evidence', () {
    String terminal(String id, String word) =>
        '<x/Paragraphus_1/Sentence_2/$id>\n  a powla:Terminal;\n  powla:hasStringValue "$word";';
    final a = terminal('s2t1-2', 'suisque'),
        b = terminal('s2t1-2/s2t1', 'suis'),
        c = terminal('s2t1-2/s2t2', 'que');
    final p = read('lila', [a, b, c].join('\n\n'));
    expect(p.tokenCount, 1);
    expect(p.refs[0], '1.2');
    expect(p.layer('lila-components')!.value(0), contains('suis'));
    expect(() => read('lila', b), throwsFormatException);
    final ambiguous = terminal('s2t3', 'one", "two');
    final q = read('lila', [a, ambiguous].join('\n\n'));
    expect(q.tokenCount, 1);
    expect(q.passageText(0), contains('[…]'));
    expect(jsonDecode(q.annotations.single.data['readings']!), ['one', 'two']);
  });
  test('document headings survive as metadata outside the base words', () {
    final rows = jsonEncode({
      'chapters': [
        {
          'title': 'An act',
          'subtitle': 'Issued in 1542',
          'paragraphs': ['## Heading', 'One', 'Two'],
        },
      ],
    });
    final p = read('council', rows);
    expect(p.refs[0], 'iii.1');
    expect(p.tokenCount, 2);
    expect(p.annotations.first.data['heading'], 'Heading');
    expect(() => read('council', '{"chapters":[]}'), throwsFormatException);
  });

  test('Heidelberg keeps both printed 73s and checks the baptism incipit', () {
    final source = [
      for (var i = 1; i <= 129; i++)
        i == 74 ? '73.  Are infants also to be baptized?' : '$i.  Question?',
    ].join('\n');
    final p = read('heidelberg', source, id: 'church.heidelberg-en');
    expect(p.passageCount, 129);
    expect(p.passageText(p.find('HC.74').single), startsWith('73. Are infants'));
    expect(p.annotations[73].data['printed'], '73');
    expect(
      () =>
          read('heidelberg', source.replaceFirst('infants', 'others'), id: 'church.heidelberg-en'),
      throwsFormatException,
    );
  });

  test('catalogue links translations to the correct work and location', () async {
    final texts = await corpusTexts(collections.where((c) => {'first1k', 'csel'}.contains(c.id)));
    final corpus = corpusOf(texts);
    final works = corpus.authors.expand((a) => a.works);
    WorkGroup<CorpusText> by(String id) =>
        works.singleWhere((w) => w.variants.any((v) => v.id == id) && !w.holdsMore(id));
    final history = by('tlg2018.tlg002.1st1k-grc1');
    expect(history.placeIn('church.npnf2-01'), 'iii.vi.i-p1');
    expect(history.placeIn('church.eusebius-de'), '1.1');
    expect(by('tlg2018.tlg020.1st1k-grc1').placeIn('church.npnf2-01'), 'iv.vi.i.i-p1');
    expect(by('stoa0040.stoa001.opp-lat1').placeIn('church.augustine-fr'), '1.1');
    expect(by('church.augsburg-de'), same(by('church.augsburg-en')));
    expect(by('church.apology-de'), same(by('church.apology-en')));
    expect(by('church.heidelberg-de'), same(by('church.heidelberg-en')));
    expect(works.where((w) => w.placeIn('church.leo-xiii') != null), hasLength(30));
    final decree = works.singleWhere((w) => w.placeIn('church.trent') == 'XXV.3');
    expect(decree.placeIn('church.trent-la'), storeBuild ? isNull : 'LA.XXV.2');
    expect(decree.placeIn('church.trent-chanut-fr'), storeBuild ? isNull : 'FR.XXV.1');
    final vatican = works.singleWhere((w) => w.placeIn('church.vatican-i') == 'PastorAeternus.1');
    expect(vatican.languages.single.translators.single.translator, 'Henry Edward Manning');
  });
}
