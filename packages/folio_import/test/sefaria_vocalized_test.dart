import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final collection = collections.singleWhere((c) => c.id == 'sefaria-vocalized');
  test('the pointed collection keeps per-edition rights and searchable translator names', () async {
    final works = await worksOf(collection);
    expect(works, hasLength(6));
    expect(worksWith(works, 'Judah ibn Tibbon').single.title, 'Duties of the Heart');
    expect(worksWith(works, 'חובות הלבבות').single.title, 'Duties of the Heart');
    for (final work in works) {
      final entry = entryOf(collection.entry(work).ticket);
      final info = entry.info();
      expect(info.language, 'he');
      expect(info.licence.storeSafe, isTrue);
      expect(
        info.licence.id,
        work.id.endsWith('.pirkei-derabbi-eliezer') ? 'LicenseRef-Public-Domain' : 'CC0-1.0',
      );
      final [path, digest, source] = work.place.split('|');
      expect(path, endsWith('/sefaria-vocalized/he-json.json'));
      expect(digest, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(source, contains('/Hebrew/'));
      expect(info.attribution, contains('Sefaria'));
      // Reject changed bytes before attempting to interpret the contents.
      await expectLater(
        entry.build((uri, {range}) async {
          if (collection.closedToBrowsers) {
            expect(uri.toString(), 'https://storage.googleapis.com/sefaria-export/json/$source');
          } else {
            expect(uri.host, 'huggingface.co');
            expect(uri.path, matches(RegExp('/resolve/[0-9a-f]{40}/')));
            expect(uri.path, endsWith('/$path'));
          }
          return utf8.encode('{"text":["אחר"]}');
        }),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', contains(work.title))),
      );
    }
  });

  test('pointed Sefaria files preserve vowels in named and numbered sections', () async {
    for (final (source, ref) in [
      ('{"text":{"Preface":["<b>חֹכְמָה</b>"]}}', 'Preface.1'),
      ('{"text":[["חֹכְמָה"]]}', '1.1'),
    ]) {
      final bytes = utf8.encode(source);
      final digest = sha256.convert(bytes);
      final work = Work('sefaria-vocalized.test\the\t1\t\tTest\t\tauthors/a.json|$digest|a.json');
      final result = await collection.entry(work).build((uri, {range}) async => bytes);
      final pack = Pack.open(result.pack.build());
      expect(pack.passageCount, 1);
      expect(pack.refs[0], ref);
      expect(pack.passageText(0), 'חֹכְמָה');
    }
  });
}
