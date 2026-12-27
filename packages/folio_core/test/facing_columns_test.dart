import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

/// The columns [odd], [odd] + 2 … of a volume, each with the letters A to D of [words] words, one passage for [line]
/// words. The words tell their place: `501B3`.
Pack volume(String id, String language, int odd, {int pages = 4, int words = 10, int line = 5}) {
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
    final column = odd + 2 * page;
    for (final letter in ['A', 'B', 'C', 'D']) {
      pack.annotations.add(
        Annotation('milestone', at, at, {
          'unit': 'PG',
          'n': '124.$column${letter == 'A' ? '' : letter}',
        }),
      );
      for (var w = 0; w < words; w++, at++) {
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

  test('only columns of one opening face each other', () {
    // 501 and 502 stand on one page, 502 and 503 do not.
    expect(FacingColumns.of(greek, volume('l', 'la', 500, pages: 1)), isNull);
    expect(FacingColumns.of(greek, volume('l', 'la', 602)), isNull);
    expect(FacingColumns.of(greek, volume('l', 'grc', 502)), isNull);
    expect(FacingColumns.of(greek, latin), isNotNull);
    expect(standTogether(greek, latin), isTrue);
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
