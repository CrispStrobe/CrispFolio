/// Engines for devices: the native libraries of CrispASR and CrispEmbed, and the
/// Dart engines in isolates of their own.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:folio_core/folio_core.dart' show Reading, SentencePair, wordPattern;

import 'folio_translate.dart';

/// Finds the native library of `crispasr` or `crispembed`: the one that a
/// variable such as `CRISPASR_LIBRARY` names, or the one that came with this
/// program (see `native/build.sh`). Null if there is none that works here.
String? nativeLibrary(String engine) => _found.putIfAbsent(engine, () {
  if (Platform.environment['${engine.toUpperCase()}_LIBRARY'] case final given?) return given;
  final home = File(Platform.resolvedExecutable).parent.path;
  final path = switch (Platform.operatingSystem) {
    'android' => 'libfolio_$engine.so',
    'linux' => '$home/lib/libfolio_$engine.so',
    'macos' => '$home/../Frameworks/libfolio_$engine.dylib',
    'windows' => '$home\\folio_$engine.dll',
    _ => null,
  };
  if (path == null) return null;
  try {
    DynamicLibrary.open(path);
    return path;
  } on ArgumentError {
    return null;
  }
});

final _found = <String, String?>{};

typedef _Open = Pointer<Void> Function(Pointer<Utf8> model, Pointer<Utf8> kind, int threads);
typedef _Translate =
    Pointer<Utf8> Function(
      Pointer<Void> session,
      Pointer<Utf8> text,
      Pointer<Utf8> from,
      Pointer<Utf8> to,
      int limit,
    );

/// Translates with `libcrispasr`. It is several times faster than the engine
/// in Dart, but does not tell which words belong together.
class NativeTranslator implements Translator {
  NativeTranslator(this.library, this.model, {this.kind = 'marian', this.threads = 4});

  /// Path of the library and of the model file.
  final String library, model;
  final int threads;

  /// What kind of model it is, in the terms of CrispASR: `marian`, `madlad`.
  final String kind;

  @override
  Stream<Rendering> translate(List<String> sentences, {String? target}) async* {
    final answers = ReceivePort();
    final (library, model, kind, threads) = (this.library, this.model, this.kind, this.threads);
    // Marian models read the language from the text, others are told.
    final marian = kind == 'marian';
    final prefix = target == null || !marian ? '' : '>>$target<< ';
    final to = marian ? '' : target ?? 'en';
    final texts = [for (final s in sentences) '$prefix$s'];
    final worker = await Isolate.spawn(_work, (
      answers.sendPort,
      library,
      model,
      kind,
      to,
      threads,
      texts,
    ));
    try {
      var left = sentences.length;
      await for (final answer in answers) {
        if (answer is! String) throw FormatException((answer as List).single as String);
        yield (text: answer, links: const []);
        if (--left == 0) break;
      }
    } finally {
      answers.close();
      worker.kill();
    }
  }

  static void _work((SendPort, String, String, String, String, int, List<String>) job) {
    final (answers, library, model, kind, to, threads, texts) = job;
    using((arena) {
      final DynamicLibrary code;
      try {
        code = DynamicLibrary.open(library);
      } on ArgumentError {
        answers.send(['Cannot load the library $library']);
        return;
      }
      final open = code
          .lookupFunction<Pointer<Void> Function(Pointer<Utf8>, Pointer<Utf8>, Int), _Open>(
            'crispasr_session_open_explicit',
          );
      final translate = code
          .lookupFunction<
            Pointer<Utf8> Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Int),
            _Translate
          >('crispasr_session_translate_text');
      final free = code.lookupFunction<Void Function(Pointer<Utf8>), void Function(Pointer<Utf8>)>(
        'crispasr_session_translate_text_free',
      );
      final close = code.lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
        'crispasr_session_close',
      );
      final none = ''.toNativeUtf8(allocator: arena);
      final language = to.toNativeUtf8(allocator: arena);
      final session = open(
        model.toNativeUtf8(allocator: arena),
        kind.toNativeUtf8(allocator: arena),
        threads,
      );
      if (session == nullptr) {
        answers.send(['The library cannot read the model $model']);
        return;
      }
      for (final text in texts) {
        final answer = translate(session, text.toNativeUtf8(allocator: arena), none, language, 400);
        if (answer == nullptr) {
          answers.send(['The library could not translate this passage']);
          break;
        }
        answers.send(answer.toDartString());
        free(answer);
      }
      close(session);
    });
  }
}

/// Runs the engine written in Dart beside the caller, in an isolate that reads
/// the model file itself.
class IsolateTranslator implements Translator {
  IsolateTranslator(this.model, {this.fast = false, this.beams = 4});

  /// Path of the model file.
  final String model;
  final bool fast;
  final int beams;

  @override
  Stream<Rendering> translate(List<String> sentences, {String? target}) async* {
    if (sentences.isEmpty) return;
    final answers = ReceivePort();
    final worker = await Isolate.spawn(_work, (
      answers.sendPort,
      model,
      fast,
      beams,
      sentences,
      target,
    ), onError: answers.sendPort);
    try {
      var left = sentences.length;
      await for (final answer in answers) {
        if (answer is! Rendering) throw FormatException('${(answer as List).first}');
        yield answer;
        if (--left == 0) break;
      }
    } finally {
      answers.close();
      worker.kill(priority: Isolate.immediate);
    }
  }

