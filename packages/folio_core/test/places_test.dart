import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

/// A text of one word to a passage, with marks before the words that are named.
Pack marked(List<(int, String, String, String?)> marks, {int words = 12, String? edition}) {
  final builder = PackBuilder(
    PackInfo(
      id: 'print',
      title: 'Print',
      edition: edition,
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'nobody',
      source: 'test',
    ),
  );
  for (var i = 0; i < words; i++) {
    builder
      ..passage('p${i + 1}')
      ..token('verbum', after: ' ');
  }
  builder.annotations.addAll([
    for (final (at, unit, n, book) in marks)
      Annotation('milestone', at, at, {'unit': unit, 'n': n, 'witness': ?book}),
  ]);
  return Pack.open(builder.build());
}

void main() {
  // Column 823 has the letters B and D, column 824 has none.
  final migne = marked([
    (0, 'PL', '199.823', null),
    (2, 'PL', '199.823B', null),
    (4, 'PL', '199.823D', null),
    (6, 'PL', '199.824', null),
    (9, 'PL', '200.11', null),
  ], edition: 'Migne, Patrologia Latina 199–200');
  final leaves = marked([
    (0, leafUnit, '12ra', null),
    (2, leafUnit, '12rb', null),
    (4, leafUnit, '12v', null),
    (6, leafUnit, '13r', null),
  ]);
  List<int> at(Pack pack, String ref) => [for (final p in pack.resolve(ref)) p + 1];

  test('parts of a column', () {
    expect(at(migne, 'PL 199, 823'), [1, 2, 3, 4, 5, 6]);
    expect(at(migne, '199.823'), [1, 2, 3, 4, 5, 6]);
    expect(at(migne, 'PL 199, 823 B'), [3, 4]);
    expect(at(migne, '199,823b'), [3, 4]);
    expect(at(migne, '823 D'), [5, 6]);
    // The first part begins with the column, and the third was not found.
    expect(at(migne, 'PL 199, 823 A'), [1, 2]);
    expect(at(migne, 'PL 199, 823 C'), [3, 4]);
    expect(at(migne, 'PL 199, 824 C'), [7, 8, 9]);
    expect(at(migne, 'PL 199, 823 B-D'), [3, 4, 5, 6]);
    expect(at(migne, 'PL 199, 823 D – 824 A'), [5, 6, 7, 8, 9]);
    expect(at(migne, 'PL 199, 900 B'), isEmpty);
  });

  test('a column goes on below a heading', () {
    final pack = marked([
      (0, 'PL', '5.11', null),
      (2, 'PL', '5.12', null),
      (4, 'PL', '5.11', null),
      (4, 'PL', '5.11C', null),
      (6, 'PL', '5.12', null),
      (6, 'PL', '5.12C', null),
      (8, 'PL', '5.13', null),
    ]);
    expect(at(pack, 'PL 5, 11'), [1, 2, 5, 6]);
    expect(at(pack, 'PL 5, 12'), [3, 4, 7, 8]);
    expect(at(pack, 'PL 5, 11 C'), [5, 6]);
  });

  test('leaves that a source names in another way', () {
    Pack withMarks(List<Annotation> marks) {
      final b = PackBuilder(marked(const []).info);
      for (var i = 1; i <= 8; i++) {
        b
          ..passage('$i')
          ..token('w$i');
      }
      b.annotations.addAll(marks);
      return Pack.open(b.build());
    }

    final tei = withMarks([
      Annotation('page', 0, 0, const {'n': '12r'}),
      Annotation('column', 0, 0, const {'n': 'a'}),
      Annotation('column', 2, 2, const {'n': 'b'}),
      Annotation('page', 4, 4, const {'n': '12v'}),
      Annotation('page', 6, 6, const {'n': '13'}),
      Annotation('column', 6, 6, const {'n': 'a'}),
    ]);
    expect(at(tei, 'fol. 12rb'), [3, 4]);
    expect(at(tei, '12r'), [1, 2, 3, 4]);
    expect(citedPlace(tei, 2, 5), 'fol. 12rb–v');

    final one = withMarks([
      Annotation('milestone', 0, 0, const {'unit': 'altpage', 'n': 'f. 65r'}),
      Annotation('milestone', 3, 3, const {'unit': 'altpage', 'n': 'f. 65v'}),
      Annotation('milestone', 5, 5, const {'unit': 'numbering', 'n': '3R'}),
    ]);
    expect(at(one, 'fol. 65v'), [4, 5, 6, 7, 8]);
    expect(citedPlace(one, 0, 1), 'fol. 65r');
    expect(withMarks(const []).places, isEmpty);
  });

  test('sides and columns of a leaf', () {
    expect(at(leaves, '12rb'), [3, 4]);
    expect(at(leaves, 'fol. 12r'), [1, 2, 3, 4]);
    expect(at(leaves, '12'), [1, 2, 3, 4, 5, 6]);
    expect(at(leaves, 'f. 12 verso'), [5, 6]);
    expect(at(leaves, 'fol. XIIv'), [5, 6]);
    expect(at(leaves, 'fol. 12rb–v'), [3, 4, 5, 6]);
    expect(at(leaves, '12v-13r'), [5, 6, 7, 8, 9, 10, 11, 12]);
    expect(at(leaves, '12ra-b'), [1, 2, 3, 4]);
  });

  test('two books with leaves of their own', () {
    final pack = marked([
      (0, leafUnit, '1r', 'P'),
      (0, leafUnit, '7v', 'S'),
      (5, leafUnit, '1v', 'P'),
      (8, leafUnit, '8r', 'S'),
    ]);
    expect(at(pack, '1r'), [1, 2, 3, 4, 5]);
    expect(at(pack, 'S 7v'), [1, 2, 3, 4, 5, 6, 7, 8]);
    expect(citedPlace(pack, 6, 7), 'P: fol. 1v; S: fol. 7v');
  });

  test('a passage is cited by the place where it stands', () {
    expect(citedPlace(migne, 0, 1), 'PL 199, 823');
    expect(citedPlace(migne, 3, 4), 'PL 199, 823 B');
    expect(citedPlace(migne, 3, 5), 'PL 199, 823 B–D');
    expect(citedPlace(migne, 0, 3), 'PL 199, 823 A–B');
    expect(citedPlace(migne, 5, 7), 'PL 199, 823 D–824');
    expect(citedPlace(migne, 7, 10), 'PL 199, 824 – 200, 11');
    expect(citedPlace(leaves, 1, 2), 'fol. 12ra');
    expect(citedPlace(leaves, 1, 5), 'fol. 12ra–v');
    expect(citedPlace(leaves, 5, 7), 'fol. 12v–13r');
    expect(citedPlace(marked([(0, leafUnit, '2.3r', null)]), 0, 1), 'vol. 2, fol. 3r');
    expect(citedPlace(marked([(0, leafUnit, '100a', null)]), 0, 1), 'p. 100a');
    expect(citedPlace(marked([(0, 'line', '5', null)]), 0, 1), isNull);
  });

  test('what a reader writes', () {
    expect(writtenPlace('PG 160, 346'), '160.346');
    expect(writtenPlace('PL XXXII, col. 661 c'), '32.661C');
    expect(writtenPlace('vol. II, fol. 3v'), '2.3v');
    expect(writtenPlace('fol. 12 r, col. b'), '12rb');
    expect(writtenPlace('p. 12'), '12');
    expect(writtenPlace('S. 181 a'), '181a');
    expect(writtenPlace('12'), isNull);
    expect(writtenPlace('Mk 1,3'), isNull);
    expect(writtenPlace('civ'), isNull);
  });
}
