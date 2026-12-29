import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('coverage ranges overlap once and uncertain witnesses remain distinguishable', () {
    // All 114 canonical chapter lengths from the core.
    Map<String, Object> row(
      String id,
      String precision,
      int early,
      int late,
      List<List<int>> ranges,
    ) => {
      'id': id,
      'name': id,
      'date': 'catalogue',
      'early': early,
      'late': late,
      'script': ['Hijazi'],
      'material': 'Parchment',
      'region': 'UK',
      'p': precision,
      'pen': false,
      'r': ranges,
    };
    final index = QuranWitnessIndex.parse(
      jsonEncode({
        'licence': 'CC-BY-4.0',
        'credit': 'Early Islamic Works',
        'v': [for (final s in suras) s.verses],
        'mss': [
          row('one', 'exact', 600, 650, [
            [0, 2],
            [1, 3],
          ]),
          row('two', 'bounds', 600, 650, [
            [0, 6235],
          ]),
          row('three', 'partial', 620, 750, [
            [3, 4],
          ]),
        ],
      }),
    );
    expect(index.ordinal('114:6'), 6235);
    expect(() => index.ordinal('114:7'), throwsFormatException);
    final selected = index.select(byYear: 650);
    expect(selected.map((m) => m.id), ['one']);
    expect(index.coverage(selected).take(5), [1, 1, 1, 1, 0]);
    expect(index.coverage(index.select(byYear: 650, earliest: true)).take(5), [
      1,
      1,
      1,
      2,
      1,
    ]);
    expect(
      index
          .forVerse('1:1', index.select(includeUncertain: true))
          .map((m) => m.id),
      ['one', 'two'],
    );
  });
}
