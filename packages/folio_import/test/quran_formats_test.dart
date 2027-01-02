import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo _info(String id) => PackInfo(
  id: id,
  title: id,
  language: 'ar',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'Test fixture',
  source: 'test://fixture',
  references: 'plain',
);

void main() {
  test('imports Tanzil XML preserving notice comments and bismillah', () {
    const xml = '''<?xml version="1.0" encoding="utf-8"?>
<!-- Tanzil Quran Text (Uthmani) https://tanzil.net -->
<quran>
  <sura index="1" name="الفاتحة">
    <aya index="1" text="بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ" />
    <aya index="2" text="ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ" />
  </sura>
  <sura index="2" name="البقرة">
    <aya index="1" text="الٓمٓ" bismillah="بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ" />
  </sura>
</quran>''';
    expect(isTanzilXml(xml), isTrue);
    final pack = Pack.open(importTanzilXml(xml, _info('tanzil-xml')).pack.build());
    expect(pack.passageCount, 3);
    expect([for (var i = 0; i < pack.passageCount; i++) pack.refs[i]], ['1.1', '1.2', '2.1']);
    expect(pack.info.notes.join(' '), contains('tanzil.net'));
    expect(pack.annotations.where((a) => a.type == 'bismillah'), hasLength(1));
  });

  test('imports Tanzil pipe-delimited text with comment header', () {
    const txt = '''
# Tanzil Simple Clean Text
# https://tanzil.net
1|1|بسم الله الرحمن الرحيم
1|2|الحمد لله رب العالمين
''';
    expect(isTanzilText(txt), isTrue);
    final pack = Pack.open(importTanzilText(txt, _info('tanzil-txt')).pack.build());
    expect(pack.passageCount, 2);
    expect(pack.passageText(0), 'بسم الله الرحمن الرحيم');
    expect(pack.info.notes.join(' '), contains('tanzil.net'));
  });

  test('imports QUL word-by-word JSON with gloss, lemma, root and page/line', () {
    final json = jsonEncode({
      '1:1:1': {
        'text': 'بِسْمِ',
        'translation': 'In (the) name',
        'transliteration': 'bismi',
        'lemma': 'اسم',
        'root': 'سمو',
        'page': 1,
        'line': 2,
      },
      '1:1:2': {
        'text': 'ٱللَّهِ',
        'translation': '(of) Allah',
        'transliteration': 'llahi',
        'lemma': 'الله',
        'root': 'أله',
        'page': 1,
        'line': 2,
      },
    });
    expect(isQulJson(json), isTrue);
    final pack = Pack.open(importQulJson(json, _info('qul-wbw')).pack.build());
    expect(pack.passageCount, 1);
    expect(pack.refs[0], '1.1');
    expect(pack.layer('gloss')!.value(0), 'In (the) name');
    expect(pack.layer('root')!.value(0), 'سمو');
    expect(pack.layer('lemma')!.value(1), 'الله');
    expect(pack.annotations.where((a) => a.type == 'page' && a.data['n'] == '1'), hasLength(2));
  });

  test('imports AlQuran Cloud JSON with structural annotations', () {
    final json = jsonEncode({
      'code': 200,
      'data': {
        'edition': {'identifier': 'quran-uthmani', 'englishName': 'Uthmani'},
        'surahs': [
          {
            'number': 1,
            'ayahs': [
              {
                'numberInSurah': 1,
                'text': 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                'juz': 1,
                'manzil': 1,
                'page': 1,
                'ruku': 1,
                'hizbQuarter': 1,
                'sajda': false,
              },
            ],
          },
        ],
      },
    });
    expect(isAlQuranCloudJson(json), isTrue);
    final pack = Pack.open(importAlQuranCloudJson(json, _info('alquran')).pack.build());
    expect(pack.passageCount, 1);
    expect(pack.info.edition, contains('Uthmani'));
    expect(pack.annotations.where((a) => a.type == 'page' && a.data['n'] == '1'), hasLength(1));
    expect(pack.annotations.where((a) => a.type == 'ruku' && a.data['n'] == '1'), hasLength(1));
  });

  test('imports community Quran CSV and dataset JSON', () {
    const csv =
        'sura,ayah,text,juz,ruku,sajdah,page\n'
        '7,206,"إِنَّ الَّذِينَ عِندَ رَبِّكَ",9,145,true,176\n';
    expect(isQuranCsv(csv), isTrue);
    final packCsv = Pack.open(importQuranCsv(csv, _info('quran-csv')).pack.build());
    expect(packCsv.refs[0], '7.206');
    expect(packCsv.annotations.where((a) => a.type == 'sajdah'), hasLength(1));
    expect(
      packCsv.annotations.where((a) => a.type == 'page' && a.data['n'] == '176'),
      hasLength(1),
    );

    final jsonList = jsonEncode([
      {
        'surah': 1,
        'ayah': 1,
        'pickthall': 'In the name of Allah, the Beneficent, the Merciful.',
        'juz': 1,
      },
    ]);
    final packJson = Pack.open(importQuranDatasetJson(jsonList, _info('quran-list')).pack.build());
    expect(packJson.refs[0], '1.1');
    expect(packJson.passageText(0), contains('Beneficent'));
  });
}
