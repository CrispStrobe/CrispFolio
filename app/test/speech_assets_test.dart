import 'dart:io';

import 'package:crispfolio/data/asset_store.dart';
import 'package:crispfolio/data/grc_voice.dart';
import 'package:crispfolio/data/speech_assets.dart';
import 'package:crispfolio/parts/model_language.dart';
import 'package:crispfolio/words/words.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final catalog = SpeechAssets.decode(File('assets/crispasr.json').readAsStringSync());
  test('Greek voice matches exact backend, source and translated language', () {
    for (final query in ['mms-grc', 'MMS-GRC-NANO', 'ampixa sanoTTS', 'Altgriechisch grc']) {
      expect(matchesGreekVoice(query, 'Altgriechisch'), isTrue, reason: query);
    }
    expect(matchesGreekVoice('grc omniASR', 'Altgriechisch'), isFalse);
  });
  test('recognition languages do not imply voices', () {
    for (final language in ['grc', 'el', 'la', 'he', 'ar', 'de', 'fa']) {
      expect(catalog.languageCodes, contains(language));
      expect(catalog.select(language: language, task: 'asr', query: 'omniasr'), hasLength(11));
    }
    expect(catalog.select(language: 'hbo', query: 'omniasr'), isEmpty);
    expect(catalog.select(language: 'grc', playable: true, query: 'omniasr'), isEmpty);
  });
  testWidgets('large language lists open on demand and search by exact code', (tester) async {
    String? selected;
    final codes = catalog.select(language: 'grc', query: 'omniasr').first.languages;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ModelLanguage(
            codes: codes,
            value: null,
            summary: '${codes.length} · Languages',
            onChanged: (code) => selected = code,
          ),
        ),
      ),
    );
    expect(find.textContaining('grc'), findsNothing);
    await tester.tap(find.text('1670 · Languages'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'GRC');
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('grc').first);
    await tester.pumpAndSettle();
    expect(selected, 'grc');
  });
  test('files have immutable URLs and unique digests', () {
    expect(catalog.all.length, greaterThan(600));
    expect(
      catalog.all.where((f) => !f.verified && f.kind != 'documentation').map((f) => f.url),
      isEmpty,
    );
    expect(catalog.all.map((f) => f.digest).toSet().length, catalog.all.length);
    expect(catalog.all.map((f) => f.url).toSet().length, catalog.all.length);
  });
  test('language, task, query, format and installed state intersect', () {
    final german = catalog.select(language: 'de-DE', task: 'voice', gguf: true, playable: true);
    expect(german, hasLength(4));
    final arabic = catalog.select(language: 'ar-EG', playable: true, gguf: true);
    expect(arabic, hasLength(9));
    expect(arabic.where((item) => item.backend == 'pokka-tts'), hasLength(6));
    expect(arabic.first.file, 'tiny-voca-f16.gguf');
    final ready = catalog.select(language: 'ar', playable: true, downloaded: {arabic.last.url});
    expect(ready.first, arabic.last);
    for (final item in arabic) {
      final voice = catalog.voices[item.url]!;
      expect(voice.supports('ar_EG'), isTrue);
      expect(voice.files, [item]);
      final keys = voice.options({item.url}).map((v) => v.$1);
      if (item.backend == 'tiny-voca') {
        expect(keys, [
          'folio:tiny-voca:${item.file}:arcs_male',
          'folio:tiny-voca:${item.file}:arcs_female',
        ]);
        expect(voice.missing({item.url}), 0);
      } else {
        expect(keys, ['folio:pokka-tts:${item.file}']);
      }
      expect(voice.missing({}), item.bytes);
    }
    expect(catalog.select(language: 'ar', task: 'tts').length, greaterThan(arabic.length));
    expect(catalog.select(language: 'ar', playable: true, installed: {arabic.first.url}), [
      arabic.first,
    ]);
    expect(catalog.select(language: 'en', task: 'asr', gguf: true), isNotEmpty);
    expect(catalog.select(language: 'fr', task: 'tts', gguf: true, query: 'kokoro'), isNotEmpty);
    expect(catalog.select(language: 'de', installed: {german.first.url}), [german.first]);
    expect(catalog.select(language: 'de', installed: {}), isEmpty);
    appLanguage = 'de';
    addTearDown(() => appLanguage = 'en');
    expect(
      catalog.select(query: 'Deutsch eva', playable: true).single.file,
      'kokoro-voice-df_eva.gguf',
    );
  });
  test('a second German voice reuses previously downloaded shared weights and dictionaries', () {
    final voices = catalog.voices.values.where((v) => v.voice.backend == 'kokoro');
    expect(voices, hasLength(7));
    final eva = voices.singleWhere((v) => v.name == 'Eva');
    final bernd = voices.singleWhere((v) => v.name == 'Bernd');
    final installed = eva.files.map((f) => f.url).toSet();
    expect(eva.missing(installed), 0);
    expect(bernd.missing(installed), bernd.voice.bytes);
    expect(eva.files.first.file, 'kokoro-82m-q8_0.gguf');
    installed.remove(eva.files.first.url);
    expect(eva.missing(installed), eva.files.first.bytes);
    expect(voices.expand((v) => v.languages).toSet(), {'en', 'de', 'es', 'fr'});
  });

  test('native editions use only compiled engines with complete playback bundles', () {
    expect(catalog.nativeFor({}), isEmpty);
    expect(catalog.nativeFor({'kokoro'}), isEmpty);
    expect(catalog.nativeFor({'arktts'}), hasLength(3));
    expect(catalog.nativeFor({'piper'}), hasLength(3));
    expect(catalog.nativeFor({'tiny-voca', 'pokka-tts'}), hasLength(9));
    for (final MapEntry(key: url, value: voice) in catalog.nativeVoices.entries) {
      expect(url, voice.voice.url);
      expect(voice.files.first, voice.voice);
      expect(voice.files.every((f) => f.verified), isTrue);
      for (final (key, _) in voice.options({})) {
        expect(catalog.nativeChoice(voice.languages.first, key)?.voice, voice);
      }
    }
    final moss = catalog.nativeFor({'moss-tts', 'moss-tts-local'});
    final models = catalog.select(language: 'ar-EG', playable: true, availableVoices: moss);
    expect(models, hasLength(8));
    for (final item in models) {
      final voice = moss[item.url]!;
      expect(voice.files.last.file, '${item.backend}-v1.5-codec.gguf');
      expect(voice.supports('he'), isTrue);
      expect(voice.missing({item.url}), voice.files.last.bytes);
    }
    final first = moss[models.first.url]!;
    final urls = {first.voice.url};
    List<SpeechAsset> ready() =>
        catalog.select(playable: true, availableVoices: moss, installed: urls);
    expect(ready(), isEmpty);
    urls.add(first.files.last.url);
    expect(ready(), [models.first]);
    expect(catalog.select(playable: true, availableVoices: {}), isEmpty);
  });

  test('native speaker choices validate the language and complete key', () {
    final qwen = catalog.nativeFor({'qwen3-tts'});
    expect(qwen, hasLength(3));
    for (final voice in qwen.values) {
      expect(voice.voice.file, contains('customvoice'));
      expect(voice.files.last.file, 'qwen3-tts-tokenizer-12hz.gguf');
      expect(voice.options({}), hasLength(9));
      final key = voice.key;
      expect(catalog.nativeChoice('en-US', '$key:ono_anna')?.speaker, 'ono_anna');
      expect(catalog.nativeChoice('ru', '$key:vivian')?.speaker, 'vivian');
      expect(catalog.nativeChoice('ar', '$key:vivian'), isNull);
      for (final rejected in [key, '$key:other', '$key:vivian:unknown', '$key:arcs_male']) {
        expect(catalog.nativeChoice('de', rejected), isNull);
      }
    }
    final tiny = catalog.nativeFor({'tiny-voca'}).values.first.key;
    expect(catalog.nativeChoice('ar_EG', '$tiny:arcs_female')?.speaker, 'arcs_female');
    final piper = catalog.nativeFor({'piper'}).values.firstWhere((v) => v.supports('de'));
    expect(catalog.nativeChoice('de', piper.key)?.voice, piper);
    expect(catalog.nativeChoice('de', '${piper.key}:vivian'), isNull);
  });

  test('Chatterbox requires the matching S3Gen from its own repository and revision', () {
    final voices = catalog.nativeFor({'chatterbox'}).values;
    expect(voices, hasLength(6));
    for (final voice in voices) {
      expect(voice.voice.url, contains('/cstr/chatterbox-GGUF/'));
      expect(voice.files.last.url, voice.voice.url.replaceFirst('-t3-', '-s3gen-'));
    }
    final f16 = voices.singleWhere((v) => v.voice.file == 'chatterbox-t3-f16.gguf');
    final lahgtna = catalog.all.singleWhere(
      (f) => f.file == f16.voice.file && f.url.contains('/lahgtna-chatterbox-v1-GGUF/'),
    );
    final codec = f16.files.last;
    expect(SpeechAssets([lahgtna, codec]).nativeVoices, isEmpty);
    expect(SpeechAssets([f16.voice, lahgtna]).nativeVoices, isEmpty);
    SpeechAsset alternate(String url, String kind) => SpeechAsset({
      'url': url,
      'sha256': codec.digest,
      'bytes': codec.bytes,
      'backend': 'chatterbox',
      'license': codec.licence,
      'title': codec.title,
      'kind': kind,
      'languages': ['ar'],
    });
    for (final wrong in [
      alternate(codec.url.replaceFirst('chatterbox-GGUF', 'unrelated'), 'codec'),
      alternate(
        codec.url.replaceFirst(RegExp(r'/resolve/[^/]+/'), '/resolve/${'a' * 40}/'),
        'codec',
      ),
      alternate(codec.url, 'tts'),
    ]) {
      expect(SpeechAssets([f16.voice, wrong]).nativeVoices, isEmpty);
    }
  });

  test('prepareVoice weights progress by bytes, rechecks cached files and cancels', () async {
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final root = await Directory.systemTemp.createTemp('folio-voice-bundle-');
    messenger.setMockMethodCallHandler(channel, (_) async => root.path);
    addTearDown(() async {
      messenger.setMockMethodCallHandler(channel, null);
      await root.delete(recursive: true);
    });
    final data = {
      'model': [1, 2, 3],
      'codec': [4],
    };
    final files = [
      for (final entry in data.entries)
        SpeechAsset({
          'url': 'https://huggingface.co/cstr/example/resolve/${'a' * 40}/${entry.key}',
          'title': entry.key,
          'kind': entry.key,
          'backend': 'example',
          'license': 'MIT',
          'languages': ['en'],
          'bytes': entry.value.length,
          'sha256': sha256.convert(entry.value).toString(),
        }),
    ];
    final voice = ReaderVoice({'en'}, 'Example', files.first, files);
    final requests = <String>[];
    final progress = <double>[];
    Future<bool> prepare({double stop = 2}) => http.runWithClient(
      () => prepareVoice(voice, (value) {
        progress.add(value);
        return value < stop;
      }),
      () => MockClient((request) async {
        final file = request.url.pathSegments.last;
        requests.add(file);
        return http.Response.bytes(data[file]!, 200);
      }),
    );
    expect(await prepare(stop: 0.75), isFalse);
    expect(requests, ['model']);
    expect(await installedAssets(), isEmpty);
    requests.clear();
    progress.clear();
    expect(await prepare(), isTrue);
    expect(progress, containsAllInOrder([0.0, 0.75, 1.0]));
    expect(requests, ['model', 'codec']);
    requests.clear();
    expect(await prepare(), isTrue);
    expect(requests, isEmpty);
    await File(assetLocation(files.last.url)!).writeAsBytes([9]);
    expect(await prepare(), isTrue);
    expect(requests, ['codec']);
  });
}
