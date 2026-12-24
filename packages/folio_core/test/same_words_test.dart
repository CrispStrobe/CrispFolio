import 'dart:math';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  List<(int, int)?> places(String a, String b) => sameWords(a.split(' '), b.split(' '));

  test('words that differ or are missing get no place', () {
    expect(places('a b x c d', 'a b y z c d'), [(0, 1), (1, 1), null, (4, 1), (5, 1)]);
    expect(places('a b', 'c d'), [null, null]);
    expect(sameWords([], ['a']), isEmpty);
  });

  test('one word may be two in the other edition', () {
    expect(places('x ουτε b y', 'z ου τε b w'), [null, (1, 2), (3, 1), null]);
    expect(places('x ου τε b y', 'z ουτε b w'), [null, (1, 1), (1, 1), (2, 1), null]);
  });

  test('long texts with changes, additions and repeated words', () {
    final random = Random(7);
    // Few common words and some rare ones, as in a real text.
    String word() => random.nextBool() ? 'c${random.nextInt(20)}' : 'r${random.nextInt(4000)}';
    final a = [for (var i = 0; i < 20000; i++) word()];
    final b = <String>[], from = <int?>[];
    for (final (i, w) in a.indexed) {
      final chance = random.nextInt(100);
      if (chance == 0) continue;
      if (chance == 1) {
        b.add('other$i');
        from.add(null);
        continue;
      }
      b.add(w);
      from.add(i);
    }
    final found = sameWords(a, b);
    var right = 0;
    var before = -1;
    for (final (i, place) in found.indexed) {
      if (place == null) continue;
      expect(a[i], b[place.$1]);
      expect(place.$1, greaterThan(before));
      before = place.$1;
      if (from[place.$1] == i) right++;
    }
    expect(right / from.nonNulls.length, greaterThan(0.99));
  });
}
