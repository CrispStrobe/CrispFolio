import 'learning_voice_stub.dart'
    if (dart.library.js_interop) 'learning_voice_web.dart'
    as platform;

/// Returned voice names are exposed to the learner. Nothing is downloaded or
/// sent to a service, and an unavailable historical tradition is never faked.
List<(String, String)> localLearningVoices(String language) => platform.localVoices(language);
bool speakLearningWord(String language, String voice, String word) =>
    platform.speak(language, voice, word);
