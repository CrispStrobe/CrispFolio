import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show lector2bV1Prompt, lector4bV2Prompt;
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/native.dart';
import 'package:http/http.dart' as http;

import 'build.dart';
import 'storage.dart';

VerseScanner? get arabicVerseScanner => arudExecutable == null ? null : scanArud;

/// Downloads and builds a pack beside the app, so that it stays responsive.
Future<Download> downloadPack(
  String id,
  void Function(int bytes) onBytes, {
  CancellationToken? cancel,
}) => _runIsolate<Download, int>(
  _downloadEntry,
  id,
  onProgress: onBytes,
  cancel: cancel,
  cooperative: true,
);

/// Links the words of a translation to its source and gives the new pack.
Future<Uint8List> linkWords(
  LinkJob job,
  void Function(double done) onProgress, {
  CancellationToken? cancel,
}) => _runIsolate<Uint8List, double>(_linkEntry, job, onProgress: onProgress, cancel: cancel);

Future<Uint8List> addTo(TextJob job, {CancellationToken? cancel}) =>
    _runIsolate<Uint8List, Never>(_addEntry, job, cancel: cancel);

ModelStore openModels(Storage storage) => _FolderModels(storage.folder!);

class _FolderModels implements ModelStore {
  _FolderModels(this._folder);

  final String _folder;
  late final _library = FolderLibrary(Directory(_folder));

  @override
  bool canHold(LocalModel model) =>
      FolderLibrary.canRun(model) && (model.native == null || !_onPhone);

  static final _onPhone = Platform.isAndroid || Platform.isIOS;

  @override
  Future<Set<String>> installed() async => _library.installedModels;

  @override
  Future<void> get(
    LocalModel model,
    void Function(double done) onProgress, {
    CancellationToken? cancel,
  }) => _runIsolate<void, double>(
    _getModelEntry,
    (_folder, model.id),
    onProgress: onProgress,
    cancel: cancel,
    cooperative: true,
  );

  @override
  Future<void> remove(String id) async {
    final file = _library.modelFile(id);
    if (file.existsSync()) await file.delete();
  }

  @override
  Future<Json> predictPassage(CrispNlpModel model, String text, CancellationToken cancel) =>
      predictCrispNlp(model, _library.modelFile(model.id), text, cancel: cancel);

  @override
  bool get linksFast => matchingLibrary != null;

  @override
  bool get supportsLocalOcr {
    final lib = nativeLibrary('crispembed');
    return lib != null && NativeHtrEngine.isIn(lib);
  }

  @override
  Future<HtrPageResult> ocrImage(
    Uint8List imageBytes, {
    required String recognizerPath,
    String segmenterPath = '',
    HtrRecognizerKind kind = HtrRecognizerKind.auto,
    List<HtrLine>? lines,
  }) async {
    final lib = nativeLibrary('crispembed');
    if (lib == null) {
      throw UserError('Native CrispEmbed library is not installed on this device.');
    }
    if (recognizerPath.trim().isEmpty) {
      throw UserError('Configure a CrispEmbed recognizer GGUF model path in Settings first.');
    }
    final resolvedKind = NativeHtrEngine.resolveKind(kind, recognizerPath.trim());
    final prompt = switch (resolvedKind) {
      HtrRecognizerKind.lighton4b => lector4bV2Prompt,
      HtrRecognizerKind.lector2b => lector2bV1Prompt,
      _ => '',
    };
    final threads = (Platform.numberOfProcessors ~/ 2).clamp(1, 8);
    final engine = NativeHtrEngine(
      lib,
      segmenterModel: segmenterPath.trim(),
      recognizerModel: recognizerPath.trim(),
      recognizerKind: resolvedKind,
      recognizerPrompt: prompt,
      threads: threads,
    );
    try {
      if (lines != null && lines.isNotEmpty) {
        final recognized = await engine.recognizeLines(imageBytes, lines);
        return HtrPageResult(
          width: 0,
          height: 0,
          regions: const [],
          lines: recognized,
          recognizer: engine.recognizerName,
        );
      }
      if (segmenterPath.trim().isEmpty && !resolvedKind.isFullPageVlm) {
        throw UserError(
          'Full-page on-device OCR needs a Kraken BLLA segmenter GGUF path in Settings, '
          'a folio scan with pre-segmented line boxes, or a full-page VLM (Lector-4B-v2, '
          'Lector-2B-v1, LightOnOCR-3-4B, or Qari-OCR).',
        );
      }
      return await engine.transcribeImage(imageBytes);
    } finally {
      await engine.close();
    }
  }

