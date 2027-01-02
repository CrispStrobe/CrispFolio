@TestOn('vm')
library;

import 'dart:typed_data';

import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test(
    'Spanish alternatives retain individual source revisions and enforce Tier B and file hashes',
    () async {
      final c = collections.singleWhere((c) => c.id == 'vn-spanish-wikisource');
      final works = await worksOf(c);
      expect(works, hasLength(9));
      for (final w in works) {
        final entry = c.entry(w);
        final info = entry.info();
        expect(info.licence.storeSafe, isFalse);
        expect(info.licence.openCorpus, isTrue);
        expect(info.language, 'es');
        expect(info.source, startsWith('https://es.wikisource.org/w/index.php?oldid='));
        expect(info.attribution, contains('Azcárate'));
        final [path, rev, digest] = w.place.split('|');
        expect(rev, 'e26ce106939007233e729e1b2820de901bcc96fc');
        expect(digest, matches(RegExp(r'^[0-9a-f]{64}$')));
        await expectLater(
          entry.build((uri, {range}) async {
            expect(
              uri.toString(),
              'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$rev/$path',
            );
            return Uint8List(1);
          }),
          throwsFormatException,
        );
      }
    },
  );
}
