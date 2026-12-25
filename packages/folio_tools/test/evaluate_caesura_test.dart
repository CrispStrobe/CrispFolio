import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import '../tool/evaluate_caesura.dart';

void main() {
  test('scores the source word and syllable, not just the foot', () {
    const text = 'Arma virumque cano Troiae qui primus ab oris';
    String row(String ref, String label) => jsonEncode({
      'ref': ref,
      'text': text,
      'scheme': 'DDSSD',
      'cuts': [label],
      'punctuated': [label],
    });
    final result = scoreCuts([row('a', '3.1.7.2'), row('b', '3.1.7.3')], (line) {
      expect(line, text);
      return scanLatinHexameter(line);
    });
    expect(result['unique'], 2);
    expect(result['uniqueExact'], 1);
    expect(result['punctuatedExact'], 1);
    expect(result['schemeExact'], 2);
    expect(
      () => scoreCuts([row('a', '3.1.7.2').replaceFirst('cano', 'cano,')], scanLatinHexameter),
      throwsFormatException,
    );
  });

  test('Greek trochaic candidate and hidden punctuation stay distinct', () {
    const line = 'ἄνδρα μοι ἔννεπε μοῦσα πολύτροπον ὃς μάλα πολλά';
    final cut = scanGreekHexameter(line).suggestedCaesura;
    expect(cut, (foot: 3, offset: 2, after: 8, wordIndex: 3));
  });

  for (final (name, count, ceiling) in [('latin_prose', 30, 3), ('latin_prose_blind', 24, 5)]) {
    test('$name false positives', () {
      final path = 'test/data/$name.txt';
      final file = File(path).existsSync() ? File(path) : File('packages/folio_tools/$path');
      final rows = file.readAsLinesSync();
      expect(rows.toSet(), hasLength(count));
      expect(rows.where((s) => scanLatinHexameter(s).resolved).length, lessThanOrEqualTo(ceiling));
    });
  }
}
