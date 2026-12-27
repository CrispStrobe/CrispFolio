import 'dart:convert';

import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:test/test.dart';

void main() {
  test('the native protocol preserves line diagnostics and rejects false matches', () {
    const rows = '{"status":"separator"}\r\n{"status":"needs_vowels"}\n';
    expect(parseArud(rows, 2).last['status'], 'needs_vowels');
    for (final bad in [rows, 'bad', '{}', '{"status":"unknown"}', '{"status":"exact"}']) {
      expect(() => parseArud(bad, 1), throwsA(isA<UserError>()));
    }
    final row = {
      'status': 'first',
      'first': '01',
      'second': '10',
      'ending': 'رم',
      'matches': <Json>[],
      'review': [
        {'form': 'test', 'name': 'test', 'half': 1, 'position': 2, 'pattern': 'foot'},
      ],
    };
    expect(parseArud(jsonEncode(row), 1).single, row);
    row['status'] = 'exact';
    expect(() => parseArud(jsonEncode(row), 1), throwsA(isA<UserError>()));
    row['review'] = <Json>[];
    row['matches'] = [
      {'form': 'test', 'name': 'test', 'first': 'foot', 'second': 'foot'},
    ];
    expect(parseArud(jsonEncode(row), 1).single, row);
  });

  test('empty, oversized, binary and cancelled requests never launch a process', () async {
    for (final text in [' ', 'س\u0000', 'ب' * 32769]) {
      await expectLater(scanArud(text, CancellationToken()), throwsA(isA<UserError>()));
    }
    await expectLater(
      scanArud('ا', CancellationToken()..cancel()),
      throwsA(isA<CancelledException>()),
    );
  });

  test(
    'real scanner reads both separators and keeps blank lines',
    () async {
      const text = 'كتب # قلم\r\n\nقَلَمٌ   كَتَبَ\nقَلَمٌ # كَتَبَ\n';
      final rows = await scanArud(text, CancellationToken());
      expect(rows, hasLength(4));
      expect(rows.first['status'], 'needs_vowels');
      expect(rows[1]['status'], 'separator');
      expect(rows[2]['first'], isNotEmpty);
      expect(rows[2], rows[3]);
    },
    skip: arudExecutable == null ? 'Set CRISP_ARUD_EXECUTABLE for integration' : false,
  );
}
