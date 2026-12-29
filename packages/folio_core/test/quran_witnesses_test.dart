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
    expect(index.coverage(index.select(byYear: 650, earliest: true)).take(5), [1, 1, 1, 2, 1]);
    expect(index.forVerse('1:1', index.select(includeUncertain: true)).map((m) => m.id), [
      'one',
      'two',
    ]);
  });

  test('coverage handles unsorted, nested and disjoint intervals and the final verse', () {
    final index = QuranWitnessIndex.parse(
      jsonEncode({
        'licence': 'CC-BY-4.0',
        'credit': 'Early Islamic Works',
        'v': [for (final s in suras) s.verses],
        'mss': [
          for (final id in ['a', 'b'])
            {
              'id': id,
              'name': id,
              'date': '',
              'early': 600,
              'late': 700,
              'script': <String>[],
              'material': '',
              'region': '',
              'p': 'exact',
              'r': [
                [6235, 6235],
                [9, 17],
                [0, 2],
                [4, 5],
                [4, 4],
                [12, 18],
                [1, 1],
              ],
            },
        ],
      }),
    );
    final counts = index.coverage(index.select());
    expect(counts.take(10), [2, 2, 2, 0, 2, 2, 0, 0, 0, 2]);
    expect(counts.last, 2);
    expect(counts.where((c) => c == 2), hasLength(16));
    expect(index.ordinal('١١٤ : ٦'), 6235);
    expect(index.ordinal('۱۱۴.۶'), 6235);
    expect(QuranWitnessIndex.parseNumber('۷۵۰'), 750);
    expect(() => index.ordinal('0x1:2'), throwsFormatException);
  });

  test('one material object can cite overlapping ranges, separate from manuscripts', () {
    final index = QuranWitnessIndex.parse(
      jsonEncode({
        'licence': 'CC-BY-4.0',
        'credit': 'Early Islamic Works',
        'v': [for (final s in suras) s.verses],
        'mss': <Map<String, Object>>[],
      }),
    );
    Map<String, String> row(String id, String target) => {
      'licence': 'CC-BY-4.0',
      'credit': 'Early Islamic Works',
      'source_url': 'https://islamicworks.vercel.app/evidence/$id',
      'target': target,
      'title': id,
      'date': '',
      'region': '',
    };
    final evidence = QuranMaterialParallel.parse(
      jsonEncode([row('coin', '112:1'), row('coin', '112:1-4'), row('wall', '112:1')]),
    );
    final groups = QuranMaterialParallel.forVerse(index, '١١٢:١', evidence);
    expect(groups.map((group) => group.first.title), ['coin', 'wall']);
    expect(groups.first.map((m) => m.target), ['112:1', '112:1-4']);
    expect(
      QuranMaterialParallel.forVerse(index, '112:4', evidence).single.single.target,
      '112:1-4',
    );
    expect(QuranMaterialParallel.forVerse(index, '113:1', evidence), isEmpty);
    expect(index.forVerse('112:1', index.select()), isEmpty);
    expect(
      () => QuranMaterialParallel.parse(
        jsonEncode([
          {...row('coin', '112:1'), 'credit': 'Unknown'},
        ]),
      ),
      throwsFormatException,
    );
  });
}
