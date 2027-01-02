import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

/// An entry of one passage, made of bytes 2 to 6 of a file.
CatalogueEntry entry({bool alsoMade = false}) => CatalogueEntry(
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
  alsoMade: alsoMade,
);

void main() {
  const file = '__salve__';

  test('a caller cannot override the catalogue digest for a credited download', () async {
    final bytes = gzip.encode(utf8.encode('tampered'));
    final client = MockClient((_) async => http.Response.bytes(bytes, 200));
    for (final id in ['tatoeba-ar-en', 'tatoeba-ar-de']) {
      final item = entryOf(id);
      expect(item.madeSha256, matches(RegExp(r'^[a-f0-9]{64}$')));
      for (final pin in [null, sha256.convert(bytes).toString()]) {
        await expectLater(
          download(item, client, expectedSha256: pin),
          throwsA(
            isA<UserError>().having((e) => e.toString(), 'problem', contains('Checksum mismatch')),
          ),
        );
      }
    }
    final matching = CatalogueEntry.made(
      1,
      entry().info,
      madeSha256: sha256.convert(bytes).toString(),
    );
    expect(utf8.decode((await download(matching, client)).bytes), 'tampered');
  });

  test('supplying the publisher archive keeps the network revision and credit', () async {
    final url = Uri.parse('https://example.org/archive.zip');
    final bytes = Uint8List.fromList(utf8.encode('salve'));
    final source = CatalogueEntry(1, entry().info, (info, fetch) async {
      final pack = PackBuilder(info)..passage('1');
      pack.token(utf8.decode(await fetch.bytes(url)));
      return ImportResult(pack);
    }, verifiedArchive: url);
    final local = await verifiedLocalArchive(source, bytes);
    final network = await download(
      source,
      MockClient((_) async => http.Response.bytes(bytes, 200)),
    );
    expect(local.bytes, network.bytes);
    expect(Pack.open(local.bytes).info.revision, startsWith('sha256:'));
  });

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

  test('a finished pack comes first, and the sources serve where it is missing', () async {
    final asked = <String>[];
    final finished = (await download(
      entry(),
      MockClient((_) async => http.Response(file, 200)),
    )).bytes;
    MockClient site({required bool has}) => MockClient((request) async {
      asked.add(request.url.host);
      if (request.url.path.endsWith('/packs/t.folio.gz')) {
        return has ? http.Response.bytes(gzip.encode(finished), 200) : http.Response('', 404);
      }
      return http.Response(file, 200);
    });
    var told = 0;
    final made = await download(entry(alsoMade: true), site(has: true));
    expect(asked, ['huggingface.co']);
    expect(made.bytes, finished);
    asked.clear();
    final built = await download(entry(alsoMade: true), site(has: false), onBytes: (n) => told = n);
    expect(asked, ['huggingface.co', 'example.org']);
    expect((Pack.open(built.bytes).passageText(0), told), ('salve', file.length));
    asked.clear();
    await download(entry(alsoMade: true), site(has: true), fresh: true);
    expect(asked, ['example.org']);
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

  test('without a network a file is asked for four times, not sixteen', () async {
    var tries = 0;
    await expectLater(
      download(
        entry(),
        MockClient((_) async {
          tries++;
          throw http.ClientException('no network');
        }),
        pause: Duration.zero,
      ),
      throwsA(isA<UserError>().having((e) => e.message, 'message', contains('no network'))),
    );
    expect(tries, 4);
  });

  test('what a broken attempt brought is not counted', () async {
    var tries = 0;
    final told = <int>[];
    await download(
      entry(),
      MockClient.streaming((_, _) async {
        final data = utf8.encode(file.substring(2, 7));
        return http.StreamedResponse(
          tries++ == 0
              ? () async* {
                  yield data.sublist(0, 3);
                  throw http.ClientException('reset');
                }()
              : Stream.value(data),
          206,
        );
      }),
      onBytes: told.add,
      pause: Duration.zero,
    );
    expect(told, [3, 0, 5]);
  });

  test('the models of our own are pinned to what was measured', () {
    for (final m in [...markModels, ...meaningModels]) {
      expect(m.address, contains(RegExp('/(resolve|crisp-diacritics)/[0-9a-f]{40}')), reason: m.id);
      if (!m.convert) expect(m.sha256, matches(RegExp(r'^[0-9a-f]{64}$')), reason: m.id);
    }
    final pinned = analysisModels.where((m) => m.sha256 != null);
    for (final m in pinned) {
      expect(m.forNames.sha256, m.sha256);
    }
  });

  group('a model', () {
    final payload = utf8.encode('0123456789abcdef');
    late FolderLibrary library;
    setUp(() {
      final dir = Directory.systemTemp.createTempSync('folio-model-');
      addTearDown(() => dir.deleteSync(recursive: true));
      library = FolderLibrary(dir);
    });

    MeaningSearchModel model(String address) => MeaningSearchModel(
      id: 'm',
      title: 'M',
      megabytes: 1,
      licence: 'MIT',
      credit: 'c',
      address: 'https://example.org/$address',
    );

    /// Sends [n] bytes from where it is asked to, then breaks off.
    MockClient breaking(int n, List<int> asked, {bool ranges = true}) =>
        MockClient.streaming((request, _) async {
          final range = request.headers['Range'];
          final from = range == null || !ranges ? 0 : int.parse(range.split(RegExp('[=-]'))[1]);
          asked.add(from);
          final to = from + n;
          return http.StreamedResponse(
            () async* {
              yield payload.sublist(from, to.clamp(0, payload.length));
              if (to < payload.length) throw http.ClientException('reset');
            }(),
            from == 0 ? 200 : 206,
            headers: {if (from > 0) 'content-range': 'bytes $from-15/16'},
          );
        });

    test('goes on as long as each attempt gets further', () async {
      final asked = <int>[];
      final shares = <double>[];
      await library.getModel(
        model('a'),
        breaking(2, asked),
        onProgress: shares.add,
        pause: Duration.zero,
      );
      expect(asked, [0, 2, 4, 6, 8, 10, 12, 14]);
      expect(library.modelFile('m').readAsBytesSync(), payload);
      expect(shares, [...shares]..sort());
      expect(library.modelFile('m').parent.listSync(), hasLength(1));
    });

    group('that was replaced on the server', () {
      final other = utf8.encode('ABCDEFGHIJKLMNOP');

      /// Sends five bytes of the first file and breaks off. Then has only the second.
      Future<List<int?>> replaced(Map<String, String> before, Map<String, String> after) async {
        final asked = <int?>[];
        final first = MockClient.streaming((request, _) async {
          if (request.headers.containsKey('Range')) throw http.ClientException('reset');
          return http.StreamedResponse(
            () async* {
              yield payload.sublist(0, 5);
              throw http.ClientException('reset');
            }(),
            200,
            headers: before,
          );
        });
        await expectLater(
          library.getModel(model('a'), first, pause: Duration.zero),
          throwsA(isA<UserError>()),
        );
        final second = MockClient((request) async {
          final range = request.headers['Range'];
          final from = range == null ? 0 : int.parse(range.split(RegExp('[=-]'))[1]);
          asked.add(range == null ? null : from);
          return http.Response.bytes(
            other.sublist(from),
            range == null ? 200 : 206,
            headers: {...after, if (range != null) 'content-range': 'bytes $from-15/16'},
          );
        });
        await library.getModel(model('a'), second, pause: Duration.zero);
        expect(library.modelFile('m').readAsBytesSync(), other);
        expect(library.modelFile('m').parent.listSync(), hasLength(1));
        return asked;
      }

      test('is not put together from both, by its mark', () async {
        expect(await replaced({'etag': '"1"'}, {'etag': '"2"'}), [5, null]);
      });

      test('is not put together from both, by its size', () async {
        expect(await replaced({'content-length': '20'}, {}), [5, null]);
      });
    });

    test('that nobody knows the origin of is loaded anew, unless its digest is known', () async {
      Future<List<int>> withPart(String? digest) async {
        final wanted = MeaningSearchModel(
          id: 'm',
          title: 'M',
          megabytes: 1,
          licence: 'MIT',
          credit: 'c',
          address: 'https://example.org/a',
          sha256: digest,
        );
        final address = sha256.convert(utf8.encode(wanted.address)).toString().substring(0, 12);
        File('${library.modelFile('m').path}.$address.part')
          ..createSync(recursive: true)
          ..writeAsBytesSync(payload.sublist(0, 5));
        final asked = <int>[];
        await library.getModel(wanted, breaking(16, asked), pause: Duration.zero);
        expect(library.modelFile('m').readAsBytesSync(), payload);
        return asked;
      }

      expect(await withPart(null), [0]);
      expect(await withPart(sha256.convert(payload).toString()), [5]);
    });

    test('gives up if no attempt gets further', () async {
      final asked = <int>[];
      await expectLater(
        library.getModel(model('a'), breaking(5, asked, ranges: false), pause: Duration.zero),
        throwsA(isA<UserError>()),
      );
      expect(asked, [0, 0, 0, 0]);
    });

    test('is only continued from the same address', () async {
      Future<List<int>> attempt(String address, int n) async {
        final asked = <int>[];
        try {
          await library.getModel(model(address), breaking(n, asked), pause: Duration.zero);
        } on UserError {
          // Broken off.
        }
        return asked;
      }

      // Nothing new arrives after the first five bytes.
      final dead = MockClient.streaming((request, _) async {
        if (request.headers.containsKey('Range')) throw http.ClientException('reset');
        return http.StreamedResponse(() async* {
          yield payload.sublist(0, 5);
          throw http.ClientException('reset');
        }(), 200);
      });
      Future<void> half() => expectLater(
        library.getModel(model('a'), dead, pause: Duration.zero),
        throwsA(isA<UserError>()),
      );
      await half();
      expect(await attempt('a', 16), [5]);
      library.modelFile('m').deleteSync();
      await half();
      expect(await attempt('b', 16), [0]);
      expect(library.modelFile('m').readAsBytesSync(), payload);
      expect(library.modelFile('m').parent.listSync(), hasLength(1));
    });
  });
}
