import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/hq_etext.dart';
import 'package:folio_import/src/loader.dart';
import 'package:test/test.dart';

void main() {
  const revision = 'ab2c03216f96615acc16150e593a8d116752d06b';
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
      importHqEtext(
        info,
        place,
        Loader((_, {range}) async => utf8.encode('نص')),
        revision,
      ),
      throwsA(isA<FormatException>()),
    );
  });
  test(
    'Aramaic Sefaria sections preserve niqqud and named references',
    () async {
      final bytes = utf8.encode('{"text":{"Preface":["מִלָּה"]}}');
      final place =
          'authors/a/works/w/s/arc-json.json|${sha256.convert(bytes)}';
      final info = PackInfo(
        id: 'test-hq-arc',
        title: 'Test',
        language: 'arc',
        licence: Licence.parse('LicenseRef-Public-Domain'),
        attribution: 'Test',
        source: 'https://example.org',
      );
      final result = await importHqEtext(
        info,
        place,
        Loader((_, {range}) async => bytes),
        revision,
      );
      final pack = Pack.open(result.pack.build());
      expect(pack.refs[0], 'Preface.1');
      expect(pack.passageText(0), 'מִלָּה');
    },
  );
}
