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

  test('source marks separate foot, offset, word and cumulative count', () {
    String row(
      String feet,
      String mark, {
      String text = 'Arma virumque cano Troiae qui primus ab oris',
    }) => jsonEncode({
      'ref': '$feet-$mark-$text',
      'text': text,
      'scheme': feet,
      'cuts': <String>[],
      'punctuated': <String>[],
      'marked': [mark],
    });
    final misses = <String>[];
    final result = scoreCuts(
      [
        row('DDSSD', '7.2'), // Full match at 3.1.
        row('SSSSD', '7.2'), // Same count and word, but 4.1.
        row('DSDDD', '7.2'), // Same foot, but 3.2.
        row('DDSSD', '7.3'), // Wrong word.
        row('DDSSD', '6.1'), // End of second foot.
        row('DDSSD', '7.0', text: 'alta hora'), // Abstention.
      ],
      scanLatinHexameter,
      onBoundaryMiss: misses.add,
    );
    final miss = jsonDecode(misses.single) as Map<String, dynamic>;
    expect(miss['predicted'], '3.1.7.2');
    expect(miss['gold'], '3.1.7.3');
    expect(result['sourceMarked'], 6);
    expect(result['sourceMarkedInternal'], 5);
    expect(result['sourceMarkedExact'], 3);
    expect(result['sourceMarkedFoot'], 3);
    expect(result['sourceMarkedPosition'], 2);
    expect(result['sourceMarkedFull'], 1);
    expect(result['candidateMarkedFull'], 1);
    for (final mark in ['0.1', '7.8', '16.2', '7-2']) {
      expect(() => scoreCuts([row('DDSSD', mark)], scanLatinHexameter), throwsFormatException);
    }
  });

  test('Greek trochaic candidate and hidden punctuation stay distinct', () {
    const line = 'ἄνδρα μοι ἔννεπε μοῦσα πολύτροπον ὃς μάλα πολλά';
    final cut = scanGreekHexameter(line).suggestedCaesura;
    expect(cut, (foot: 3, offset: 2, after: 8, wordIndex: 3));
  });

  test('elision scoring uses the source word index even on an unresolved line', () {
    String row(String ref, List<int> indices) => jsonEncode({
      'ref': ref,
      'text': 'alta hora',
      'scheme': 'DDDDD',
      'cuts': <String>[],
      'punctuated': <String>[],
      'elisions': indices,
    });
    final result = scoreCuts([
      row('a', [0]),
      row('b', []),
    ], scanLatinHexameter);
    expect(result['resolved'], 0);
    expect(result['elisionLines'], 2);
    expect(result['elisionExact'], 1);
    expect(result['goldElisions'], 1);
    expect(result['predictedElisions'], 2);
    expect(result['matchedElisions'], 1);
    expect(
      () => scoreCuts([
        row('a', [1]),
      ], scanLatinHexameter),
      throwsFormatException,
    );
    expect(
      () => scoreCuts([
        row('a', [0, 0]),
      ], scanLatinHexameter),
      throwsFormatException,
    );
  });

  // Each passage starts afresh at each width. Different widths overlap.
  for (final (width, count, ordinary, mixed) in [
    (6, 52, 3, 0),
    (7, 45, 8, 0),
    (8, 39, 2, 0),
    (9, 35, 2, 0),
  ]) {
    test('mixed Latin prose screening at $width words', () {
      const path = 'test/data/latin_prose_passages.txt';
      final file = File(path).existsSync() ? File(path) : File('packages/folio_tools/$path');
      final windows = <String>[];
      for (final line in file.readAsLinesSync()) {
        final words = line.split(' ');
        for (var i = 0; i + width <= words.length; i += width) {
          windows.add(words.sublist(i, i + width).join(' '));
        }
      }
      expect(windows, hasLength(count));
      expect(
        windows.where((s) => scanLatinHexameter(s).resolved).length,
        lessThanOrEqualTo(ordinary),
      );
      expect(
        windows.where((s) => scanLatinHexameter(s, mixedText: true).resolved).length,
        lessThanOrEqualTo(mixed),
      );
    });
  }

  for (final (name, count, ceiling, mixedCeiling) in [
    ('latin_prose', 30, 0, 0),
    ('latin_prose_blind', 24, 1, 0),
    ('caesar_windows', 24, 2, 0),
    ('cicero_windows', 21, 3, 2),
    ('sallust_windows', 17, 3, 0),
    ('livy_windows', 19, 1, 0),
    ('nepos_windows', 16, 1, 0),
    ('tacitus_windows', 17, 1, 0),
  ]) {
    test('$name false positives', () {
      final path = 'test/data/$name.txt';
      final file = File(path).existsSync() ? File(path) : File('packages/folio_tools/$path');
      final rows = file.readAsLinesSync();
      expect(rows, hasLength(count));
      if (name.endsWith('_windows')) {
        expect(rows.every((line) => line.split(' ').length == 7), isTrue);
      }
      expect(
        rows.where((s) => scanLatinHexameter(s, mixedText: true).resolved).length,
        lessThanOrEqualTo(mixedCeiling),
      );
      expect(rows.toSet(), hasLength(count));
      expect(rows.where((s) => scanLatinHexameter(s).resolved).length, lessThanOrEqualTo(ceiling));
    });
  }
}
