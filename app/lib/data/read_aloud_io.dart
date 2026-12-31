import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'learning_voice_io.dart' as local;

final supportsReading =
    Platform.isMacOS ||
    Platform.isIOS ||
    Platform.isAndroid ||
    (Platform.isLinux && !const bool.fromEnvironment('FOLIO_STORE_BUILD'));
const _channel = MethodChannel('crispfolio/learning_voice');
int _generation = 0;
Process? _speaker;

void stopReading() {
  _generation++;
  _speaker?.kill();
  _speaker = null;
  if (!Platform.isLinux) unawaited(_cancel());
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
Iterable<String> readingSegments(String text) sync* {
  final line = StringBuffer();
  for (final word in text.split(RegExp(r'[\s\x00-\x1f\x7f-\x9f]+'))) {
    if (word.isEmpty) continue;
    if (line.isNotEmpty && line.length + word.length >= 400) {
      yield line.toString();
      line.clear();
    }
    if (line.isNotEmpty) line.write(' ');
    for (final rune in word.runes) {
      if (line.length + (rune > 0xffff ? 2 : 1) > 400) {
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

Future<bool> readText(
  String language,
  String voice,
  String text,
  void Function(String) report,
) async {
  if (!supportsReading || text.trim().isEmpty || voice.isEmpty) return false;
  final generation = ++_generation;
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
