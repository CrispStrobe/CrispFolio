/// Engines for devices: CrispASR's native library, and the Dart engine in an
/// isolate of its own.
library;

import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';

import 'folio_translate.dart';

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
