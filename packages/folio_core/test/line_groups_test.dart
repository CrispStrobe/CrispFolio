import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import 'aligned_test.dart' show read;
import 'translation_test.dart' show info;

/// `[5]` within a passage is a mark that line 5 begins there.
Pack text(String id, String language, Map<String, String> passages, {String unit = 'line'}) {
  final builder = PackBuilder(info(id, language, references: 'plain'));
  for (final MapEntry(key: ref, value: words) in passages.entries) {
    builder.passage(ref);
    for (final m in RegExp(
      r'\[(\d+)\]|([\p{L}\d]+)([^\p{L}\d\[]*)',
      unicode: true,
    ).allMatches(words)) {
      if (m[1] case final n?) {
        final at = builder.tokenCount;
        builder.annotations.add(Annotation('milestone', at, at, {'unit': unit, 'n': n}));
      } else {
        builder.token(m[2]!, after: m[3]!);
      }
    }
  }
  return Pack.open(builder.build());
}

/// Six words of line [n].
String words(String language, String n) => '$language$n a$n b$n c$n d$n e$n ';

Map<String, String> lines(int count, {String book = ''}) => {
  for (var n = 1; n <= count; n++) '$book$n': words('la', '$book$n'),
};

/// The lines from [from] to [to] in English.
String prose(int from, int to, {String book = ''}) =>
    [for (var n = from; n <= to; n++) words('en', '$book$n')].join();

