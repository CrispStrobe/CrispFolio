import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/native.dart';
import 'package:http/http.dart' as http;

import 'build.dart';
import 'storage.dart';

/// Downloads and builds a pack beside the app, so that it stays responsive.
Future<Download> downloadPack(String id, void Function(int bytes) onBytes) async {
  final port = ReceivePort()..listen((bytes) => onBytes(bytes as int));
  try {
    return await _inIsolate(id, port.sendPort);
  } finally {
    port.close();
  }
}

Future<Download> _inIsolate(String id, SendPort progress) =>
    Isolate.run(() => buildFromCatalogue(id, progress.send));

/// Links the words of a translation to its source and gives the new pack.
Future<Uint8List> linkWords(LinkJob job, void Function(double done) onProgress) async {
  final port = ReceivePort()..listen((done) => onProgress(done as double));
  try {
    return await _linkInIsolate(job, port.sendPort);
  } finally {
    port.close();
  }
}

Future<Uint8List> _linkInIsolate(LinkJob job, SendPort progress) => Isolate.run(() {
  final links = startLinking(job);
  var told = 0.0;
  for (final done in links.run()) {
    if (done - told < 0.01) continue;
    progress.send(told = done);
  }
  return links.pack;
});

Future<Uint8List> addTo(TextJob job) => Isolate.run(() => addNow(job));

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
  Future<void> get(LocalModel model, void Function(double done) onProgress) async {
    final port = ReceivePort()..listen((done) => onProgress(done as double));
    try {
      await _getInIsolate(_folder, model.id, port.sendPort);
    } finally {
      port.close();
    }
  }

  static Future<void> _getInIsolate(String folder, String id, SendPort progress) =>
      Isolate.run(() async {
        final client = http.Client();
        var told = 0.0;
        try {
          await FolderLibrary(Directory(folder)).getModel(
            allModels.firstWhere((m) => m.id == id),
            client,
            onProgress: (done) {
              if (done - told > 0.005) progress.send(told = done);
            },
          );
        } finally {
          client.close();
        }
      });

  @override
  Future<void> remove(String id) async {
    final file = _library.modelFile(id);
    if (file.existsSync()) await file.delete();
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
    void Function(double done) onProgress,
  ) => analyseText(
    text,
    _library.modelFile(model.id).path,
    model.credit,
    workers: model.workers(
      (Platform.numberOfProcessors ~/ 2).clamp(1, _onPhone ? 3 : 8),
      phone: _onPhone,
    ),
    onlyNames: model.names,
    onProgress: onProgress,
  );

  @override
  Future<List<List<Reading>>> mark(MarkModel model, List<String> texts) =>
      _library.mark(model, texts, workers: _onPhone ? 2 : Platform.numberOfProcessors ~/ 2);

  @override
  Future<Uint8List> link(
    LinkJob job,
    WordLinkModel model,
    void Function(double done) onProgress,
  ) async {
    final port = ReceivePort()..listen((done) => onProgress(done as double));
    // Each worker holds the model in memory once.
    final workers = _onPhone ? 1 : (Platform.numberOfProcessors ~/ 2).clamp(1, 4);
    try {
      return await _linkBetter(
        job,
        linkModels.indexOf(model),
        _library.modelFile(model.id).path,
        workers,
        port.sendPort,
      );
    } finally {
      port.close();
    }
  }

  static Future<Uint8List> _linkBetter(
    LinkJob job,
    int model,
    String path,
    int workers,
    SendPort progress,
  ) => Isolate.run(() async {
    final links = startLinking(job);
    var told = 0.0;
    void tell(double done) {
      if (done - told >= 0.005) progress.send(told = done);
    }

    for (final done in links.learn()) {
      tell(done * learningShare);
    }
    final pairs = links.sentences, judged = <Float32List>[];
    await for (final j in matchWords(path, pairs, workers: workers)) {
      judged.add(j);
      tell(learningShare + (1 - learningShare) * judged.length / pairs.length);
    }
    links.finish(linkModels[model], judged);
    return links.pack;
  });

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
