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
import 'package:folio_core/folio_core.dart'
    show Reading, Sentence, SentencePair, sureShare, wordPattern;

import 'folio_translate.dart';

/// Expected bundled location of the native library for [engine] on
/// [operatingSystem], given the directory of the running executable.
String? nativeLibraryPath(
  String engine, {
  required String operatingSystem,
  required String executableDir,
}) => switch (operatingSystem) {
  'android' => 'libfolio_$engine.so',
  'ios' => '$executableDir/Frameworks/folio_$engine.framework/folio_$engine',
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

/// Builds the `(text, from, to)` tuple passed to `crispasr_session_translate_text`
/// for a native translation [kind] (`marian`, `madlad`, or `m2m100`).
///
/// Marian models read the target language from a `>>target<< ` prefix; MADLAD
/// takes only the target code; M2M-100 and WMT21 dense-24-wide models require
/// both source and target ISO-639-1 codes.
(String text, String from, String to) nativeTranslateRequest(
  String kind,
  String sentence, {
  String? source,
  String? target,
}) {
  final marian = kind == 'marian';
  final prefix = target == null || !marian ? '' : '>>$target<< ';
  final from = kind == 'm2m100' ? (source ?? 'en').split('-').first : '';
  final to = marian ? '' : (target ?? 'en').split('-').first;
  return ('$prefix$sentence', from, to);
}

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

  /// What kind of model it is, in the terms of CrispASR: `marian`, `madlad`,
  /// `m2m100` (which also covers WMT21 dense-24-wide models).
  final String kind;

  late final _worker = _NativeWorker(_work, (library, model, kind, threads, idle));

  /// Frees the native session and shuts down the worker isolate.
  @override
  Future<void> close() => _worker.close();

  @override
  Stream<Rendering> translate(List<String> sentences, {String? source, String? target}) async* {
    if (sentences.isEmpty) return;
    for (final s in sentences) {
      final request = nativeTranslateRequest(kind, s, source: source, target: target);
      final answer = await _worker.call(request);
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
    await _serve<(String, String, String)>(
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
        final (text, from, to) = request;
        final answer = translate(
          session,
          text.toNativeUtf8(allocator: arena),
          from.toNativeUtf8(allocator: arena),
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
  Stream<Rendering> translate(List<String> sentences, {String? source, String? target}) async* {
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
Stream<Float32List> matchWords(
  String path,
  List<SentencePair> pairs, {
  int workers = 2,
  WordMatching matching = WordMatching.softmax,
}) => _share(
  [for (final p in pairs) (p, matching)],
  min(workers, (pairs.length / 16).ceil()),
  path,
  _match,
);

void _match((SendPort, String, List<(SentencePair, WordMatching)>) job) {
  final (answers, path, pairs) = job;
  final matcher = WordMatcher.ofFile(File(path).readAsBytesSync());
  for (final ((:source, :target), method) in pairs) {
    answers.send(matcher.judge(source, target, matching: method).last);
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
  NativeMatcher(
    this.library,
    this.model, {
    this.threads = 4,
    this.idle = _idle,
    this.matching = WordMatching.softmax,
  });
  final WordMatching matching;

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
  Stream<Float32List> judge(List<SentencePair> pairs, {WordMatching? matching}) async* {
    for (final pair in pairs) {
      final answer = await _worker.call((pair, matching ?? this.matching));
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

    await _serve<(SentencePair, WordMatching)>(
      handshake,
      idle,
      model: model,
      open: () => using((arena) => open(model.toNativeUtf8(allocator: arena), threads)),
      close: closeSession,
      answer: (session, request) => WordMatcher.compareWords(
        read(session, request.$1.source),
        read(session, request.$1.target),
        matching: request.$2,
      ),
    );
  }
}

/// Adds marks to [texts] with several isolates that each read the model from
/// [path]. See [DartMarker].
Future<List<List<Reading>>> markTexts(String path, List<String> texts, {int workers = 2}) {
  return _share<String, List<Reading>>(
    texts,
    _workersFor(texts, workers),
    path,
    _markWords,
  ).toList();
}

/// How many of [workers] are worth opening a model for these texts.
int _workersFor(List<String> texts, int workers) {
  final letters = texts.fold(0, (n, t) => n + t.length);
  return max(1, min(workers, min(texts.length, (letters / 1000).ceil())));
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

/// Segments and diplomatically transcribes manuscript folio images using
/// CrispEmbed's Kraken BLLA or Eynollah segmenter (`crispembed_blla_*`,
/// `eynollah_seg_*`) and a pluggable recognizer (`ppocrv6_ocr_*`,
/// `eynollah_ocr_*`, `math_ocr_*` for medieval TrOCR, or `qwen35_ocr_*` for
/// `Medusa0.2Line-4B`) inside one persistent worker isolate.
class NativeHtrEngine implements HtrEngine, HtrLineRecognizer, Closeable {
  NativeHtrEngine(
    this.library, {
    this.segmenterModel = '',
    this.layoutModel = '',
    required this.recognizerModel,
    this.recognizerKind = HtrRecognizerKind.auto,
    this.recognizerPrompt = '',
    this.threads = 4,
    this.idle = _idle,
  });

  /// Only the registered aliases may request a download. This resolver never
  /// prompts on a terminal and respects the native offline switch.
  static Future<String> resolveLector(String library, String alias, {required bool download}) {
    if (!knownOcrModels.any((model) => model.variants.any((v) => v.alias == alias))) {
      throw ArgumentError.value(alias, 'alias');
    }
    return Isolate.run(() {
      final code = DynamicLibrary.open(library);
      if (!code.providesSymbol('qwen35_ocr_lector_size') ||
          !code.providesSymbol('qwen35_ocr_last_stop') ||
          !code.providesSymbol('crispembed_resolve_model_accepting')) {
        return '';
      }
      final resolve = code
          .lookupFunction<
            Pointer<Utf8> Function(Pointer<Utf8>, Int, Pointer<Utf8>),
            Pointer<Utf8> Function(Pointer<Utf8>, int, Pointer<Utf8>)
          >('crispembed_resolve_model_accepting');
      return using((arena) {
        final path = resolve(
          alias.toNativeUtf8(allocator: arena),
          download ? 1 : 0,
          'apache-2.0'.toNativeUtf8(allocator: arena),
        );
        return path == nullptr ? '' : path.toDartString();
      });
    });
  }

  /// True for partial builds too, including a standalone full-page VLM.
  static bool isIn(String library) => HtrRecognizerKind.values.any(
    (kind) =>
        kind != HtrRecognizerKind.auto && supports(library, recognizer: kind, needSegmenter: false),
  );

  static bool supports(
    String library, {
    HtrRecognizerKind recognizer = HtrRecognizerKind.ppocrv6,
    bool needSegmenter = true,
    bool needLayout = false,
    String segmenterModel = '',
  }) {
    try {
      final code = DynamicLibrary.open(library);
      bool has(String prefix, List<String> names) =>
          names.every((name) => code.providesSymbol('${prefix}_$name'));
      if (!has('stbi', ['load_from_memory', 'image_free'])) return false;
      if (needSegmenter &&
          !(isEynollahSegmenter(_head(segmenterModel))
              ? has('eynollah_seg', ['init', 'lines', 'free', 'last_error'])
              : has('crispembed_blla', ['init', 'segment', 'free', 'last_error']))) {
        return false;
      }
      if (needLayout && !has('crispembed_layout', ['init', 'detect', 'free'])) return false;
      final prefix = switch (recognizer) {
        HtrRecognizerKind.auto || HtrRecognizerKind.ppocrv6 => 'ppocrv6_ocr',
        HtrRecognizerKind.greekCompact => 'greek_compact_ocr',
        HtrRecognizerKind.trocr => 'math_ocr',
        HtrRecognizerKind.eynollah => 'eynollah_ocr',
        HtrRecognizerKind.qwen35 ||
        HtrRecognizerKind.lighton4b ||
        HtrRecognizerKind.lector2b => 'qwen35_ocr',
        HtrRecognizerKind.qwen2vl => 'qwen2vl_ocr',
        HtrRecognizerKind.minicpm => 'minicpm_ocr',
        HtrRecognizerKind.tesseract => 'tesseract_lstm',
      };
      return has(prefix, ['init', 'free']) &&
          has(prefix, switch (recognizer) {
            HtrRecognizerKind.auto ||
            HtrRecognizerKind.greekCompact ||
            HtrRecognizerKind.ppocrv6 => ['recognize_raw_with_confidence'],
            HtrRecognizerKind.tesseract => ['recognize', 'mean_confidence'],
            HtrRecognizerKind.eynollah => ['set_page', 'line', 'baseline_path', 'last_error'],
            HtrRecognizerKind.minicpm => ['recognize_raw', 'confidences', 'last_error'],
            HtrRecognizerKind.lighton4b || HtrRecognizerKind.lector2b => [
              'recognize_raw',
              'mean_confidence',
              'lector_size',
              'last_stop',
            ],
            _ => ['recognize_raw', 'mean_confidence'],
          });
    } on ArgumentError {
      return false;
    }
  }

  /// Path to `libfolio_crispembed` / `libcrispembed`.
  final String library;

  /// Optional Kraken BLLA or Eynollah text line GGUF. Full-page models and [recognizeLines] can omit it.
  final String segmenterModel;

  /// Optional Heron layout GGUF for annotating full-page VLM results.
  /// Its regions are not line boxes and do not control recognition order.
  final String layoutModel;

  /// Path to the recognizer GGUF (`ppocrv6`, `trocr`, or `qwen35_ocr`).
  final String recognizerModel;

  /// Recognizer architecture family, or [HtrRecognizerKind.auto] to detect
  /// from the GGUF `general.architecture` metadata.
  final HtrRecognizerKind recognizerKind;

  /// Optional prompt passed to `qwen35_ocr` VLM recognizers.
  final String recognizerPrompt;

  final int threads;
  final Duration idle;

  @override
  String get recognizerName => _basename(recognizerModel);

  late final _worker = _NativeWorker(_work, (
    library,
    segmenterModel,
    layoutModel,
    recognizerModel,
    recognizerKind.index,
    recognizerPrompt,
    threads,
    idle,
  ));

  @override
  Future<void> close() => _worker.close();

  @override
  Future<HtrPageResult> transcribeImage(
    Uint8List imageBytes, {
    double baselineThreshold = 0.30,
    double regionThreshold = 0.50,
    HtrCropMode cropMode = HtrCropMode.band,
  }) async {
    final answer = await _worker.call((
      'page',
      TransferableTypedData.fromList([imageBytes]),
      baselineThreshold,
      regionThreshold,
      cropMode.index,
    ));
    if (answer is! String) throw FormatException('${(answer as List).first}');
    return HtrPageResult.fromJson(jsonDecode(answer) as Map<String, Object?>);
  }

  @override
  Future<List<HtrLine>> recognizeLines(
    Uint8List imageBytes,
    List<HtrLine> lines, {
    HtrCropMode cropMode = HtrCropMode.band,
  }) async {
    if (lines.isEmpty) return const [];
    final answer = await _worker.call((
      'lines',
      TransferableTypedData.fromList([imageBytes]),
      jsonEncode([for (final l in lines) l.toJson()]),
      cropMode.index,
    ));
    if (answer is! String) throw FormatException('${(answer as List).first}');
    final decoded = jsonDecode(answer) as List<Object?>;
    return [for (final item in decoded) HtrLine.fromJson(item as Map<String, Object?>)];
  }

  static Pointer<Float> _points(Arena arena, List<HtrPoint> points) {
    final xy = arena<Float>(max(1, 2 * points.length));
    for (final (i, p) in points.indexed) {
      xy[2 * i] = p.x;
      xy[2 * i + 1] = p.y;
    }
    return xy;
  }

  static bool _pointInPolygon(double x, double y, List<HtrPoint> poly) {
    var inside = false;
    for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
      final xi = poly[i].x, yi = poly[i].y;
      final xj = poly[j].x, yj = poly[j].y;
      final intersect =
          ((yi > y) != (yj > y)) && (x < (xj - xi) * (y - yi) / ((yj - yi) + 1e-12) + xi);
      if (intersect) inside = !inside;
    }
    return inside;
  }

  static String _basename(String path) {
    final idx = max(path.lastIndexOf('/'), path.lastIndexOf('\\'));
    return idx < 0 ? path : path.substring(idx + 1);
  }

  /// Resolves [requested] to a concrete recognizer family, peeking at the GGUF
  /// header of [modelPath] when [requested] is [HtrRecognizerKind.auto].
  static HtrRecognizerKind resolveKind(HtrRecognizerKind requested, String modelPath) {
    if (requested != HtrRecognizerKind.auto) return requested;
    return detectHtrRecognizerKind(_head(modelPath));
  }

  /// The metadata of a model, empty if there is no such file.
  static Uint8List _head(String modelPath) {
    if (modelPath.isEmpty) return Uint8List(0);
    try {
      final f = File(modelPath).openSync();
      try {
        return f.readSync(262144);
      } finally {
        f.closeSync();
      }
    } on FileSystemException {
      return Uint8List(0);
    }
  }

  static Future<void> _work((SendPort, Object) init) async {
    final (handshake, config) = init;
    final (library, segModel, layoutModel, recModel, kindIdx, recPrompt, threads, idle) =
        config as (String, String, String, String, int, String, int, Duration);
    final DynamicLibrary code;
    try {
      code = DynamicLibrary.open(library);
    } on ArgumentError {
      handshake.send(['Cannot load the library $library']);
      return;
    }

    final HtrRecognizerKind resolvedKind;
    try {
      resolvedKind = resolveKind(HtrRecognizerKind.values[kindIdx], recModel);
    } on FormatException catch (error) {
      handshake.send([error.message]);
      return;
    }

    if (layoutModel.isNotEmpty && (segModel.isNotEmpty || !resolvedKind.isFullPageVlm)) {
      handshake.send(['Heron requires a full-page recognizer without a line segmenter.']);
      return;
    }
    if (!supports(
      library,
      recognizer: resolvedKind,
      needSegmenter: segModel.isNotEmpty,
      needLayout: layoutModel.isNotEmpty,
      segmenterModel: segModel,
    )) {
      handshake.send(['Library $library lacks required OCR symbols for ${resolvedKind.name}.']);
      return;
    }
    final layout = layoutModel.isEmpty ? null : _NativeLayout(code, layoutModel, threads);

    Pointer<Void> Function(Pointer<Utf8>, int)? segInit;
    void Function(Pointer<Void>)? segFree;
    Pointer<Utf8> Function(Pointer<Void>, Pointer<Uint8>, int, int, double, double)? segment;
    Pointer<Utf8> Function(Pointer<Void>)? segLastError;
    if (segModel.isNotEmpty) {
      final eynollah = isEynollahSegmenter(_head(segModel));
      final api = eynollah ? 'eynollah_seg' : 'crispembed_blla';
      segInit = code
          .lookupFunction<
            Pointer<Void> Function(Pointer<Utf8>, Int),
            Pointer<Void> Function(Pointer<Utf8>, int)
          >('${api}_init');
      segFree = code.lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
        '${api}_free',
      );
      if (eynollah) {
        final lines = code
            .lookupFunction<
              Pointer<Utf8> Function(Pointer<Void>, Pointer<Uint8>, Int, Int, Int, Int),
              Pointer<Utf8> Function(Pointer<Void>, Pointer<Uint8>, int, int, int, int)
            >('eynollah_seg_lines');
        // Finds the number of columns itself and has no thresholds.
        segment = (ctx, rgb, w, h, _, _) => lines(ctx, rgb, w, h, 3, 0);
      } else {
        final blla = code
            .lookupFunction<
              Pointer<Utf8> Function(Pointer<Void>, Pointer<Uint8>, Int, Int, Int, Float, Float),
              Pointer<Utf8> Function(Pointer<Void>, Pointer<Uint8>, int, int, int, double, double)
            >('crispembed_blla_segment');
        segment = (ctx, rgb, w, h, line, region) => blla(ctx, rgb, w, h, 3, line, region);
      }
      segLastError = code
          .lookupFunction<
            Pointer<Utf8> Function(Pointer<Void>),
            Pointer<Utf8> Function(Pointer<Void>)
          >('${api}_last_error');
    }

    late final Pointer<Void> Function(Pointer<Utf8>, int) recInit;
    late final void Function(Pointer<Void>) recFree;
    late final (String, double) Function(
      Arena arena,
      Pointer<Void> rec,
      Pointer<Uint8> cropPtr,
      int cw,
      int ch,
    )
    recognizeCrop;
    // Engines that read a line of the whole page by its outline.
    void Function(Pointer<Void> rec, Pointer<Uint8> rgb, int w, int h)? setPage;
    HtrLine Function(Arena arena, Pointer<Void> rec, HtrLine line)? readLine;
    int Function(Pointer<Void>)? lectorSize;
    int Function(Pointer<Void>)? lastStop;
    var lector = 0;

    try {
      switch (resolvedKind) {
        case HtrRecognizerKind.auto || HtrRecognizerKind.ppocrv6 || HtrRecognizerKind.greekCompact:
          final compact = resolvedKind == HtrRecognizerKind.greekCompact;
          final prefix = compact ? 'greek_compact_ocr' : 'ppocrv6_ocr';
          recInit = code
              .lookupFunction<
                Pointer<Void> Function(Pointer<Utf8>, Int),
                Pointer<Void> Function(Pointer<Utf8>, int)
              >('${prefix}_init');
          recFree = code.lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
            '${prefix}_free',
          );
          final recRaw = code
              .lookupFunction<
                Pointer<Utf8> Function(
                  Pointer<Void>,
                  Pointer<Uint8>,
                  Int,
                  Int,
                  Int,
                  Pointer<Int>,
                  Pointer<Float>,
                ),
                Pointer<Utf8> Function(
                  Pointer<Void>,
                  Pointer<Uint8>,
                  int,
                  int,
                  int,
                  Pointer<Int>,
                  Pointer<Float>,
                )
              >('${prefix}_recognize_raw_with_confidence');
          recognizeCrop = (arena, rec, cropPtr, cw, ch) {
            final outLen = arena<Int>()..value = 0;
            final meanConf = arena<Float>()..value = -1.0;
            final txtPtr = recRaw(rec, cropPtr, cw, ch, 3, outLen, meanConf);
            if (compact && txtPtr == nullptr) {
              throw StateError('Greek Compact could not read this line ($cw × $ch).');
            }
            final text = txtPtr == nullptr
                ? ''
                : utf8.decode(
                    txtPtr.cast<Uint8>().asTypedList(max(0, outLen.value)),
                    allowMalformed: true,
                  );
            return (text, meanConf.value);
          };

        case HtrRecognizerKind.trocr:
          recInit = code
              .lookupFunction<
                Pointer<Void> Function(Pointer<Utf8>, Int),
                Pointer<Void> Function(Pointer<Utf8>, int)
              >('math_ocr_init');
          recFree = code.lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
            'math_ocr_free',
          );
          final recRaw = code
              .lookupFunction<
                Pointer<Utf8> Function(Pointer<Void>, Pointer<Uint8>, Int, Int, Int, Pointer<Int>),
                Pointer<Utf8> Function(Pointer<Void>, Pointer<Uint8>, int, int, int, Pointer<Int>)
              >('math_ocr_recognize_raw');
          final recMeanConf = code
              .lookupFunction<Float Function(Pointer<Void>), double Function(Pointer<Void>)>(
                'math_ocr_mean_confidence',
              );
          recognizeCrop = (arena, rec, cropPtr, cw, ch) {
            final outLen = arena<Int>()..value = 0;
            final txtPtr = recRaw(rec, cropPtr, cw, ch, 3, outLen);
            final text = txtPtr == nullptr
                ? ''
                : utf8.decode(
                    txtPtr.cast<Uint8>().asTypedList(max(0, outLen.value)),
                    allowMalformed: true,
                  );
            final conf = txtPtr == nullptr ? -1.0 : recMeanConf(rec);
            return (text, conf);
          };

        case HtrRecognizerKind.qwen35 || HtrRecognizerKind.lighton4b || HtrRecognizerKind.lector2b:
          recInit = code
              .lookupFunction<
                Pointer<Void> Function(Pointer<Utf8>, Int),
                Pointer<Void> Function(Pointer<Utf8>, int)
              >('qwen35_ocr_init');
          recFree = code.lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
            'qwen35_ocr_free',
          );
          final recRaw = code
              .lookupFunction<
                Pointer<Utf8> Function(
                  Pointer<Void>,
                  Pointer<Uint8>,
                  Int,
                  Int,
                  Int,
                  Pointer<Utf8>,
                  Pointer<Int>,
                ),
                Pointer<Utf8> Function(
                  Pointer<Void>,
                  Pointer<Uint8>,
                  int,
                  int,
                  int,
                  Pointer<Utf8>,
                  Pointer<Int>,
                )
              >('qwen35_ocr_recognize_raw');
          if (code.providesSymbol('qwen35_ocr_lector_size')) {
            lectorSize = code
                .lookupFunction<Int Function(Pointer<Void>), int Function(Pointer<Void>)>(
                  'qwen35_ocr_lector_size',
                );
            lastStop = code
                .lookupFunction<Int Function(Pointer<Void>), int Function(Pointer<Void>)>(
                  'qwen35_ocr_last_stop',
                );
          }
          final recMeanConf = code
              .lookupFunction<Float Function(Pointer<Void>), double Function(Pointer<Void>)>(
                'qwen35_ocr_mean_confidence',
              );
          recognizeCrop = (arena, rec, cropPtr, cw, ch) {
            final outLen = arena<Int>()..value = 0;
            // Passing nullptr lets each qwen35_ocr profile (e.g. Medusa0.2Line-4B,
            // Lector-4B-v2, Lector-2B-v1) use its trained default
            // prompt; only override when the caller explicitly passed a prompt.
            final promptPtr = recPrompt.isNotEmpty
                ? recPrompt.toNativeUtf8(allocator: arena)
                : Pointer<Utf8>.fromAddress(0);
            final txtPtr = recRaw(rec, cropPtr, cw, ch, 3, promptPtr, outLen);
            if (lector != 0) {
              final stop = lastStop!(rec);
              if (txtPtr == nullptr || stop != 1) {
                throw StateError('Incomplete Lector page (stop $stop). Try a smaller region.');
              }
            }
            final text = txtPtr == nullptr
                ? ''
                : utf8.decode(
                    txtPtr.cast<Uint8>().asTypedList(max(0, outLen.value)),
                    allowMalformed: true,
                  );
            final conf = txtPtr == nullptr ? -1.0 : recMeanConf(rec);
            return (text, conf);
          };

        case HtrRecognizerKind.minicpm || HtrRecognizerKind.qwen2vl:
          final mini = resolvedKind == HtrRecognizerKind.minicpm;
          final api = mini ? 'minicpm_ocr' : 'qwen2vl_ocr';
          recInit = code
              .lookupFunction<
                Pointer<Void> Function(Pointer<Utf8>, Int),
                Pointer<Void> Function(Pointer<Utf8>, int)
              >('${api}_init');
          recFree = code.lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
            '${api}_free',
          );
          final setPrompt = code.providesSymbol('${api}_set_prompt')
              ? code.lookupFunction<
                  Int Function(Pointer<Void>, Pointer<Utf8>),
                  int Function(Pointer<Void>, Pointer<Utf8>)
                >('${api}_set_prompt')
              : null;
          final recRaw = code
              .lookupFunction<
                Pointer<Utf8> Function(Pointer<Void>, Pointer<Uint8>, Int, Int, Int, Pointer<Int>),
                Pointer<Utf8> Function(Pointer<Void>, Pointer<Uint8>, int, int, int, Pointer<Int>)
              >('${api}_recognize_raw');
          final mean = mini
              ? null
              : code.lookupFunction<Float Function(Pointer<Void>), double Function(Pointer<Void>)>(
                  '${api}_mean_confidence',
                );
          final tokens = !mini
              ? null
              : code.lookupFunction<
                  Pointer<Float> Function(Pointer<Void>, Pointer<Int>),
                  Pointer<Float> Function(Pointer<Void>, Pointer<Int>)
                >('${api}_confidences');
          final error = !mini
              ? null
              : code.lookupFunction<
                  Pointer<Utf8> Function(Pointer<Void>),
                  Pointer<Utf8> Function(Pointer<Void>)
                >('${api}_last_error');
          recognizeCrop = (arena, rec, cropPtr, cw, ch) {
            if (recPrompt.isNotEmpty &&
                (setPrompt == null ||
                    setPrompt(rec, recPrompt.toNativeUtf8(allocator: arena)) == 0)) {
              throw StateError('$api rejected the OCR prompt');
            }
            final outLen = arena<Int>();
            final txtPtr = recRaw(rec, cropPtr, cw, ch, 3, outLen);
            if (txtPtr == nullptr) {
              final reason = error?.call(rec);
              throw StateError(
                reason == null || reason == nullptr
                    ? '$api recognition failed'
                    : reason.toDartString(),
              );
            }
            // A byte-token decoder can emit isolated continuation bytes.
            // Keep the readable text and expose U+FFFD to the proofreader.
            if (outLen.value < 0) throw StateError('$api returned a negative length');
            final text = utf8.decode(
              txtPtr.cast<Uint8>().asTypedList(outLen.value),
              allowMalformed: true,
            );
            if (mean != null) return (text, mean(rec));
            final count = arena<Int>();
            final values = tokens!(rec, count);
            if (values == nullptr || count.value <= 0) return (text, -1.0);
            final total = values.asTypedList(count.value).fold<double>(0, (a, b) => a + b);
            return (text, total / count.value);
          };

        case HtrRecognizerKind.eynollah:
          recInit = code
              .lookupFunction<
                Pointer<Void> Function(Pointer<Utf8>, Int),
                Pointer<Void> Function(Pointer<Utf8>, int)
              >('eynollah_ocr_init');
          recFree = code.lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
            'eynollah_ocr_free',
          );
          final page = code
              .lookupFunction<
                Int Function(Pointer<Void>, Pointer<Uint8>, Int, Int, Int),
                int Function(Pointer<Void>, Pointer<Uint8>, int, int, int)
              >('eynollah_ocr_set_page');
          final read = code
              .lookupFunction<
                Pointer<Utf8> Function(Pointer<Void>, Pointer<Float>, Int, Pointer<Float>),
                Pointer<Utf8> Function(Pointer<Void>, Pointer<Float>, int, Pointer<Float>)
              >('eynollah_ocr_line');
          final stand = code
              .lookupFunction<
                Int Function(Pointer<Void>, Pointer<Pointer<Float>>),
                int Function(Pointer<Void>, Pointer<Pointer<Float>>)
              >('eynollah_ocr_baseline_path');
          final lastError = code
              .lookupFunction<
                Pointer<Utf8> Function(Pointer<Void>),
                Pointer<Utf8> Function(Pointer<Void>)
              >('eynollah_ocr_last_error');
          setPage = (rec, rgb, w, h) {
            if (page(rec, rgb, w, h, 3) == 0) throw StateError(lastError(rec).toDartString());
          };
          readLine = (arena, rec, line) {
            final [x0, y0, x1, y1, ...] = line.bbox;
            final outline = line.boundary.length >= 3
                ? line.boundary
                : [HtrPoint(x0, y0), HtrPoint(x1, y0), HtrPoint(x1, y1), HtrPoint(x0, y1)];
            final confidence = arena<Float>();
            final text = read(rec, _points(arena, outline), outline.length, confidence);
            if (text == nullptr) throw StateError(lastError(rec).toDartString());
            final path = arena<Pointer<Float>>();
            final n = line.baseline.isEmpty ? stand(rec, path) : 0;
            return line.withReading(
              text: text.toDartString(),
              confidence: confidence.value,
              baseline: n < 2
                  ? null
                  : [
                      for (var i = 0; i < n; i++)
                        HtrPoint(path.value[2 * i], path.value[2 * i + 1]),
                    ],
            );
          };

        case HtrRecognizerKind.tesseract:
          recInit = code
              .lookupFunction<
                Pointer<Void> Function(Pointer<Utf8>, Int),
                Pointer<Void> Function(Pointer<Utf8>, int)
              >('tesseract_lstm_init');
          recFree = code.lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
            'tesseract_lstm_free',
          );
          final recGray = code
              .lookupFunction<
                Pointer<Utf8> Function(Pointer<Void>, Pointer<Uint8>, Int, Int, Pointer<Int>),
                Pointer<Utf8> Function(Pointer<Void>, Pointer<Uint8>, int, int, Pointer<Int>)
              >('tesseract_lstm_recognize');
          final recMeanConf = code
              .lookupFunction<Float Function(Pointer<Void>), double Function(Pointer<Void>)>(
                'tesseract_lstm_mean_confidence',
              );
          recognizeCrop = (arena, rec, cropPtr, cw, ch) {
            final nPix = cw * ch;
            final rgbView = cropPtr.asTypedList(nPix * 3);
            final grayPtr = arena<Uint8>(nPix);
            final grayView = grayPtr.asTypedList(nPix);
            for (var i = 0; i < nPix; i++) {
              final r = rgbView[i * 3];
              final g = rgbView[i * 3 + 1];
              final b = rgbView[i * 3 + 2];
              grayView[i] = (r * 77 + g * 150 + b * 29) >> 8;
            }
            final outLen = arena<Int>()..value = 0;
            final txtPtr = recGray(rec, grayPtr, cw, ch, outLen);
            final text = txtPtr == nullptr
                ? ''
                : utf8.decode(
                    txtPtr.cast<Uint8>().asTypedList(max(0, outLen.value)),
                    allowMalformed: true,
                  );
            final conf = txtPtr == nullptr ? -1.0 : recMeanConf(rec);
            return (text, conf);
          };
      }
    } on ArgumentError catch (e) {
      handshake.send(['Library $library does not export ${resolvedKind.name} symbols: $e']);
      return;
    }

    final stbiLoad = code
        .lookupFunction<
          Pointer<Uint8> Function(
            Pointer<Uint8>,
            Int,
            Pointer<Int>,
            Pointer<Int>,
            Pointer<Int>,
            Int,
          ),
          Pointer<Uint8> Function(
            Pointer<Uint8>,
            int,
            Pointer<Int>,
            Pointer<Int>,
            Pointer<Int>,
            int,
          )
        >('stbi_load_from_memory');
    final stbiFree = code
        .lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
          'stbi_image_free',
        );

    // Straightens lines for models that Kraken trained.
    final kraken =
        code.providesSymbol('crispembed_line_image') && isKrakenRecognizer(_head(recModel));
    final lineImage = !kraken
        ? null
        : code.lookupFunction<
            Pointer<Uint8> Function(
              Pointer<Uint8>,
              Int,
              Int,
              Int,
              Pointer<Float>,
              Int,
              Pointer<Float>,
              Int,
              Pointer<Int>,
              Pointer<Int>,
            ),
            Pointer<Uint8> Function(
              Pointer<Uint8>,
              int,
              int,
              int,
              Pointer<Float>,
              int,
              Pointer<Float>,
              int,
              Pointer<Int>,
              Pointer<Int>,
            )
          >('crispembed_line_image');
    final lineImageFree = !kraken
        ? null
        : code.lookupFunction<Void Function(Pointer<Uint8>), void Function(Pointer<Uint8>)>(
            'crispembed_line_image_free',
          );

    Pointer<Void> seg = nullptr;
    Pointer<Void> rec = nullptr;
    bool openModels() {
      return using((arena) {
        if (segInit != null) {
          seg = segInit(segModel.toNativeUtf8(allocator: arena), threads);
          if (seg == nullptr) return false;
        }
        rec = recInit(recModel.toNativeUtf8(allocator: arena), threads);
        if (rec != nullptr) {
          lector = lectorSize?.call(rec) ?? 0;
          if (!acceptsLectorProfile(resolvedKind, lector, recPrompt)) {
            recFree(rec);
            rec = nullptr;
          }
        }
        if (rec != nullptr && layout != null && !layout.open(arena)) {
          recFree(rec);
          rec = nullptr;
        }
        if (rec == nullptr) {
          if (seg != nullptr && segFree != null) {
            segFree(seg);
            seg = nullptr;
          }
          return false;
        }
        return true;
      });
    }

    void closeModels() {
      layout?.close();
      if (rec != nullptr) {
        recFree(rec);
        rec = nullptr;
      }
      if (seg != nullptr && segFree != null) {
        segFree(seg);
        seg = nullptr;
      }
    }

    List<HtrLine> recognizeLineList(
      Pointer<Uint8> rgb,
      int w,
      int h,
      List<HtrLine> targets,
      HtrCropMode cropMode,
    ) {
      final pagePixels = rgb.asTypedList(w * h * 3);
      final out = <HtrLine>[];
      if (targets.isNotEmpty) setPage?.call(rec, rgb, w, h);
      for (final parsed in targets) {
        if (parsed.bbox.length < 4) {
          out.add(parsed);
          continue;
        }
        const pad = 4;
        final x0 = max(0, parsed.bbox[0].floor() - pad);
        final y0 = max(0, parsed.bbox[1].floor() - pad);
        final x1 = min(w, parsed.bbox[2].ceil() + pad);
        final y1 = min(h, parsed.bbox[3].ceil() + pad);
        final cw = x1 - x0;
        final ch = y1 - y0;
        if (cw <= 1 || ch <= 1) {
          out.add(parsed);
          continue;
        }

        if (readLine != null) {
          out.add(using((arena) => readLine!(arena, rec, parsed)));
          continue;
        }
        if (cropMode == HtrCropMode.baseline && lineImage != null) {
          final straight = using((arena) {
            final cw = arena<Int>(), ch = arena<Int>();
            final image = lineImage(
              rgb,
              w,
              h,
              3,
              _points(arena, parsed.baseline),
              parsed.baseline.length,
              _points(arena, parsed.boundary),
              parsed.boundary.length,
              cw,
              ch,
            );
            if (image == nullptr) return null;
            try {
              return recognizeCrop(arena, rec, image, cw.value, ch.value);
            } finally {
              lineImageFree!(image);
            }
          });
          if (straight != null) {
            out.add(parsed.withReading(text: straight.$1, confidence: straight.$2));
            continue;
          }
        }

        // Release each crop before allocating the next. Overlapping lines on
        // large scans otherwise retain several pages' worth of native pixels.
        using((arena) {
          final cropPtr = arena<Uint8>(cw * ch * 3);
          final cropView = cropPtr.asTypedList(cw * ch * 3);
          final useMask = cropMode == HtrCropMode.polygonMask && parsed.boundary.length >= 3;
          if (!useMask) {
            for (var cy = 0; cy < ch; cy++) {
              final srcRow = ((y0 + cy) * w + x0) * 3;
              final dstRow = cy * cw * 3;
              cropView.setRange(dstRow, dstRow + cw * 3, pagePixels, srcRow);
            }
          } else {
            cropView.fillRange(0, cw * ch * 3, 255);
            for (var cy = 0; cy < ch; cy++) {
              final py = y0 + cy + 0.5;
              for (var cx = 0; cx < cw; cx++) {
                if (_pointInPolygon(x0 + cx + 0.5, py, parsed.boundary)) {
                  final si = ((y0 + cy) * w + (x0 + cx)) * 3;
                  final di = (cy * cw + cx) * 3;
                  cropView[di] = pagePixels[si];
                  cropView[di + 1] = pagePixels[si + 1];
                  cropView[di + 2] = pagePixels[si + 2];
                }
              }
            }
          }

          final (text, conf) = recognizeCrop(arena, rec, cropPtr, cw, ch);
          out.add(parsed.withReading(text: text, confidence: conf));
        });
      }
      return out;
    }

    final missingGates = missingOcrGates(resolvedKind, Platform.environment, model: recModel);
    final gateHint = missingGates.isEmpty
        ? ''
        : ' Restart with ${missingGates.map((gate) => '$gate=1').join(' ')}.';
    final unreadable =
        'The library cannot read the HTR models ($segModel, $recModel, $layoutModel)$gateHint';
    if (!openModels()) {
      handshake.send([unreadable]);
      return;
    }

    Timer? rest;
    final commands = ReceivePort();
    handshake.send(commands.sendPort);
    SendPort? closeAck;
    final segName = _basename(segModel);
    final recName = _basename(recModel);

    try {
      await for (final message in commands) {
        if (message == null) break;
        if (message is SendPort) {
          closeAck = message;
          break;
        }
        rest?.cancel();
        final (request, SendPort reply) = message as (Object, SendPort);
        try {
          if (rec == nullptr || (segInit != null && seg == nullptr)) {
            if (!openModels()) {
              reply.send([unreadable]);
              continue;
            }
          }

          if (request case (
            'page',
            final TransferableTypedData tdata,
            final double blThresh,
            final double regThresh,
            final int cropMode,
          )) {
            final fullPageVlm = (seg == nullptr || segment == null) && resolvedKind.isFullPageVlm;
            if (!fullPageVlm && (seg == nullptr || segment == null)) {
              reply.send(['No segmenter model configured for full-page transcription']);
              continue;
            }
            final encoded = tdata.materialize().asUint8List();
            final result = using<Object>((arena) {
              final inBuf = arena<Uint8>(encoded.length);
              inBuf.asTypedList(encoded.length).setAll(0, encoded);
              final pw = arena<Int>();
              final ph = arena<Int>();
              final pch = arena<Int>();
              final rgb = stbiLoad(inBuf, encoded.length, pw, ph, pch, 3);
              if (rgb == nullptr || pw.value <= 0 || ph.value <= 0) {
                return ['Cannot decode folio image bytes'];
              }
              try {
                final w = pw.value;
                final h = ph.value;
                if (fullPageVlm) {
                  final (text, conf) = recognizeCrop(arena, rec, rgb, w, h);
                  return jsonEncode(
                    HtrPageResult(
                      width: w,
                      height: h,
                      regions: layout?.detect(arena, encoded, regThresh) ?? const [],
                      lines: [
                        HtrLine(
                          id: 'page',
                          type: 'page',
                          regionId: 'page',
                          column: 0,
                          baseline: const [],
                          boundary: const [],
                          bbox: [0, 0, w.toDouble(), h.toDouble()],
                          score: 1.0,
                          text: text,
                          confidence: conf,
                        ),
                      ],
                      segmenter: _basename(layoutModel),
                      recognizer: recName,
                    ).toJson(),
                  );
                }
                final segPtr = segment!(seg, rgb, w, h, blThresh, regThresh);
                if (segPtr == nullptr) {
                  final errPtr = segLastError!(seg);
                  final errMsg = errPtr == nullptr ? 'segmentation failed' : errPtr.toDartString();
                  return ['Line segmentation failed: $errMsg'];
                }
                final segJson = jsonDecode(segPtr.toDartString()) as Map<String, Object?>;
                final regions = [
                  for (final r in (segJson['regions'] as List<Object?>? ?? const []))
                    HtrRegion.fromJson(r as Map<String, Object?>),
                ];
                final parsedLines = [
                  for (final rawLine
                      in (segJson['lines'] as List<Object?>? ?? const [])
                          .cast<Map<String, Object?>>())
                    HtrLine.fromJson(rawLine),
                ];
                final lines = recognizeLineList(
                  rgb,
                  w,
                  h,
                  parsedLines,
                  HtrCropMode.values[cropMode],
                );
                return jsonEncode(
                  HtrPageResult(
                    width: w,
                    height: h,
                    regions: regions,
                    lines: lines,
                    segmenter: segName,
                    recognizer: recName,
                  ).toJson(),
                );
              } finally {
                stbiFree(rgb.cast<Void>());
              }
            });
            reply.send(result);
          } else if (request case (
            'lines',
            final TransferableTypedData tdata,
            final String linesJson,
            final int cropMode,
          )) {
            final encoded = tdata.materialize().asUint8List();
            final targets = [
              for (final item in (jsonDecode(linesJson) as List<Object?>))
                HtrLine.fromJson(item as Map<String, Object?>),
            ];
            final result = using<Object>((arena) {
              final inBuf = arena<Uint8>(encoded.length);
              inBuf.asTypedList(encoded.length).setAll(0, encoded);
              final pw = arena<Int>();
              final ph = arena<Int>();
              final pch = arena<Int>();
              final rgb = stbiLoad(inBuf, encoded.length, pw, ph, pch, 3);
              if (rgb == nullptr || pw.value <= 0 || ph.value <= 0) {
                return ['Cannot decode folio image bytes'];
              }
              try {
                final w = pw.value;
                final h = ph.value;
                final updated = recognizeLineList(rgb, w, h, targets, HtrCropMode.values[cropMode]);
                return jsonEncode([for (final l in updated) l.toJson()]);
              } finally {
                stbiFree(rgb.cast<Void>());
              }
            });
            reply.send(result);
          } else {
            reply.send(['Unknown HTR worker request']);
          }
        } on Object catch (e) {
          reply.send(['$e']);
        } finally {
          rest = Timer(idle, closeModels);
        }
      }
    } finally {
      rest?.cancel();
      commands.close();
      closeModels();
      closeAck?.send(true);
    }
  }
}

