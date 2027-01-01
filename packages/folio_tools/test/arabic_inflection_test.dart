import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

Pack _phrase(List<(String, List<Json>)> words, {String after = ' ', String? finalGap}) {
  final b = PackBuilder(
    PackInfo(
      id: 'test',
      title: 'Test',
      language: 'ar',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'test',
    ),
  )..passage('1');
  for (final (index, (word, candidates)) in words.indexed) {
    b.token(
      word,
      after: index == words.length - 1 ? finalGap ?? after : after,
      layers: {
        'camelCandidates': jsonEncode([
          for (final (i, c) in candidates.indexed) {...c, 'nativeRank': i, 'modernOrder': i},
        ]),
      },
    );
  }
  return Pack.open(b.build());
}

void main() {
  test('syncretic cases share a hit, different headwords share only the root', () async {
    final rows = [
      for (final c in ['n', 'a', 'g'])
        <String, dynamic>{
          'diac': 'وَحِيلَتِي',
          'lex': 'حِيلَة',
          'root': 'ح.و.ل',
          'pos': 'noun',
          'cas': c,
        },
    ];
    final pack = _phrase([
      ('وحيلتي', rows),
      ('وحيلتي', rows),
      (
        'حال',
        [
          {'diac': 'حَالَ', 'lex': 'حَال', 'root': 'ح.و.ل', 'pos': 'verb'},
        ],
      ),
      ('غير', rows),
    ]);
    expect(await arabicFormMatches(pack, root: 'حول'), hasLength(3));
    final hits = await arabicFormMatches(pack, root: 'حول', lemma: 'حِيلَة', pos: 'noun');
    expect(hits, hasLength(2));
    expect(distinctArabicForms(hits.expand((h) => h.readings)), hasLength(3));
    expect(await arabicFormMatches(pack, root: 'حيل'), isEmpty);
  });
  test('Lane plural and independent dual are kept apart from attached forms', () {
    expect(arabicReferenceNoun('حول', 'حِيلَة', 'noun'), [
      ['حِيلَةٌ', 'حِيلَتَانِ', 'حِيَلٌ'],
      ['حِيلَةً', 'حِيلَتَيْنِ', 'حِيَلًا'],
      ['حِيلَةٍ', 'حِيلَتَيْنِ', 'حِيَلٍ'],
    ]);
    expect(arabicReferenceNoun('حول', 'حِيلَة', 'verb'), isEmpty);
    expect(arabicReferenceNoun('حول', 'حال', 'noun'), isEmpty);
  });

  test('CAMeL tables require the exact headword, root and word class', () {
    expect(arabicReference('كتب', 'كتب', 'verb'), isNull);
    expect(arabicReference('كتب', 'كَتَب', 'noun'), isNull);
    expect(arabicReference('قدر', 'كَتَب', 'verb'), isNull);
    expect(arabicReference('كتب', 'كَتَب', null), isNull);
    expect(arabicReference('كتب', 'كِتَاب', 'adj'), isNull);
    final book = arabicReference('كتب', 'كِتَاب', 'noun')!;
    expect(book.evidence, contains('CAMeL Morph MSA'));
    expect(book.evidence, contains('CC BY 4.0'));
    expect(book.tables.single.rows.keys, ['nominative', 'accusative', 'genitive']);
    final cases = book.tables.single.rows;
    expect(cases['nominative']!.first, contains('كِتَابٌ'));
    expect(cases['nominative']!.last, contains('كُتُبٌ'));
    expect(cases['accusative']![1], cases['genitive']![1]);
  });

  test('a shared nominal headword keeps the two genders apart', () {
    final student = arabicReference('طلب', 'طَالِب', 'noun')!;
    expect(student.tables.map((t) => t.title), containsAll(['masculine', 'feminine']));
    expect(arabicReferenceNoun('طلب', 'طَالِب', 'noun'), isEmpty);
    final male = arabicReferenceNoun('طلب', 'طَالِب', 'noun', gender: 'masculine');
    final female = arabicReferenceNoun('طلب', 'طَالِب', 'noun', gender: 'feminine');
    expect(male.first.first, 'طَالِبٌ');
    expect(female.first.first, 'طَالِبَةٌ');
  });

  test('active verb paradigms keep mood and person separate, including hollow verbs', () {
    final write = arabicReference('كتب', 'كَتَب', 'verb')!;
    expect(write.tables.map((t) => t.title), [
      'perfective',
      'imperfective, indicative',
      'imperative',
    ]);
    final past = write.tables.first.rows;
    expect(past['3rd person, masculine']!.first, contains('كَتَبَ'));
    expect(past['1st person']![1], isEmpty);
    expect(past['2nd person, feminine']![1], 'كَتَبْتُمَا');
    expect(past['2nd person, masculine']![1], 'كَتَبْتُمَا');
    expect(write.tables[1].rows['3rd person, masculine']!.first, contains('يَكْتُبُ'));
    final say = arabicReference('قول', 'قَال', 'verb')!;
    final command = say.tables.singleWhere((t) => t.title == 'imperative');
    expect(command.rows.keys, ['2nd person, masculine', '2nd person, feminine']);
    expect(command.rows['2nd person, masculine']!.first, contains('قُلْ'));
    expect(command.rows.values, everyElement(hasLength(3)));
  });
}
