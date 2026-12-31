import 'dart:js_interop';

import 'package:web/web.dart';

String _voiceLanguage(String language) => switch (language.split('-').first) {
  'grc' => 'el',
  'hbo' => 'he',
  final code => code,
};

List<SpeechSynthesisVoice> _matching(String language) {
  final lang = _voiceLanguage(language);
  return window.speechSynthesis
      .getVoices()
      .toDart
      .where((v) => v.localService && v.lang.toLowerCase().split('-').first == lang)
      .toList();
}

List<(String, String)> localVoices(String language) {
  try {
    return _matching(language).map((v) => (v.voiceURI, '${v.name} · ${v.lang}')).toList();
  } catch (_) {
    return const [];
  }
}

bool speak(String language, String voice, String word) {
  try {
    final selected = _matching(language).where((v) => v.voiceURI == voice).firstOrNull;
    if (selected == null || word.trim().isEmpty) return false;
    final utterance = SpeechSynthesisUtterance(word)
      ..voice = selected
      ..lang = selected.lang
      ..rate = .8;
    window.speechSynthesis.cancel();
    window.speechSynthesis.speak(utterance);
    return true;
  } catch (_) {
    return false;
  }
}
