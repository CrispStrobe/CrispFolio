import 'dart:convert';
import 'package:test/test.dart';
import '../tool/evaluate_quotations.dart';

void main() {
  String row(String ref, List<String> shifts) =>
      jsonEncode({'ref': ref, 'text': 'a b', 'scheme': 'DSDDD', 'shifts': shifts});
  test('a plausible shifted reading counts once per window and once per ambiguous centre', () {
    final counts = scoreQuotations([
      row('1', ['x a', 'b y']),
      row('2', []),
    ], (s) => s == 'a b' ? 'DSDDD' : 'SSDDD');
    expect(counts['exact'], 2);
    expect(counts['distinctExact'], 1);
    expect(counts['shiftedResolved'], 2);
    expect(counts['exactWithShifts'], 1);
    expect(counts['exactWithResolvedShift'], 1);
  });
  test('reject duplicate contexts, changed widths and empty samples', () {
    for (final rows in <List<String>>[
      [],
      [row('1', []), row('1', [])],
      [
        row('1', ['x']),
      ],
    ]) {
      expect(() => scoreQuotations(rows, (_) => null), throwsFormatException);
    }
  });
}
