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
import 'package:folio_core/folio_core.dart' show Sentence, SentencePair;

import 'folio_translate.dart';

/// Expected bundled location of the native library for [engine] on
/// [operatingSystem], given the directory of the running executable.
String? nativeLibraryPath(
  String engine, {
  required String operatingSystem,
  required String executableDir,
}) => switch (operatingSystem) {
  'android' => 'libfolio_$engine.so',
  'ios' => '$executableDir/Frameworks/libfolio_$engine.dylib',
  'linux' => '$executableDir/lib/libfolio_$engine.so',
  'macos' => '$executableDir/../Frameworks/libfolio_$engine.dylib',
  'windows' => '$executableDir\\folio_$engine.dll',
  _ => null,
};

/// Finds the native library of `crispasr` or `crispembed`: the one that a
/// variable such as `CRISPASR_LIBRARY` names, or the one that came with this
/// program (see `native/build.sh`). Null if there is none that works here.
String? nativeLibrary(String engine) => _found.putIfAbsent(engine, () {
  if (Platform.environment['${engine.toUpperCase()}_LIBRARY'] case final given?) return given;
  final path = nativeLibraryPath(
    engine,
    operatingSystem: Platform.operatingSystem,
    executableDir: File(Platform.resolvedExecutable).parent.path,
  );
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

/// Keeps a native session open in one worker isolate across calls, so models
/// are not reloaded per batch and cancelling a stream never leaks native memory.
class _NativeWorker {
  _NativeWorker(this._entry, this._config);

  static final _finalizer = Finalizer<SendPort>((port) => port.send(null));

  final void Function((SendPort, Object)) _entry;
  final Object _config;
  Future<SendPort>? _commands;
  SendPort? _openPort;
  var _queue = Future<void>.value();
  var _closed = false;

  Future<SendPort> _ready() {
    if (_closed) throw StateError('Native worker has been closed');
    return _commands ??= () async {
      final handshake = ReceivePort();
      final errors = ReceivePort();
      final done = Completer<SendPort>();
      late final StreamSubscription<Object?> sub;
      late final StreamSubscription<Object?> errSub;
      void fail(Object error) {
        if (!done.isCompleted) done.completeError(error);
      }

      sub = handshake.listen((message) {
        if (message is SendPort) {
          if (_closed) {
            message.send(null);
            fail(StateError('Native worker has been closed'));
          } else {
            _openPort = message;
            _finalizer.attach(this, message, detach: this);
            if (!done.isCompleted) done.complete(message);
          }
        } else if (message is List) {
          fail(FormatException('${message.first}'));
        }
        unawaited(sub.cancel());
        unawaited(errSub.cancel());
        handshake.close();
        errors.close();
      });
      errSub = errors.listen((message) {
        fail(FormatException(message is List ? '${message.first}' : '$message'));
        unawaited(sub.cancel());
        unawaited(errSub.cancel());
        handshake.close();
        errors.close();
      });
      try {
        await Isolate.spawn(_entry, (handshake.sendPort, _config), onError: errors.sendPort);
        return await done.future;
      } catch (_) {
        _commands = null;
        await sub.cancel();
        await errSub.cancel();
        handshake.close();
        errors.close();
        rethrow;
      }
    }();
  }

  Future<Object?> call(Object request) {
    final prev = _queue;
    final completer = Completer<Object?>();
    _queue = completer.future.then((_) {}, onError: (_) {});
    unawaited(() async {
      try {
        await prev;
        final commands = await _ready();
        final reply = ReceivePort();
        try {
          commands.send((request, reply.sendPort));
          completer.complete(await reply.first);
        } finally {
          reply.close();
        }
      } catch (e, s) {
        completer.completeError(e, s);
      }
    }());
    return completer.future;
  }

  /// Tells the worker to free its native session and exit cleanly.
  Future<void> close() async {
    _closed = true;
    final port = _openPort;
    _openPort = null;
    _commands = null;
    if (port == null) return;
    _finalizer.detach(this);
    final done = ReceivePort();
    try {
      port.send(done.sendPort);
      await done.first;
    } finally {
      done.close();
    }
  }
}

/// Answers what a [_NativeWorker] asks. The model takes much memory, so its
/// session is given back when nobody has asked for [idle], and opened again
/// for the next request.
Future<void> _serve<T>(
  SendPort handshake,
  Duration idle, {
  required String model,
  required Pointer<Void> Function() open,
  required void Function(Pointer<Void>) close,
  required Object Function(Pointer<Void> session, T request) answer,
}) async {
  final unreadable = 'The library cannot read the model $model';
  var session = open();
  if (session == nullptr) {
    handshake.send([unreadable]);
    return;
  }
  Timer? rest;
  void free() {
    if (session != nullptr) close(session);
    session = nullptr;
  }

  final commands = ReceivePort();
  handshake.send(commands.sendPort);
  SendPort? closeAck;
  try {
    await for (final message in commands) {
      if (message == null) break;
      if (message is SendPort) {
        closeAck = message;
        break;
      }
      rest?.cancel();
      final (T request, SendPort reply) = message as (T, SendPort);
      try {
        if (session == nullptr) session = open();
        reply.send(session == nullptr ? [unreadable] : answer(session, request));
      } on Object catch (e) {
        reply.send(['$e']);
      }
      rest = Timer(idle, free);
    }
  } finally {
    rest?.cancel();
    commands.close();
    free();
    closeAck?.send(true);
  }
}

/// How long an engine keeps a model in memory that nobody uses.
const _idle = Duration(minutes: 5);

/// Translates with `libcrispasr`. It is several times faster than the engine
/// in Dart, but does not tell which words belong together.
class NativeTranslator implements Translator, Closeable {
  NativeTranslator(
    this.library,
    this.model, {
    this.kind = 'marian',
    this.threads = 4,
    this.idle = _idle,
  });

  /// Path of the library and of the model file.
  final String library, model;
  final int threads;

  /// After how long without work the model leaves the memory.
  final Duration idle;

  /// What kind of model it is, in the terms of CrispASR: `marian`, `madlad`.
  final String kind;

  late final _worker = _NativeWorker(_work, (library, model, kind, threads, idle));

  /// Frees the native session and shuts down the worker isolate.
  @override
  Future<void> close() => _worker.close();

  @override
  Stream<Rendering> translate(List<String> sentences, {String? target}) async* {
    if (sentences.isEmpty) return;
    // Marian models read the language from the text, others are told.
    final marian = kind == 'marian';
    final prefix = target == null || !marian ? '' : '>>$target<< ';
    final to = marian ? '' : target ?? 'en';
    for (final s in sentences) {
      final answer = await _worker.call(('$prefix$s', to));
      if (answer is! String) throw FormatException('${(answer as List).first}');
      yield (text: answer, links: const []);
    }
  }

  static Future<void> _work((SendPort, Object) init) async {
    final (handshake, config) = init;
    final (library, model, kind, threads, idle) = config as (String, String, String, int, Duration);
    final DynamicLibrary code;
    try {
      code = DynamicLibrary.open(library);
    } on ArgumentError {
      handshake.send(['Cannot load the library $library']);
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
    final closeSession = code
        .lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
          'crispasr_session_close',
        );
    await _serve<(String, String)>(
      handshake,
      idle,
      model: model,
      open: () => using(
        (arena) => open(
          model.toNativeUtf8(allocator: arena),
          kind.toNativeUtf8(allocator: arena),
          threads,
        ),
      ),
      close: closeSession,
      answer: (session, request) => using((arena) {
        final (text, to) = request;
        final answer = translate(
          session,
          text.toNativeUtf8(allocator: arena),
          ''.toNativeUtf8(allocator: arena),
          to.toNativeUtf8(allocator: arena),
          400,
        );
        if (answer == nullptr) return ['The library could not translate this passage'];
        try {
          return answer.toDartString();
        } finally {
          free(answer);
        }
      }),
    );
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
/// See [WordMatcher.judge], and [NativeMatcher] for a faster way.
Stream<Float32List> matchWords(String path, List<SentencePair> pairs, {int workers = 2}) =>
    _share(pairs, min(workers, (pairs.length / 16).ceil()), path, _match);

void _match((SendPort, String, List<SentencePair>) job) {
  final (answers, path, pairs) = job;
  final matcher = WordMatcher.ofFile(File(path).readAsBytesSync());
  for (final (:source, :target) in pairs) {
    answers.send(matcher.judge(source, target).last);
  }
}

/// The library of `crispembed` for a [NativeMatcher]: see [nativeLibrary]. Null
/// if there is none, or one up to 0.17.21, which does not know single words.
final String? matchingLibrary = () {
  final library = nativeLibrary('crispembed');
  if (library == null) return null;
  try {
    return DynamicLibrary.open(library).providesSymbol('crispembed_encode_words') ? library : null;
  } on ArgumentError {
    return null;
  }
}();

/// Does the work of [matchWords] with `libcrispembed`, several times faster.
class NativeMatcher implements Closeable {
  NativeMatcher(this.library, this.model, {this.threads = 4, this.idle = _idle});

  /// Path of the library and of the model file.
  final String library, model;
  final int threads;

  /// After how long without work the model leaves the memory.
  final Duration idle;

  late final _worker = _NativeWorker(_work, (library, model, threads, idle));

  /// Frees the native session and shuts down the worker isolate.
  @override
  Future<void> close() => _worker.close();

  /// See [WordMatcher.judge].
  Stream<Float32List> judge(List<SentencePair> pairs) async* {
    for (final pair in pairs) {
      final answer = await _worker.call(pair);
      if (answer is! Float32List) throw FormatException('${(answer as List).first}');
      yield answer;
    }
  }

  static Future<void> _work((SendPort, Object) init) async {
    final (handshake, config) = init;
    final (library, model, threads, idle) = config as (String, String, int, Duration);
    final DynamicLibrary code;
    try {
      code = DynamicLibrary.open(library);
    } on ArgumentError {
      handshake.send(['Cannot load the library $library']);
      return;
    }
    if (!code.providesSymbol('crispembed_encode_words')) {
      handshake.send(['The library $library is too old to link words']);
      return;
    }
    final open = code
        .lookupFunction<
          Pointer<Void> Function(Pointer<Utf8>, Int),
          Pointer<Void> Function(Pointer<Utf8>, int)
        >('crispembed_init');
    final encode = code
        .lookupFunction<
          Pointer<Float> Function(
            Pointer<Void>,
            Pointer<Pointer<Utf8>>,
            Int,
            Int,
            Pointer<Pointer<Int32>>,
            Pointer<Int>,
            Pointer<Int>,
          ),
          Pointer<Float> Function(
            Pointer<Void>,
            Pointer<Pointer<Utf8>>,
            int,
            int,
            Pointer<Pointer<Int32>>,
            Pointer<Int>,
            Pointer<Int>,
          )
        >('crispembed_encode_words');
    final closeSession = code
        .lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
          'crispembed_free',
        );
    final error = code
        .lookupFunction<
          Pointer<Utf8> Function(Pointer<Void>),
          Pointer<Utf8> Function(Pointer<Void>)
        >('crispembed_word_align_error');

    ReadSentence read(Pointer<Void> session, Sentence sentence) => using((arena) {
      final all = WordMatcher.wordsAndMarks(sentence), count = sentence.words.length;
      final nothing = (vectors: Float32List(0), words: const <int>[], done: count, count: count);
      if (all.isEmpty) return nothing;
      final texts = arena<Pointer<Utf8>>(all.length);
      for (final (i, (text, _)) in all.indexed) {
        texts[i] = text.toNativeUtf8(allocator: arena);
      }
      final places = arena<Pointer<Int32>>(), rows = arena<Int>(), size = arena<Int>();
      final vectors = encode(session, texts, all.length, -1, places, rows, size);
      if (vectors == nullptr) {
        final why = error(session).toDartString();
        // Words of signs that the model does not know at all.
        if (why.contains('no tokens')) return nothing;
        throw FormatException('The library could not read a sentence: $why');
      }
      final of = places.value.asTypedList(rows.value);
      // What did not fit is left out at the end, perhaps within a word.
      final left = all.indexed.skip(of.last + 1).where((w) => w.$2.$1.trim().isNotEmpty);
      final done = left.isEmpty
          ? count
          : all.take(of.last + 1).where((w) => w.$2 >= 0).length - (all[of.last].$2 < 0 ? 0 : 1);
      return (
        vectors: Float32List.fromList(vectors.asTypedList(rows.value * size.value)),
        words: [for (final w in of) all[w].$2],
        done: done,
        count: count,
      );
    });

    await _serve<SentencePair>(
      handshake,
      idle,
      model: model,
      open: () => using((arena) => open(model.toNativeUtf8(allocator: arena), threads)),
      close: closeSession,
      answer: (session, pair) =>
          WordMatcher.compareWords(read(session, pair.source), read(session, pair.target)),
    );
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
class NativeEncoder implements Encoder, Closeable {
  NativeEncoder(this.library, this.model, {this.threads = 4, this.idle = _idle});

  /// Path of the library and of the model file.
  final String library, model;
  final int threads;

  /// After how long without work the model leaves the memory.
  final Duration idle;

  late final _worker = _NativeWorker(_work, (library, model, threads, idle));

  /// Frees the native session and shuts down the worker isolate.
  @override
  Future<void> close() => _worker.close();

  @override
  Stream<Float32List> encode(List<String> texts) async* {
    if (texts.isEmpty) return;
    const most = 16;
    for (var from = 0; from < texts.length; from += most) {
      final batch = texts.sublist(from, min(from + most, texts.length));
      final answer = await _worker.call(batch);
      if (answer is! List<Float32List>) throw FormatException('${(answer as List).first}');
      for (final vector in answer) {
        yield vector;
      }
    }
  }

  static Future<void> _work((SendPort, Object) init) async {
    final (handshake, config) = init;
    final (library, model, threads, idle) = config as (String, String, int, Duration);
    final DynamicLibrary code;
    try {
      code = DynamicLibrary.open(library);
    } on ArgumentError {
      handshake.send(['Cannot load the library $library']);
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
    final closeSession = code
        .lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
          'crispembed_free',
        );
    await _serve<List<String>>(
      handshake,
      idle,
      model: model,
      open: () => using((arena) => open(model.toNativeUtf8(allocator: arena), threads)),
      close: closeSession,
      answer: (session, texts) => using((arena) {
        final size = arena<Int>();
        final batch = arena<Pointer<Utf8>>(texts.length);
        for (var i = 0; i < texts.length; i++) {
          batch[i] = texts[i].toNativeUtf8(allocator: arena);
        }
        final answer = encode(session, batch, texts.length, size);
        if (answer == nullptr) return ['The library could not read this passage'];
        return [
          for (var i = 0; i < texts.length; i++)
            toLength1(Float32List.fromList((answer + i * size.value).asTypedList(size.value))),
        ];
      }),
    );
  }
}
