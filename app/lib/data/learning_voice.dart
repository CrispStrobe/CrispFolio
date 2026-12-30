import 'learning_voice_stub.dart'
    if (dart.library.io) 'learning_voice_io.dart'
    if (dart.library.js_interop) 'learning_voice_web.dart'
    as platform;

/// Returned voice names are exposed to the learner. Nothing is downloaded or
/// sent to a service, and an unavailable historical tradition is never faked.
Future<List<(String, String)>> localLearningVoices(String language) async =>
    platform.localVoices(language);
Future<bool> speakLearningWord(
  String language,
  String voice,
  String word, {
  required bool Function() stillActive,
}) async {
  if (!stillActive() || voice.isEmpty || word.trim().isEmpty) return false;
  // The installed offline voices can change while the chooser is open.
  // Never fall back to a default service when the requested voice disappears.
  final available = await localLearningVoices(language);
  if (!stillActive() || !available.any((item) => item.$1 == voice)) return false;
  return platform.speak(language, voice, word);
}
