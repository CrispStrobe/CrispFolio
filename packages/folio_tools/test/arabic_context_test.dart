import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

Pack _phrase(List<(String, List<Json>)> words, {String after = ' '}) {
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
  for (final (word, candidates) in words) {
    b.token(
      word,
      after: after,
      layers: {
        'camelCandidates': jsonEncode([
          for (final (i, c) in candidates.indexed) {...c, 'nativeRank': i, 'modernOrder': i},
        ]),
      },
    );
  }
  return Pack.open(b.build());
}

Json first(Pack p, int token, {bool modern = false}) {
  final stored = decodeArabicCandidates(p.layer('camelCandidates')!.value(token));
  return arabicCandidates(p, token, stored, modern: modern).candidates.first;
}

const _an = (
  'أن',
  [
    {'diac': 'أَنَّ', 'pos': 'conj_sub'},
    {'diac': 'أَنْ', 'pos': 'conj_sub'},
  ],
);
const _lam = (
  'لم',
  [
    {'diac': 'لَمْ', 'pos': 'part_neg'},
    {'diac': 'لِمَ', 'pos': 'part_interrog'},
  ],
);
const _base = {'pos': 'verb', 'lex': 'حَصَل', 'vox': 'a', 'num': 's', 'gen': 'm'};
final _verb = (
  'يحصل',
  [
    {..._base, 'diac': 'يَحْصُلُ', 'mod': 'i'},
    {..._base, 'diac': 'يُحْصَلْ', 'vox': 'p', 'mod': 'j'},
    {..._base, 'diac': 'يُحَصِّلَ', 'lex': 'حَصَّل', 'mod': 's'},
    {..._base, 'diac': 'يَحْصُلْ', 'mod': 'j'},
    {..._base, 'diac': 'يَحْصُلَ', 'mod': 's'},
  ],
);

void main() {
  test('إلى أن can displace an invented name only within a continuous clause', () {
    final unknown = (
      'أن',
      [
        {'diac': 'أنٍ', 'pos': 'noun_prop'},
        ..._an.$2,
      ],
    );
    final until = (
      'إلى',
      [
        {'diac': 'إِلَى', 'pos': 'prep'},
      ],
    );
    final p = _phrase([until, unknown, _verb]);
    expect(first(p, 1)['diac'], 'أَنْ');
    expect(first(p, 2)['mod'], 's');
    expect(first(_phrase([unknown, _verb]), 0)['pos'], 'noun_prop');
    expect(
      first(
        _phrase([
          until,
          unknown,
          (
            'العلم',
            [
              {'diac': 'العِلْمُ', 'pos': 'noun'},
            ],
          ),
        ]),
        1,
      )['pos'],
      'noun_prop',
    );
    expect(first(Pack.open(withReading(p, [1], 'أَنَّ')), 2)['mod'], 'i');
  });

  test('the paired choice preserves voice and lexeme and stays out of modern ranking', () {
    final p = _phrase([_lam, _verb, _an, _verb]);
    expect(first(p, 1)['diac'], 'يَحْصُلْ');
    expect(arabicVerbMood(first(p, 1)), 'jussive');
    expect(first(p, 2)['diac'], 'أَنْ');
    expect(first(p, 3)['diac'], 'يَحْصُلَ');
    expect(arabicVerbMood(first(p, 3)), 'subjunctive');
    expect(first(p, 3, modern: true)['diac'], 'يَحْصُلُ');
    expect(arabicVerbMood(first(p, 3, modern: true)), isNull);
    expect(p.passageText(0).trim(), 'لم يحصل أن يحصل');
  });

  test('no pair across punctuation, a printed vowel, a noun or missing evidence', () {
    for (final p in [
      _phrase([_an, _verb], after: '، '),
      _phrase([_an, ('يحصلُ', _verb.$2)]),
      _phrase([_an, ('يحصل', _verb.$2.take(3).toList())]),
      _phrase([
        _an,
        (
          'العلم',
          [
            {'pos': 'noun', 'diac': 'العِلْمُ'},
          ],
        ),
      ]),
    ]) {
      expect(first(p, 0)['diac'], 'أَنَّ');
      expect(first(p, 1)['mod'], isNot('s'));
    }
  });

  test('manual choices apply to both sides of a possible particle-verb pair', () {
    final p = _phrase([_an, _verb, _lam, _verb]);
    final strong = Pack.open(withReading(p, [0], 'أَنَّ'));
    expect(first(strong, 1)['diac'], 'يَحْصُلُ');
    final indicative = Pack.open(withReading(p, [1], 'يَحْصُلُ'));
    expect(first(indicative, 0)['diac'], 'أَنَّ');
    final question = Pack.open(withReading(p, [2], 'لِمَ'));
    expect(first(question, 3)['diac'], 'يَحْصُلُ');
  });

  test('distinguish the noun in لا بد and restrictive particle from homographs', () {
    const budd = (
      'بد',
      [
        {'pos': 'abbrev', 'diac': 'بِد'},
        {'pos': 'verb', 'diac': 'بُدَّ'},
        {'pos': 'noun', 'diac': 'بُدَّ', 'cas': 'a'},
      ],
    );
    final p = _phrase([
      budd,
      (
        'لا',
        [
          {'pos': 'interj', 'diac': 'لَا'},
          {'pos': 'part_neg', 'diac': 'لَا'},
        ],
      ),
      budd,
      (
        'إلا',
        [
          {'pos': 'noun_prop', 'diac': 'إلاً'},
          {'pos': 'part_restrict', 'diac': 'إِلَّا'},
        ],
      ),
    ]);
    expect(first(p, 0)['pos'], 'abbrev');
    expect(first(p, 1)['pos'], 'part_neg');
    expect(first(p, 2)['pos'], 'noun');
    expect(first(p, 3)['pos'], 'part_restrict');
  });
}