void main() {
  final poem = text('la', 'la', lines(40));
  final english = text('en', 'en', {
    '1': prose(1, 4),
    for (var n = 5; n <= 40; n += 5) '$n': prose(n, n == 40 ? 40 : n + 4),
  });

  test('a line belongs to the last number before it', () {
    expect(alongside(poem, poem.find('37').single, english), english.find('35'));
    expect(alongside(poem, poem.find('4').single, english), english.find('1'));
    expect(alongside(poem, poem.find('40').single, english), english.find('40'));
    expect(alongside(english, english.find('35').single, poem), [34, 35, 36, 37, 38]);
    expect(partsBeside(poem, 36, english), [34, 35, 36, 37, 38]);
    expect(dividedAlike(poem, english), isTrue);
    expect(dividedAlike(english, poem), isTrue);
  });

  test('each line shows its part, and the next number none of it', () {
    final shown = [
      for (var p = 34; p < 39; p++)
        for (final (_, there) in read(poem, p, english)) there,
    ].join(' ');
    expect(shown.split(RegExp(r'\s+')).where((w) => w.isNotEmpty), prose(35, 39).trim().split(' '));
    expect(read(poem, 39, english).single.$2.trim(), prose(40, 40).trim());
  });

  test('marks within a paragraph count as well', () {
    final paragraphs = text('en', 'en', {
      '1': '${prose(1, 4)}[5]${prose(5, 9)}[10]${prose(10, 14)}[15]${prose(15, 21)}',
      '22': '${prose(22, 24)}[25]${prose(25, 29)}[30]${prose(30, 33)}',
      '34': '${prose(34, 34)}[35]${prose(35, 40)}',
    });
    expect(alongside(poem, 11, paragraphs), [0]);
    expect(alongside(poem, 26, paragraphs), [1]);
    expect(stretchText(paragraphs, partBeside(poem, 9, paragraphs).single), contains('en10'));
    // The paragraph is shown group by group, each with its own lines.
    final groups = read(paragraphs, 0, poem);
    expect(groups.map((l) => l.$1).join(' '), allOf(contains('en1 '), contains('en21')));
    for (final (here, there) in groups) {
      if (here.contains('en12 ')) expect(there, isNot(contains('la4 ')));
    }
  });

  test('books that count anew, and numbers of the translation itself', () {
    final latin = text('la', 'la', {...lines(20, book: '1.'), ...lines(20, book: '2.')});
    final own = text('en', 'en', {
      for (final book in ['1.', '2.'])
        for (var n = 1; n <= 20; n += 5)
          '$book$n.${n + 90}': prose(n, n + 4, book: book).replaceAll('.', 'x'),
    });
    expect(alongside(latin, latin.find('2.8').single, own), own.find('2.6.96'));
    expect(alongside(latin, latin.find('1.20').single, own), own.find('1.16.106'));
  });

  test('a speaker belongs to the lines below', () {
    final play = text('la', 'la', {
      for (var n = 1; n <= 40; n++) ...{
        if (n % 5 == 0) '$n.speaker1': 'CHORUS ',
        '$n': words('la', '$n'),
      },
    });
    expect(
      [for (final q in alongside(english, english.find('35').single, play)) play.refs[q]],
      ['35.speaker1', '35', '36', '37', '38', '39'],
    );
  });

  test('sections that a translation leaves out are not in a group', () {
    // As long as the sections with the same numbers, so nothing renders the others.
    final some = text('en', 'en', {for (var n = 1; n <= 40; n += 5) '$n': prose(n, n)});
    expect(alongside(poem, 2, some), isEmpty);
    expect(alongside(poem, 5, some), [1]);
    // Those whose numbers are nearly all there need no groups.
    final most = text('en', 'en', lines(40)..remove('7'));
    expect(alongside(poem, 6, most), isEmpty);
  });

  test('links from before the groups were known mean the same words', () {
    final places = linkPlaces(poem, english, english.find('35').single);
    expect(places.take(6), [for (var t = poem.start(34); t < poem.end(34); t++) t]);
    // The other lines of the group can be linked now.
    expect(places, contains(poem.start(37)));

    // A translation whose own numbers are only at the end of its groups.
    final late = text('en', 'en', {
      for (var n = 1; n <= 36; n += 5) '$n.${n + 4}': prose(n, n + 4),
    });
    for (var p = 0; p < late.passageCount; p++) {
      final before = [
        for (final q in besideByNumber(late, p, poem))
          for (var t = poem.start(q); t < poem.end(q); t++) t,
      ];
      expect(linkPlaces(poem, late, p).take(before.length), before);
    }
  });

  test('a reader can link a word to any line of the group', () {
    final word = english.start(english.find('35').single) + 6, line = poem.start(35);
    final before = Pack.open(
      (PackBuilder.from(english)..layer('link:la', List.filled(english.tokenCount, ''))).build(),
    );
    final change = linkChange(before, word, word + 1, poem, {line});
    final linkedText = Pack.open(withLinks(poem, before, change.links));
    expect(linkedTo(poem, line, line + 1, linkedText), {word});
  });

  group('prose', () {
    // Sentences of very different lengths, as sections have them.
    String said(String language, int n) =>
        '${[for (var i = 0; i < 4 + n * 7 % 23; i++) '$language${n}w$i'].join(' ')}. ';
    Pack plato(String id, String language, List<List<String>> sections) => text(id, language, {
      for (final (s, paragraphs) in sections.indexed)
        for (final (p, words) in paragraphs.indexed) '${s + 1}.p${p + 1}': words,
    });
    List<List<String>> speeches(String language) => [
      for (var s = 0; s < 4; s++) [for (var p = 0; p < 6; p++) said(language, s * 6 + p)],
    ];
    String beside(Pack pack, String ref, Pack other) => [
      for (final s in partBeside(pack, pack.find(ref).single, other)) stretchText(other, s).trim(),
    ].join(' ');

    test('a section with a paragraph less is divided by its sentences', () {
      final greek = plato('la', 'la', speeches('la')), sections = speeches('en');
      sections[1] = [sections[1][0], sections[1][1] + sections[1][2], ...sections[1].skip(3)];
      final english = plato('en', 'en', sections);
      // The fourth paragraph is the third one there.
      expect(besideByNumber(greek, greek.find('2.p4').single, english), english.find('2.p4'));
      expect(beside(greek, '2.p4', english), said('en', 9).trim());
      expect(beside(greek, '2.p6', english), said('en', 11).trim());
      // The others stand beside their number.
      expect(alongside(greek, greek.find('3.p4').single, english), english.find('3.p4'));
      expect(LineGroups.of(greek, english)!.ofLines, isFalse);
      expect(dividedAlike(greek, english), isTrue);
      expect(LineGroups.of(greek, plato('en', 'en', speeches('en'))), isNull);
    });

    test('names of speakers in only one text do not matter', () {
      final greek = plato('la', 'la', speeches('la'));
      final named = text('en', 'en', {
        for (var s = 0; s < 4; s++)
          for (var p = 0; p < 6; p++) ...{
            '${s + 1}.speaker${p + 1}': p.isEven ? 'Socrates' : 'Crito',
            '${s + 1}.p${p + 1}': said('en', s * 6 + p),
          },
      });
      expect(beside(greek, '3.p4', named), 'Crito ${said('en', 15).trim()}');
    });

    test('numbers that are one off for a while are not believed', () {
      final latin = text('la', 'la', {for (var n = 1; n <= 80; n++) '$n': said('la', n)});
      // The edition leaves out a number at 30, and has one more at 55.
      final english = text('en', 'en', {
        for (var n = 1; n <= 80; n++)
          '$n': switch (n) {
            29 => said('en', 29) + said('en', 30),
            > 29 && < 55 => said('en', n + 1),
            55 => '',
            _ => said('en', n),
          },
      });
      expect(beside(latin, '10', english), said('en', 10).trim());
      expect(beside(latin, '70', english), said('en', 70).trim());
      for (final n in [35, 40, 45, 50]) {
        expect(besideByNumber(latin, n - 1, english), [n - 1]);
        expect(beside(latin, '$n', english), said('en', n).trim());
      }
    });

    test('couplets keep their numbers where only one of the books is translated', () {
      // Every third is a little longer, but in the translation the one after it.
      String couplet(String language, String n, bool long) =>
          words(language, n) * 2 + (long ? '$language$n more' : '');
      final persian = text('fa', 'fa', {
        for (final book in ['1', '2', '3'])
          for (var n = 1; n <= 600; n++) '$book.$n': couplet('fa', '$book$n', n % 3 == 0),
      });
      final english = text('en', 'en', {
        for (var n = 1; n <= 600; n++) '1.$n': couplet('en', '1$n', n % 3 == 1),
      });
      for (final n in [30, 300, 599]) {
        expect(alongside(persian, n - 1, english), [n - 1]);
        expect(beside(persian, '1.$n', english), startsWith('en1$n '));
      }
    });

    test('sections that are all of the same length keep their numbers', () {
      final latin = text('la', 'la', {for (var n = 1; n <= 40; n++) '$n': words('la', '$n')});
      final english = text('en', 'en', {for (var n = 1; n <= 40; n++) '$n': words('en', '$n')});
      expect(LineGroups.of(latin, english), isNull);
    });
  });
}
