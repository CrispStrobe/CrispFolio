import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_import/src/hq_etext.dart';
import 'package:folio_import/src/loader.dart';
import 'package:test/test.dart';

void main() {
  test('both collections resolve by title, original author and verified revision', () async {
    for (final (id, count) in [('hq-arabic', 140 + 1449 + 4), ('hq-hebrew', 13)]) {
      final collection = collections.singleWhere((c) => c.id == id);
      final works = await worksOf(collection);
      expect(works, hasLength(count));
      expect(works.map((w) => w.id).toSet(), hasLength(count));
      if (id == 'hq-arabic') {
        final additions = works.where(
          (w) =>
              w.place.contains('/hindawi-hallberg-') &&
              w.place.endsWith('|63167d63524d9b3913e9d940604723d6752b368c'),
        );
        expect(additions, hasLength(1449));
        final mixed = works.where(
          (w) => w.place.endsWith('|c6459f543b665bd194b032e5097f57e5444a57a6'),
        );
        expect(mixed.map((w) => w.id).toSet(), {
          'hq-arabic.60808479',
          'hq-arabic.69241384',
          'hq-arabic.79150957',
          'hq-arabic.97027908',
        });
        expect(mixed.where((w) => collection.entry(w).info().licence.storeSafe), hasLength(1));
        for (final work in additions) {
          expect(work.language, 'ar');
          expect(
            work.place.split('|').first,
            endsWith('/hindawi-hallberg-${work.id.split('.').last}/ar-etext.txt'),
          );
        }
        expect(worksWith(works, 'إخوان الصفا'), hasLength(4));
        expect(worksWith(works, 'Galen'), hasLength(1));
        for (final id in ['25242408', '90909497', '71846303']) {
          final work = works.singleWhere((w) => w.id == 'hq-arabic.$id');
          expect(work.place.split('|').last, '660d2884fd8702ae64c0862a62ff211a5e475a20');
        }
      } else {
        expect(works.map((w) => w.id), isNot(contains('hq-hebrew.sefer-habahir')));
        expect(worksWith(works, 'Narboni'), hasLength(1));
        expect(works.where((work) => work.language == 'arc'), hasLength(2));
      }
      for (final work in works) {
        final entry = entryOf(collection.entry(work).ticket);
        expect(
          entry.info().licence.storeSafe,
          !const {'CC-BY-SA-4.0', 'CC-BY-NC-SA-4.0', 'CC-BY-NC-4.0'}.contains(work.licence),
        );
        await expectLater(
          entry.build((uri, {range}) async {
            expect(uri.host, 'huggingface.co');
            final parts = work.place.split('|');
            final rev = parts.length == 3 ? parts.last : '76acb123673ed714576ae4ca84b9eb70591af9f9';
            expect(uri.path, contains('/resolve/$rev/'));
            expect(uri.path, endsWith(work.place.split('|').first));
            return utf8.encode('changed');
          }),
          throwsFormatException,
        );
      }
    }
  });
  const revision = 'ab2c03216f96615acc16150e593a8d116752d06b';
  test('DCGAS Greek TEI opens only for a matching edition, language and digest', () async {
    const source = '<TEI><text xml:lang="grc"><body><p>λόγος</p></body></text></TEI>';
    final bytes = utf8.encode(source);
    const id = 'dcgas-2025-gal-deelem-orig-gr1';
    const path = 'authors/galen/de-elementis/$id/grc-tei.xml';
    final digest = sha256.convert(bytes);
    var requests = 0;
    Future<ImportResult> read(String file, {String edition = id, String language = 'grc'}) =>
        importHqEtext(
          PackInfo(
            id: 'dcgas.$edition',
            title: 'Test',
            language: language,
            licence: Licence.parse('CC-BY-SA-4.0'),
            attribution: 'Test',
            source: 'https://example.org',
          ),
          '$file|$digest',
          Loader((uri, {range}) async {
            requests++;
            expect(uri.path, endsWith('/$revision/$path'));
            return bytes;
          }),
          revision,
        );
    final pack = Pack.open((await read(path)).pack.build());
    expect(pack.passageText(0), 'λόγος');
    await expectLater(read(path, language: 'ar'), throwsFormatException);
    await expectLater(read(path, edition: 'another'), throwsFormatException);
    await expectLater(read(path.replaceFirst('galen', 'other')), throwsFormatException);
    await expectLater(read(path.replaceFirst('grc-tei', 'ar-tei')), throwsFormatException);
    expect(requests, 1);
  });

  test('container page and column breaks preserve numbered aphorisms and empty breaks', () async {
    const id = 'dcgas-2025-example-aphorisms-transl-ar1';
    const path = 'authors/example/works/aphorisms/$id/ar-tei.xml';
    final bytes = utf8.encode(
      '<TEI><text><body><p>قبل</p>'
      '<pb n="95v"><cb n="1"><div1 type="aphorism" n="1">النص الأول</div1>'
      '<div1 type="aphorism" n="2">النص الثاني</div1></cb>'
      '<cb n="2"><div1 type="aphorism" n="3">النص الثالث</div1></cb></pb>'
      '<pb n="96r"/><p>بعد</p></body></text></TEI>',
    );
    final result = await importHqEtext(
      PackInfo(
        id: 'dcgas.$id',
        title: 'Test',
        language: 'ar',
        licence: Licence.parse('CC-BY-SA-4.0'),
        attribution: 'Test',
        source: 'https://example.org',
      ),
      '$path|${sha256.convert(bytes)}',
      Loader((_, {range}) async => bytes),
      revision,
    );
    final pack = Pack.open(result.pack.build());
    expect(
      [for (var i = 0; i < pack.passageCount; i++) pack.passageText(i)],
      ['قبل', 'النص الأول', 'النص الثاني', 'النص الثالث', 'بعد'],
    );
    expect(pack.annotations.where((a) => a.type == 'column'), hasLength(2));
    expect(pack.annotations.where((a) => a.type == 'page'), hasLength(2));
    expect(result.warnings, isEmpty);
  });

  test('standard DCGAS Greek XML requires matching edition and language', () async {
    const id = 'dcgas-2025-alexaphrod-deintellectu-orig-gr1';
    const path = 'authors/alexander-of-aphrodisias/works/de-intellectu/$id/grc-tei.xml';
    final bytes = utf8.encode('<TEI><text><body><p>λόγος</p></body></text></TEI>');
    final digest = sha256.convert(bytes);
    var requests = 0;
    Future<ImportResult> read(String edition, String language, String file) => importHqEtext(
      PackInfo(
        id: edition,
        title: 'Test',
        language: language,
        licence: Licence.parse('CC-BY-SA-4.0'),
        attribution: 'Test',
        source: 'https://example.org',
      ),
      '$file|$digest',
      Loader((uri, {range}) async {
        requests++;
        expect(uri.path, endsWith('/$revision/$path'));
        return bytes;
      }),
      revision,
    );
    expect(Pack.open((await read('dcgas.$id', 'grc', path)).pack.build()).passageText(0), 'λόγος');
    await expectLater(read('dcgas.other', 'grc', path), throwsFormatException);
    await expectLater(read('dcgas.$id', 'ar', path), throwsFormatException);
    await expectLater(read('other', 'grc', path), throwsFormatException);
    expect(requests, 1);
  });

  test('Arabic preserves vowels and paragraphs, checks bytes and exact revision', () async {
    const source = 'قَالَ الْحَكِيمُ\n\nنَصٌّ آخَرُ';
    final bytes = utf8.encode(source);
    final place = 'authors/a/works/w/s/ar-etext.txt|${sha256.convert(bytes)}';
    final info = PackInfo(
      id: 'test-hq-arabic',
      title: 'Test',
      language: 'ar',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Test',
      source: 'https://example.org',
    );
    final result = await importHqEtext(
      info,
      place,
      Loader((uri, {range}) async {
        expect(
          uri.path,
          '/datasets/cstr/crispfolio-sources/resolve/$revision/authors/a/works/w/s/ar-etext.txt',
        );
        return bytes;
      }),
      revision,
    );
    final pack = Pack.open(result.pack.build());
    expect(pack.passageCount, 2);
    expect(pack.passageText(0), 'قَالَ الْحَكِيمُ');
    await expectLater(
      importHqEtext(info, place, Loader((_, {range}) async => utf8.encode('نص')), revision),
      throwsA(isA<FormatException>()),
    );
  });
  test('Aramaic Sefaria sections preserve niqqud and named references', () async {
    final bytes = utf8.encode('{"text":{"Preface":["מִלָּה"]}}');
    final place = 'authors/a/works/w/s/arc-json.json|${sha256.convert(bytes)}';
    final info = PackInfo(
      id: 'test-hq-arc',
      title: 'Test',
      language: 'arc',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution: 'Test',
      source: 'https://example.org',
    );
    final result = await importHqEtext(info, place, Loader((_, {range}) async => bytes), revision);
    final pack = Pack.open(result.pack.build());
    expect(pack.refs[0], 'Preface.1');
    expect(pack.passageText(0), 'מִלָּה');
  });

  test('independent Judaica preserves translated passages and checks language', () async {
    final bytes = utf8.encode('{"text":{"Preface":["A translated text"]}}');
    final place = 'authors/a/works/w/sefaria-tc-abcdef012345/en-json.json|${sha256.convert(bytes)}';
    final info = PackInfo(
      id: 'test-judaica',
      title: 'Test',
      language: 'en',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Test',
      source: 'https://example.org',
    );
    final result = await importHqEtext(info, place, Loader((_, {range}) async => bytes), revision);
    final pack = Pack.open(result.pack.build());
    expect(pack.refs[0], 'Preface.1');
    expect(pack.passageText(0), 'A translated text');
    await expectLater(
      importHqEtext(
        info,
        place.replaceFirst('en-json', 'he-json'),
        Loader((_, {range}) async => bytes),
        revision,
      ),
      throwsFormatException,
    );
  });

  test('Bavli mixed Hebrew/Aramaic keeps original daf numbering', () async {
    final bytes = utf8.encode(
      jsonEncode({
        'language': 'he',
        'versionTitle': 'Wikisource Talmud Bavli',
        'categories': ['Talmud', 'Bavli', 'Seder Moed'],
        'sectionNames': ['Daf', 'Line'],
        'text': [
          <String>[],
          <String>[],
          ['מלה'],
          ['אמר'],
        ],
      }),
    );
    final place =
        'authors/talmud/works/bavli-sample/sefaria-tc-abcdef012345/arc-json.json|${sha256.convert(bytes)}';
    final info = PackInfo(
      id: 'test-bavli',
      title: 'Sample',
      language: 'arc',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution: 'Wikisource',
      source: 'https://example.org',
    );
    final result = await importHqEtext(info, place, Loader((_, {range}) async => bytes), revision);
    expect(Pack.open(result.pack.build()).passageCount, 2);
    await expectLater(
      importHqEtext(
        info,
        place.replaceFirst('talmud', 'other'),
        Loader((_, {range}) async => bytes),
        revision,
      ),
      throwsFormatException,
    );
  });
}
