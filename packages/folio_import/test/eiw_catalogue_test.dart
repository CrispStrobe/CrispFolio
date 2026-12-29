import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

File _metadata(String name) {
  final file = File('tool/$name');
  return file.existsSync() ? file : File('../../${file.path}');
}

void main() {
  test('reviewed EIW sources have exact gated catalogue offers and digest checks', () async {
    final receipt =
        jsonDecode(_metadata('eiw_reviewed_editions.json').readAsStringSync())
            as Map<String, dynamic>;
    final editions = (receipt['editions'] as List<dynamic>).cast<Map<String, dynamic>>();
    final pins =
        jsonDecode(_metadata('eiw_reader_pins.json').readAsStringSync())
            as Map<String, dynamic>;
    final cache = Platform.environment['EIW_TEST_CACHE'];
    for (final (index, m) in editions.indexed) {
      final id = 'openiti-eiw-${m['work']}';
      final matches = catalogue.where((entry) => entry.info().id == id).toList();
      if (storeBuild) {
        expect(matches, isEmpty);
        continue;
      }
      final entry = matches.single;
      final info = entry.info();
      expect(info.licence.storeSafe, isFalse);
      expect(info.language, 'ar');
      expect(info.revision, receipt['revision']);
      expect(info.source, contains(m['file'] as String));
      // A broken payload must not appear on the shelf.
      await expectLater(
        entry.build((uri, {range}) async {
          expect(uri.scheme, 'https');
          if (index < (pins['verified_count'] as int)) {
            final digest = (m['sha256'] as String).substring(0, 12);
            expect(
              uri.toString(),
              'https://huggingface.co/datasets/cstr/crispfolio-sources/'
              'resolve/${pins['revision']}/authors/${m['author']}/works/${m['work']}/'
              'eiw-openiti-$digest/original.txt',
            );
          } else {
            expect(uri.host, 'raw.githubusercontent.com');
            expect(uri.path, contains(receipt['revision'] as String));
            expect(uri.path, endsWith(m['file'] as String));
          }
          return Uint8List(7);
        }),
        throwsFormatException,
      );
      if (cache != null) {
        final data = File('$cache/${m['work']}/${m['file']}').readAsBytesSync();
        final result = await entry.build((uri, {range}) async => data);
        final pack = Pack.open(result.pack.build());
        expect(pack.tokenCount, greaterThan(0), reason: id);
        expect(pack.passageCount, greaterThan(0), reason: id);
      }
    }
  });
}
