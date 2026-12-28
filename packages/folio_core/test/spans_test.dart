import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import 'line_groups_test.dart' show text, words;

void main() {
  final poem = text('la', 'la', {
    for (final section in ['1', '2'])
      for (var n = 1; n <= 12; n++) '$section.$n': words('la', '$section$n'),
  });
  // A free translation in an order of its own: the second section, and then two parts of the first.
  final free = text('en', 'en', {
    '2': words('en', '2'),
    '1.9-12': words('en', '19'),
    '1.2-5': words('en', '12'),
    'w1': words('en', '1'),
  });
  List<String> beside(String ref) => [
    for (final p in alongside(poem, poem.find(ref).single, free)) free.refs[p],
  ];

  test('a passage with several numbers stands beside each of them', () {
    expect(beside('1.2'), ['1.2-5']);
    expect(beside('1.5'), ['1.2-5']);
    expect(beside('1.10'), ['1.9-12']);
    expect(beside('1.1'), isEmpty);
    expect(beside('1.7'), isEmpty);
    expect(beside('2.7'), ['2']);
    expect(
      [for (final p in alongside(free, free.find('1.2-5').single, poem)) poem.refs[p]],
      ['1.2', '1.3', '1.4', '1.5'],
    );
    expect(alongside(free, free.find('w1').single, poem), isEmpty);
  });

  test('the numbers that a passage has are read together', () {
    expect(partsBeside(poem, poem.find('1.3').single, free), [1, 2, 3, 4]);
    expect(partsBeside(poem, poem.find('1.7').single, free), isNull);
  });

  test('a reader finds the passage by one of its numbers', () {
    expect(free.resolve('1.4'), free.find('1.2-5'));
    expect(free.resolve('1,9'), free.find('1.9-12'));
    expect(free.resolve('1.7'), isEmpty);
  });

  test('what is a number of its own', () {
    expect(Pack.spanOf('19.2.38-47'), ('19.2', 38, 47));
    expect(Pack.spanOf('3-4'), ('', 3, 4));
    expect(Pack.spanOf('1.w3'), isNull);
    expect(Pack.spanOf('5-3'), isNull);
    expect(Pack.spanOf('1-2.5'), isNull);
  });
}
