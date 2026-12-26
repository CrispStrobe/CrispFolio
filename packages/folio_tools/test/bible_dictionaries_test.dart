import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

void main() {
  PackInfo book(String name) => catalogue.singleWhere((e) => e.info().id == 'bible-$name').info();

  test('historical dictionaries are attributed English lexicons in Tier A', () {
    for (final name in ['easton', 'smith', 'hitchcock', 'hastings', 'schaff', 'nave']) {
      final info = book(name);
      expect(info.licence.corpusTier, CorpusTier.a);
      expect(info.references, 'lexicon');
      expect(info.language, 'en');
      expect(info.source, contains(info.revision!));
      expect(info.attribution, contains('CC BY 4.0'));
    }
  });

  test('definitions are author-specific and empty rows are counted', () async {
    final file = jsonEncode({
      'AARON': {
        'name': 'Aaron',
        'definitions': [
          {'source': 'SMI', 'text': 'First definition.'},
          {'source': 'SMI', 'text': 'Second definition.'},
        ],
        'scripture_refs': [
          {'reference': 'unassigned reference'},
        ],
      },
      'ABDA': {'name': 'Abda', 'definitions': <Json>[]},
    });
    final result = importBibleDictionary(book('smith'), [file], 'SMI', 2, empty: 1);
    expect(result.warnings.values.single, 1);
    final pack = Pack.open(result.pack.build());
    expect(pack.passageCount, 1);
    final define = commands.singleWhere((c) => c.name == 'define');
    final response = await define(MemoryLibrary([pack]), {'word': 'aaron'});
    final hit = (response['entries'] as List).single as Json;
    expect(hit['dictionary'], 'bible-smith');
    expect(hit['text'], 'First definition.\nSecond definition.');
    expect(() => importBibleDictionary(book('easton'), [file], 'EAS', 2), throwsFormatException);
    expect(() => importBibleDictionary(book('smith'), [file], 'SMI', 2), throwsFormatException);
  });

  test('topics keep quoted commas, line breaks, double quotes and verse references', () {
    const lines = [
      '\uFEFFsection,subject,entry',
      'A,"ONE, TWO","First ""quoted"" line',
      'Second line EXO 6:23,25"',
      'B,BOOK,Last topic',
    ];
    final built = importNave(book('nave'), lines, expected: 2);
    final pack = Pack.open(built.pack.build());
    expect(pack.passageCount, 2);
    expect(pack.passageText(0), 'ONE, TWO\nFirst "quoted" line\nSecond line EXO 6:23,25');
    expect(pack.passageText(1), 'BOOK\nLast topic');
    expect(() => importNave(book('nave'), lines.take(2), expected: 1), throwsFormatException);
  });
}
