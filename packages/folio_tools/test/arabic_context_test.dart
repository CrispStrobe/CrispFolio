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

(String, List<Json>) _literal(String word) => (
  word,
  [
    {'diac': word},
  ],
);

void main() {
  const every = (
    'كل',
    [
      {'diac': 'كُلٍّ', 'lex': 'كُلّ', 'pos': 'noun_quant', 'cas': 'g'},
      {'diac': 'كُلِّ', 'lex': 'كُلّ', 'pos': 'noun_quant', 'cas': 'g'},
      {'diac': 'كُلَّ', 'lex': 'كُلّ', 'pos': 'noun_quant', 'cas': 'a'},
    ],
  );
  const town = (
    'بلدة',
    [
      {'diac': 'بَلْدَةٌ', 'lex': 'بَلْدَة', 'pos': 'noun', 'cas': 'n'},
      {'diac': 'بَلْدَةِ', 'lex': 'بَلْدَة', 'pos': 'noun', 'cas': 'g'},
      {'diac': 'بَلْدَةٍ', 'lex': 'بَلْدَة', 'pos': 'noun', 'cas': 'g'},
    ],
  );
  const inside = (
    'في',
    [
      {'diac': 'فِيَّ', 'pos': 'prep'},
      {'diac': 'فِي', 'pos': 'prep'},
    ],
  );
  test('cached selections respect modern order, editorial choices and stale context', () {
    final p = _phrase([inside, town]);
    final suggestion = classicalSuggestion(p, 1, 2, town.$2[2], 'construct-complement');
    Pack cached(Pack book, String value) =>
        Pack.open((PackBuilder.from(book)..layer(classicalLayer, ['', value])).build());
    final ranked = cached(p, suggestion);
    expect(first(ranked, 1)['diac'], 'بَلْدَةٍ');
    expect(first(ranked, 1, modern: true)['diac'], 'بَلْدَةٌ');
    expect(first(Pack.open(withReading(ranked, [1], 'بَلْدَةِ')), 1)['diac'], 'بَلْدَةِ');
    expect(first(cached(_phrase([_literal('ثم'), town]), suggestion), 1)['diac'], 'بَلْدَةٌ');
    expect(first(cached(p, '{'), 1)['diac'], 'بَلْدَةٌ');
  });

  test('Ichkil maps native indices to the edition and rejects stale or ambiguous candidates', () {
    const home = (
      'مسكنه',
      [
        {'diac': 'مَسْكَنِهِ', 'lex': 'مَسْكَن', 'pos': 'noun', 'cas': 'g'},
        {'diac': 'مَسْكَنُهُ', 'lex': 'مَسْكَن', 'pos': 'noun', 'cas': 'n'},
      ],
    );
    final phrase = [_literal('الذي'), home, _literal('القلب')];
    final pack = _phrase(phrase);
    final Json doc = {
      'text': 'الذي مسكنه القلب',
      'tokens': <Json>[
        {'text': 'الذي'},
        {
          'text': 'مسكنه',
          'selected': 0,
          'classical_rule': 'relative-residence',
          'analyses': [home.$2.last],
        },
        {'text': 'القلب'},
      ],
    };
    final values = ichkilSuggestions(pack, 0, 3, doc);
    expect(values.keys, [1]);
    Pack cached(Pack p) =>
        Pack.open((PackBuilder.from(p)..layer(classicalLayer, ['', values[1]!, ''])).build());
    expect(first(cached(pack), 1)['diac'], 'مَسْكَنُهُ');
    expect(first(cached(pack), 1, modern: true)['diac'], 'مَسْكَنِهِ');
    expect(
      first(cached(_phrase([_literal('ثم'), home, _literal('القلب')])), 1)['diac'],
      'مَسْكَنِهِ',
    );
    final duplicate = _phrase([
      phrase.first,
      (home.$1, [...home.$2, home.$2.last]),
      phrase.last,
    ]);
    expect(ichkilSuggestions(duplicate, 0, 3, doc), isEmpty);
    expect(first(cached(duplicate), 1)['diac'], 'مَسْكَنِهِ');
    expect(ichkilSuggestions(pack, 0, 3, {...doc, 'text': 'غيره'}), isEmpty);
  });

  test('live ranks respect exact edition occurrences and preserve the original order', () {
    final pack = _phrase([inside, town, town]);
    final span = editionWordSpans(pack, 0).last;
    Json doc(int end, int index) => {
      'text': pack.passageText(0),
      'tokens': [
        {
          'start': span.start,
          'end': end,
          'text': town.$1,
          'editionRank': [index, 'prepositional-case'],
        },
      ],
    };
    final hints = arabicEditionSuggestions(pack, 0, doc(span.end, 2));
    expect(hints.keys, [2]);
    final stored = decodeArabicCandidates(pack.layer('camelCandidates')!.value(2));
    expect(arabicReadingPreview(pack, 2, stored, live: hints[2]).form, 'بَلْدَةٍ');
    expect(
      arabicCandidates(pack, 2, stored, live: hints[2], modern: true).candidates.first['diac'],
      'بَلْدَةٌ',
    );
    expect(arabicEditionSuggestions(pack, 0, doc(span.end - 2, 2)), isEmpty);
    expect(arabicEditionSuggestions(pack, 0, doc(span.end, 99)), isEmpty);
    final edited = Pack.open(withReading(pack, [2], 'بَلْدَةِ'));
    expect(arabicEditionSuggestions(edited, 0, doc(span.end, 2)), isEmpty);
    expect(arabicReadingPreview(edited, 2, stored, live: hints[2]).form, 'بَلْدَةِ');
    expect(stored.first['diac'], 'بَلْدَةٌ');
  });

  test('unpointed prediction remaps byte offsets and skips words with source marks', () {
    final pack = _phrase([('فِي', inside.$2), town]);
    final input = ArabicNlpInput(pack.passageText(0));
    final rows = jsonDecode(arabicRankInput(pack, 0, input: input)!) as List;
    expect(rows.single.take(3), [5, 13, 'بلدة']);
    final edited = Pack.open(withReading(pack, [1], 'بَلْدَةِ'));
    expect(arabicRankInput(edited, 0), isNull);
  });

  test('sentence ranking uses model bytes while hints return to the exact passage word', () {
    final pack = _phrase([town, town, town], after: '؟ ', finalGap: '');
    final sentence = ArabicNlpSentence.at(pack, 0, 2)!;
    expect(sentence.text, town.$1);
    expect(sentence.byteStart, utf8.encode('بلدة؟ بلدة؟ ').length);
    final rows = jsonDecode(arabicRankInput(pack, 0, sentence: sentence)!) as List;
    expect(rows.single.take(3), [0, 8, town.$1]);
    final local = {
      'text': sentence.text,
      'sentenceByteStart': sentence.byteStart,
      'tokens': [
        {
          'start': 0,
          'end': 8,
          'text': town.$1,
          'editionRank': [2, 'prepositional-case'],
        },
      ],
    };
    final doc = sentence.forEdition(pack, 0, local);
    expect(arabicEditionSuggestions(pack, 0, doc).keys, [2]);
    expect(
      () => ArabicNlpSentence.at(pack, 0, 1)!.forEdition(pack, 0, local),
      throwsA(isA<UserError>()),
    );
  });

  test('nested genitives require a governor and respect selected tanwin', () {
    const book = (
      'كتاب',
      [
        {'diac': 'كِتَابٍ', 'lex': 'كِتَاب', 'pos': 'noun', 'cas': 'g'},
        {'diac': 'كِتَابِ', 'lex': 'كِتَاب', 'pos': 'noun', 'cas': 'g'},
      ],
    );
    final p = _phrase([inside, book, every, town]);
    expect(
      [for (var i = 0; i < 4; i++) first(p, i)['diac']],
      ['فِي', 'كِتَابِ', 'كُلِّ', 'بَلْدَةٍ'],
    );
    expect(first(p, 1, modern: true)['diac'], 'كِتَابٍ');
    expect(first(Pack.open(withReading(p, [1], 'كِتَابٍ')), 3)['diac'], 'بَلْدَةٌ');
    expect(first(_phrase([book, every, town]), 1)['diac'], 'كُلٍّ');
  });

  test('an adjective after a nested construct must agree with the complement', () {
    const history = (
      'بتاريخ',
      [
        {'diac': 'بِتَارِيخٍ', 'lex': 'تَارِيخ', 'pos': 'noun', 'cas': 'g'},
        {'diac': 'بِتَارِيخِ', 'lex': 'تَارِيخ', 'pos': 'noun', 'cas': 'g'},
      ],
    );
    final place = (
      town.$1,
      [
        for (final form in town.$2) {...form, 'num': 's', 'gen': 'f'},
      ],
    );
    const small = (
      'صغيرة',
      [
        {'diac': 'صَغِيرَةٌ', 'lex': 'صَغِير', 'pos': 'adj', 'cas': 'n', 'num': 's', 'gen': 'f'},
        {'diac': 'صَغِيرَةٍ', 'lex': 'صَغِير', 'pos': 'adj', 'cas': 'g', 'num': 's', 'gen': 'f'},
      ],
    );
    const masculine = (
      'صغير',
      [
        {'diac': 'صَغِيرٌ', 'lex': 'صَغِير', 'pos': 'adj', 'cas': 'n', 'num': 's', 'gen': 'm'},
        {'diac': 'صَغِيرٍ', 'lex': 'صَغِير', 'pos': 'adj', 'cas': 'g', 'num': 's', 'gen': 'm'},
      ],
    );
    expect(first(_phrase([history, every, place, small]), 3)['cas'], 'g');
    expect(first(_phrase([history, every, place, masculine]), 3)['cas'], 'n');
  });

  test('direction requires context and preserves a chosen kiss reading', () {
    const direction = (
      'القبلة',
      [
        {'diac': 'القبلَةِ', 'lex': 'قبلة', 'pos': 'noun_prop', 'cas': 'g'},
        {'diac': 'القُبْلَةِ', 'lex': 'قُبْلَة', 'pos': 'noun', 'cas': 'g'},
        {'diac': 'القِبْلَةِ', 'lex': 'قِبْلَة', 'pos': 'noun', 'cas': 'g'},
      ],
    );
    final words = [_literal('جهة'), direction];
    final p = _phrase(words);
    expect(first(p, 1)['lex'], 'قِبْلَة');
    expect(first(Pack.open(withReading(p, [1], 'القُبْلَةِ')), 1)['lex'], 'قُبْلَة');
    expect(first(_phrase(words, after: '، '), 1)['pos'], 'noun_prop');
    expect(first(_phrase([_literal('أثر'), direction]), 1)['pos'], 'noun_prop');
  });

  test('a quantified phrase moves tanwin to its indefinite complement', () {
    final p = _phrase([inside, every, town]);
    expect(first(p, 0)['diac'], 'فِي');
    expect(first(p, 1)['diac'], 'كُلِّ');
    expect(first(p, 2)['diac'], 'بَلْدَةٍ');
    expect(first(p, 2, modern: true)['diac'], 'بَلْدَةٌ');
    expect(first(_phrase([_an, every, town]), 1)['diac'], 'كُلَّ');
    expect(first(Pack.open(withReading(p, [0], 'فِيَّ')), 1)['diac'], 'كُلٍّ');
    expect(first(Pack.open(withReading(p, [1], 'كُلٍّ')), 2)['diac'], 'بَلْدَةٌ');
    expect(first(Pack.open(withReading(p, [2], 'بَلْدَةٌ')), 0)['diac'], 'فِيَّ');
  });
  test('a hundred or thousand governs a singular genitive time unit', () {
    const hundred = (
      'مئة',
      [
        {'diac': 'مِئَةٍ', 'lex': 'مِئَة', 'pos': 'noun', 'num': 's', 'cas': 'g'},
        {'diac': 'مِئَةِ', 'lex': 'مِئَة', 'pos': 'noun_num', 'num': 's', 'cas': 'g'},
      ],
    );
    const year = (
      'سنة',
      [
        {'diac': 'سُنَّةٍ', 'lex': 'سُنَّة', 'pos': 'noun', 'num': 's', 'cas': 'g'},
        {'diac': 'سَنَةٍ', 'lex': 'سَنَة', 'pos': 'noun', 'num': 's', 'cas': 'g'},
      ],
    );
    final p = _phrase([inside, every, hundred, year]);
    expect(first(p, 2)['diac'], 'مِئَةِ');
    expect(first(p, 3)['diac'], 'سَنَةٍ');
    expect(first(Pack.open(withReading(p, [3], 'سُنَّةٍ')), 2)['diac'], 'مِئَةٍ');
  });

  test('a partitive supports a new quantified clause without punctuation', () {
    const andEvery = (
      'وكل',
      [
        {'diac': 'وَكُلٌّ', 'lex': 'كُلّ', 'pos': 'noun_quant', 'cas': 'n'},
        {'diac': 'وَكُلُّ', 'lex': 'كُلّ', 'pos': 'noun_quant', 'cas': 'n'},
      ],
    );
    const book = (
      'كتاب',
      [
        {'diac': 'كِتَابٌ', 'lex': 'كِتَاب', 'pos': 'noun', 'num': 's', 'cas': 'n'},
        {'diac': 'كِتَابٍ', 'lex': 'كِتَاب', 'pos': 'noun', 'num': 's', 'cas': 'g'},
      ],
    );
    const titles = (
      'الكتب',
      [
        {'diac': 'الكُتُبِ', 'lex': 'كِتَاب', 'pos': 'noun', 'num': 'p', 'cas': 'g'},
      ],
    );
    const min = (
      'من',
      [
        {'diac': 'مَنْ', 'pos': 'part_interrog'},
        {'diac': 'مِنْ', 'pos': 'prep'},
      ],
    );
    final sequence = [_literal('المكتبة'), andEvery, book, min];
    final p = _phrase([...sequence, titles]);
    expect(first(p, 1)['diac'], 'وَكُلُّ');
    expect(first(p, 2)['diac'], 'كِتَابٍ');
    expect(first(p, 3)['pos'], 'prep');
    expect(first(Pack.open(withReading(p, [3], 'مَنْ')), 1)['diac'], 'وَكُلٌّ');
    final unrelated = _phrase([
      ...sequence,
      (
        'الكتب',
        [
          {...titles.$2.first, 'lex': 'other'},
        ],
      ),
    ]);
    expect(first(unrelated, 1)['diac'], 'وَكُلٌّ');
  });

  test('do not force indefinite endings across boundaries or further constructs', () {
    expect(first(_phrase([inside, every, town], after: '، '), 2)['cas'], 'n');
    expect(first(_phrase([inside, every, ('بلدةٌ', town.$2)]), 1)['diac'], 'كُلٍّ');
    expect(first(_phrase([inside, every, town, _literal('المغرب')]), 2)['cas'], 'n');
    expect(
      first(
        _phrase([
          inside,
          every,
          ('بلدة', [town.$2.first]),
        ]),
        1,
      )['diac'],
      'كُلٍّ',
    );
  });

  const who = (
    'من',
    [
      {'diac': 'مَنْ', 'lex': 'مَنْ', 'pos': 'part_interrog'},
      {'diac': 'مِنْ', 'lex': 'مِنْ', 'pos': 'prep'},
      {'diac': 'مَنْ', 'lex': 'مَنْ', 'pos': 'pron_rel'},
    ],
  );
  const everyone = (
    'كل',
    [
      {'diac': 'كُلُّ', 'lex': 'كُلّ', 'pos': 'noun_quant'},
    ],
  );
  const came = (
    'جاء',
    [
      {'diac': 'جَاءَ', 'lex': 'جَاء', 'pos': 'verb'},
    ],
  );

  test('relative and interrogative man can sound identical', () {
    final p = _phrase([everyone, who, came]);
    expect(first(p, 1)['pos'], 'pron_rel');
    expect(first(p, 1, modern: true)['pos'], 'part_interrog');
    expect(first(_phrase([who, came]), 0)['pos'], 'part_interrog');
    expect(first(_phrase([_literal('شعري'), who, came]), 1)['pos'], 'part_interrog');
    expect(first(_phrase([everyone, who, came], after: '، '), 1)['pos'], 'part_interrog');
    expect(first(Pack.open(withReading(p, [1], 'مِنْ')), 1)['pos'], 'prep');
  });

  test('a preposition alone does not disambiguate a direct question', () {
    const on = (
      'على',
      [
        {'diac': 'عَلَى', 'pos': 'prep'},
      ],
    );
    expect(first(_phrase([on, who, came]), 1)['pos'], 'part_interrog');
    final words = [_literal('اعتمد'), on, who, came];
    expect(first(_phrase(words), 2)['pos'], 'pron_rel');
    expect(first(_phrase(words, finalGap: '؟'), 2)['pos'], 'part_interrog');
    expect(first(_phrase([...words, _literal('أمس')], finalGap: '?'), 2)['pos'], 'part_interrog');
  });

  test('conditional in requires a following verb or a supported negative clause', () {
    const particle = (
      'وإن',
      [
        {'diac': 'وَإِنَّ', 'lex': 'إِنَّ', 'pos': 'verb_pseudo'},
        {'diac': 'وَإِنْ', 'lex': 'إِنْ', 'pos': 'conj_sub'},
      ],
    );
    final p = _phrase([particle, came]);
    expect(first(p, 0)['diac'], 'وَإِنْ');
    expect(first(_phrase([particle, _lam, _verb]), 0)['diac'], 'وَإِنْ');
    expect(first(_phrase([particle, _lam]), 0)['diac'], 'وَإِنَّ');
    expect(first(_phrase([particle, everyone]), 0)['diac'], 'وَإِنَّ');
    expect(first(_phrase([particle, came], after: '. '), 0)['diac'], 'وَإِنَّ');
    expect(first(Pack.open(withReading(p, [0], 'وَإِنَّ')), 0)['diac'], 'وَإِنَّ');
  });

  test('a transitive verb sense needs a relative object and compatible predicate', () {
    const leads = (
      'يضل',
      [
        {'diac': 'يَضِلُّ', 'lex': 'ضَلّ', 'root': 'ض.ل.ل', 'pos': 'verb', 'vox': 'a', 'mod': 'i'},
        {
          'diac': 'يُضِلُّ',
          'lex': 'أَضَلّ',
          'root': 'ض.ل.ل',
          'pos': 'verb',
          'vox': 'a',
          'mod': 'i',
        },
      ],
    );
    const wills = (
      'يشاء',
      [
        {'diac': 'يَشَاءُ', 'lex': 'شَاء', 'pos': 'verb'},
      ],
    );
    final p = _phrase([leads, who, wills]);
    expect(first(p, 0)['diac'], 'يُضِلُّ');
    expect(first(p, 1)['pos'], 'pron_rel');
    expect(first(_phrase([leads, who, came]), 0)['diac'], 'يَضِلُّ');
    expect(first(Pack.open(withReading(p, [1], 'مِنْ')), 0)['diac'], 'يَضِلُّ');
    expect(first(Pack.open(withReading(p, [0], 'يَضِلُّ')), 1)['pos'], 'part_interrog');
  });

  const fi = (
    'في',
    [
      {'diac': 'فِيَّ', 'pos': 'prep'},
      {'diac': 'فِي', 'pos': 'prep'},
    ],
  );
  const thisF = (
    'هذه',
    [
      {'diac': 'هَٰذِهِ', 'pos': 'pron_dem', 'num': 's', 'gen': 'f', 'cas': 'a'},
      {'diac': 'هَٰذِهِ', 'pos': 'pron_dem', 'num': 's', 'gen': 'f', 'cas': 'g'},
    ],
  );
  const books = (
    'الكتب',
    [
      {'diac': 'الكُتُبُ', 'pos': 'noun', 'lex': 'كِتَاب', 'num': 'p', 'gen': 'm', 'cas': 'n'},
      {'diac': 'الكُتُبِ', 'pos': 'noun', 'lex': 'كِتَاب', 'num': 'p', 'gen': 'm', 'cas': 'g'},
    ],
  );
  test('a demonstrative links a preposition to a nonhuman plural', () {
    final p = _phrase([fi, thisF, books]);
    expect(first(p, 0)['diac'], 'فِي');
    expect(first(p, 1)['cas'], 'g');
    expect(first(p, 2)['diac'], 'الكُتُبِ');
    expect(first(p, 2, modern: true)['cas'], 'n');
    expect(first(Pack.open(withReading(p, [0], 'فِيَّ')), 2)['cas'], 'n');
    expect(first(_phrase([fi, thisF, ('الكتبُ', books.$2)]), 2)['cas'], 'n');
    expect(first(_phrase([fi, thisF, books], after: '، '), 2)['cas'], 'n');
    final mismatch = _phrase([
      fi,
      thisF,
      (
        'الكتاب',
        [
          {'diac': 'الكِتَابُ', 'pos': 'noun', 'lex': 'كِتَاب', 'num': 's', 'gen': 'm', 'cas': 'n'},
          {'diac': 'الكِتَابِ', 'pos': 'noun', 'lex': 'كِتَاب', 'num': 's', 'gen': 'm', 'cas': 'g'},
        ],
      ),
    ]);
    expect(first(mismatch, 2)['cas'], 'n');
  });
  test('min needs an agreeing noun and preceding context', () {
    const min = (
      'من',
      [
        {'diac': 'مَنْ', 'pos': 'part_interrog'},
        {'diac': 'مِنْ', 'pos': 'prep'},
      ],
    );
    final p = _phrase([_literal('تعلمت'), min, thisF, books]);
    expect(first(p, 1)['diac'], 'مِنْ');
    expect(first(p, 3)['cas'], 'g');
    expect(first(_phrase([min, thisF, books]), 0)['diac'], 'مَنْ');
    expect(first(_phrase([_literal('قال'), min, thisF]), 1)['diac'], 'مَنْ');
    expect(first(Pack.open(withReading(p, [1], 'مَنْ')), 3)['cas'], 'n');
  });

  test('reported clauses favor anna with a pronoun over an imperative', () {
    const anna = (
      'أنه',
      [
        {'pos': 'verb', 'diac': 'أَنْهِ'},
        {'pos': 'conj_sub', 'diac': 'أَنَّهُ', 'lex': 'أَنَّ'},
      ],
    );
    final p = _phrase([_literal('يعلم'), anna, _literal('حق')]);
    expect(first(p, 1)['diac'], 'أَنَّهُ');
    expect(first(p, 1, modern: true)['diac'], 'أَنْهِ');
    expect(first(Pack.open(withReading(p, [1], 'أَنْهِ')), 1)['diac'], 'أَنْهِ');
    expect(first(_phrase([_literal('ثم'), anna, _literal('العمل')]), 1)['pos'], 'verb');
    expect(first(_phrase([_literal('يعلم'), anna]), 1)['pos'], 'verb');
    expect(first(_phrase([_literal('يعلم'), anna, _literal('حق')], after: '، '), 1)['pos'], 'verb');
    final printed = _phrase([_literal('يعلم'), ('أَنْهِ', anna.$2), _literal('حق')]);
    expect(first(printed, 1)['pos'], 'verb');
  });

  const after = (
    'بعد',
    [
      {'diac': 'بَعُدَ', 'pos': 'verb'},
      {'diac': 'بُعْدَ', 'pos': 'noun', 'cas': 'a'},
      {'diac': 'بَعْدَ', 'pos': 'noun', 'cas': 'a'},
    ],
  );
  const departure = (
    'الرحيل',
    [
      {'diac': 'الرَّحِيلُ', 'pos': 'noun', 'lex': 'رَحِيل', 'cas': 'n'},
      {'diac': 'الرَّحِيلِ', 'pos': 'noun', 'lex': 'رَحِيل', 'cas': 'g'},
    ],
  );

  test('an adverb and its definite complement must agree on government', () {
    final p = _phrase([after, departure]);
    expect(first(p, 0)['diac'], 'بَعْدَ');
    expect(first(p, 1)['diac'], 'الرَّحِيلِ');
    expect(first(p, 0, modern: true)['pos'], 'verb');
    expect(first(p, 1, modern: true)['cas'], 'n');
    expect(first(Pack.open(withReading(p, [0], 'بَعُدَ')), 1)['cas'], 'n');
    expect(first(Pack.open(withReading(p, [1], 'الرَّحِيلُ')), 0)['pos'], 'verb');
    expect(first(_phrase([after, departure], after: '، '), 0)['pos'], 'verb');
    expect(first(_phrase([_literal('من'), after, departure]), 2)['cas'], 'n');
    expect(first(_phrase([after, ('الرحيلُ', departure.$2)]), 0)['pos'], 'verb');
    expect(
      first(
        _phrase([
          after,
          ('الرحيل', [departure.$2.first]),
        ]),
        0,
      )['pos'],
      'verb',
    );
  });

  test('the verb meaning explained needs separate evidence for between', () {
    const between = (
      'بين',
      [
        {'pos': 'verb', 'diac': 'بَيَّنَ'},
        {'pos': 'noun', 'diac': 'بَيْنَ', 'cas': 'a'},
      ],
    );
    final p = _phrase([_literal('ثم'), between, departure]);
    expect(first(p, 1)['pos'], 'verb');
    expect(first(p, 2)['cas'], 'n');
    final contrast = _phrase([_literal('فرق'), between, departure, _literal('والعودة')]);
    expect(first(contrast, 1)['diac'], 'بَيْنَ');
    expect(first(contrast, 2)['cas'], 'g');
  });

  test('possessive suffix follows the genitive vowel and keeps the same lemma', () {
    const time = (
      'وقته',
      [
        {'diac': 'وَقْتُهُ', 'lex': 'وَقْت', 'pos': 'noun', 'cas': 'n'},
        {'diac': 'وَقْتِهِ', 'lex': 'وَقْت', 'pos': 'noun', 'cas': 'g'},
      ],
    );
    final p = _phrase([after, time]);
    expect(first(p, 1)['diac'], 'وَقْتِهِ');
    expect(
      first(
        _phrase([
          after,
          (
            'وقته',
            [
              time.$2.first,
              {...time.$2.last, 'lex': 'other'},
            ],
          ),
        ]),
        0,
      )['pos'],
      'verb',
    );
  });

  const science = (
    'العلم',
    [
      {'pos': 'noun', 'lex': 'عِلْم', 'cas': 'g', 'diac': 'العِلْمِ'},
      {'pos': 'noun', 'lex': 'عِلْم', 'cas': 'n', 'diac': 'العِلْمُ'},
    ],
  );
  const seeking = (
    'طلب',
    [
      {'pos': 'noun', 'lex': 'طَلَب', 'cas': 'g', 'diac': 'طَلَبٍ'},
      {'pos': 'noun', 'lex': 'طَلَب', 'cas': 'g', 'diac': 'طَلَبِ'},
    ],
  );
  const reality = (
    'حقيقة',
    [
      {'pos': 'noun', 'lex': 'حَقِيقَة', 'cas': 'n', 'diac': 'حَقِيقَةٌ'},
      {'pos': 'noun', 'lex': 'حَقِيقَة', 'cas': 'g', 'diac': 'حَقِيقَةِ'},
    ],
  );

  test('an apparent attached preposition can belong to the lemma', () {
    const bridle = (
      'لجام',
      [
        {'pos': 'noun', 'lex': 'لِجَام', 'cas': 'g', 'diac': 'لِجَامٍ'},
        {'pos': 'noun', 'lex': 'لِجَام', 'cas': 'g', 'diac': 'لِجَامِ'},
      ],
    );
    expect(first(_phrase([bridle, science]), 0)['diac'], 'لِجَامٍ');
  });

  test('the opening invocation requires a continuous phrase', () {
    const opening = (
      'بسم',
      [
        {'pos': 'noun_prop', 'diac': 'بسمٌ', 'cas': 'n'},
        {'pos': 'noun', 'diac': 'بِسْمِ', 'cas': 'g'},
      ],
    );
    final words = [opening, _literal('الله'), _literal('الرحمن'), _literal('الرحيم')];
    expect(first(_phrase(words), 0)['diac'], 'بِسْمِ');
    expect(first(_phrase(words, after: '، '), 0)['diac'], 'بسمٌ');
    expect(first(_phrase(words.sublist(0, 2)), 0)['diac'], 'بسمٌ');
  });

  test('nested constructs require both nouns and a final genitive', () {
    final words = [_literal('إلى'), seeking, reality, science];
    final p = _phrase(words);
    expect(first(p, 1)['diac'], 'طَلَبِ');
    expect(first(p, 2)['diac'], 'حَقِيقَةِ');
    expect(first(p, 1, modern: true)['diac'], 'طَلَبٍ');
    expect(first(Pack.open(withReading(p, [1], 'طَلَبٍ')), 2)['cas'], 'n');
    expect(first(Pack.open(withReading(p, [2], 'حَقِيقَةٌ')), 1)['diac'], 'طَلَبٍ');
    expect(first(Pack.open(withReading(p, [3], 'العِلْمُ')), 1)['diac'], 'طَلَبٍ');
    expect(first(_phrase(words, after: '، '), 2)['cas'], 'n');
    expect(first(_phrase([_literal('من'), seeking, reality, science]), 1)['diac'], 'طَلَبٍ');
  });

  test('a diptote in construct takes kasra without changing stem or printed vowels', () {
    const forms = [
      {'pos': 'noun', 'lex': 'حَقِيقَة', 'cas': 'g', 'diac': 'بِحَقَائِقَ'},
      {'pos': 'noun', 'lex': 'حَقِيقَة', 'cas': 'g', 'diac': 'بِحَقَائِقِ'},
    ];
    expect(first(_phrase([('بحقائق', forms), science]), 0)['diac'], 'بِحَقَائِقِ');
    expect(first(_phrase([('بحقائقَ', forms), science]), 0)['diac'], 'بِحَقَائِقَ');
    expect(first(_phrase([('بحقائق', forms)]), 0)['diac'], 'بِحَقَائِقَ');
  });

  const noun = {'pos': 'noun', 'lex': 'عِلْم', 'gen': 'm', 'num': 's'};
  const knowledge = (
    'العلم',
    [
      {...noun, 'diac': 'العِلْمُ', 'cas': 'n'},
      {'pos': 'noun', 'num': 's', 'gen': 'm', 'lex': 'عَلَم', 'diac': 'العَلَمَ', 'cas': 'a'},
      {...noun, 'diac': 'العِلْمَ', 'cas': 'a'},
    ],
  );
  const adj = {'pos': 'adj', 'lex': 'يَقِينِيّ', 'gen': 'm', 'num': 's'};
  const certain = (
    'اليقيني',
    [
      {...adj, 'diac': 'اليَقِينِيُّ', 'cas': 'n'},
      {...adj, 'diac': 'اليَقِينِيَّ', 'cas': 'a'},
    ],
  );

  test('strong particle governs definite subject and supported modifier', () {
    final p = _phrase([_an, knowledge, certain, _literal('هو')]);
    expect(first(p, 1)['diac'], 'العِلْمَ');
    expect(first(p, 2)['diac'], 'اليَقِينِيَّ');
    expect(first(p, 1, modern: true)['cas'], 'n');
    expect(first(_phrase([_an, knowledge, certain]), 2)['cas'], 'n');
    final fixed = Pack.open(withReading(p, [1], 'العِلْمُ'));
    expect(first(fixed, 1)['cas'], 'n');
    expect(first(fixed, 2)['cas'], 'n');
    expect(first(Pack.open(withReading(p, [0], 'أَنْ')), 1)['cas'], 'n');
  });

  test('conditional particle, punctuation and printed marks block case changes', () {
    const conditional = (
      'إن',
      [
        {'diac': 'إِنْ', 'pos': 'conj_sub'},
        {'diac': 'إِنَّ', 'pos': 'verb_pseudo'},
      ],
    );
    final p = _phrase([conditional, knowledge]);
    expect(first(p, 1)['cas'], 'n');
    expect(first(Pack.open(withReading(p, [0], 'إِنَّ')), 1)['cas'], 'a');
    expect(first(_phrase([_an, knowledge], after: '، '), 1)['cas'], 'n');
    expect(first(_phrase([_an, ('العلمُ', knowledge.$2)]), 1)['cas'], 'n');
  });

  test('world and scholar require local evidence and respect a selected sense', () {
    const ambiguous = (
      'العالم',
      [
        {'pos': 'noun', 'lex': 'عَالِم', 'diac': 'العَالِمُ', 'cas': 'n'},
        {'pos': 'noun', 'lex': 'عَالِم', 'diac': 'العَالِمَ', 'cas': 'a'},
        {'pos': 'noun', 'lex': 'عَالَم', 'diac': 'العَالَمَ', 'cas': 'a'},
      ],
    );
    final p = _phrase([_an, ambiguous, _lam, _literal('يزل'), _literal('موجودا')]);
    expect(first(p, 1)['lex'], 'عَالَم');
    expect(first(Pack.open(withReading(p, [1], 'العَالِمَ')), 1)['lex'], 'عَالِم');
    expect(first(_phrase([_an, ambiguous, _lam, _literal('يزل')]), 1)['lex'], 'عَالِم');
  });

  test('a relative recipient of a gift favors passive, unlike a provider', () {
    const active = {
      'pos': 'verb',
      'lex': 'رَزَق',
      'root': 'ر.ز.ق',
      'num': 's',
      'gen': 'm',
      'vox': 'a',
      'mod': 'j',
      'diac': 'يَرْزُقْ',
    };
    final choices = [
      active,
      {...active, 'vox': 'p', 'diac': 'يُرْزَقْ'},
    ];
    Pack recipient(String gift, {String form = 'يرزق', String after = ' '}) =>
        _phrase([_literal('ومن'), _lam, (form, choices), _literal(gift)], after: after);
    final p = recipient('العلم');
    expect(first(p, 2)['diac'], 'يُرْزَقْ');
    expect(first(p, 2, modern: true)['vox'], 'a');
    expect(first(Pack.open(withReading(p, [2], 'يَرْزُقْ')), 2)['vox'], 'a');
    expect(first(recipient('أولاده'), 2)['vox'], 'a');
    expect(first(recipient('العلم', form: 'يَرزق'), 2)['vox'], 'a');
    expect(first(recipient('العلم', after: '، '), 2)['vox'], 'a');
    expect(first(_phrase([_lam, ('يرزق', choices), _literal('العلم')]), 1)['vox'], 'a');
  });

  test('distinguish gaining knowledge from rising or climbing', () {
    const basic = {
      'pos': 'verb',
      'lex': 'طَلَع',
      'root': 'ط.ل.ع',
      'gen': 'm',
      'num': 's',
      'mod': 's',
      'vox': 'a',
      'diac': 'يَطْلُعَ',
    };
    final derived = {...basic, 'lex': 'ٱِطَّلَع', 'diac': 'يَطَّلِعَ'};
    Json read(List<String> tail, {String? overrideRoot}) => first(
      _phrase([
        _an,
        (
          'يطلع',
          [
            basic,
            {...derived, 'root': overrideRoot ?? derived['root']},
          ],
        ),
        for (final word in tail) _literal(word),
      ]),
      1,
    );
    expect(read(['على', 'الخبر'])['lex'], 'ٱِطَّلَع');
    expect(read(['الطالب', 'على', 'الكتاب'])['lex'], 'ٱِطَّلَع');
    expect(read(['الفجر'])['lex'], 'طَلَع');
    expect(read(['القمر', 'عليه'])['lex'], 'طَلَع');
    expect(read(['على', 'الجبل'])['lex'], 'طَلَع');
    expect(read(['عليه'], overrideRoot: 'و.ض.ع')['lex'], 'طَلَع');
  });

  test('an isolated suffix does not identify the stem and a full stop ends a report', () {
    const base = {'pos': 'verb', 'root': 'ف.ه.م', 'gen': 'm', 'num': 's', 'mod': 'j', 'vox': 'a'};
    final forms = [
      {...base, 'lex': 'فَهَّم', 'diac': 'يُفَهِّمْهَا'},
      {...base, 'lex': 'فَهِم', 'diac': 'يَفْهَمْهَا'},
    ];
    expect(first(_phrase([_lam, ('يفهمها', forms)]), 1)['lex'], 'فَهَّم');
    final p = _phrase([
      for (final word in ['روي', 'له', 'ذلك', 'ابتداء']) _literal(word),
      _lam,
      ('يفهمها', forms),
    ]);
    expect(first(p, 5)['lex'], 'فَهِم');
    final after = [for (var i = 0; i < 6; i++) i == 3 ? '. ' : ' '];
    final separate = Pack.open((PackBuilder.from(p)..layer('after', after)).build());
    expect(first(separate, 5)['lex'], 'فَهَّم');
  });

  test('gender of a verb preview requires agreement for the same reading', () {
    const feminine = {
      'pos': 'verb',
      'gen': 'f',
      'diac': 'تَعْرِفَ',
      'mod': 's',
      'lex': 'عَرَف',
      'vox': 'a',
    };
    final masculine = {...feminine, 'gen': 'm'};
    expect(arabicPreviewGender(feminine, [feminine, masculine]), isNull);
    expect(
      arabicPreviewGender(feminine, [
        feminine,
        {...masculine, 'diac': 'تَعْرِفُ', 'mod': 'i'},
      ]),
      'f',
    );
  });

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
