import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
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

  test('transient client errors and timeouts are retried', () async {
    var tries = 0;
    final built = await download(
      entry(),
      MockClient((_) async {
        if (tries++ == 0) throw http.ClientException('reset');
        return http.Response(file, 200);
      }),
      pause: Duration.zero,
    );
    expect((tries, Pack.open(built.bytes).passageText(0)), (2, 'salve'));

    await expectLater(
      download(
        entry(),
        MockClient((_) => Completer<http.Response>().future),
        timeout: const Duration(milliseconds: 20),
        pause: Duration.zero,
      ),
      throwsA(isA<UserError>().having((e) => e.message, 'message', contains('timed out'))),
    );
  });

  test('downloadModel resumes partial files and verifies sha256', () async {
    final payload = utf8.encode('0123456789abcdef');
    final digest = sha256.convert(payload).toString();
    final dir = Directory.systemTemp.createTempSync('folio-resume-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final part = File('${dir.path}/m.gguf.part')..writeAsBytesSync(payload.sublist(0, 6));
    final model = MeaningSearchModel(
      id: 'm',
      title: 'M',
      megabytes: 1,
      licence: 'MIT',
      credit: 'c',
      address: 'https://example.org/m.gguf',
      sha256: digest,
    );
    final ranges = <String?>[];
    final client = MockClient((request) async {
      ranges.add(request.headers['Range'] ?? request.headers['range']);
      return http.Response.bytes(payload.sublist(6), 206);
    });
    final workshop = FileWorkshop(part, resume: true);
    try {
      await downloadModel(model, client, workshop, pause: Duration.zero);
      workshop.finish(File('${dir.path}/m.gguf'));
    } finally {
      workshop.close();
    }
    expect(ranges, ['bytes=6-']);
    expect(File('${dir.path}/m.gguf').readAsBytesSync(), payload);

    // Checksum mismatch resets the partial file and fails with UserError.
    final badModel = MeaningSearchModel(
      id: 'm2',
      title: 'M2',
      megabytes: 1,
      licence: 'MIT',
      credit: 'c',
      address: 'https://example.org/m2.gguf',
      sha256: '0' * 64,
    );
    final badPart = File('${dir.path}/m2.gguf.part');
    final badWorkshop = FileWorkshop(badPart, resume: true);
    try {
      await expectLater(
        downloadModel(
          badModel,
          MockClient((_) async => http.Response.bytes(payload, 200)),
          badWorkshop,
          pause: Duration.zero,
        ),
        throwsA(
          isA<UserError>().having((e) => e.message, 'message', contains('Checksum mismatch')),
        ),
      );
      expect(badWorkshop.resumeOffset, 0);
    } finally {
      badWorkshop.close();
    }
  });
}
