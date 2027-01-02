import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'asset_store.dart';
import 'grc_voice.dart';
import 'learning_voice_io.dart' as local;
import 'native_speech.dart';
import 'speech_assets.dart';

final supportsReading =
    Platform.isMacOS ||
    Platform.isIOS ||
    Platform.isAndroid ||
    ((Platform.isLinux || Platform.isWindows) && !const bool.fromEnvironment('FOLIO_STORE_BUILD'));
const _channel = MethodChannel('crispfolio/learning_voice');
int _generation = 0;
Process? _speaker;
NativeSpeech? _native;

Future<Set<String>> nativeSpeechBackends() async {
  final session = await NativeSpeech.discover();
  return session == null ? <String>{} : await session.backends();
}

Future<bool> nativeSpeechAvailable() async => (await nativeSpeechBackends()).isNotEmpty;

void stopReading() {
  _generation++;
  _native?.cancel();
  _native = null;
  _speaker?.kill();
  _speaker = null;
  if (Platform.isMacOS || Platform.isIOS || Platform.isAndroid) unawaited(_cancel());
}

Future<void> _cancel() async {
  try {
    await _channel.invokeMethod<void>('stopReading');
  } on MissingPluginException {
    return;
  } on PlatformException {
    return;
  }
}

/// Keep each utterance within the platform input limits. Split an unusually
/// long word at a Unicode scalar boundary.
Iterable<String> readingSegments(String text, {bool greek = false}) sync* {
  if (greek) {
    // Each response-file argument is a single line. Preserve the voice's
    // sentence boundaries and leave room for its two boundary tokens.
    for (final passage in text.split('\n')) {
      for (final chunk in _segments(passage, 510)) {
        if (RegExp(r'\p{L}', unicode: true).hasMatch(chunk)) yield chunk;
      }
    }
  } else {
    yield* _segments(text, 400);
  }
}

Iterable<String> _segments(String text, int limit) sync* {
  final line = StringBuffer();
  for (final word in text.split(RegExp(r'[\s\x00-\x1f\x7f-\x9f]+'))) {
    if (word.isEmpty) continue;
    if (line.isNotEmpty && line.length + word.length >= limit) {
      yield line.toString();
      line.clear();
    }
    if (line.isNotEmpty) line.write(' ');
    for (final rune in word.runes) {
      if (line.length + (rune > 0xffff ? 2 : 1) > limit) {
        yield line.toString();
        line.clear();
      }
      line.writeCharCode(rune);
    }
    if (RegExp(r'[.!?؟。]$').hasMatch(word)) {
      yield line.toString();
      line.clear();
    }
  }
  if (line.isNotEmpty) yield line.toString();
}

Future<bool> _linux(int generation, String voice, String line) async {
  final process = await Process.start('/usr/bin/espeak-ng', [
    '-b',
    '1',
    '-s',
    '140',
    '-v',
    voice,
    '--stdin',
  ]);
  if (generation != _generation) {
    process.kill();
    return false;
  }
  _speaker = process;
  try {
    process.stdin.add(utf8.encode(line));
    final result = await (
      process.exitCode,
      process.stdin.close(),
      process.stdout.drain<void>(),
      process.stderr.drain<void>(),
    ).wait.timeout(const Duration(seconds: 90));
    return result.$1 == 0;
  } finally {
    if (_speaker == process) _speaker = null;
    process.kill();
  }
}

Future<bool> _neural(
  int generation,
  String language,
  String key,
  String text,
  void Function(String) report,
) async {
  bool current() => generation == _generation;
  final session = await NativeSpeech.discover();
  if (session == null || !current()) return false;
  _native = session;
  try {
    final String backend;
    final String? model;
    String? codec;
    String? speaker;
    if (key == greekVoiceId) {
      backend = 'mms-grc';
      if (language != 'grc' || !(await session.backends()).contains(backend)) return false;
      model = await greekVoicePath();
    } else {
      final catalog = await SpeechAssets.load();
      final choice = catalog.nativeChoice(language, key);
      if (choice == null || !current()) return false;
      final voice = choice.voice;
      backend = voice.voice.backend;
      if (!(await session.backends()).contains(backend) || !current()) return false;
      var last = -1;
      final ready = await prepareVoice(voice, (fraction) {
        if (!current()) return false;
        final percent = (fraction * 100).floor();
        if (last != percent) report('CrispASR · $percent%');
        last = percent;
        return current();
      });
      if (!ready || !current()) return false;
      model = assetLocation(voice.voice.url);
      codec = voice.files.length > 1 ? assetLocation(voice.files[1].url) : null;
      if (voice.files.length > 1 && codec == null) return false;
      speaker = choice.speaker;
    }
    if (model == null || !current()) return false;
    final lines = readingSegments(text, greek: key == greekVoiceId).toList();
    for (final (i, line) in lines.indexed) {
      if (!current()) return false;
      report('CrispASR · ${i + 1} / ${lines.length}');
      final ok = await session.speak(
        backend: backend,
        model: model,
        language: assetLanguage(language),
        text: line,
        codec: codec,
        speaker: speaker,
      );
      if (!ok) return false;
    }
    return current() && lines.isNotEmpty;
  } finally {
    if (_native == session) _native = null;
  }
}

Future<bool> readText(
  String language,
  String voice,
  String text,
  void Function(String) report,
) async {
  if (!supportsReading || text.trim().isEmpty || voice.isEmpty) return false;
  _native?.cancel();
  final generation = ++_generation;
  if (voice.startsWith('folio:')) return _neural(generation, language, voice, text, report);
  final available = await local.localVoices(language);
  if (generation != _generation || !available.any((item) => item.$1 == voice)) return false;
  final lines = readingSegments(text).toList();
  for (final (i, line) in lines.indexed) {
    if (generation != _generation) return false;
    report('${i + 1} / ${lines.length}');
    final ok = Platform.isLinux
        ? await _linux(generation, voice, line)
        : await _channel
              .invokeMethod<bool>('read', {
                'language': switch (language) {
                  'grc' => 'el',
                  'hbo' => 'he',
                  _ => language,
                },
                'voice': voice,
                'word': line,
              })
              .timeout(const Duration(seconds: 90));
    if (ok != true) return false;
  }
  return generation == _generation && lines.isNotEmpty;
}
