import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info(String id, {String language = 'en', String references = 'bible', String? n}) =>
    PackInfo(
      id: id,
      title: id,
      language: language,
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution: id,
      source: 'test',
      references: references,
      numbering: n,
    );

const _columns = [
  'Heb Sort', 'Greek Sort', 'BSB Sort', 'Verse', 'Language', 'Word', '6', 'Translit', 'P', 'P', //
  'Str Heb', 'Str Grk', 'VerseId', 'Hdg', 'Crossref', 'Par', 'Space', 'begQ', 'BSB version', 'pnc',
  'endQ', 'footnotes', 'End text',
];

String row(
  int n,
  String word,
  String english, {
  String language = 'Hebrew',
  String verse = '',
  String head = '',
  String before = '',
  String mark = '',
  String end = '',
  String note = '',
}) => [
  language == 'Greek' ? '0' : '$n', language == 'Greek' ? '$n' : '0', '$n', '1', language, word, //
  '', '', '', '', '', '', verse, head, '', '', '', before, english, mark, end, note, '',
].join('\t');

List<String> refs(Pack p) => [for (var i = 0; i < p.passageCount; i++) p.refs[i]];

void main() {
  test('Berean tables: phrases, order, supplied words, psalm titles', () {
    final result = importBerean([
      _columns.join('\t'),
      row(3, 'אֱלֹהִים', 'God', verse: 'Genesis 1:1', head: '<p class=|hdg|>Creation'),
      row(2, 'בָּרָא', 'created'),
      row(1, 'בְּרֵאשִׁית', '{in} the beginning', mark: ',', note: 'Or <i>first</i>'),
      row(4, 'אֵת', '-', mark: ''),
      row(5, 'הַשָּׁמַיִם', '[he] said', before: '“', mark: '.', end: '”'),
      row(6, 'מִזְמוֹר', 'A Psalm', verse: 'Psalm 3:1', mark: '.'),
      row(7, 'יְהוָה', 'O LORD', before: '<span class=|reftext|><b>1</b></span>', mark: ','),
    ], info('bsb', n: 'eng'));
    final pack = Pack.open(result.pack.build());
    expect(refs(pack), ['GEN.1.1', 'PSA.3.0', 'PSA.3.1']);
    expect(pack.passageText(0), 'God created in the beginning, “he said.”');
    expect(pack.passageText(2), 'O LORD,');
    final link = pack.layer(wordLinkLayer('hbo'))!;
    expect(link.value(0), startsWith('3:'));
    expect(link.value(2), startsWith('1:'));
    // The words stand after the title in the Hebrew verse.
    expect(link.value(pack.start(2)), startsWith('2:'));
    expect(
      [for (var t = 0; t < 7; t++) pack.layer('supplied')!.value(t)].join(','),
      ',,yes,,,yes,',
    );
    expect(pack.annotationsOf(0).map((a) => a.data['text']), containsAll(['Creation', 'Or first']));
  });

  test('a Bible with one verse on each line', () {
    final result = importVerseLines(
      'Im Anfang\n\n<range>\nUnd Gott',
      'GEN 1:1\nGEN 1:2\nGEN 1:3\nGEN 1:4',
      info('b', language: 'de'),
    );
    final pack = Pack.open(result.pack.build());
    expect(refs(pack), ['GEN.1.1', 'GEN.1.4']);
    expect(result.warnings.values, [1]);
  });

  test('catalogue Quran rejects shifted or missing ayahs before alignment', () {
    final verses = [
      for (final s in suras)
        [
          for (var n = 1; n <= s.verses; n++) {'id': n, 'translation': 'word'},
        ],
    ];
    final chapters = [
      for (final s in suras) {'id': s.number, 'verses': verses[s.number - 1]},
    ];
    ImportResult read() =>
        importQuran(jsonEncode(chapters), info('q', references: 'plain'), requireComplete: true);
    expect(read().pack.passageCount, 6236);
    verses[1][1]['id'] = 1;
    expect(read, throwsFormatException);
    verses[1].removeAt(1);
    expect(read, throwsFormatException);
    chapters.removeLast();
    expect(read, throwsFormatException);
  });

  test('the Qur’an and a translation', () {
    Pack read(String field) => Pack.open(
      importQuran(
        '[{"id":112,"verses":[{"id":2,"$field":"الله الصمد","footnotes":"[1] note"}]}]',
        info('q', language: 'ar', references: 'plain'),
      ).pack.build(),
    );
    for (final field in ['text', 'translation']) {
      final pack = read(field);
      expect(refs(pack), ['112.2']);
      expect(pack.tokenCount, 2);
      expect(pack.annotationsOf(0).single.type, 'note');
    }
  });

  group('USFM', () {
    const source = r"""\id PSA A test
\h Psalms
\mt1 The Psalms
\c 3
\s A morning prayer
\r Compare Psalm 4
\d A \w Psalm|strong="H4210"\w* of David\f + \fr 3:1 \ft or: for David\f*.
\q1
\v 1 \nd \+w LORD|strong="H3068"\+w*\nd*, how \add are they\add* many!
\q2 They \w rise|strong="H6965"\w*.
\s The answer
\p
\v 2 [3:3] \x - \xo 3:2 \xt Ps 71:11\x*Many say
\p so,
\v 3-4 But thou.
\id GLO
\v 1 not a verse""";

    test('verses, titles, notes, headings and numbers', () {
      final result = importUsfm([source], info('t'));
      final pack = Pack.open(result.pack.build());
      expect(refs(pack), ['PSA.3.0', 'PSA.3.1', 'PSA.3.2', 'PSA.3.3']);
      expect(
        [for (var p = 0; p < 4; p++) pack.passageText(p)],
        ['A Psalm of David.', 'LORD, how are they many! They rise.', 'Many say so,', 'But thou.'],
      );
      List<String> values(String layer, int p) => [
        for (var t = pack.start(p); t < pack.end(p); t++) pack.layer(layer)!.value(t),
      ];
      expect(values('strong', 1), ['H3068', '', '', '', '', '', 'H6965']);
      expect(values('supplied', 1), ['', '', 'yes', 'yes', '', '', '']);
      String notes(int p) =>
          pack.annotationsOf(p).map((a) => '${a.type}: ${a.data['text']}').join('; ');
      expect(notes(0), contains('head: A morning prayer'));
      expect(notes(0), contains('note: or: for David'));
      expect(notes(1), isEmpty);
      expect(notes(2), 'head: The answer');
      expect(result.warnings.keys, contains('several verses in one'));
    });

    test('numbers can be left out', () {
      final pack = Pack.open(importUsfm([source], info('t'), strongs: false).pack.build());
      expect(pack.layerNames, isNot(contains('strong')));
    });

    test('the way of counting verses is recognised', () {
      String psalms(int third, int later) => '\\id PSA\n\\c 3\n\\v $third x\n\\c 22\n\\v $later x';
      expect(guessNumbering([psalms(8, 31)], 'de'), 'eng');
      expect(guessNumbering([psalms(9, 32)], 'de'), isNull);
      expect(guessNumbering([psalms(9, 6)], 'la'), 'vul');
      expect(guessNumbering([psalms(9, 6)], 'grc'), 'lxx');
    });
  });

  test('treebanks give word forms', () {
    final words = readTreebank(
      '# text\n'
      '1-2\tوبالكتاب\t_\t_\t_\n'
      '1\tو\tو\tCCONJ\t_\n'
      '2\tالكتاب\tكتاب\tNOUN\t_\n'
      '3\t.\t.\tPUNCT\t_\n\n'
      '1\talioquin\talioqui(n)\tADV\t_\n',
    ).toList();
    expect(words, [(form: 'وبالكتاب', lemma: 'كتاب'), (form: 'alioquin', lemma: 'alioqui')]);
  });
}
