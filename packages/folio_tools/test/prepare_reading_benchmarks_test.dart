import 'package:test/test.dart';

import '../tool/prepare_reading_benchmarks.dart';

void main() {
  test('Augustine queries omit marginal references, footnotes and page numbers', () {
    final rows = augustine(
      'preface\r\n29. Dicebam hæc [Sidenote: Rom.\n13.]_non_ [209]\n30. Tum interjecto {144} signo*.\n\n       * end',
    );
    expect(rows, {'8.12.29': 'Dicebam hæc non', '8.12.30': 'Tum interjecto signo.'});
    expect(() => augustine('no markers'), throwsFormatException);
  });
  test('only selected fields are imported, and corrupted inputs fail', () {
    expect(columns(['ref\ttext\tgloss\tlemma', 'a\tb\tc\td']), ['ref\ttext\tlemma', 'a\tb\td']);
    expect(() => columns(['text\tref', 'a']).toList(), throwsFormatException);
    expect(() => verify('nt', [1, 2]), throwsFormatException);
  });
}
