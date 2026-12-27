import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import '../tool/align_passages.dart';

Pack plain(String language, String text) => readEdition('input.txt', language, utf8.encode(text));

void main() {
  test('unequal paragraph counts preserve every token in both directions', () {
    final a = plain('de', 'Die Sonne scheint.\n\nDer Mond erscheint.\n\nDie Sterne leuchten.');
    final b = plain('fr', 'Le soleil brille. La lune apparaît. Les étoiles brillent.');
    for (final (source, target) in [(a, b), (b, a)]) {
      final result = alignPassages(source, target);
      expect(result['status'], 'candidates-only');
      final rows = result['rows']! as List<Map<String, Object>>;
      expect(rows.any((r) => r.containsKey('source') && r.containsKey('target')), isTrue);
      for (final (side, pack) in [('source', source), ('target', target)]) {
        var next = 0;
        for (final row in rows) {
          if (row[side] case final List<int> span) {
            expect(span.first, next);
            expect(span[1], greaterThan(next));
            expect(span[2], pack.passageOf(next));
            expect(span[3], pack.passageOf(span[1] - 1));
            next = span[1];
          }
        }
        expect(next, pack.tokenCount);
      }
    }
  });

  test('TEI and an existing pack need no shared identifiers', () {
    final a = readEdition(
      'a.xml',
      'grc',
      utf8.encode(
        '<TEI><text><body><div n="7"><p>Ἐν ἀρχῇ ἦν ὁ λόγος.</p></div></body></text></TEI>',
      ),
    );
    final bytes = PackBuilder.from(plain('en', 'In the beginning was the word.')).build();
    final b = readEdition('b.pack', 'en', bytes);
    expect(a.refs[0], isNot(b.refs[0]));
    expect(jsonEncode(alignPassages(a, b)), isNot(contains('beginning')));
    expect(() => readEdition('b.pack', 'de', bytes), throwsFormatException);
  });

  test('selected blocks keep global offsets even in reversed chapter order', () {
    final a = plain('de', 'Vorwort.\n\nDie Sonne scheint.\n\nDer Mond erscheint.');
    final b = plain('fr', 'La lune apparaît.\n\nLe soleil brille.');
    final result = alignPassages(a, b, sourceRange: ('2', '2'), targetRange: ('2', '2'));
    expect(result['sourceWindow'], [1, 4]);
    expect(result['targetWindow'], [3, 6]);
    final rows = result['rows']! as List<Map<String, Object>>;
    expect(rows.single['source'], [1, 4, 1, 1]);
    expect(rows.single['target'], [3, 6, 1, 1]);
    for (final range in [('2', '1'), ('1', '99')]) {
      expect(() => alignPassages(a, b, sourceRange: range), throwsFormatException);
    }
  });

  test('empty input and unsupported file types fail clearly', () {
    expect(() => plain('ja', '  '), throwsFormatException);
    expect(() => readEdition('a.csv', 'es', utf8.encode('a,b')), throwsFormatException);
  });
}
