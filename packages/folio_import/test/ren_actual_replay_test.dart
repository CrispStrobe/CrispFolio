import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final cache = Platform.environment['REN_READER_CACHE'];
  test(
    '80 immutable ReN reader entries and digest rejection',
    () async {
      final collection = collections.firstWhere((c) => c.id == 'scholarly-etexts');
      final works = await worksOf(collection);
      final pins = jsonDecode(
        File('tool/scholarly_etext_ren-first_published.json').readAsStringSync(),
      );
      final ids = (pins['files'] as List).map((w) => w['id']).toSet();
      expect(ids, hasLength(80));
      expect(works.where((w) => ids.contains(w.id)), hasLength(80));
      var passages = 0, tokens = 0;
      for (final w in works.where((w) => ids.contains(w.id))) {
        final [path, revision, _] = w.place.split('|');
        final data = File('$cache/${w.id}.gz').readAsBytesSync();
        final entry = collection.entry(w);
        final result = await entry.build((Uri url, {(int, int)? range}) async {
          expect(url.path, endsWith('/resolve/$revision/$path'));
          expect(range, isNull);
          return data;
        });
        final pack = Pack.open(result.pack.build());
        expect(pack.passageCount, greaterThan(0));
        expect(result.pack.tokenCount, greaterThan(100));
        passages += pack.passageCount;
        tokens += result.pack.tokenCount;
        final corrupted = Uint8List.fromList(data)..[0] ^= 1;
        await expectLater(
          entry.build((Uri url, {(int, int)? range}) async => corrupted),
          throwsFormatException,
        );
        print('REPLAY ${w.id}: ${pack.passageCount} passages / ${result.pack.tokenCount} tokens');
      }
      expect(passages, 156443);
      expect(tokens, 1089876);
      print('Verified actual reader replay: $passages passages / $tokens tokens');
    },
    timeout: Timeout(Duration(minutes: 8)),
    skip: cache == null ? 'Requires independently read-back ReN payload cache' : false,
  );
}
