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
  test('only reviewed stems generate independent noun forms', () {
    expect(arabicReferenceNoun('حول', 'حِيلَة', 'noun'), [
      ['حِيلَةٌ', 'حِيلَتَانِ', 'حِيَلٌ'],
      ['حِيلَةً', 'حِيلَتَيْنِ', 'حِيَلًا'],
      ['حِيلَةٍ', 'حِيلَتَيْنِ', 'حِيَلٍ'],
    ]);
    expect(arabicReferenceNoun('حول', 'حِيلَة', 'verb'), isEmpty);
    expect(arabicReferenceNoun('حول', 'حال', 'noun'), isEmpty);
  });
}
