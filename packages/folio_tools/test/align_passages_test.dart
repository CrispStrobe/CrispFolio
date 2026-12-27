import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import '../tool/align_passages.dart';
import '../tool/division_alignment.dart';

Pack plain(String language, String text) => readEdition('input.txt', language, utf8.encode(text));

void main() {
  test('relocation works in either direction, including a non-Latin script', () {
    String blocks(List<int> counts, String word) =>
        counts.map((n) => List.filled(n, word).join(' ')).join('\n\n');
    final a = plain('ar', blocks([20, 100, 30, 70, 50], 'نور'));
    final b = plain('de', blocks([40, 60, 140, 100, 200], 'Licht'));
    for (final (x, y, order) in [
      (a, b, [0, 4, 1, 2, 3]),
      (b, a, [0, 2, 3, 4, 1]),
    ]) {
      final result = alignPassages(x, y, structure: true);
      expect(result['method'], 'relocated');
      expect(result['trust'], 'unverified');
      final rows = result['rows']! as List<Map<String, Object>>;
      expect([for (final r in rows) (r['target']! as List<int>)[2]], order);
    }
  });

  test('two to one, one to two, flat or inconsistent profiles', () {
    final x = [10, 20, 90, 25, 60], y = [30, 90, 25, 60];
    expect(divisionPlan(x, y)!.blocks.first.b, 2);
    expect(divisionPlan(y, x)!.blocks.first.d, 2);
    expect(divisionPlan(y, [10, 20, 30, 60]), isNull);
    expect(divisionPlan([5, 5, 5, 5], [10, 10, 10, 10]), isNull);
    expect(divisionPlan([0, 5, 5, 5], y), isNull);
    expect(divisionPlan([10, 20, 30, 40, 50], [30, 40, 30, 20, 10]), isNull);
  });

  test('recurring forms produce increasing landmarks across scripts', () {
    String sample(String filler, String term, int offset) => [
      for (final n in [80, 160, 100, 220]) (List.filled(n, filler)..[offset] = term).join(' '),
    ].join('\n\n');
    final result = alignPassages(
      plain('ar', sample('في', 'قلب', 30)),
      plain('de', sample('im', 'Herz', 36)),
      structure: true,
    );
    final rows = result['rows']! as List<Map<String, Object>>;
    expect(rows.first['landmarks'], [
      [30, 36],
    ]);
    expect(rows.last['landmarks'], [
      [370, 376],
    ]);
  });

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
