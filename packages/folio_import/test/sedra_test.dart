import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

const _sources = '''
{"id": 1, "full_name": "Sedra III", "abbreviation": "Sedra III"}
{"id": 5, "full_name": "J. Payne Smith (Margoliouth)", "abbreviation": "Margoliouth"}
{"id": 8, "full_name": "R. Payne Smith Thesaurus Syriacus", "abbreviation": "Smith"}
''';

const _categories = '''
{"id": 7, "name": "noun"}
{"id": 14, "name": "verb"}
''';

const _languages = '''
{"id": 1, "name": "Arabic", "iso_code": "ara"}
{"id": 3, "name": "Greek", "iso_code": "grc"}
{"id": 10, "name": "English", "iso_code": "eng"}
{"id": 16, "name": "French", "iso_code": "fre"}
''';

const _roots = '''
{"id": 1, "syriac": "ܐܐܪ", "verb_class": null}
{"id": 4, "syriac": "ܐܒܕ", "verb_class": "primae_alaph"}
''';

const _lexemes = '''
{"id": 1, "syriac": "ܐܐܪ", "syriac_vocalized": "ܐܳܐܰܪ", "root_id": 1, "category_type_id": 7, "source_id": 1, "source_reference": "1", "translit_hugoye": "''r", "is_merged": false}
{"id": 5, "syriac": "ܐܒܕ", "syriac_vocalized": "ܐܶܒ݂ܰܕ݂", "root_id": 4, "category_type_id": 14, "source_id": 5, "source_reference": "1", "translit_hugoye": "'bd", "is_merged": false}
{"id": 99, "syriac": "ܐܒܕ", "syriac_vocalized": null, "root_id": 4, "category_type_id": 14, "source_id": 8, "source_reference": "99", "is_merged": true}
''';

const _glosses = '''
{"id": 1, "lexeme_id": 1, "language_id": 10, "meaning": "air", "sort_order": 0, "source_id": 1}
{"id": 2, "lexeme_id": 1, "language_id": 16, "meaning": "air", "sort_order": 1, "source_id": 5}
{"id": 3, "lexeme_id": 5, "language_id": 10, "prefix": "to", "meaning": "perish", "postfix": "away", "notes": "Peal", "sort_order": 0, "source_id": 5}
{"id": 4, "lexeme_id": 5, "language_id": 1, "meaning": "هلك", "sort_order": 1, "source_id": 8}
''';

const _etymologies = '''
{"id": 1, "lexeme_id": 1, "language_id": 3, "source_word": "ἀήρ", "meaning": "air", "sort_order": 0}
''';

void main() {
  test(
    'importSedraV imports vocalized headwords, consonantal lemmas, roots, multilingual glosses, etymologies, and skips merged rows',
    () {
      final info = entryOf('sedra-syriac').info();
      final result = importSedraV(
        lexemesJsonl: _lexemes,
        glossesJsonl: _glosses,
        rootsJsonl: _roots,
        sourcesJsonl: _sources,
        categoryTypesJsonl: _categories,
        languagesJsonl: _languages,
        etymologiesJsonl: _etymologies,
        info: info,
      );
      expect(result.warnings, isEmpty);
      final pack = Pack.open(result.pack.build());
      expect(pack.passageCount, 2);

      final airIdx = pack.find('sedra:1').single;
      final airStart = pack.start(airIdx);
      expect(pack.layer('text')!.value(airStart), 'ܐܳܐܰܪ');
      expect(pack.layer('lemma')!.value(airStart), 'ܐܐܪ');
      expect(pack.layer('entry-id')!.value(airStart), 'sedra:1');
      expect(pack.layer('pos')!.value(airStart), 'noun');
      expect(pack.layer('root')!.value(airStart), 'ܐܐܪ');
      expect(pack.layer('gloss')!.value(airStart), 'air');
      expect(pack.layer('source')!.value(airStart), 'Sedra III 1');
      final airText = pack.passageText(airIdx);
      expect(airText, contains('1. air'));
      expect(airText, contains('[fre] air [Margoliouth]'));
      expect(airText, contains('Etym.: Greek ἀήρ ‘air’'));

      final perishIdx = pack.find('sedra:5').single;
      final perishStart = pack.start(perishIdx);
      expect(pack.layer('lemma')!.value(perishStart), 'ܐܒܕ');
      expect(pack.layer('gloss')!.value(perishStart), 'to perish away');
      final perishText = pack.passageText(perishIdx);
      expect(perishText, contains('Root: ܐܒܕ (primae_alaph)'));
      expect(perishText, contains('1. to perish away (Peal)'));
      expect(perishText, contains('[ara] هلك [Smith]'));
      expect(pack.find('sedra:99'), isEmpty);
    },
  );

  test('sedra-syriac is strictly gated as Tier B CC BY-NC 4.0 and verifies digests', () async {
    final sedra = entryOf('sedra-syriac');
    final info = sedra.info();
    expect(info.language, 'syc');
    expect(info.licence.id, 'CC-BY-NC-4.0');
    expect(info.licence.corpusTier, CorpusTier.b);
    expect(info.licence.availableInCorpus(forStore: true), isFalse);
    expect(info.licence.availableInCorpus(forStore: false), isTrue);

    await expectLater(sedra.build((uri, {range}) async => Uint8List(1550)), throwsFormatException);
  });
}
