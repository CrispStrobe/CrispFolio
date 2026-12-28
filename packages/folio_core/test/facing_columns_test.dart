import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

/// The columns [odd], [odd] + 2 … of a volume, each with the letters A to D of [words] words, one passage for [line]
/// words. The words tell their place: `501B3`. With [step] 1 it has every column,
/// and those between with [stray] words, if given.
Pack volume(
  String id,
  String language,
  int odd, {
  int pages = 4,
  int words = 10,
  int line = 5,
  int step = 2,
  int? stray,
}) {
  final pack = PackBuilder(
    PackInfo(
      id: id,
      title: 'Patrologia Graeca 124',
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'nobody',
      source: 'test',
    ),
  );
  var at = 0;
  for (var page = 0; page < pages; page++) {
    final column = odd + step * page;
    for (final letter in ['A', 'B', 'C', 'D']) {
      pack.annotations.add(
        Annotation('milestone', at, at, {
          'unit': 'PG',
          'n': '124.$column${letter == 'A' ? '' : letter}',
        }),
      );
      for (var w = 0; w < (page.isOdd ? stray ?? words : words); w++, at++) {
        if (at % line == 0) pack.passage('$id${at ~/ line}');
        pack.token('$column$letter$w', after: at % 5 == 4 ? '. ' : ' ');
      }
    }
  }
  return Pack.open(pack.build());
}

