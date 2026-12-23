/// Machine translation with Marian models such as Opus-MT, in pure Dart. Needs
/// neither `dart:io` nor native code, so it also runs in browsers.
library;

export 'src/convert.dart';
export 'src/gguf.dart' show GgufFile;
export 'src/meaning.dart';
export 'src/marian.dart' show MarianModel, Rendering;
export 'src/translator.dart';
