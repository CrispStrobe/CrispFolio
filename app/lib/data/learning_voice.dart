import 'learning_voice_stub.dart'
    if (dart.library.io) 'learning_voice_native.dart'
    if (dart.library.js_interop) 'learning_voice_web.dart'
    as platform;

/// Returned voice names are exposed to the learner. Nothing is downloaded or
/// sent to a service, and an unavailable historical tradition is never faked.
Future<List<(String, String)>> localLearningVoices(String language) async =>
    platform.localVoices(language);
Future<bool> speakLearningWord(
  String language,
  String voice,
  String word,
) async => platform.speak(language, voice, word);
