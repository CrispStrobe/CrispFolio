import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

void main() {
  final inspect = commands.singleWhere((c) => c.name == 'inspect');
  final metre = commands.singleWhere((c) => c.name == 'metre');
  test('Latin inspection exposes ambiguous forms and UTF-16 spans', () {
    final result = inspectWords('la', '📜 creavit legit');
    final tokens = (result['analysis'] as Json)['tokens'] as List<Object?>;
    final verb = tokens.first as Json;
    expect(verb['start'], 3);
    expect(verb['byteStart'], 5);
    expect(verb['headwords'], contains('creo'));
    expect((tokens.last as Json)['ambiguous'], isTrue);
    expect(inspect.show(result), contains('Tense=Perf'));
  });

  const line = 'Arma virumque cano Troiae qui primus ab oris';

  test('classical preferences follow local evidence in Munqidh 1.8', () {
    final b = PackBuilder(
      PackInfo(
        id: 'ar',
        title: 'Test',
        language: 'ar',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test',
        source: 'test',
      ),
    )..passage('1');
    void add(String word, List<Json> forms, [String after = ' ']) {
      b.token(
        word,
        after: after,
        layers: {
          'camelCandidates': jsonEncode([
            for (final (i, c) in forms.indexed) {...c, 'modernOrder': i, 'nativeRank': i},
          ]),
        },
      );
    }

    final fi = [
      {'pos': 'prep', 'lex': 'فِي', 'diac': 'وَفِيَّ'},
      {'pos': 'prep', 'lex': 'فِي', 'diac': 'وَفِي'},
    ];
    final noun = [
      for (final form in ['تَمْيِيزٌ', 'تَمْيِيزٍ', 'تَمْيِيزِ'])
        {'pos': 'noun', 'lex': 'تَمْيِيز', 'diac': form, 'cas': form.endsWith('ٌ') ? 'n' : 'g'},
    ];
    final definite = [
      {'pos': 'noun', 'diac': 'الحَقِّ', 'cas': 'g'},
    ];
    final an = [
      {'pos': 'verb', 'diac': 'عَنَّ'},
      {'pos': 'prep', 'diac': 'عَنْ'},
    ];
    add('وفي', fi);
    add('تمييز', noun);
    add('الحق', definite);
    add('عن', an);
    add('الباطل', [
      {'pos': 'noun', 'diac': 'البَاطِلِ', 'cas': 'g'},
    ]);
    add('وفي', fi, '، ');
    add('تمييز', noun);
    add('الحق', definite);
    add('عن', an);
    b.passage('2');
    add('الحق', definite);
    add('وفي', fi);
    add('تمييزٌ', noun);
    add('الحق', definite);
    add('فقلت', [
      {'pos': 'verb', 'lex': 'قَلّ', 'diac': 'فَقَلَّتْ'},
      {'pos': 'verb', 'lex': 'قَال', 'diac': 'فَقُلْتُ'},
    ]);
    add('في', [
      {'pos': 'prep', 'diac': 'فِي'},
    ]);
    add('نفسي', [
      {'pos': 'noun', 'diac': 'نَفْسِي', 'cas': 'g'},
    ]);
    add('من', [
      {'pos': 'pron_rel', 'diac': 'مَنْ'},
      {'pos': 'prep', 'diac': 'مِنْ'},
    ]);
    add('فسد', [
      {'pos': 'noun', 'diac': 'فَسَدٍ', 'cas': 'g'},
    ]);
    final pack = Pack.open(b.build());
    String first(int i, {bool modern = false}) {
      final raw = pack.layer('camelCandidates')!.value(i);
      final stored = decodeArabicCandidates(raw);
      final ranked = arabicCandidates(pack, i, stored, modern: modern);
      expect(jsonEncode(stored), raw);
      return ranked.candidates.first['diac'] as String;
    }

    expect(first(0), 'وَفِي');
    expect(first(1), 'تَمْيِيزِ');
    expect(first(3), 'عَنْ');
    expect(first(0, modern: true), 'وَفِيَّ');
    expect(first(1, modern: true), 'تَمْيِيزٌ');
    expect(first(5), 'وَفِيَّ');
    expect(first(6), 'تَمْيِيزٌ');
    expect(first(8), 'عَنَّ');
    expect(first(11), 'تَمْيِيزٌ');
    expect(first(13), 'فَقُلْتُ');
    expect(first(16), 'مَنْ');
  });

  test('local inspection keeps Arabic suggestions separate from the source', () async {
    const text = 'وَالْكِتَابُ';
    final data = await inspect(MemoryLibrary([]), {'language': 'ar', 'words': text});
    expect(data['text'], text);
    expect(data['transliteration'], isNotEmpty);
    expect(inspect.show(data), contains('possible root كتب'));
    expect(jsonEncode(data), contains('"stem"'));
    for (final (language, word) in [('fa', 'کتاب'), ('he', 'שָׁלוֹם'), ('grc', 'λόγος')]) {
      final result = inspectWords(language, word);
      expect(jsonEncode(result), isNot(contains('suggestion')));
      expect(result['words'], hasLength(1));
    }
    expect(() => inspectWords('el', 'λόγος'), throwsA(isA<UserError>()));
    expect(() => inspectWords('la', '...'), throwsA(isA<UserError>()));
    await expectLater(
      inspect(MemoryLibrary([]), {'language': 'la', 'words': line, 'mixed': 'possibly'}),
      throwsA(isA<UserError>()),
    );
  });

  test('the CLI and reader scan the same line with the same filter', () async {
    final builder = PackBuilder(
      PackInfo(
        id: 'vergil',
        title: 'Aeneid',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Vergil',
        source: 'test',
      ),
    )..passage('1.1');
    for (final word in line.split(' ')) {
      builder.token(word);
    }
    final pack = Pack.open(builder.build());
    final result = await metre(MemoryLibrary([pack]), {
      'text': 'vergil',
      'ref': '1.1',
      'mixed': 'yes',
    });
    final scan = scanPassageMetre(pack, 0, mixedText: true)!;
    expect(scan.resolved, isTrue);
    expect(metre.show(result), contains(scan.patternWithCaesura));
    expect(metre.show(result), contains('Vergil'));
    expect(
      inspect.show(inspectWords('la', line, mixedText: true)),
      contains(scan.patternWithCaesura),
    );
    expect(inspect.show(inspectWords('la', '$line\n$line')), contains('No reliable scansion'));
  });

  test('CAMeL ranking is optional and leaves the original order intact', () async {
    final raw = jsonEncode([
      {'diac': 'كَتَبَ', 'modernOrder': 1, 'nativeRank': 2},
      {'diac': 'كُتُب', 'modernOrder': 0, 'nativeRank': 1},
    ]);
    final builder =
        PackBuilder(
            PackInfo(
              id: 'arabic',
              title: 'Test',
              language: 'ar',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'Test',
              source: 'test',
            ),
          )
          ..passage('1')
          ..token('كتب', layers: {'camelCandidates': raw});
    final library = MemoryLibrary([Pack.open(builder.build())]);
    final word = commands.singleWhere((c) => c.name == 'word');
    Future<Object?> candidates([String? order]) async {
      final result = await word(library, {'text': 'arabic', 'ref': '1', 'readings': ?order});
      return (result['words']! as List<Json>).single['camelCandidates'];
    }

    expect(await candidates(), isA<String>());
    expect((await candidates('modern') as List<Json>).first['diac'], 'كُتُب');
    expect((await candidates('classical') as List<Json>).first['diac'], 'كَتَبَ');
    expect(decodeArabicCandidates('{'), isEmpty);
  });
}
