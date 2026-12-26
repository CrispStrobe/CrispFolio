import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import '../tool/evaluate_prose.dart';

void main() {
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
