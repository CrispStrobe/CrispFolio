import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

/// An entry of one passage, made of bytes 2 to 6 of a file.
CatalogueEntry entry() => CatalogueEntry(
  1,
  () => PackInfo(
    id: 't',
    title: 'Test',
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'none',
    source: 'none',
  ),
  (info, fetch) async {
    final pack = PackBuilder(info)..passage('1');
    await for (final p in fetch.pieces(Uri.parse('https://example.org/file'), 2, 5)) {
      pack.token(utf8.decode(p));
    }
    return ImportResult(pack);
  },
);

void main() {
  const file = '__salve__';

  test('a part of a file is asked for, and its digest says which', () async {
    final asked = <String?>[];
    final client = MockClient((request) async {
      asked.add(request.headers['Range'] ?? request.headers['range']);
      return http.Response(file.substring(2, 7), 206);
    });
    final built = await download(entry(), client);
    final pack = Pack.open(built.bytes);
    expect(asked, ['bytes=2-6']);
    expect(pack.passageText(0), 'salve');
  });

  test('a server that sends the whole file all the same does no harm', () async {
    final built = await download(entry(), MockClient((_) async => http.Response(file, 200)));
    expect(Pack.open(built.bytes).passageText(0), 'salve');
  });

  test('a busy server is asked again, a missing file is not', () async {
    var tries = 0;
    final built = await download(
      entry(),
      MockClient(
        (_) async => tries++ == 0
            ? http.Response('', 503, headers: {'retry-after': '0'})
            : http.Response(file, 200),
      ),
    );
    expect((tries, Pack.open(built.bytes).passageCount), (2, 1));
    tries = 0;
    await expectLater(
      download(
        entry(),
        MockClient((_) async {
          tries++;
          return http.Response('', 404);
        }),
      ),
      throwsA(isA<UserError>()),
    );
    expect(tries, 1);
  });
}
