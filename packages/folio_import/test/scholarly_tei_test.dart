import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/hq_etext.dart';
import 'package:folio_import/src/loader.dart';
import 'package:test/test.dart';

void main() {
  const rev = 'ab2c03216f96615acc16150e593a8d116752d06b';
  PackInfo info(String lang) => PackInfo(
    id: 'test-$lang',
    title: 'Test',
    language: lang,
    licence: Licence.parse('CC-BY-4.0'),
    attribution: 'Test',
    source: 'https://example.org',
  );
  test('scholarly references retain gaps, duplicate source refs, and exact marks', () async {
    for (final (lang, words) in [('ar', 'قَالَ'), ('grc', 'λόγος'), ('la', 'verbum')]) {
      final bytes = utf8.encode('1:5\t$words\n1:5\t$words\n1:7\t$words\n');
      final path = 'authors/paul-of-tarsus/works/romans-marciana/humarec-$lang/$lang-etext.txt';
      final place = '$path|${sha256.convert(bytes)}';
      final result = await importHqEtext(
        info(lang),
        place,
        Loader((_, {range}) async => bytes),
        rev,
      );
      final pack = Pack.open(result.pack.build());
      expect(pack.passageCount, 3);
      expect(pack.refs[0], '1:5');
      expect(pack.refs[1], '1:5.2');
      expect(pack.refs[2], '1:7');
      expect(pack.passageText(0), words);
      await expectLater(
        importHqEtext(info('he'), place, Loader((_, {range}) async => bytes), rev),
        throwsFormatException,
      );
    }
  });
  test('CERES English numbered segments and malformed rows', () async {
    final path = 'authors/shams-al-din-al-samarqandi/works/ayn-al-nazar/ceres-2019-en/en-etext.txt';
    final bytes = utf8.encode('1\targument\n2\treply\n');
    final result = await importHqEtext(
      info('en'),
      '$path|${sha256.convert(bytes)}',
      Loader((_, {range}) async => bytes),
      rev,
    );
    final pack = Pack.open(result.pack.build());
    expect(pack.refs[1], '2');
    expect(pack.passageText(1), 'reply');
    expect(() => importScholarlyRows('no tab', info('en')), throwsFormatException);
  });
}
