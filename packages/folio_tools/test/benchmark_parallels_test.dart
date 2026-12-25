import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import '../tool/benchmark_parallels.dart' as bench;

void main() {
  test('ten distinct passages, a control, one target inside and one outside', () {
    final result = bench.measure([0, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10], {1, 10}, {3});
    expect(result['precision_at_10'], 0.1);
    expect(result['recall_at_10'], 0.5);
    expect(result['reciprocal_rank_at_10'], 0.5);
    expect(result['control_hits'], 1);
    expect(bench.measure([], {1}, {2})['precision_at_10'], 0);
    expect(() => bench.measure([], {1}, {1}), throwsArgumentError);
  });

  test('rank actual matches and skip unsupported lemma searches', () {
    Pack book(String id) {
      final info = PackInfo(
        id: id,
        title: id,
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'test',
        source: 'test',
      );
      final b = PackBuilder(info);
      b.passage('1');
      for (final word in ['mare', 'terra', 'caelum', 'luna']) {
        b.token(word);
      }
      b.passage('2');
      for (var i = 0; i < 1000; i++) {
        b.token('et');
      }
      return Pack.open(b.build());
    }

    final a = book('a'), b = book('b');
    final tagged = PackBuilder(b.info);
    tagged.passage('1');
    tagged.token('mare');
    tagged.passage('2');
    tagged.token('et', layers: {'lemma': 'et'});
    final incomplete = Pack.open(tagged.build());
    final skipped = bench.evaluate(incomplete, '2', incomplete, '1', '2').last;
    expect(skipped['mode'], 'lemma');
    expect(skipped['query_tagged'], isTrue);
    expect(skipped['tagged_targets'], isEmpty);
    expect(skipped, contains('skipped'));
    final rows = bench.evaluate(a, '1', b, '1', '2').toList();
    expect(rows, hasLength(4));
    for (final row in rows) {
      if (row['mode'] == 'lemma') {
        expect(row, contains('skipped'));
      } else {
        expect(row['references'], ['1']);
        expect(row['control_hits'], 0);
        expect(row['recall_at_10'], 1);
      }
    }
    expect(() => bench.evaluate(a, '1', b, '3', '2').toList(), throwsFormatException);
  });
}
