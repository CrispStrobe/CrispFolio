import 'dart:math';

import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final chance = Random(4);
  // Pages of two hundred words; what a program misread changes some lengths.
  final book = [
    for (var i = 0; i < 40; i++) [for (var k = 0; k < 200; k++) 1 + chance.nextInt(11)],
  ];
  List<int> misread(List<int> page) => [
    for (final n in page)
      if (chance.nextDouble() < .1) n + 1 else n,
  ];

  test('pages are found by the lengths of their words, also where some are missing', () {
    // Ours lacks page 20 and has page 5 twice; theirs counts from 100.
    final ours = [
      for (var i = 0; i < 40; i++)
        if (i != 20) ...[misread(book[i]), if (i == 5) misread(book[i])],
    ];
    final found = matchPages({for (var i = 0; i < 40; i++) 100 + i: misread(book[i])}, ours);
    for (var i = 0; i < 40; i++) {
      if (i == 5 || i == 20) continue;
      expect(found[100 + i], i < 5 ? i : (i < 20 ? i + 1 : i), reason: 'page $i');
    }
  });

  test('another book has none of the pages', () {
    final other = [
      for (var i = 0; i < 40; i++) [for (var k = 0; k < 200; k++) 1 + chance.nextInt(11)],
    ];
    expect(matchPages({for (final (i, p) in other.indexed) i: p}, book), isEmpty);
  });
}
