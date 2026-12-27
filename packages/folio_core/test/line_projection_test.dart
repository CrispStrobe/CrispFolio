import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack make(
  String id,
  List<String> words, {
  String ref = '1094a',
  List<int> markers = const [],
  List<String>? links,
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: id,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
    ),
  );
  b.passage(ref);
  for (final (i, w) in words.indexed) {
    b.token(w, after: ' ', layers: {if (links != null) 'link:grc': links[i]});
  }
  for (final (i, at) in markers.indexed) {
    b.annotations.add(
      Annotation('milestone', at, at, {'unit': 'line', 'n': '1094a${5 * (i + 1)}'}),
    );
  }
  return Pack.open(b.build());
}

void main() {
  final source = make('grc', ['a', 'b', 'c', 'd', 'e', 'f'], markers: [2, 4]);
  test('projects expanded translations by word evidence rather than length', () {
    final tr = make(
      'en',
      ['one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight'],
      links: ['1', '1', '2', '2', '3', '4', '5', '6'],
    );
    final marks = projectLineMarkers(source, 0, tr);
    expect(marks.map((m) => m.targetToken), [4, 6]);
    expect(marks.map((m) => m.crossingWeight), [0, 0]);
    expect(tr.annotations, isEmpty);
  });
  test('reordering yields monotone suggestions and records contradicting links', () {
    final tr = make(
      'en',
      ['one', 'two', 'three', 'four', 'five', 'six'],
      links: ['1', '4', '3', '2', '6', '5'],
    );
    final marks = projectLineMarkers(source, 0, tr);
    expect(marks.length, 2);
    expect(marks[0].targetToken, lessThanOrEqualTo(marks[1].targetToken));
    expect(marks[0].crossingWeight, greaterThan(0));
    expect(marks[1].crossingWeight, 0);
  });
  test('refuses unmatched columns and one-sided or absent evidence', () {
    expect(projectLineMarkers(source, 0, make('en', ['one', 'two'], links: ['1', '2'])), isEmpty);
    expect(projectLineMarkers(source, 0, make('en', ['one', 'two'])), isEmpty);
    expect(
      projectLineMarkers(source, 0, make('en', ['one', 'two'], ref: '1094b', links: ['1', '6'])),
      isEmpty,
    );
  });
}
