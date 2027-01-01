import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  WordLink link(int index, {int from = 2, double score = .8}) =>
      (source: from, target: index, score: score);
  test('keeps target order and distinguishes repeated source occurrences', () {
    final links = [link(3), link(2, score: .6), link(0, from: 1)];
    final hit = linkedWordSpan(2, 4, links)!;
    expect((hit.start, hit.end), (2, 4));
    expect(hit.scores, [.6, .8]);
    expect(linkedWordSpan(1, 4, links)!.start, 0);
    expect(linkedWordSpan(0, 4, links), isNull);
  });
  test('abstains on shared, split, repeated, long or malformed spans', () {
    for (final links in [
      [link(0), link(0, from: 1)],
      [link(0), link(2)],
      [link(0), link(0), link(2)],
      [link(0), link(1), link(2), link(3)],
      [link(-1)],
      [link(4)],
      [link(0, score: double.nan)],
    ]) {
      expect(linkedWordSpan(2, 4, links), isNull);
    }
  });
}
