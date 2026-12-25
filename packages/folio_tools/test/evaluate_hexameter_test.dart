import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import '../tool/evaluate_hexameter.dart';

void main() {
  test('the Latin supplement covers 100 distinct references and both authors', () {
    const path = 'test/data/latin_verse.tsv';
    final file = File(path).existsSync() ? File(path) : File('packages/folio_tools/$path');
    final lines = file.readAsLinesSync();
    expect(lines.where((s) => s.startsWith('Aen.2.')), hasLength(65));
    expect(lines.where((s) => s.startsWith('Met.1.')), hasLength(35));
    final result = evaluate(lines, scanLatinHexameter);
    expect(result['total'], 100);
    expect(result['resolved'], 100);
    final books = result['byBook'] as Map<String, Map<String, int>>;
    expect(books['Aen.2']!['total'], 65);
    expect(books['Met.1']!['resolved'], 35);
    expect(result['exact'], greaterThanOrEqualTo(97));
  });

  test('only unsegmented text goes to the scanner and abstentions count', () {
    const line = 'μῆνιν ἄειδε θεὰ Πηληϊάδεω Ἀχιλῆος';
    final seen = <String>[];
    final result = evaluate(['a\tDDSDD\t$line', 'b\tDDDDD\tλόγος'], (text) {
      seen.add(text);
      return scanGreekHexameter(text);
    });
    expect(seen, [line, 'λόγος']);
    expect(result['accuracy'], 0.5);
    expect(result['unresolved'], ['b']);
    expect(result['correctByFoot'], [1, 1, 1, 1, 1]);
  });

  test('malformed, divided and duplicate rows fail closed', () {
    const row = 'a\tDDDDD\tλόγος';
    for (final rows in [
      <String>[],
      [row, row],
      ['a\tSSXSD\tλόγος'],
      ['a\tSSSSD\tλο|γος'],
    ]) {
      expect(() => evaluate(rows, scanGreekHexameter), throwsFormatException);
    }
  });
}
