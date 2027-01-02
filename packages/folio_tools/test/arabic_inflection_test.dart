import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/src/arabic_translation.dart';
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
  setUpAll(loadArabicParadigms);

  test('saved mark order survives ranking, translation and inflection lookup', () async {
    const stored = 'يُعَلِّمُ', chosen = 'يُعَل\u0650\u0651مُ';
    final rows = <Json>[
      {'diac': 'يَعْلَمُ', 'lex': 'عَلِم', 'root': 'ع.ل.م', 'pos': 'verb'},
      {'diac': stored, 'lex': 'عَلَّم', 'root': 'ع.ل.م', 'pos': 'verb'},
    ];
    final source = _phrase([('يعلم', rows)]);
    final pack = Pack.open(withReading(source, [0], chosen));
    expect(shownWholeWord(pack, 0), chosen);
    expect(pack.layer('text')!.value(0), 'يعلم');
    for (final modern in [true, false]) {
      final result = arabicCandidates(pack, 0, rows, modern: modern);
      expect(result.candidates.first['diac'], stored);
    }
    expect(arabicTermKeys(pack, 0), ['يعلم', 'علم']);
    final hits = await arabicFormMatches(pack, root: 'علم');
    expect(hits.single.readings.single['lex'], 'عَلَّم');
    expect(() => withReading(source, [0], 'يُعَلَّمُ'), throwsArgumentError);
  });

  test('a decomposed hamza can be composed but cannot be erased', () {
    const source = 'سا\u0654ل';
    final pack = _phrase([
      (
        source,
        [
          {'diac': 'سَأَلَ'},
          {'diac': 'سَالَ'},
        ],
      ),
    ]);
    final saved = Pack.open(withReading(pack, [0], 'سَأَلَ'));
    expect(saved.layer('text')!.value(0), source);
    expect(shownWholeWord(saved, 0), 'سَأَلَ');
    expect(() => withReading(pack, [0], 'سَالَ'), throwsArgumentError);
  });

  test('bundled principal verbs retain separate readings and respect supplied vowels', () async {
    final eat = (await arabicVerbCandidates('يَأْكُلُ', exact: true)).single;
    expect(eat.root, 'أكل');
    expect(eat.lemma, 'أَكَل');
    expect(eat.past, ['أَكَلَ']);
    expect(eat.present, ['يَأْكُلُ']);
    expect(eat.imperative, ['كُلْ']);
    expect(eat.evidence, contains('CAMeL Morph'));
    expect((await arabicVerbCandidates('كُلْ')).map((h) => h.root), contains('أكل'));
    expect((await arabicVerbCandidates('أكل')).map((h) => h.root), containsAll(['أكل', 'كلل']));
    expect((await arabicVerbCandidates('أَكَلَ')).first.root, 'أكل');
    expect((await arabicVerbCandidates('أَكَلَ', exact: true)).single.root, 'أكل');
    expect((await arabicVerbCandidates('أَكَلَ\u0651', exact: true)).single.root, 'كلل');
    expect((await arabicVerbCandidates('يا\u0654كُل')).single.root, 'أكل');
    expect(await arabicVerbCandidates('يأكِل'), isEmpty);
    expect(await arabicVerbCandidates('ياكل'), isEmpty);
    expect(await arabicVerbCandidates('يأكل', exact: true), isEmpty);
    expect(await arabicVerbCandidates('أكل زيد'), isEmpty);
  });

  test('family branches count words once and grammar excludes unresolved alternatives', () {
    final readings = <int, List<Json>>{
      7: [
        for (final c in ['a', 'g', 'g']) {'lex': 'كِتَاب', 'pos': 'noun', 'num': 's', 'cas': c},
      ],
      9: [
        {'lex': 'كِتَاب', 'pos': 'noun', 'num': 'p', 'cas': 'n'},
        {'lex': 'كَتَب', 'pos': 'verb', 'asp': 'p', 'mod': 'i', 'vox': 'a'},
      ],
      11: [
        {'lex': 'كَتَب', 'pos': 'verb', 'asp': 'i', 'mod': 'i', 'vox': 'a'},
        {'lex': 'كَتَب', 'pos': 'verb', 'asp': 'i', 'mod': 'i'},
      ],
    };
    final branches = arabicFamilyBranches(readings);
    const book = (lemma: 'كِتَاب', pos: 'noun');
    const write = (lemma: 'كَتَب', pos: 'verb');
    expect(branches[book], {7, 9});
    expect(branches[write], {9, 11});
    expect(arabicFamilyGrammar(readings.values), {
      'singular': 1,
      'imperfective': 1,
      'indicative': 1,
    });
    expect(arabicFamilyGrammar(readings.values, headword: book), {
      'singular': 1,
      'plural': 1,
      'nominative': 1,
    });
    expect(arabicFamilyGrammar(readings.values, headword: write), {
      'active': 1,
      'perfective': 1,
      'imperfective': 1,
      'indicative': 1,
    });
  });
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
