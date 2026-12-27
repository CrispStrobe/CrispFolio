import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import '../tool/evaluate_prose.dart';

void main() {
  test('paired windows expose churn even when the totals are unchanged', () {
    const row = {
      'windows': 10,
      'ordinary': 5,
      'mixed': 2,
      'ordinaryAdded': 2,
      'ordinaryRemoved': 2,
      'mixedAdded': 1,
      'mixedRemoved': 1,
    };
    final summary = proseSummary([row, row]);
    expect(summary['mixedAdded'], 2);
    expect(summary['mixedRemoved'], 2);
    expect(summary['ordinaryAdded'], 4);
    expect(summary['ordinaryRemoved'], 4);
    expect(
      () => proseSummary([
        row,
        {'windows': 1, 'ordinary': 0, 'mixed': 0},
      ]),
      throwsArgumentError,
    );
  });

  test('summary weights counts by window and distinguishes zero from missing', () {
    final summary = proseSummary([
      {'windows': 1, 'ordinary': 1, 'mixed': 1},
      {'windows': 9, 'ordinary': 2, 'mixed': 0},
    ]);
    expect(summary['lowerIsBetter'], isTrue);
    expect(summary['windows'], 10);
    expect(summary['ordinary'], {'accepted': 3, 'acceptancePercent': 30.0});
    expect(summary['mixed'], {'accepted': 1, 'acceptancePercent': 10.0});
    expect(proseSummary([])['mixed'], {'accepted': 0, 'acceptancePercent': null});
    expect(
      proseSummary([
        {'windows': 2, 'ordinary': 0, 'mixed': 0},
      ])['mixed'],
      {'accepted': 0, 'acceptancePercent': 0.0},
    );
  });

  test('prose windows drop each chapter tail and do not overlap', () {
    final chapters = [
      ['a', 'b', 'c', 'd', 'e'],
      ['f', 'g'],
    ];
    expect(windows(chapters, 2), ['a b', 'c d', 'f g']);
    expect(windows(chapters, 3), ['a b c']);
    expect(() => windows(chapters, 0).toList(), throwsArgumentError);
  });

  test('a book is screened across verses but separately by chapter', () {
    for (final lang in ['la', 'grc']) {
      final builder = PackBuilder(
        PackInfo(
          id: 'test',
          title: 'test',
          language: lang,
          source: 'test',
          attribution: 'test',
          licence: Licence.parse('CC0-1.0'),
        ),
      );
      for (final ref in ['ACT.1.1', 'ACT.1.2', 'ACT.2.1', 'ROM.1.1', 'ROM.1.2']) {
        builder.passage(ref);
        for (var i = 0; i < 4; i++) {
          builder.token(
            lang == 'la'
                ? 'et'
                : ref.startsWith('ROM')
                ? 'ΚΑΙ'
                : 'καί',
          );
        }
        builder.token('.');
      }
      final pack = Pack.open(builder.build());
      final rows = screen(pack, 'ACT').toList();
      expect(rows.map((r) => r['windows']), [1, 1, 1, 0]);
      expect(rows.first['chapters'], 2);
      expect(rows.first['mixed'], 0);
      final seen = <String>{};
      expect(screen(pack, 'ACT', seen: seen).first['duplicates'], 0);
      final repeated = screen(pack, 'ROM', seen: seen).first;
      expect(repeated['windows'], 0);
      expect(repeated['duplicates'], 1);
      expect(() => screen(pack, 'MAT').toList(), throwsArgumentError);
    }
  });
}
