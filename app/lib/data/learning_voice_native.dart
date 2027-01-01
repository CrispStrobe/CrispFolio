import 'package:flutter/services.dart';

const _channel = MethodChannel('crispfolio/learning_voice');

String _voiceLanguage(String language) => switch (language.split('-').first) {
  'grc' => 'el',
  'hbo' => 'he',
  final code => code,
};

Future<List<(String, String)>> localVoices(String language) async {
  try {
    final voices = await _channel.invokeListMethod<Object?>('voices', {
      'language': _voiceLanguage(language),
    });
    return [
      for (final voice in voices ?? const [])
        if (voice is Map && voice['id'] is String && voice['label'] is String)
          (
            voice['id'] as String,
            _voiceLanguage(language) == language.split('-').first
                ? voice['label'] as String
                : "${voice['label']} · ${_voiceLanguage(language)}",
          ),
    ];
  } on PlatformException {
    return const [];
  } on MissingPluginException {
    return const [];
  }
}

Future<bool> speak(String language, String voice, String word) async {
  if (word.trim().isEmpty) return false;
  try {
    return await _channel.invokeMethod<bool>('speak', {
          'language': _voiceLanguage(language),
          'voice': voice,
          'word': word,
        }) ??
        false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
