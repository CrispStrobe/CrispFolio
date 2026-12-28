import 'dart:io';

import 'learning_voice_linux.dart';
import 'learning_voice_native.dart' as channel;

const _linux = LinuxLearningVoice();

Future<List<(String, String)>> localVoices(String language) =>
    Platform.isLinux ? _linux.voices(language) : channel.localVoices(language);

Future<bool> speak(String language, String voice, String word) =>
    Platform.isLinux ? _linux.speak(language, voice, word) : channel.speak(language, voice, word);
