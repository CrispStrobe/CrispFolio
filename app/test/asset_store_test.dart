@TestOn('vm')
library;

import 'dart:io';

import 'package:crispfolio/data/asset_store.dart';
import 'package:crispfolio/data/grc_voice.dart';
import 'package:crispfolio/data/native_speech.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_tools/folio_tools.dart' show CancelledException;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// The opt-in helper test exercises the actual pinned downloads.
class _LiveNetwork extends HttpOverrides {}

const revision = 'ab19534a3b5cc12bc2741478e9790eadb328654a';
const repo = 'https://huggingface.co/cstr/example/resolve/$revision';
const url = '$repo/voice.gguf';
const payload = [1, 2, 3, 4, 5];
final digest = sha256.convert(payload).toString();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory root;
  late int requests;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('folio-voice-test-');
    requests = 0;
    messenger.setMockMethodCallHandler(channel, (_) async => root.path);
    await installedAssets();
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    await root.delete(recursive: true);
  });

  Future<void> install({
    int bytes = 5,
    String? hash,
    bool Function(double)? progress,
    int status = 200,
  }) => http.runWithClient(
    () => installAsset(url, bytes, hash ?? digest, progress ?? (_) => true),
    () => MockClient.streaming((request, _) async {
      requests++;
      expect(request.url.toString(), url);
      return http.StreamedResponse(
        Stream.fromIterable([payload.sublist(0, 2), payload.sublist(2)]),
        status,
      );
    }),
  );

  test('Greek download rejects tampered inputs without replacing a local file', () async {
    final greek = File.fromUri(root.uri.resolve('folio-voices-v1/mms-grc.cfvoice'));
    await greek.writeAsBytes(payload);
    await http.runWithClient(
      () async {
        await expectLater(downloadGreekVoice((_) => false), throwsA(isA<CancelledException>()));
        expect(requests, 0);
        await expectLater(downloadGreekVoice((_) => true), throwsA(isA<AssetException>()));
        expect(requests, 1);
      },
      () => MockClient((request) async {
        requests++;
        expect(request.url.toString(), greekVoiceUrl('vocab.json'));
        return http.Response.bytes(List.filled(greekVoiceParts['vocab.json']!, 0), 200);
      }),
    );
    expect(await greek.readAsBytes(), payload);
  });

  final fixture = Platform.environment['FOLIO_GREEK_FIXTURE'];
  if (fixture != null) {
    test('install the verified Greek model, cancel a replacement and remove it', () async {
      final progress = <double>[];
      await http.runWithClient(
        () async {
          await downloadGreekVoice((value) {
            progress.add(value);
            return true;
          });
          expect(progress.last, 1);
          expect(progress, orderedEquals(progress.toList()..sort()));
          final path = await greekVoicePath();
          expect(path, isNotNull);
          expect(await File(path!).length(), greekVoiceBytes);
          await expectLater(
            downloadGreekVoice((ratio) => ratio < 1),
            throwsA(isA<CancelledException>()),
          );
          expect(await greekVoicePath(), path);
          expect(requests, 8);
          await removeGreekVoice();
          expect(await greekVoicePath(), isNull);
          expect(await File(path).parent.list().toList(), isEmpty);
        },
        () => MockClient((request) async {
          final name = request.url.pathSegments.last;
          expect(greekVoiceParts, contains(name));
          expect(request.url.toString(), greekVoiceUrl(name));
          requests++;
          return http.Response.bytes(await File('$fixture/$name').readAsBytes(), 200);
        }),
      );
    });
  }

  final helpers = Platform.environment['FOLIO_GREEK_HELPERS'];
  if (helpers != null) {
    test('live Greek download and synthesis through the staged helper', () async {
      final player = File.fromUri(root.uri.resolve('check-wave'));
      await player.writeAsString(r'''#!/usr/bin/env python3
import sys, wave, array
with wave.open(sys.argv[1]) as f:
    assert f.getframerate() == 24000 and f.getnchannels() == 1
    assert f.getsampwidth() == 2 and f.getnframes() == 53760
    assert max(array.array('h', f.readframes(f.getnframes()))) > 1000
''');
      expect((await Process.run('chmod', ['+x', player.path])).exitCode, 0);
      final engine = NativeSpeech(
        '$helpers/crispasr',
        player.path,
        greekHelper: '$helpers/crispasr-grc',
      );
      expect(await engine.backends(), containsAll(['mms-grc', 'qwen3-tts']));
      await HttpOverrides.runWithHttpOverrides(
        () => downloadGreekVoice((_) => true),
        _LiveNetwork(),
      );
      expect(
        await engine.speak(
          backend: 'mms-grc',
          model: (await greekVoicePath())!,
          language: 'grc',
          text: 'Ἐν ἀρχῇ ἦν ὁ λόγος.',
        ),
        isTrue,
      );
      await removeGreekVoice();
    }, timeout: const Timeout(Duration(minutes: 3)));
  }

  test('Greek import rejects damaged files and removal leaves downloads alone', () async {
    await install();
    final greek = File.fromUri(root.uri.resolve('folio-voices-v1/mms-grc.cfvoice'));
    await greek.writeAsBytes([1, 2]);
    expect(await greekVoicePath(), isNull);
    final handle = await greek.open(mode: FileMode.write);
    await handle.truncate(greekVoiceBytes);
    await handle.close();
    expect(await greekVoicePath(), isNull);
    await removeGreekVoice();
    expect(await greek.exists(), isFalse);
    expect(await installedAssets(), contains(url));
  });

  test('only immutable HF files, including dataset and Unicode paths', () async {
    expect(validAssetUrl(url), isTrue);
    expect(validAssetUrl(url.replaceFirst('/cstr/', '/datasets/cstr/')), isTrue);
    expect(assetUrlKey('$repo/voix/été.gguf'), '$repo/voix/%C3%A9t%C3%A9.gguf');
    for (final bad in [
      url.replaceFirst('https:', 'http:'),
      url.replaceFirst('.co/', '.co.example/'),
      url.replaceFirst(revision, 'main'),
      '$url?x=1',
      '$url#part',
      '$repo/../test',
      '$repo/%2e%2e/test',
      '$repo/a%2Fb',
      '$repo/',
    ]) {
      expect(validAssetUrl(bad), isFalse, reason: bad);
      await expectLater(installAsset(bad, 5, digest, (_) => true), throwsArgumentError);
    }
    await expectLater(install(bytes: 0), throwsArgumentError);
    await expectLater(install(hash: 'bad'), throwsArgumentError);
    expect(requests, 0);
  });

  test('commits verified chunks once and reuses the same asset', () async {
    final fractions = <double>[];
    await Future.wait([
      install(
        progress: (p) {
          expect(assetLocation(url), isNull);
          fractions.add(p);
          return true;
        },
      ),
      install(),
    ]);
    expect(fractions, containsAllInOrder([0.0, 0.4, 1.0]));
    expect(requests, 1);
    expect(await installedAssets(), {url});
    final path = assetLocation(url)!;
    expect(path, endsWith('.gguf'));
    expect(await File(path).readAsBytes(), payload);
    await removeAsset(url);
    expect(await installedAssets(), isEmpty);
    expect(assetLocation(url), isNull);
    expect(await File(path).exists(), isFalse);
  });

  test('rejects altered, short, oversized and failed responses without leftovers', () async {
    for (final fail in [
      () => install(bytes: 4),
      () => install(bytes: 6),
      () => install(hash: '0' * 64),
      () => install(status: 404),
    ]) {
      await expectLater(fail(), throwsA(isA<AssetException>()));
      expect(await installedAssets(), isEmpty);
      expect(await Directory('${root.path}/folio-voices-v1').list().toList(), isEmpty);
    }
  });

  test('cancellation before, during and at EOF discards the temporary file', () async {
    for (final threshold in [0.0, 0.3, 1.0]) {
      await expectLater(
        install(progress: (p) => p < threshold),
        throwsA(isA<CancelledException>()),
      );
      expect(await installedAssets(), isEmpty);
      expect(await Directory('${root.path}/folio-voices-v1').list().toList(), isEmpty);
    }
    expect(requests, 2);
  });

  test('retains the installed copy if a replacement fails and repairs damage', () async {
    await install();
    final file = File(assetLocation(url)!);
    await expectLater(install(hash: '1' * 64), throwsA(isA<AssetException>()));
    expect(await file.readAsBytes(), payload);
    await file.writeAsBytes(payload.reversed.toList());
    await install();
    expect(await file.readAsBytes(), payload);
    expect(requests, 3);
    await file.writeAsBytes([1]);
    expect(await installedAssets(), isEmpty);
  });
}
