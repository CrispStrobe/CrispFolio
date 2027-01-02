import 'dart:convert';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/src/parallel_history.dart';
import 'package:folio_tools/src/parallel_navigation.dart';
import 'package:test/test.dart';

Pack _book(String id, Map<String, String> rows, {String references = 'plain'}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'en',
      references: references,
      licence: Licence.parse('CC0-1.0'),
      source: 'test',
      attribution: 'test',
    ),
  );
  for (final e in rows.entries) {
    b
      ..passage(e.key)
      ..token(e.value);
  }
  return Pack.open(b.build());
}

void main() {
  test('a distant relocation only blocks interpolation across the affected interval', () {
    final x = _book('x', {for (var i = 0; i < 16; i++) 'x$i': 'a$i'});
    final y = _book('y', {for (var i = 0; i < 20; i++) 'y$i': 'b$i'});
    final h = ParallelHistory();
    for (final (u, v) in [(12, 16), (0, 3), (3, 0), (6, 10), (15, 13), (9, 7)]) {
      h.setSaved(x, u, y, v, true);
    }
    ParallelSuggestions at(int i) => h.refine(x, i, y, suggestParallel(x, i, y));
    expect(at(7).method, 'position');
    expect(at(4).method, 'position');
    h.setSaved(x, 6, y, 10, false);
    h.setSaved(x, 9, y, 7, false);
    h.setSaved(x, 6, y, 7, true);
    h.setSaved(x, 9, y, 10, true);
    expect(at(7).method, 'anchors');
    expect(at(7).choices.first.passage, 8);
    expect(h.refine(y, 8, x, suggestParallel(y, 8, x)).choices.first.passage, 7);
    expect(at(1).method, 'position');
    expect(at(13).method, 'position');
    h.setSaved(x, 2, y, 8, true);
    expect(at(7).method, 'position');
  });

  test('saved bounds refine a cached fallback in either direction and expire safely', () {
    final x = _book('x', {for (var i = 0; i < 5; i++) 'x$i': 'a$i'});
    final rows = {for (var i = 0; i < 12; i++) 'y$i': 'b$i'};
    final y = _book('y', rows);
    final h = ParallelHistory()
      ..setSaved(x, 0, y, 7, true)
      ..setSaved(x, 4, y, 11, true);
    final base = compareWithMap(x, 2, y, null).result;
    expect(base.method, 'position');
    final hit = h.refine(x, 2, y, base);
    expect(hit.method, 'anchors');
    expect(hit.choices.map((p) => p.passage), [9, 8, 10]);
    expect(h.refine(y, 9, x, suggestParallel(y, 9, x)).choices.first.passage, 2);
    expect(h.refine(x, 2, _book('y', {...rows, 'y7': 'edit'}), base), base);
    h.setSaved(x, 1, y, 6, true);
    expect(h.refine(x, 2, y, base), base);
    h.setSaved(x, 1, y, 6, false);
    h.setSaved(x, 4, y, 10, true);
    expect(h.refine(x, 2, y, base), base);
    h.setSaved(x, 4, y, 10, false);
    h.setSaved(x, 4, y, 11, false);
    expect(h.refine(x, 2, y, base), base);
  });

  final a = _book('a', {'1': 'one', '2': 'two'}), b = _book('b', {'x': 'uno', 'y': 'dos'});
  test('recent editions and saved links persist independently in both directions', () {
    final h = ParallelHistory()
      ..remember('a', 'b')
      ..remember('a', 'c')
      ..remember('b', 'a');
    expect(h.partners('a'), ['b', 'c']);
    expect(h.saved(a, 0, b), isEmpty);
    h
      ..setSaved(a, 0, b, 1, true)
      ..setSaved(a, 0, b, 0, true)
      ..forget('a', 'b');
    final raw = jsonEncode(h.toJson());
    expect(raw, isNot(contains('uno')));
    final restored = ParallelHistory()..restore(jsonDecode(raw));
    expect(restored.partners('a'), ['c']);
    expect(restored.saved(a, 0, b), {0, 1});
    expect(restored.saved(b, 1, a), {0});
    restored.setSaved(b, 1, a, 0, false);
    expect(restored.saved(a, 0, b), {0});
    restored.removeEdition('b');
    expect(restored.saved(a, 0, b), isEmpty);
  });
  test('reference survives insertion, edits on either side invalidate the link', () {
    final h = ParallelHistory()..setSaved(a, 0, b, 1, true);
    expect(h.saved(a, 0, _book('b', {'intro': 'intro', 'x': 'uno', 'y': 'dos'})), {2});
    expect(h.saved(a, 0, _book('b', {'x': 'uno', 'y': 'edited'})), isEmpty);
    expect(h.saved(_book('a', {'1': 'changed'}), 0, b), isEmpty);
    h.restore({
      'pairs': [1, null, <Object?>[]],
      'links': ['bad'],
    });
    expect(h.partners('a'), isEmpty);
  });
  test('pair exchange is private, additive, deterministic and atomic', () {
    final h = ParallelHistory()
      ..remember('private', 'secret')
      ..setSaved(a, 0, b, 1, true)
      ..setSaved(a, 0, b, 0, true);
    final raw = h.exportLinks(a, b);
    expect(raw, isNot(contains('secret')));
    expect(raw, isNot(contains('uno')));
    final other = ParallelHistory();
    final changed = _book('b', {'x': 'uno', 'y': 'revised'});
    expect(() => other.importLinks(a, changed, raw), throwsFormatException);
    expect(other.saved(a, 0, changed), isEmpty);
    expect(() => other.importLinks(a, b, '{}'), throwsFormatException);
    expect(other.importLinks(b, a, raw), 2);
    expect(other.importLinks(a, b, raw), 0);
    expect(other.exportLinks(a, b), raw);
    expect(other.saved(a, 0, b), {0, 1});
    expect(other.saved(b, 1, a), {0});
    expect(h.exportLinks(a, changed), isNot(contains('"y"')));
  });
  test('Bible lookup leaves missing verses unmatched', () {
    final x = _book('x', {'GEN.1.1': 'one', 'GEN.1.2': 'two'}, references: 'bible');
    final y = _book('y', {'GEN.1.2': 'dos'}, references: 'bible');
    expect(suggestParallel(x, 0, y).choices, isEmpty);
    expect(suggestParallel(y, 0, x).choices.single.passage, 1);
  });
  test('a displaced length pattern can match while uniform passages abstain', () {
    final sizes = List.generate(70, (i) => 1 + (i * i + 3 * i) % 41);
    expect(sequenceMatch(sizes, 40, [5, 12, ...sizes]), 42);
    expect(sequenceMatch(List.filled(50, 10), 20, List.filled(50, 12)), isNull);
  });
}