/// Heron can report the same box more than once. Keep the highest score
/// within a class while retaining the original order and IDs of survivors.
/// Nested regions and conflicting classes remain available for review.
List<HtrRegion> _distinctLayoutRegions(List<HtrRegion> candidates) {
  bool duplicate(HtrRegion a, HtrRegion b) {
    if (a.type != b.type) return false;
    final x = a.bbox, y = b.bbox;
    final width = min(x[2], y[2]) - max(x[0], y[0]);
    final height = min(x[3], y[3]) - max(x[1], y[1]);
    if (width <= 0 || height <= 0) return false;
    final overlap = width * height;
    double area(List<double> box) => (box[2] - box[0]) * (box[3] - box[1]);
    return overlap >= .85 * (area(x) + area(y) - overlap);
  }

  final ranked = candidates.indexed.toList()
    ..sort((a, b) {
      final byScore = b.$2.score.compareTo(a.$2.score);
      return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
    });
  final kept = <HtrRegion>{};
  for (final (_, candidate) in ranked) {
    final box = candidate.bbox;
    if (!candidate.score.isFinite ||
        box.any((v) => !v.isFinite) ||
        box[2] <= box[0] ||
        box[3] <= box[1]) {
      continue;
    }
    if (!kept.any((r) => duplicate(candidate, r))) kept.add(candidate);
  }
  return candidates.where(kept.contains).toList();
}

