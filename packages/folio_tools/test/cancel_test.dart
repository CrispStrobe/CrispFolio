import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_tools/src/persistently.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

CatalogueEntry _twoFileEntry() => CatalogueEntry(
  1,
  () => PackInfo(
    id: 'multi',
    title: 'Multi',
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'none',
    source: 'none',
  ),
  (info, fetch) async {
    final pack = PackBuilder(info)..passage('1');
    final a = await fetch(Uri.parse('https://example.org/a'));
    final b = await fetch(Uri.parse('https://example.org/b'));
    pack
      ..token(a)
      ..token(b);
    return ImportResult(pack);
  },
);

Uint8List _samplePack() {
  final info = PackInfo(
    id: 'sample',
    title: 'Sample',
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'none',
    source: 'none',
  );
  final pack = PackBuilder(info)
    ..passage('1')
    ..token('salve');
  return pack.build();
}

void main() {
  group('CancellationToken', () {
    test('notifies listeners once, supports unsubscribe, and runs immediately if cancelled', () {
      final token = CancellationToken();
      var a = 0;
      var b = 0;
      token.onCancel(() => a++);
      final removeB = token.onCancel(() => b++);
      removeB();

      expect(token.isCancelled, isFalse);
      token.throwIfCancelled();

      token.cancel();
      token.cancel();
      expect(token.isCancelled, isTrue);
      expect(a, 1);
      expect(b, 0);
      expect(token.throwIfCancelled, throwsA(isA<CancelledException>()));

      var c = 0;
      token.onCancel(() => c++);
      expect(c, 1);
    });

    test('delay completes normally and aborts promptly on cancel', () async {
      final ok = CancellationToken();
      await ok.delay(const Duration(milliseconds: 5));

      final token = CancellationToken();
      final watch = Stopwatch()..start();
      Timer(const Duration(milliseconds: 20), token.cancel);
      await expectLater(
        token.delay(const Duration(seconds: 30)),
        throwsA(isA<CancelledException>()),
      );
      expect(watch.elapsedMilliseconds, lessThan(2000));
    });

    test('bind cancels stalled stream immediately and propagates upstream cancel', () async {
      final token = CancellationToken();
      var upstreamCancelled = false;
      final controller = StreamController<int>(onCancel: () => upstreamCancelled = true);
      final received = <int>[];

      final done = Completer<void>();
      final sub = token
          .bind(controller.stream)
          .listen(
            received.add,
            onError: (Object e, StackTrace s) {
              if (!done.isCompleted) done.completeError(e, s);
            },
            onDone: () {
              if (!done.isCompleted) done.complete();
            },
            cancelOnError: true,
          );
      addTearDown(sub.cancel);

      controller.add(1);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(received, [1]);

      token.cancel();
      await expectLater(done.future, throwsA(isA<CancelledException>()));
      expect(upstreamCancelled, isTrue);
      await controller.close();
    });
  });

  group('persistently', () {
    test('aborts before work if pre-cancelled and during backoff delay', () async {
      final pre = CancellationToken()..cancel();
      var calls = 0;
      await expectLater(
        persistently(Duration.zero, () async {
          calls++;
          return 1;
        }, cancel: pre),
        throwsA(isA<CancelledException>()),
      );
      expect(calls, 0);

      final token = CancellationToken();
      var attempts = 0;
      Timer(const Duration(milliseconds: 30), token.cancel);
      final watch = Stopwatch()..start();
      await expectLater(
        persistently(const Duration(seconds: 30), () async {
          attempts++;
          throw http.ClientException('offline');
        }, cancel: token),
        throwsA(isA<CancelledException>()),
      );
      expect(attempts, 1);
      expect(watch.elapsedMilliseconds, lessThan(2000));
    });

    test('propagates CancelledException without retrying', () async {
      final token = CancellationToken();
      var attempts = 0;
      await expectLater(
        persistently(Duration.zero, () async {
          attempts++;
          token.cancel();
          token.throwIfCancelled();
          return 0;
        }, cancel: token),
        throwsA(isA<CancelledException>()),
      );
      expect(attempts, 1);
    });
  });

  group('download', () {
    test('aborts stalled stream mid-flight and rolls back reported bytes', () async {
      final token = CancellationToken();
      final stream = StreamController<List<int>>();
      final client = MockClient.streaming((request, _) async {
        return http.StreamedResponse(stream.stream, 200);
      });
      final reported = <int>[];

      final future = download(
        _twoFileEntry(),
        client,
        onBytes: reported.add,
        pause: Duration.zero,
        cancel: token,
      );

      stream.add(utf8.encode('hello'));
      await Future<void>.delayed(const Duration(milliseconds: 15));
      expect(reported, [5]);

      token.cancel();
      await expectLater(future, throwsA(isA<CancelledException>()));
      expect(reported.last, 0);
      await stream.close();
    });

    test('stops between files in a multi-file entry', () async {
      final token = CancellationToken();
      final requested = <String>[];
      final client = MockClient((request) async {
        requested.add(request.url.path);
        if (request.url.path == '/a') {
          token.cancel();
          return http.Response('alpha', 200);
        }
        return http.Response('beta', 200);
      });

      await expectLater(
        download(_twoFileEntry(), client, pause: Duration.zero, cancel: token),
        throwsA(isA<CancelledException>()),
      );
      expect(requested, ['/a']);
    });

    test('maps ClientException triggered by cancellation to CancelledException', () async {
      final token = CancellationToken();
      final client = MockClient((_) async {
        token.cancel();
        throw http.ClientException('client closed');
      });

      await expectLater(
        download(_twoFileEntry(), client, pause: Duration.zero, cancel: token),
        throwsA(isA<CancelledException>()),
      );
    });
  });

  group('downloadModel & FolderLibrary.getModel', () {
    test('cancelling mid-download preserves partial file and later resumes cleanly', () async {
      final temp = Directory.systemTemp.createTempSync('folio_cancel_model_');
      addTearDown(() => temp.deleteSync(recursive: true));
      final library = FolderLibrary(temp);
      final payload = Uint8List.fromList(List<int>.generate(2048, (i) => i & 0xff));
      const model = MeaningSearchModel(
        id: 'cancel-test',
        title: 'Test',
        megabytes: 1,
        licence: 'MIT',
        credit: 'test',
        address: 'https://example.org/cancel-test.gguf',
      );

      // First attempt: deliver first 512 bytes then cancel while stream stalls.
      final token = CancellationToken();
      final firstStream = StreamController<List<int>>();
      final client1 = MockClient.streaming((request, _) async {
        return http.StreamedResponse(firstStream.stream, 200);
      });
      final first = library.getModel(model, client1, pause: Duration.zero, cancel: token);

      firstStream.add(payload.sublist(0, 512));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      token.cancel();
      await expectLater(first, throwsA(isA<CancelledException>()));
      await firstStream.close();

      expect(library.modelFile(model.id).existsSync(), isFalse);
      final parts = Directory(
        '${temp.path}/models',
      ).listSync().whereType<File>().where((f) => f.path.endsWith('.part')).toList();
      expect(parts, hasLength(1));
      expect(parts.single.lengthSync(), 512);

      // Second attempt: resumes from byte 512 using Range header.
      final seenRanges = <String?>[];
      final client2 = MockClient((request) async {
        seenRanges.add(request.headers['Range']);
        expect(request.headers['Range'], 'bytes=512-');
        return http.Response.bytes(
          payload.sublist(512),
          206,
          headers: {'content-range': 'bytes 512-${payload.length - 1}/${payload.length}'},
        );
      });
      await library.getModel(model, client2, pause: Duration.zero);
      expect(seenRanges, ['bytes=512-']);
      expect(library.modelFile(model.id).readAsBytesSync(), payload);
    });
  });

  group('analyseText', () {
    test('pre-cancelled token throws CancelledException without reading model', () async {
      final token = CancellationToken()..cancel();
      await expectLater(
        analyseText(_samplePack(), '/nonexistent/model.whl', 'test', cancel: token),
        throwsA(isA<CancelledException>()),
      );
    });

    test('missing model file preserves FileSystemException across worker isolate', () async {
      await expectLater(
        analyseText(_samplePack(), '/nonexistent/model.whl', 'test', workers: 1),
        throwsA(isA<FileSystemException>()),
      );
    });
  });

  test('a request that was stopped does not wait for its answer, nor read it', () async {
    final answer = Completer<http.StreamedResponse>(), left = Completer<void>();
    var read = 0;
    final body = StreamController<List<int>>(onListen: () => read++, onCancel: left.complete);
    addTearDown(body.close);
    final token = CancellationToken();
    final request = answerTo(
      MockClient.streaming((_, _) => answer.future),
      http.Request('GET', Uri.parse('https://example.org/large')),
      const Duration(seconds: 30),
      cancel: token,
    );
    token.cancel();
    await expectLater(request, throwsA(isA<CancelledException>()));
    // The answer comes after all.
    answer.complete(http.StreamedResponse(body.stream, 200));
    await left.future.timeout(const Duration(seconds: 5));
    expect(read, 1);
  });

  group('CLI cancellation & FolderLibrary cleanup', () {
    test('runWithCancellation exposes token via CancellationToken.current', () {
      expect(CancellationToken.current, isNull);
      final token = CancellationToken();
      runWithCancellation(token, () {
        expect(CancellationToken.current, same(token));
        expect(currentCancellationToken(), same(token));
        expect(isRequestCancelled(), isFalse);
        token.cancel();
        expect(isRequestCancelled(), isTrue);
      });
      expect(CancellationToken.current, isNull);
    });

    test('runCli get exits 130 on cancellation and preserves partial model', () async {
      final temp = Directory.systemTemp.createTempSync('folio_cli_cancel_');
      addTearDown(() => temp.deleteSync(recursive: true));
      final library = FolderLibrary(temp);
      final token = CancellationToken();
      final stream = StreamController<List<int>>();
      addTearDown(stream.close);
      final client = MockClient.streaming((_, _) async {
        return http.StreamedResponse(stream.stream, 200);
      });

      final future = runCli(['get', 'meaning'], library: library, cancel: token, client: client);
      stream.add(List<int>.filled(256, 7));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      token.cancel();

      expect(await future, 130);
      final parts = Directory(
        '${temp.path}/models',
      ).listSync().whereType<File>().where((f) => f.path.endsWith('.part')).toList();
      expect(parts, hasLength(1));
      expect(parts.single.lengthSync(), 256);
    });

    test('runCli import exits 130 when pre-cancelled without storing packs', () async {
      final temp = Directory.systemTemp.createTempSync('folio_cli_import_cancel_');
      addTearDown(() => temp.deleteSync(recursive: true));
      final library = FolderLibrary(temp);
      final file = File('${temp.path}/sample.txt')..writeAsStringSync('1 Salve\n');
      final token = CancellationToken()..cancel();

      expect(
        await runCli(['import', file.path, '--language=la'], library: library, cancel: token),
        130,
      );
      expect(library.packs, isEmpty);
    });

    test(
      'Ctrl+C ends a server that waits for its client',
      () async {
        final temp = Directory.systemTemp.createTempSync('folio_sigint_');
        addTearDown(() => temp.deleteSync(recursive: true));
        final process = await Process.start(
          Platform.resolvedExecutable,
          [
            'run',
            File('bin/folio.dart').existsSync()
                ? 'bin/folio.dart'
                : 'packages/folio_tools/bin/folio.dart',
            'mcp',
          ],
          environment: {'FOLIO_HOME': temp.path},
        );
        addTearDown(() => process.kill(ProcessSignal.sigkill));
        unawaited(process.stderr.drain<void>());
        // It answers, so it is there.
        process.stdin.writeln('{"jsonrpc":"2.0","id":1,"method":"ping"}');
        await process.stdout.first.timeout(const Duration(seconds: 60));
        process.kill(ProcessSignal.sigint);
        expect(await process.exitCode.timeout(const Duration(seconds: 10)), 130);
      },
      testOn: '!windows',
      timeout: const Timeout(Duration(seconds: 90)),
    );

    test('FolderLibrary.close is idempotent', () async {
      final temp = Directory.systemTemp.createTempSync('folio_close_');
      addTearDown(() => temp.deleteSync(recursive: true));
      final library = FolderLibrary(temp);
      await library.close();
      await library.close();
    });
  });
}
