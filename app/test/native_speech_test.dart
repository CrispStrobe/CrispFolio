import 'dart:io';

import 'package:crispfolio/data/native_speech.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final model = File('Test Models/voice.gguf').absolute.path;
  final codec = File('Test Models/codec.gguf').absolute.path;
  final wave = [...'RIFF1234WAVE'.codeUnits, ...List.filled(48, 0)];

  test('only explicit, supported speech backends from the installed helper are available', () {
    expect(
      speechBackends(
        '{"backends":[{"name":"moss-tts-local"},{"name":"qwen3-tts"},'
        '{"name":"chatterbox-turbo"},{"name":"whisper"},{"name":"qwen3-tts"}]}',
      ),
      {'moss-tts-local', 'qwen3-tts'},
    );
    expect(speechBackends('{}'), isEmpty);
  });

  test('do not fall back to another executable when an override is invalid', () async {
    expect(await NativeSpeech.discover(environment: {'CRISPASR_EXECUTABLE': 'crispasr'}), isNull);
    expect(
      await NativeSpeech.discover(
        environment: {
          'CRISPASR_EXECUTABLE': Platform.resolvedExecutable,
          'CRISPFOLIO_AUDIO_PLAYER': 'player',
        },
      ),
      isNull,
    );
  });

  test('Greek helper uses a private request and only accepts Ancient Greek', () async {
    late Directory temporary;
    const text = 'Ἐν ἀρχῇ ἦν ὁ λόγος.';
    final calls = <String>[];
    final session = NativeSpeech(
      'crispasr',
      'afplay',
      greekHelper: 'crispasr-grc',
      run: (program, args, folder) async {
        temporary = folder;
        calls.add(program);
        final file = File.fromUri(folder.uri.resolve('speech.rsp'));
        if (program == 'crispasr-grc') {
          expect(args, isEmpty);
          expect(await file.readAsLines(), [model, text]);
          await File.fromUri(folder.uri.resolve('speech.wav')).writeAsBytes(wave);
        } else {
          expect(await file.exists(), isFalse);
        }
        return true;
      },
    );
    Future<bool> read(String language, String words) =>
        session.speak(backend: 'mms-grc', model: model, language: language, text: words);
    expect(await read('el', text), isFalse);
    expect(await read('grc', 'a\nb'), isFalse);
    expect(await read('grc', text), isTrue);
    expect(calls, ['crispasr-grc', 'afplay']);
    expect(await temporary.exists(), isFalse);
  });

  test('response file preserves text, language, codec and speaker outside argv', () async {
    late Directory temporary;
    final calls = <String>[];
    const text = '--help "Hallo" · مَرْحَبًا';
    final session = NativeSpeech(
      'crispasr',
      'ffplay.exe',
      run: (program, args, folder) async {
        temporary = folder;
        calls.add(program);
        final request = File.fromUri(folder.uri.resolve('speech.rsp'));
        if (program == 'crispasr') {
          expect(args, ['@speech.rsp']);
          expect(await request.readAsLines(), [
            '--backend',
            'qwen3-tts',
            '-m',
            model,
            '--codec-model',
            codec,
            '--language',
            'de',
            '--voice',
            'ryan',
            '--threads',
            '2',
            '--no-prints',
            '--tts-output',
            'speech.wav',
            '--tts',
            text,
          ]);
          await File.fromUri(folder.uri.resolve('speech.wav')).writeAsBytes(wave);
        } else {
          expect(args, ['-nodisp', '-autoexit', 'speech.wav']);
          expect(await request.exists(), isFalse);
        }
        return true;
      },
    );
    expect(
      await session.speak(
        backend: 'qwen3-tts',
        model: model,
        language: 'de',
        codec: codec,
        speaker: 'ryan',
        text: text,
      ),
      isTrue,
    );
    expect(calls, ['crispasr', 'ffplay.exe']);
    expect(await temporary.exists(), isFalse);
  });

  test('reject malformed flags, missing codec, and injected response lines', () async {
    final session = NativeSpeech('crispasr', 'afplay', run: (_, _, _) async => fail('launched'));
    for (final (backend, text) in [
      ('chatterbox', 'hello'),
      ('moss-tts', 'hello'),
      ('unknown', 'hello'),
      ('tiny-voca', 'test\n--server'),
      ('piper', 'test\r--voice'),
      ('arktts', 'test\x00'),
    ]) {
      expect(
        await session.speak(backend: backend, language: 'en', model: model, text: text),
        isFalse,
      );
    }
  });

  for (final scenario in ['cancelled', 'failed', 'invalid WAV']) {
    test('skip playback and remove temporary files when synthesis is $scenario', () async {
      late NativeSpeech session;
      late Directory temporary;
      session = NativeSpeech(
        'crispasr',
        'afplay',
        run: (program, args, folder) async {
          temporary = folder;
          expect(program, 'crispasr');
          if (scenario == 'cancelled') session.cancel();
          await File.fromUri(folder.uri.resolve('speech.wav'))
              .writeAsBytes(scenario == 'invalid WAV' ? List.filled(60, 0) : wave);
          return scenario != 'failed';
        },
      );
      expect(
        await session.speak(backend: 'tiny-voca', language: 'ar', model: model, text: 'مرحبا'),
        isFalse,
      );
      expect(await temporary.exists(), isFalse);
    });
  }
}