  /// Each worker of the engine in Dart holds the model in memory once.
  @override
  Future<Encoder> openEncoder(String id) async {
    final path = _library.modelFile(id).path, half = Platform.numberOfProcessors ~/ 2;
    if (nativeLibrary('crispembed') case final library?) {
      return NativeEncoder(library, path, threads: half.clamp(1, 8));
    }
    return IsolateEncoder(path, workers: half.clamp(1, _onPhone ? 2 : 4));
  }

  @override
  Future<Uint8List> analyse(
    Uint8List text,
    AnalysisModel model,
    void Function(double done) onProgress, {
    CancellationToken? cancel,
  }) => analyseText(
    text,
    _library.modelFile(model.id).path,
    model.credit,
    workers: model.workers(
      (Platform.numberOfProcessors ~/ 2).clamp(1, _onPhone ? 3 : 8),
      phone: _onPhone,
    ),
    onlyNames: model.names,
    onProgress: onProgress,
    cancel: cancel,
  );

  @override
  Future<List<List<Reading>>> mark(MarkModel model, List<String> texts) =>
      _library.mark(model, texts, workers: _onPhone ? 2 : Platform.numberOfProcessors ~/ 2);

  @override
  Future<SentencePieces?> pieces(LinkJob job) => _pieces(job);

  // Apart, so that the isolate gets nothing but the job.
  static Future<SentencePieces?> _pieces(LinkJob job) => Isolate.run(() => piecesNow(job));

  @override
  Future<Uint8List> link(
    LinkJob job,
    WordLinkModel model,
    void Function(double done) onProgress, {
    CancellationToken? cancel,
  }) {
    final threads = (Platform.numberOfProcessors ~/ 2).clamp(1, 8);
    // Each worker of the engine in Dart holds the model in memory once.
    final workers = _onPhone ? 1 : threads.clamp(1, 4);
    return _runIsolate<Uint8List, double>(
      _linkBetterEntry,
      (job, model, _library.modelFile(model.id).path, workers, threads),
      onProgress: onProgress,
      cancel: cancel,
      cooperative: true,
    );
  }

  /// Phones have too little memory to unpack the large model.
  @override
  Future<Translator> open(String id) async {
    final file = _library.modelFile(id);
    final kind = allModels.firstWhere((m) => m.id == id).native;
    if (kind != null) {
      return NativeTranslator(nativeLibrary('crispasr')!, file.path, kind: kind);
    }
    return IsolateTranslator(file.path, fast: file.lengthSync() < 150000000);
  }
}

/// Runs [entry] in a fresh isolate and supports cancellation via [cancel].
///
/// When [cooperative] is true, the isolate registers a cancel port and unwinds
/// cleanly (closing HTTP sockets, keeping resumable `.part` files, and killing
/// any child worker isolates), with a short fallback kill timer if it stalls.
/// Otherwise the isolate is killed immediately on cancel.
Future<T> _runIsolate<T, P>(
  void Function((SendPort, Object?)) entry,
  Object? arg, {
  void Function(P)? onProgress,
  CancellationToken? cancel,
  bool cooperative = false,
}) async {
  cancel?.throwIfCancelled();
  final port = ReceivePort();
  final errorPort = ReceivePort();
  final exitPort = ReceivePort();
  final done = Completer<T>();
  Isolate? isolate;
  SendPort? cancelPort;
  Timer? killTimer;
  var cancelRequested = false;

  void finishError(Object error) {
    if (!done.isCompleted) done.completeError(error);
  }

  void triggerCancel() {
    cancelRequested = true;
    if (!cooperative) {
      isolate?.kill(priority: Isolate.immediate);
      finishError(const CancelledException());
      return;
    }
    cancelPort?.send(null);
    killTimer ??= Timer(const Duration(seconds: 2), () {
      isolate?.kill(priority: Isolate.immediate);
      finishError(const CancelledException());
    });
  }

  final detach = cancel?.onCancel(triggerCancel);

  final sub = port.listen((Object? msg) {
    if (msg is! (String, Object?)) return;
    final (tag, payload) = msg;
    switch (tag) {
      case 'cancelPort':
        cancelPort = payload! as SendPort;
        if (cancelRequested) cancelPort!.send(null);
      case 'progress':
        if (!cancelRequested) onProgress?.call(payload as P);
      case 'done':
        if (!done.isCompleted) done.complete(payload as T);
      case 'cancelled':
        finishError(const CancelledException());
      case 'userError':
        finishError(UserError(payload! as String));
      case 'formatError':
        finishError(FormatException(payload! as String));
      case 'error':
        finishError(StateError(payload! as String));
    }
  });

  final errSub = errorPort.listen((Object? err) {
    final message = err is List && err.isNotEmpty ? '${err.first}' : '$err';
    finishError(StateError(message));
  });

  final exitSub = exitPort.listen((_) {
    if (!done.isCompleted) {
      finishError(
        cancelRequested
            ? const CancelledException()
            : StateError('Background worker exited unexpectedly'),
      );
    }
  });

  try {
    isolate = await Isolate.spawn(
      entry,
      (port.sendPort, arg),
      onError: errorPort.sendPort,
      onExit: exitPort.sendPort,
    );
    if (cancelRequested) {
      triggerCancel();
    }
    return await done.future;
  } finally {
    detach?.call();
    killTimer?.cancel();
    await sub.cancel();
    await errSub.cancel();
    await exitSub.cancel();
    port.close();
    errorPort.close();
    exitPort.close();
  }
}

