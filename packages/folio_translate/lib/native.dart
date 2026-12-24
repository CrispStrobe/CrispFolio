/// Engines for devices: the native libraries of CrispASR and CrispEmbed, and the
/// Dart engines in isolates of their own.
library;

import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:folio_core/folio_core.dart' show SentencePair;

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

/// Lets [count] isolates do [work] for the [jobs] in turn, and gives the results
/// in the order of the jobs.
Stream<Float32List> _share<T>(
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
      if (answer.current case final Float32List result) {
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
