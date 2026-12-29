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

  test('EIW-10: AH/CE conversion, preservation, date uncertainty, timeline & region counts', () {
    expect(ceToAhYear(622), 1);
    expect(ceToAhYear(632), 11);
    expect(ceToAhYear(750), 132);
    expect(ahToCeYear(132), 750);
    expect(formatAhCeRange(650, 700), '650–700 CE (29–81 AH)');

    final index = QuranWitnessIndex.parse(
      jsonEncode({
        'licence': 'CC-BY-4.0',
        'credit': 'Early Islamic Works',
        'v': [for (final s in suras) s.verses],
        'mss': [
          {
            'id': 'complete-ms',
            'name': 'Complete Codex',
            'date': '650–700',
            'early': 650,
            'late': 700,
            'script': ['Hijazi'],
            'material': 'Parchment',
            'region': 'Egypt',
            'p': 'exact',
            'pen': false,
            'r': [
              [0, 6235],
            ],
          },
          {
            'id': 'wide-fragment',
            'name': 'Wide-dated Fragment',
            'date': '650–820',
            'early': 650,
            'late': 820,
            'script': ['Kufic'],
            'material': 'Parchment',
            'region': 'Syria',
            'p': 'partial',
            'pen': false,
            'r': [
              [0, 12],
            ],
          },
          {
            'id': 'pen-trial',
            'name': 'Writing Exercise',
            'date': '700–750',
            'early': 700,
            'late': 750,
            'script': ['Hijazi'],
            'material': 'Papyrus',
            'region': 'Egypt',
            'p': 'exact',
            'pen': true,
            'r': [
              [0, 3],
            ],
          },
        ],
      }),
    );

    final all = index.select(includeUncertain: true);
    expect(all.firstWhere((m) => m.id == 'complete-ms').preservation, 'complete');
    expect(all.firstWhere((m) => m.id == 'wide-fragment').preservation, 'fragment');
    expect(all.firstWhere((m) => m.id == 'wide-fragment').isDateUncertain, isTrue);
    expect(all.firstWhere((m) => m.id == 'pen-trial').preservation, 'exercise');

    // Exclude uncertain dates filters out >100-year span.
    expect(index.select(excludeUncertainDates: true).map((m) => m.id), ['complete-ms']);
    // Preservation filter selects writing exercises explicitly.
    expect(index.select(preservation: 'exercise').map((m) => m.id), ['pen-trial']);

    final bins = index.timeline(index.select(), stepYears: 50);
    expect(bins, hasLength(2));
    expect(bins[0].startCe, 700);
    expect(bins[0].count, 1);
    expect(bins[1].startCe, 800);
    expect(bins[1].count, 1);

    final regions = index.regionCounts(all);
    expect(regions.first.region, 'Egypt');
    expect(regions.first.count, 2);
  });
}