final class _LayoutRegion extends Struct {
  @Float()
  external double x1, y1, x2, y2, score;
  @Int()
  external int label;
  external Pointer<Utf8> name;
}

class _NativeLayout {
  _NativeLayout(this.code, this.model, this.threads);

  final DynamicLibrary code;
  final String model;
  final int threads;
  Pointer<Void> context = nullptr;
  late final _init = code
      .lookupFunction<
        Pointer<Void> Function(Pointer<Utf8>, Int),
        Pointer<Void> Function(Pointer<Utf8>, int)
      >('crispembed_layout_init');
  late final _free = code
      .lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
        'crispembed_layout_free',
      );
  late final _detect = code
      .lookupFunction<
        Pointer<_LayoutRegion> Function(Pointer<Void>, Pointer<Utf8>, Float, Pointer<Int>),
        Pointer<_LayoutRegion> Function(Pointer<Void>, Pointer<Utf8>, double, Pointer<Int>)
      >('crispembed_layout_detect');

  bool open(Arena arena) {
    context = _init(model.toNativeUtf8(allocator: arena), threads);
    return context != nullptr;
  }

  void close() {
    if (context != nullptr) _free(context);
    context = nullptr;
  }

  List<HtrRegion> detect(Arena arena, Uint8List image, double threshold) {
    // The ABI takes a filename. Keep the temporary scan private and short-lived.
    final dir = Directory.systemTemp.createTempSync('folio-layout-');
    try {
      final file = File('${dir.path}/page')..writeAsBytesSync(image);
      final count = arena<Int>();
      final ptr = _detect(context, file.path.toNativeUtf8(allocator: arena), threshold, count);
      if (ptr == nullptr) return const [];
      final candidates = List.generate(count.value, (i) {
        final r = ptr[i];
        return HtrRegion(
          id: 'layout-$i',
          type: r.name == nullptr ? '${r.label}' : r.name.toDartString(),
          bbox: [r.x1, r.y1, r.x2, r.y2],
          polygon: const [],
          score: r.score,
        );
      });
      return _distinctLayoutRegions(candidates);
    } finally {
      dir.deleteSync(recursive: true);
    }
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

final class _WordRead extends Struct {
  @Uint32()
  external int inputOffset;
  @Uint32()
  external int inputLength;
  @Uint32()
  external int outputOffset;
  @Uint32()
  external int outputLength;
  @Float()
  external double certainty;
  @Uint32()
  external int readingOffset;
  @Uint32()
  external int readingCount;
}

final class _WordsRead extends Struct {
  external _Marked marked;
  external Pointer<_WordRead> words;
  @Size()
  external int count;
  external Pointer<Uint8> readings;
  @Size()
  external int readingsLength;
}

/// Adds vowel points to Hebrew or vowel signs to Arabic with `libcrispembed`,
/// which leaves the letters and the marks that are there as they are.
class NativeMarker {
  NativeMarker(this.library, this.model, {this.threads = 1});

  /// Whether [library] is new enough. Otherwise [markTexts] does the same.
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
  /// its letters together, as the model sees it. Up to [workers] isolates each
  /// open the model and take a part of the texts.
  Future<List<List<Reading>>> mark(List<String> texts, {int workers = 1}) async {
    final (library, model, threads) = (this.library, this.model, this.threads);
    final count = _workersFor(texts, workers);
    final parts = await Future.wait([
      for (var i = 0; i < count; i++)
        () {
          final own = [for (var t = i; t < texts.length; t += count) texts[t]];
          return Isolate.run(() => _mark(library, model, threads, own));
        }(),
    ]);
    return [for (var t = 0; t < texts.length; t++) parts[t % count][t ~/ count]];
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
    const greekSpellingFlag = 2; // CRISPEMBED_DIACRITIZER_GREEK_SPELLING
    final open = code
        .lookupFunction<
          Pointer<Void> Function(Pointer<Utf8>, Int, Pointer<Utf8>, Size),
          Pointer<Void> Function(Pointer<Utf8>, int, Pointer<Utf8>, int)
        >('crispembed_diacritizer_open');
    final languageOf = code.providesSymbol('crispembed_diacritizer_language')
        ? code.lookupFunction<
            Pointer<Utf8> Function(Pointer<Void>),
            Pointer<Utf8> Function(Pointer<Void>)
          >('crispembed_diacritizer_language')
        : null;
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
    // Later than the rest. Without it there are no other readings.
    final several = code.providesSymbol('crispembed_diacritizer_read_words');
    final readWords = !several
        ? null
        : code.lookupFunction<
            Int Function(
              Pointer<Void>,
              Pointer<Utf8>,
              Size,
              Uint32,
              Float,
              Uint32,
              Pointer<_WordsRead>,
            ),
            int Function(Pointer<Void>, Pointer<Utf8>, int, int, double, int, Pointer<_WordsRead>)
          >('crispembed_diacritizer_read_words');
    final freeWords = !several
        ? null
        : code.lookupFunction<
            Void Function(Pointer<_WordsRead>),
            void Function(Pointer<_WordsRead>)
          >('crispembed_diacritizer_words_free');
    const room = 512;
    final reason = arena<Uint8>(room);
    final session = open(model.toNativeUtf8(allocator: arena), threads, reason.cast(), room);
    if (session == nullptr) {
      throw FormatException('Cannot read the model $model: ${reason.cast<Utf8>().toDartString()}');
    }
    try {
      final langPtr = languageOf?.call(session);
      final lang = langPtr != null && langPtr != nullptr ? langPtr.toDartString() : '';
      var flags = lang == 'grc' ? greekSpellingFlag : 0;
      return [
        for (final text in texts)
          using((arena) {
            final given = text.toNativeUtf8(allocator: arena), result = arena<_Marked>();
            if (readWords != null) {
              final read = arena<_WordsRead>();
              try {
                // The share of a whole word may be small where each letter is likely.
                if (readWords(session, given, given.length, flags, 1, 2, read) != 0) {
                  throw const FormatException('The library could not mark this passage');
                }
                return _readings(read.ref.marked, read.ref);
              } finally {
                freeWords!(read);
              }
            }
            try {
              var status = restore(session, given, given.length, flags, result);
              if (status == 1 && flags != 0) {
                // Older libcrispembed without CRISPEMBED_DIACRITIZER_GREEK_SPELLING.
                flags = 0;
                status = restore(session, given, given.length, 0, result);
              }
              if (status != 0) {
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

  static List<Reading> _readings(_Marked result, [_WordsRead? read]) {
    final text = result.text.toDartString(length: result.length);
    var letter = 0, bytes = 0, at = 0, word = 0;
    return [
      for (final m in wordPattern.allMatches(text))
        () {
          bytes += utf8.encode(text.substring(at, m.end)).length;
          at = m.end;
          final marked = utf8.encode(m[0]!), start = bytes - marked.length;
          var share = 1.0, weakest = 1.0;
          final scores = <double>[];
          for (; letter < result.count; letter++) {
            final l = (result.letters + letter).ref;
            if (l.outputOffset >= bytes) break;
            scores.add(l.probability);
            share *= l.probability;
            weakest = min(weakest, l.probability);
          }
          // The library knows words without apostrophes, so that there may be more.
          final others = <String>[];
          for (; read != null && word < read.count; word++) {
            final w = (read.words + word).ref, from = w.outputOffset - start;
            if (w.outputOffset >= bytes) break;
            if (from < 0 || share >= sureShare) continue;
            var next = read.readings + w.readingOffset;
            for (var i = 0; i < w.readingCount; i++) {
              final other = next.cast<Utf8>();
              others.add(
                utf8.decode([
                  ...marked.take(from),
                  ...next.asTypedList(other.length),
                  ...marked.skip(from + w.outputLength),
                ]),
              );
              next += other.length + 1;
            }
          }
          return Reading(
            m[0]!,
            share,
            weakest: weakest,
            letterScores: scores,
            others: others.take(2).toList(),
          );
        }(),
    ];
  }
}
