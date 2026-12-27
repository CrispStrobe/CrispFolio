import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  Pack pack(String id, String language, List<List<String>> passages, [List<String>? links]) {
    final b = PackBuilder(
      PackInfo(
        id: id,
        title: id,
        language: language,
        licence: Licence.parse('CC0-1.0'),
        attribution: 'nobody',
        source: 'test',
        references: 'numbers',
      ),
    );
    var n = 0;
    for (final (i, words) in passages.indexed) {
      b.passage('${i + 1}');
      for (final w in words) {
        b.token(w, layers: links == null ? const {} : {linkLayer('g'): links[n++]});
      }
    }
    return Pack.open(b.build());
  }

  final greek = pack('g', 'grc', [
    ['ὁ', 'λόγος', 'ἦν'],
    ['τοῦ', 'λόγου', 'φωνή'],
    ['λόγον', 'εἶπεν'],
    ['ὁ', 'λόγος', 'οὗτος'],
  ]);
  final latin = pack(
    'l',
    'la',
    [
      ['Verbum', 'erat'],
      ['verbi', 'vox'],
      ['sermonem', 'dixit'],
      ['hoc', 'verbum'],
    ],
    ['2', '3', '2', '3', '1', '2', '3', '2?'],
  );

  test('the forms of a word are counted together, on both sides', () {
    final found = Renderings.count(greek, 1, latin).last;
    expect(found.occurrences, 4);
    expect(found.all, isTrue);
    // The last link was in doubt, so it does not count.
    expect(found.found, 3);
    expect(
      [for (final r in found.list) '${r.text} ${r.places}'],
      ['verbum [1, 4]', 'sermonem [6]'],
    );
  });

  test('it goes from the translation to the text as well', () {
    final found = Renderings.count(latin, 0, greek).last;
    expect(found.occurrences, 3);
    expect([for (final r in found.list) r.places.length], [2]);
  });

  test('of a frequent word only some places are looked at', () {
    final found = Renderings.count(greek, 1, latin, most: 2).last;
    expect((found.occurrences, found.all), (2, false));
    expect(found.list.map((r) => r.places.single), unorderedEquals([1, 6]));
  });

  group('what stays of a word without its ending', () {
    for (final (language, words) in [
      ('la', 'verbum verbi verbo verbis verborum verba'),
      ('la', 'sermo sermonis sermonem sermonibus'),
      ('la', 'ratio rationis rationem rationum'),
      ('la', 'veritas veritatis veritatem veritate'),
      ('la', 'virtus virtutis virtutem virtutibus'),
      ('la', 'corpus corporis corpora corporum'),
      ('la', 'homo hominis hominem hominibus'),
      ('la', 'sapiens sapientis sapientem sapientibus'),
      ('grc', 'λόγος λόγου λόγῳ λόγον λόγοι λόγων λόγοις λόγους'),
      ('grc', 'ψυχή ψυχῆς ψυχῇ ψυχήν ψυχαί ψυχῶν ψυχαῖς ψυχάς'),
      ('grc', 'πίστις πίστεως πίστει πίστιν'),
      ('grc', 'βασιλεύς βασιλέως βασιλεῖ βασιλέα'),
      ('grc', 'πνεῦμα πνεύματος πνεύματι πνευμάτων'),
    ]) {
      test('is the same for ${words.split(' ').first}', () {
        expect({
          for (final w in words.split(' ')) pairStem(fold(w, language), language),
        }, hasLength(1));
      });
    }

    test('is the whole of a short one', () {
      expect(
        [
          for (final w in ['est', 'dei', 'sua', 'aut']) pairStem(w, 'la'),
        ],
        ['est', 'dei', 'sua', 'aut'],
      );
    });
  });
}