  static Future<void> _work((SendPort, String, bool, int, List<String>, String?) job) async {
    final (answers, model, fast, beams, sentences, target) = job;
    final engine = DartTranslator.ofFile(File(model).readAsBytesSync(), fast: fast, beams: beams);
    await engine.translate(sentences, target: target).forEach(answers.send);
  }
}

/// Finds the direction of texts with several isolates, each with its own copy
/// of the model in memory.
class IsolateEncoder implements Encoder {
  IsolateEncoder(this.model, {this.workers = 2});

  /// Path of the model file.
  final String model;
  final int workers;

  // Starting takes as long as a few texts.
  @override
  Stream<Float32List> encode(List<String> texts) =>
      _share(texts, min(workers, (texts.length / 8).ceil()), model, _work);

  static Future<void> _work((SendPort, String, List<String>) job) async {
    final (answers, model, texts) = job;
    await DartEncoder.ofFile(File(model).readAsBytesSync()).encode(texts).forEach(answers.send);
  }
}

/// Tells how surely the words of each of the [pairs] belong together, with
/// several isolates that each read the model from [path].
/// See [WordMatcher.judge].
Stream<Float32List> matchWords(String path, List<SentencePair> pairs, {int workers = 2}) =>
    _share(pairs, min(workers, (pairs.length / 16).ceil()), path, _match);

void _match((SendPort, String, List<SentencePair>) job) {
  final (answers, path, pairs) = job;
  final matcher = WordMatcher.ofFile(File(path).readAsBytesSync());
  for (final (:source, :target) in pairs) {
    answers.send(matcher.judge(source, target).last);
  }
}

/// Adds marks to [texts] with several isolates that each read the model from
/// [path]. See [DartMarker].
Future<List<List<Reading>>> markWords(String path, List<String> texts, {int workers = 2}) {
  final letters = texts.fold(0, (n, t) => n + t.length);
  final most = min(workers, min(texts.length, (letters / 1000).ceil()));
  return _share<String, List<Reading>>(texts, max(most, 1), path, _markWords).toList();
}

void _markWords((SendPort, String, List<String>) job) {
  final (answers, path, texts) = job;
  DartMarker.ofFile(File(path).readAsBytesSync()).steps(texts).last!.forEach(answers.send);
}

/// Lets [count] isolates do [work] for the [jobs] in turn, and gives the results
/// in the order of the jobs.
Stream<R> _share<T, R>(
  List<T> jobs,
  int count,
  String model,
  void Function((SendPort, String, List<T>)) work,
) async* {
  final ports = [for (var i = 0; i < count; i++) ReceivePort()];
  final started = <Isolate>[];
  try {
    final answers = <StreamIterator<Object?>>[];
    for (final (i, port) in ports.indexed) {
      answers.add(StreamIterator(port));
      final own = [for (var t = i; t < jobs.length; t += count) jobs[t]];
      started.add(await Isolate.spawn(work, (port.sendPort, model, own), onError: port.sendPort));
    }
    for (var t = 0; t < jobs.length; t++) {
      final answer = answers[t % count];
      await answer.moveNext();
      if (answer.current case final R result) {
        yield result;
      } else {
        throw FormatException('${(answer.current as List).first}');
      }
    }
  } finally {
    for (final p in ports) {
      p.close();
    }
    for (final i in started) {
      i.kill(priority: Isolate.immediate);
    }
  }
}

/// Finds the direction of texts with `libcrispembed`, about twice as fast as
/// the engine in Dart on the same processor.
class NativeEncoder implements Encoder {
  NativeEncoder(this.library, this.model, {this.threads = 4});

  /// Path of the library and of the model file.
  final String library, model;
  final int threads;

  @override
  Stream<Float32List> encode(List<String> texts) async* {
    if (texts.isEmpty) return;
    final answers = ReceivePort();
    final worker = await Isolate.spawn(_work, (
      answers.sendPort,
      library,
      model,
      threads,
      texts,
    ), onError: answers.sendPort);
    try {
      var left = texts.length;
      await for (final answer in answers) {
        if (answer is! Float32List) throw FormatException('${(answer as List).first}');
        yield answer;
        if (--left == 0) break;
      }
    } finally {
      answers.close();
      worker.kill();
    }
  }