void main() {
  final greek = volume('g', 'grc', 501);
  // The Latin has half as many words again.
  final latin = volume('l', 'la', 502, words: 15, line: 30);
  String shown(Pack pack, Iterable<Stretch> parts) =>
      [for (final s in parts) stretchText(pack, s)].join(' ');

  test('a line has the words beside it, at the same height', () {
    // The second half of 503B stands beside the second half of 504B.
    final p = greek.passageOf(40 + 15);
    expect(greek.passageText(p), startsWith('503B5'));
    final beside = shown(latin, partBeside(greek, p, latin));
    expect(beside, startsWith('504B8'));
    expect(beside, endsWith('504B14.'));
    expect(alignedLines(greek, p, latin), hasLength(1));
  });

  test('a longer passage is divided into sentences, also the other way round', () {
    final lines = alignedLines(latin, 0, greek);
    expect(lines.length, greaterThan(1));
    expect(shown(latin, [for (final l in lines) ?l.source]), latin.passageText(0));
    expect(shown(greek, [for (final l in lines) ...l.other]), startsWith('501A0'));
    expect(shown(greek, [for (final l in lines) ...l.other]), endsWith('501B9.'));
    final only = onlyBeside(latin, 0, greek);
    expect([...only.before, ...only.after], isEmpty);
  });

  test('where one of the two lacks a letter, the part before it goes on', () {
    final pack = PackBuilder.from(latin);
    pack.annotations.removeWhere((a) => a.data['n'] == '124.502B');
    final gap = Pack.open(pack.build());
    // 501A and 501B stand beside what is left of 502, up to its C.
    expect(shown(gap, partBeside(greek, 0, gap)), startsWith('502A0'));
    expect(shown(gap, partBeside(greek, 3, gap)), endsWith('502B14.'));
  });

  test('names tell more exactly where the translation stands', () {
    Pack named(Pack pack, int at, String name) {
      final text = pack.layer('text')!;
      return Pack.open(
        (PackBuilder.from(pack)
              ..layer('text', [
                for (var t = 0; t < pack.tokenCount; t++) t == at ? name : text.value(t),
              ])
              ..layer('form', [
                for (var t = 0; t < pack.tokenCount; t++) t == at ? name : text.value(t),
              ]))
            .build(),
      );
    }

    // Both in the letter A, but not at the same height.
    final a = named(greek, 5, 'Θεόκτιστος'), b = named(latin, 3, 'Theoctistus');
    expect(shown(b, partBeside(a, 1, b)), startsWith('Theoctistus 502A4'));
    expect(shown(b, partBeside(a, 0, b)), '502A0 502A1 502A2');
    // A name that stands twice tells nothing.
    expect(shown(latin, partBeside(greek, 1, latin)), startsWith('502A8'));
  });

  group('with words that are known to render each other', () {
    // Each letter of the Greek has thirty words that stand nowhere else, the Latin the same in another order after a
    // remark of twenty words, so that what stands at the same height is wrong.
    String invented(int n, String letters) =>
        '$n'.padLeft(3, '0').split('').map((d) => letters[int.parse(d)]).join();
    String inGreek(int n) => invented(n, 'αβγδεθκλμν');
    String inLatin(int n) => invented(n, 'abcdefghil');
    const order = [1, 0, 2, 4, 3, 5, 6, 8, 7, 9];
    Pack told(String id, String language, int odd, List<String> words) {
      final all = [...words];
      final pack = volume(id, language, odd, words: words.length ~/ 16, line: words.length ~/ 16);
      return Pack.open(
        (PackBuilder.from(pack)
              ..layer('text', all)
              ..layer('form', all))
            .build(),
      );
    }

    Pack greek() => told('g', 'grc', 501, [for (var n = 0; n < 480; n++) inGreek(n)]);
    Pack latin() => told('l', 'la', 502, [
      for (var k = 0; k < 480; k += 10) ...[
        if (k % 30 == 0)
          for (var i = 0; i < 20; i++) 'nota',
        for (final i in order) inLatin(k + i),
      ],
    ]);
    String word(Pack pack, int t) => pack.layer('text')!.value(t);
    setUp(
      () => WordPairs.greekLatin = WordPairs.parse(
        [for (var n = 0; n < 480; n++) '${inGreek(n)} ${inLatin(n)}6070', ''].join('\n'),
      ),
    );
    tearDown(() => WordPairs.greekLatin = null);

    test('these are linked, in both directions', () {
      final a = greek(), b = latin();
      expect(linked(a, b), isTrue);
      expect(hasLinks(a, b), isFalse);
      final there = linksOf(a, 8, b).take(10).toList(), back = linksOf(b, 8, a);
      expect([for (final l in there) word(b, l.word)], [for (final i in order) inLatin(240 + i)]);
      expect([for (final l in there) word(a, l.source)], [for (final i in order) inGreek(240 + i)]);
      expect(
        [for (final l in back) word(b, l.source)],
        [for (var i = 0; i < 30; i++) inLatin(240 + i)],
      );
      expect(there.every((l) => l.sure), isTrue);
      expect(word(b, interlinear(a, 8, b)[1].words.single), inLatin(241));
    });

    test(
      'one that nobody knows is linked if the words around it leave one place, but this is doubtful',
      () {
        WordPairs.greekLatin = WordPairs.parse(
          [
            for (var n = 0; n < 480; n++)
              if (n % 10 != 5) '${inGreek(n)} ${inLatin(n)}6070',
            '',
          ].join('\n'),
        );
        // In the same order, so that a single place is left.
        final a = greek(), b = told('l', 'la', 502, [for (var n = 0; n < 480; n++) inLatin(n)]);
        final there = linksOf(a, 8, b).toList(), back = linksOf(b, 8, a).toList();
        String pair(Pack one, Pack two, ({int source, int word, bool sure}) l) =>
            '${word(one, l.source)} ${word(two, l.word)} ${l.sure}';
        expect(there, hasLength(30));
        for (final n in [245, 255, 265]) {
          expect([
            for (final l in there) pair(a, b, l),
          ], contains('${inGreek(n)} ${inLatin(n)} false'));
          expect([
            for (final l in back) pair(b, a, l),
          ], contains('${inLatin(n)} ${inGreek(n)} false'));
        }
        expect(there.where((l) => l.sure), hasLength(27));
      },
    );

    test('they say where the translation stands', () {
      // How many words the places are off, all in all.
      double off() {
        final a = greek(), b = latin(), facing = FacingColumns.of(a, b)!;
        final where = {for (var t = 0; t < b.tokenCount; t++) word(b, t): t};
        var sum = 0.0;
        for (var n = 0; n < 480; n++) {
          final s = facing.beside(n == 0 ? 0 : n - 1, n + 2);
          sum += ((s.first.from + s.last.to - 1) / 2 - where[inLatin(n)]!).abs();
        }
        return sum / 480;
      }

      final better = off();
      WordPairs.greekLatin = null;
      expect(better, lessThan(off() * .6));
    });

    test('columns with wrong numbers are found all the same', () {
      final a = greek(), b = latin();
      List<String> renderings(Pack latin) => [
        for (var n = 130; n < 350; n += 10)
          shown(latin, FacingColumns.of(a, latin)!.beside(n, n + 10)),
      ];
      final right = renderings(b);
      // The same Latin, but its columns are counted a page further.
      final words = [for (var t = 0; t < b.tokenCount; t++) word(b, t)];
      final counted = renderings(told('l', 'la', 504, words));
      var same = 0;
      for (final (i, r) in right.indexed) {
        final other = counted[i].split(' ').toSet();
        if (r.split(' ').where(other.contains).length * 2 > other.length) same++;
      }
      expect(same, greaterThan(right.length * .9));
    });

    test('what stands beside one part ends where that of the next begins', () {
      final a = greek(), b = latin(), facing = FacingColumns.of(a, b)!;
      var end = 0;
      for (var t = 0; t < a.tokenCount; t += 5) {
        final beside = facing.beside(t, t + 5);
        expect(beside.first.from, end);
        end = beside.last.to;
      }
      expect(end, b.tokenCount);
    });

    test('other languages have no use for them', () {
      final a = greek(), german = volume('l', 'de', 502);
      expect(FacingColumns.of(a, german), isNotNull);
      expect(linked(a, german), isFalse);
    });
  });

  test('the words in half the room are the same', () {
    // Enough words for numbers with two and with three digits.
    final latin = [for (var n = 0; n < 9000; n++) 'verb${1000 + n}'];
    final lines = [
      'λογ ${latin[8999]}4238 ${latin[0]}0611 ${latin[17]}9900',
      'βιβλ ${latin[4000]}0099',
      for (final (n, l) in latin.indexed) 'α$n ${l}5005',
    ];
    final plain = WordPairs.parse(lines.join('\n')),
        small = WordPairs.compacted(WordPairs.compact(lines));
    List<int> shares(WordPairs p, String greek, String word) {
      final g = p.number(greek, first: true), l = p.number(word, first: false);
      final by = p.partners(g, first: true)[l]!, of = p.partners(l, first: false)[g]!;
      expect(of, by % 100 * 100 + by ~/ 100);
      return [by ~/ 100, by % 100];
    }

    for (final line in lines) {
      final [greek, ...pairs] = line.split(' ');
      expect(
        small.partners(small.number(greek, first: true), first: true),
        hasLength(pairs.length),
      );
      for (final pair in pairs) {
        final word = pair.substring(0, pair.length - 4);
        final a = shares(plain, greek, word), b = shares(small, greek, word);
        expect((a[0] - b[0]).abs() + (a[1] - b[1]).abs(), lessThan(3), reason: '$greek $word');
      }
    }
  });

  test('the words of Greek and Latin that come with the program are there', () async {
    await WordPairs.load();
    final pairs = WordPairs.greekLatin!;
    WordPairs.greekLatin = null;
    int greek(String word) => pairs.number(fold(word, 'grc'), first: true);
    int latin(String word) => pairs.number(fold(word, 'la'), first: false);
    for (final (g, l) in [
      ('θεός', 'Deus'),
      ('ἐκκλησία', 'Ecclesia'),
      ('ψυχή', 'anima'),
      ('εἰρήνη', 'pax'),
    ]) {
      expect(pairs.partners(greek(g), first: true)[latin(l)], isNotNull, reason: '$g $l');
      expect(pairs.partners(latin(l), first: false)[greek(g)], isNotNull, reason: '$l $g');
    }
    expect(pairs.partners(-1, first: true), isEmpty);
  });

  test('where whole pages face each other, the same columns do', () {
    // As in most volumes of Chrysostom.
    final a = volume('g', 'grc', 501, pages: 8, step: 1);
    final b = volume('l', 'la', 501, pages: 8, step: 1, words: 15, line: 30);
    expect(shown(b, partBeside(a, a.passageOf(40 + 15), b)), startsWith('502B8'));
    expect(shown(a, partBeside(b, b.passageOf(60), a)), startsWith('502A0'));
  });

  test('a few stray words in the columns between do not make pages that face each other', () {
    final b = volume('l', 'la', 502, pages: 7, step: 1, stray: 1);
    expect(shown(b, partBeside(greek, greek.passageOf(40 + 15), b)), startsWith('504B'));
  });

  test('only columns of one opening face each other', () {
    // 501 and 502 stand on one page, 502 and 503 do not.
    expect(FacingColumns.of(greek, volume('l', 'la', 500, pages: 1)), isNull);
    expect(FacingColumns.of(greek, volume('l', 'la', 602)), isNull);
    expect(FacingColumns.of(greek, volume('l', 'grc', 502)), isNull);
    expect(FacingColumns.of(greek, latin), isNotNull);
    expect(standTogether(greek, latin), isTrue);
  });

  test('running numbers of paragraphs do not make volumes stand together', () {
    Pack numbered(String id, String language) {
      final pack = PackBuilder(
        PackInfo(
          id: id,
          title: id,
          language: language,
          licence: Licence.parse('CC0-1.0'),
          attribution: 'nobody',
          source: 'test',
        ),
      );
      for (var p = 1; p <= 20; p++) {
        pack.passage('$p');
        for (var w = 0; w < 5; w++) {
          pack.token('w$p$w');
        }
      }
      return Pack.open(pack.build());
    }

    final latin = numbered('migne-graeca.88.la', 'la');
    expect(standTogether(numbered('migne-graeca.88', 'grc'), latin), isFalse);
    expect(standTogether(latin, numbered('migne-graeca.88', 'grc')), isFalse);
    expect(standTogether(numbered('pg88.agathias', 'grc'), latin), isFalse);
    // Other texts with the same numbers do.
    expect(standTogether(numbered('other', 'grc'), latin), isTrue);
  });

  test('volumes know each other by their ids', () {
    expect(sameVolume('pg.124'), {
      'migne-graeca.124',
      'migne-graeca.124.grc',
      'migne-graeca.124.la',
    });
    expect(sameVolume('migne-graeca.16.3'), contains('pg.16.3'));
    expect(sameVolume('migne-graeca.142.grc'), {
      'pg.142',
      'migne-graeca.142',
      'migne-graeca.142.la',
    });
    expect(sameVolume('migne-latina.124'), isEmpty);
    // The Latin of a single work is in the volume that it was taken from.
    expect(sameVolume('pg46.vita-macrinae'), {'migne-graeca.46.la'});
    expect(sameVolume('pg87-2.in-isaiam'), {'migne-graeca.87.2.la'});
  });

  test(
    'a single work, whose passages have the numbers of the columns, has its Latin beside it',
    () {
      final pack = PackBuilder(
        PackInfo(
          id: 'pg124.epistola',
          title: 'Epistola',
          language: 'grc',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'nobody',
          source: 'test',
        ),
      );
      for (final place in ['501.1', '501.2', '503.1']) {
        pack.passage(place);
        for (var w = 0; w < 10; w++) {
          pack.token('ᾶ$place$w');
        }
      }
      final work = Pack.open(pack.build());
      // Two columns are few, but they are all that it has.
      expect(standTogether(work, latin), isTrue);
      expect(shown(latin, partBeside(work, 0, latin)), startsWith('502A0'));
      expect(shown(latin, partBeside(work, 1, latin)), endsWith('502D14.'));
      expect(shown(latin, partBeside(work, 2, latin)), startsWith('504A0'));
    },
  );
}
