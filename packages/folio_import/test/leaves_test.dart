import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info() => PackInfo(
  id: 'print',
  title: 'Print',
  language: 'la',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'nobody',
  source: 'test',
);

/// The words of page [n], none of which is on another.
List<String> words(int n) => [for (var i = 0; i < 40; i++) 'p${n}w$i'];

void main() {
  test('a text gets the leaves of its print from the pages of the scan', () {
    String page(List<String> words) => [
      '<OBJECT data="x" width="2000" height="3000">',
      for (var i = 0; i < words.length; i += 8)
        '<LINE>${[for (final w in words.skip(i).take(8)) '<WORD coords="0,40,20,0">$w</WORD>'].join()}</LINE>',
      '</OBJECT>',
    ].join();
    // A title, two leaves, a blank page, another volume with one leaf, and an index.
    final xml = [
      page(words(0)),
      for (var n = 1; n <= 4; n++) page(words(n)),
      page([]),
      page(words(6)),
      page(words(7)),
      page(words(8)),
    ].join();
    final pack = PackBuilder(info())..passage('1');
    for (var n = 0; n < 9; n++) {
      if (n == 5) continue;
      final all = words(n);
      if (n == 2) {
        // A word that the end of a line has cut is whole in the text.
        all.replaceRange(6, 8, ['p2w6p2w7']);
      }
      // A page on which the first words are read in another way.
      if (n == 3) all[1] = 'other';
      if (n == 7) pack.passage('2');
      all.forEach(pack.token);
    }
    final missing = markLeaves(pack, xml, [
      (first: 1, last: 4, volume: '1', leaf: 1),
      (first: 6, last: 7, volume: '2', leaf: 1),
    ]);
    expect(missing, 0);
    final made = Pack.open(pack.build());
    expect(
      [for (final a in made.places['']!) (a.data['n'], made.layer('text')!.value(a.start))],
      [
        ('1.1r', 'p1w0'),
        ('1.1v', 'p2w0'),
        ('1.2r', 'p3w0'),
        ('1.2v', 'p4w0'),
        ('2.1r', 'p6w0'),
        ('2.1v', 'p7w0'),
        // The index is on no leaf.
        ('', 'p8w0'),
      ],
    );
    expect(made.resolve('vol. II, fol. 1 verso'), [1]);
    expect(made.resolve('fol. 2v'), [0]);
    expect(citedPlace(made, 45, 46), 'vol. 1, fol. 1r');
    expect(citedPlace(made, made.tokenCount - 5, made.tokenCount), isNull);
  });
}