Future<void> _cooperativeBody<T>(
  SendPort reply,
  Future<T> Function(CancellationToken cancel, void Function(Object?) progress) run,
) async {
  final cancel = CancellationToken();
  final cancelPort = ReceivePort();
  cancelPort.listen((_) => cancel.cancel());
  reply.send(('cancelPort', cancelPort.sendPort));
  try {
    final result = await run(cancel, (p) => reply.send(('progress', p)));
    reply.send(('done', result));
  } on CancelledException {
    reply.send(('cancelled', null));
  } on UserError catch (e) {
    reply.send(('userError', e.message));
  } on FormatException catch (e) {
    reply.send(('formatError', e.message));
  } on Object catch (e) {
    reply.send(('error', '$e'));
  } finally {
    cancelPort.close();
  }
}

Future<void> _downloadEntry((SendPort, Object?) args) {
  final (reply, raw) = args;
  return _cooperativeBody<Download>(
    reply,
    (cancel, progress) => buildFromCatalogue(raw! as String, progress, cancel: cancel),
  );
}

Future<void> _getModelEntry((SendPort, Object?) args) {
  final (reply, raw) = args;
  final (folder, id) = raw! as (String, String);
  return _cooperativeBody<void>(reply, (cancel, progress) async {
    final client = http.Client();
    var told = 0.0;
    try {
      await FolderLibrary(Directory(folder)).getModel(
        allModels.firstWhere((m) => m.id == id),
        client,
        onProgress: (done) {
          if (done - told > 0.005) progress(told = done);
        },
        cancel: cancel,
      );
    } finally {
      client.close();
    }
  });
}

void _linkEntry((SendPort, Object?) args) {
  final (reply, raw) = args;
  final job = raw! as LinkJob;
  try {
    final links = startLinking(job);
    var told = 0.0;
    for (final done in links.run()) {
      if (done - told < 0.01) continue;
      reply.send(('progress', told = done));
    }
    reply.send(('done', links.pack));
  } on UserError catch (e) {
    reply.send(('userError', e.message));
  } on FormatException catch (e) {
    reply.send(('formatError', e.message));
  } on Object catch (e) {
    reply.send(('error', '$e'));
  }
}

void _addEntry((SendPort, Object?) args) {
  final (reply, raw) = args;
  try {
    reply.send(('done', addNow(raw! as TextJob)));
  } on UserError catch (e) {
    reply.send(('userError', e.message));
  } on FormatException catch (e) {
    reply.send(('formatError', e.message));
  } on Object catch (e) {
    reply.send(('error', '$e'));
  }
}

Future<void> _linkBetterEntry((SendPort, Object?) args) {
  final (reply, raw) = args;
  final (job, model, path, workers, threads) = raw! as (LinkJob, WordLinkModel, String, int, int);
  return _cooperativeBody<Uint8List>(reply, (cancel, progress) async {
    final links = startLinking(job)..useNumbers = false;
    var told = 0.0;
    void tell(double done) {
      if (done - told >= 0.005) progress(told = done);
    }

    for (final done in links.learn()) {
      cancel.throwIfCancelled();
      tell(done * learningShare);
    }
    cancel.throwIfCancelled();
    final pairs = links.sentences, judged = <Float32List>[];
    final native = switch (matchingLibrary) {
      null => null,
      final library => NativeMatcher(library, path, threads: threads, matching: model.matching),
    };
    try {
      final answers =
          native?.judge(pairs) ??
          matchWords(path, pairs, workers: workers, matching: model.matching);
      await for (final j in cancel.bind(answers)) {
        judged.add(j);
        tell(learningShare + (1 - learningShare) * judged.length / pairs.length);
      }
    } finally {
      await native?.close();
    }
    cancel.throwIfCancelled();
    links.finish(model, judged);
    return links.pack;
  });
}