  static void _work((SendPort, String, String, int, List<String>) job) {
    final (answers, library, model, threads, texts) = job;
    using((arena) {
      final DynamicLibrary code;
      try {
        code = DynamicLibrary.open(library);
      } on ArgumentError {
        answers.send(['Cannot load the library $library']);
        return;
      }
      final open = code
          .lookupFunction<
            Pointer<Void> Function(Pointer<Utf8>, Int),
            Pointer<Void> Function(Pointer<Utf8>, int)
          >('crispembed_init');
      final encode = code
          .lookupFunction<
            Pointer<Float> Function(Pointer<Void>, Pointer<Pointer<Utf8>>, Int, Pointer<Int>),
            Pointer<Float> Function(Pointer<Void>, Pointer<Pointer<Utf8>>, int, Pointer<Int>)
          >('crispembed_encode_batch');
      final close = code.lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
        'crispembed_free',
      );
      final session = open(model.toNativeUtf8(allocator: arena), threads);
      if (session == nullptr) {
        answers.send(['The library cannot read the model $model']);
        return;
      }
      const most = 16;
      final size = arena<Int>();
      for (var from = 0; from < texts.length; from += most) {
        final count = min(most, texts.length - from);
        final ok = using((arena) {
          final batch = arena<Pointer<Utf8>>(count);
          for (var i = 0; i < count; i++) {
            batch[i] = texts[from + i].toNativeUtf8(allocator: arena);
          }
          final answer = encode(session, batch, count, size);
          if (answer == nullptr) return false;
          for (var i = 0; i < count; i++) {
            answers.send(
              toLength1(Float32List.fromList((answer + i * size.value).asTypedList(size.value))),
            );
          }
          return true;
        });
        if (!ok) {
          answers.send(['The library could not read this passage']);
          break;
        }
      }
      close(session);
    });
  }
}

final class _Letter extends Struct {
  @Uint32()
  external int inputOffset, inputLength, outputOffset, outputLength;
  @Float()
  external double probability;
  @Uint32()
  external int added;
}

final class _Marked extends Struct {
  external Pointer<Utf8> text;
  @Size()
  external int length;
  external Pointer<_Letter> letters;
  @Size()
  external int count;
}

/// Adds vowel points to Hebrew or vowel signs to Arabic with `libcrispembed`,
/// which leaves the letters and the marks that are there as they are.
class NativeMarker {
  NativeMarker(this.library, this.model, {this.threads = 1});

  /// Whether [library] is new enough. Otherwise [markWords] does the same.
  static bool isIn(String library) {
    try {
      return DynamicLibrary.open(library).providesSymbol('crispembed_diacritizer_open');
    } on ArgumentError {
      return false;
    }
  }

  /// Path of the library and of the model file.
  final String library, model;

  /// More than one is hardly faster, and dozens of times slower while the
  /// computer is busy with something else.
  final int threads;

  /// For each text the reading of each of its words. Its share is that of all
  /// its letters together, as the model sees it.
  Future<List<List<Reading>>> mark(List<String> texts) {
    final (library, model, threads) = (this.library, this.model, this.threads);
    return Isolate.run(() => _mark(library, model, threads, texts));
  }

  static List<List<Reading>> _mark(
    String library,
    String model,
    int threads,
    List<String> texts,
  ) => using((arena) {
    final DynamicLibrary code;
    try {
      code = DynamicLibrary.open(library);
    } on ArgumentError {
      throw FormatException('Cannot load the library $library');
    }
    if (!code.providesSymbol('crispembed_diacritizer_open')) {
      throw FormatException('The library $library is too old to add marks');
    }
    final open = code
        .lookupFunction<
          Pointer<Void> Function(Pointer<Utf8>, Int, Pointer<Utf8>, Size),
          Pointer<Void> Function(Pointer<Utf8>, int, Pointer<Utf8>, int)
        >('crispembed_diacritizer_open');
    final restore = code
        .lookupFunction<
          Int Function(Pointer<Void>, Pointer<Utf8>, Size, Uint32, Pointer<_Marked>),
          int Function(Pointer<Void>, Pointer<Utf8>, int, int, Pointer<_Marked>)
        >('crispembed_diacritizer_restore');
    final free = code
        .lookupFunction<Void Function(Pointer<_Marked>), void Function(Pointer<_Marked>)>(
          'crispembed_diacritizer_result_free',
        );
    final close = code.lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
      'crispembed_diacritizer_close',
    );
    const room = 512;
    final reason = arena<Uint8>(room);
    final session = open(model.toNativeUtf8(allocator: arena), threads, reason.cast(), room);
    if (session == nullptr) {
      throw FormatException('Cannot read the model $model: ${reason.cast<Utf8>().toDartString()}');
    }
    try {
      return [
        for (final text in texts)
          using((arena) {
            final given = text.toNativeUtf8(allocator: arena), result = arena<_Marked>();
            try {
              if (restore(session, given, given.length, 0, result) != 0) {
                throw const FormatException('The library could not mark this passage');
              }
              return _readings(result.ref);
            } finally {
              free(result);
            }
          }),
      ];
    } finally {
      close(session);
    }
  });

  static List<Reading> _readings(_Marked result) {
    final text = result.text.toDartString(length: result.length);
    var letter = 0, bytes = 0, at = 0;
    return [
      for (final m in wordPattern.allMatches(text))
        () {
          bytes += utf8.encode(text.substring(at, m.end)).length;
          at = m.end;
          var share = 1.0;
          for (; letter < result.count; letter++) {
            final l = (result.letters + letter).ref;
            if (l.outputOffset >= bytes) break;
            share *= l.probability;
          }
          return Reading(m[0]!, share);
        }(),
    ];
  }
}
