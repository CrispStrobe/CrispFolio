import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/src/parallel_navigation.dart';
import 'package:folio_tools/src/parallel_refinement.dart';
import 'package:test/test.dart';

Pack _pack(
  String id,
  String references,
  Map<String, String> rows, {
  String? numbering,
  String edition = 'Kehot Publication Society',
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      edition: edition,
      language: 'he',
      references: references,
      numbering: numbering,
      licence: Licence.parse('CC0-1.0'),
      source: 'fixture',
      attribution: 'synthetic',
    ),
  );
  rows.forEach((ref, text) {
    b.passage(ref);
    b.token(text);
  });
  return Pack.open(b.build());
}

void main() {
  const notes = 'judaica-etext-b.sefaria-tc-7c85740e436b-he';
  final bible = _pack('test', 'bible', {
    'GEN.1.1': 'one',
    'GEN.1.2': 'two',
    'MAL.4.1': 'last',
  }, numbering: 'eng');
  test('Hebrew citations deduplicate, renumber and return to all citing passages', () {
    final src = _pack(notes, 'plain', {
      '1': 'מלאכי ג, יט. בראשית א, א. בראשית א, א',
      '2': 'מלאכי ג, יט',
      '3': 'שם ג, יט. בראשית א, צ',
    });
    final forward = ParallelIndex(src, bible), back = ParallelIndex(bible, src);
    expect(forward.at(0).method, 'verse-citation');
    expect(forward.at(0).choices.map((v) => v.passage), [2, 0]);
    expect(back.at(2).choices.map((v) => v.passage), [0, 1]);
    expect(forward.at(2).choices, isEmpty);
    expect(back.at(1).choices, isEmpty);
    expect(refinementWindow(src, 2, bible), isNull);
    final drift = _pack(notes, 'plain', {'1': 'בראשית א, א'}, edition: 'other');
    expect(suggestParallel(drift, 0, bible).choices, isEmpty);
  });
  test('native ranges and repeated notes work in both directions', () {
    final src = _pack('native', 'commentary', {'GEN.1.1-GEN.1.2': 'both', 'GEN.1.1~2': 'extra'});
    expect(suggestParallel(src, 0, bible).choices.map((v) => v.passage), [0, 1]);
    expect(suggestParallel(bible, 0, src).choices.map((v) => v.passage), [0, 1]);
    expect(suggestParallel(bible, 1, src).choices.single.passage, 0);
  });
  test('Yalkut source path takes precedence over a cross-reference', () {
    final y = _pack('judaica-etext-b.wiki-he-yalkut-reuveni', 'plain', {
      'Leviticus.1.1.1': 'בראשית א, א',
    }, edition: 'Hebrew Wikisource, Leviticus 1:1 (fragment)');
    final b = _pack('b', 'bible', {'LEV.1.1': 'one', 'GEN.1.1': 'other'});
    expect(suggestParallel(y, 0, b).method, 'verse-commentary');
    expect(suggestParallel(b, 0, y).choices.single.passage, 0);
    expect(suggestParallel(b, 1, y).choices, isEmpty);
  });
  test('projected references are distinct from direct citations', () {
    final src = _pack('judaica-etext-b.sefaria-tc-f2cf82c8728e-he', 'plain', {
      'Beshalach.1.4': 'paragraph',
      'Unknown.2': 'unmatched',
    });
    final b = _pack('b', 'bible', {'PSA.89.3': 'verse'});
    expect(suggestParallel(src, 0, b).method, 'verse-via-note');
    expect(suggestParallel(b, 0, src).choices.single.passage, 0);
    expect(suggestParallel(src, 1, b).choices, isEmpty);
  });
}
