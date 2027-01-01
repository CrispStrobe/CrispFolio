import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:math' show min;
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart';

import 'build.dart';
import 'crisp_nlp_web.dart';
import 'model_catalogue.dart' show browserModelRequirement;
import 'office_web.dart';
import 'storage.dart';

VerseScanner? get arabicVerseScanner => null;

// Reuse at most one worker between successive reading choices. Check it out
// exclusively so that cancelling one edit cannot stop a different edit.
Desk? _idleReader;
Timer? _idleTimeout;

Desk? _takeReader() {
  _idleTimeout?.cancel();
  _idleTimeout = null;
  final desk = _idleReader;
  _idleReader = null;
  return desk;
}

/// Does [work] with a worker of its own. Only small reading edits keep it warm.
Future<T> _beside<T>(
  Future<T> Function(Desk desk) work, {
  Storage? storage,
  CancellationToken? cancel,
  bool reading = false,
  bool terminateOnCancel = false,
}) async {
  cancel?.throwIfCancelled();
  final reusable = reading && storage == null;
  final desk = (reusable ? _takeReader() : null) ?? Desk(storage ?? MemoryStorage());
  var completed = false;
  Timer? killTimer;
  final detach = cancel?.onCancel(() {
    if (terminateOnCancel) {
      desk.close();
    } else {
      killTimer ??= Timer(const Duration(seconds: 2), desk.close);
    }
  });
  try {
    final result = await work(desk);
    completed = true;
    return result;
  } on Object {
    if (cancel?.isCancelled ?? false) throw const CancelledException();
    rethrow;
  } finally {
    detach?.call();
    killTimer?.cancel();
    if (reusable && completed && !(cancel?.isCancelled ?? false) && _idleReader == null) {
      _idleReader = desk;
      _idleTimeout = Timer(const Duration(seconds: 20), () => _takeReader()?.close());
    } else {
      desk.close();
    }
  }
}

Future<Download> downloadPack(
  String id,
  void Function(int bytes) onBytes, {
  CancellationToken? cancel,
}) => _beside((desk) async {
  final done = await desk.run(
    'pack',
    [id.toJS],
    tell: (bytes) => onBytes((bytes as JSNumber).toDartInt),
    cancel: cancel,
  );
  final [bytes, warnings] = (done as JSArray<JSAny?>).toDart;
  return (
    bytes: (bytes as JSUint8Array).toDart,
    warnings: (jsonDecode((warnings as JSString).toDart) as Map).cast<String, int>(),
  );
}, cancel: cancel);

void Function(JSAny?) _share(void Function(double) onProgress) =>
    (done) => onProgress((done as JSNumber).toDartDouble);

/// What a worker makes a [LinkJob] of again.
List<JSAny?> _linkValues(LinkJob job) => [
  job.source.toJS,
  job.translation.toJS,
  job.directions?.source.toJS,
  job.directions?.translation.toJS,
  (job.directions?.width ?? 0).toJS,
  job.morphology.toJS,
  for (final (a, b) in job.helpers) ...[a.toJS, b.toJS],
];

/// Links the words of a translation to its source and gives the new pack.
Future<Uint8List> linkWords(
  LinkJob job,
  void Function(double done) onProgress, {
  CancellationToken? cancel,
}) => _beside(
  (desk) async {
    final pack = await desk.run(
      'link',
      _linkValues(job),
      tell: _share(onProgress),
      cancel: cancel,
      transfer: true,
    );
    return (pack as JSUint8Array).toDart;
  },
  cancel: cancel,
  terminateOnCancel: true,
);

Future<Uint8List> addTo(TextJob job, {CancellationToken? cancel}) => _beside(
  (desk) async {
    final pack = await desk.run(
      'add',
      [
        job.add.index.toJS,
        job.text.toJS,
        readingsToJson(job.read)?.toJS,
        for (final s in job.sources) s.toJS,
      ],
      cancel: cancel,
      transfer: true,
    );
    return (pack as JSUint8Array).toDart;
  },
  cancel: cancel,
  reading: job.add == Addition.reading && job.text.lengthInBytes <= 8 * 1024 * 1024,
  terminateOnCancel: true,
);

ModelStore openModels(Storage storage) => _BrowserModels(storage);

class _BrowserModels implements ModelStore, ArabicEditionPredictor {
  _BrowserModels(this._storage);

  final Storage _storage;

  /// Keeps models open, so that they are not read anew for every question.
  Desk? _desk;
  Desk get _office => _desk ??= Desk(_storage);

  /// Converting a model for translation takes more memory than browsers give a
  /// page, and so do large models.
  @override
  bool canHold(LocalModel model) => browserModelRequirement(model, spareWorkers) == null;

  @override
  Future<Set<String>> installed() async {
    final list = await _storage.read('models.json');
    return list == null ? {} : (jsonDecode(utf8.decode(list)) as List).cast<String>().toSet();
  }

  Future<void> _save(Set<String> ids) =>
      _storage.write('models.json', utf8.encode(jsonEncode([...ids])));

  @override
  Future<void> get(
    LocalModel model,
    void Function(double done) onProgress, {
    CancellationToken? cancel,
  }) async {
    await _beside(
      (desk) => desk.run('model', [model.id.toJS], tell: _share(onProgress), cancel: cancel),
      storage: _storage,
      cancel: cancel,
    );
    cancel?.throwIfCancelled();
    await _save({...await installed(), model.id});
  }

  @override
  Future<void> remove(String id) async {
    // The worker may still hold the model.
    _desk?.close();
    _desk = null;
    await _save((await installed())..remove(id));
    await _storage.delete('model-$id.gguf');
  }

  @override
  Future<Translator> open(String id) async => _DeskTranslator(this, id);

  @override
  bool get supportsLocalOcr => true;

  @override
  Future<HtrPageResult> ocrImage(
    Uint8List imageBytes, {
    required String recognizerPath,
    String segmenterPath = '',
    String layoutPath = '',
    HtrRecognizerKind kind = HtrRecognizerKind.auto,
    List<HtrLine>? lines,
  }) async {
    const version = String.fromEnvironment('GIT_HASH');
    final url = Uri.base.resolve('ocr_browser.mjs?v=$version');
    final module = _BrowserOcr(await importModule(url.toString().toJS).toDart);
    final raw = await module
        .ocrImage(imageBytes.toJS, recognizerPath.toJS, jsonEncode(lines ?? const []).toJS)
        .toDart;
    return HtrPageResult.fromJson(jsonDecode(raw.toDart) as Map<String, Object?>);
  }

  @override
  Future<Encoder> openEncoder(String id) async => _DeskEncoder(this, id);

  @override
  Future<List<List<Reading>>> mark(MarkModel model, List<String> texts) async {
    // Reading the model takes as long as some hundred letters.
    final letters = texts.fold(0, (n, t) => n + t.length);
    final count = min(min((letters / 1000).ceil(), texts.length), spareWorkers);
    final helpers = [for (var i = 1; i < count; i++) Desk(_storage)];
    final desks = [_office, ...helpers];
    try {
      final answers = await Future.wait([
        for (final (i, desk) in desks.indexed)
          desk.run(model.mishnah ? 'markMishnah' : 'mark', [
            model.id.toJS,
            for (var t = i; t < texts.length; t += desks.length) texts[t].toJS,
          ]),
      ]);
      final parts = [
        for (final a in answers) (jsonDecode((a as JSString).toDart) as List).cast<List<dynamic>>(),
      ];
      return [
        for (var t = 0; t < texts.length; t++)
          [
            for (final [text, share, weakest, others, scores]
                in parts[t % desks.length][t ~/ desks.length].cast<List<dynamic>>())
              Reading(
                text as String,
                (share as num).toDouble(),
                weakest: (weakest as num).toDouble(),
                letterScores: [for (final n in (scores as List).cast<num>()) n.toDouble()],
                others: (others as List).cast(),
              ),
          ],
      ];
    } finally {
      for (final h in helpers) {
        h.close();
      }
    }
  }

  @override
  Future<Uint8List> analyse(
    Uint8List text,
    AnalysisModel model,
    void Function(double done) onProgress, {
    CancellationToken? cancel,
  }) => _beside(
    (desk) async {
      final cuts = await desk.run('divide', [
        text.toJS,
        model.workers(spareWorkers).toJS,
      ], cancel: cancel);
      final places = [for (final c in (cuts as JSArray<JSAny?>).toDart) c as JSNumber];
      final shares = List.filled(places.length ~/ 2, 0.0);
      final parts = await Future.wait([
        for (var i = 0; i < shares.length; i++)
          _beside(
            (helper) => helper.run(
              'analyse',
              [
                text.toJS,
                model.id.toJS,
                places[2 * i],
                places[2 * i + 1],
                (model.names ? 1 : 0).toJS,
              ],
              tell: _share((done) {
                shares[i] = done;
                onProgress(shares.reduce((a, b) => a + b) / shares.length);
              }),
              cancel: cancel,
            ),
            storage: _storage,
            cancel: cancel,
            terminateOnCancel: true,
          ),
      ]);
      cancel?.throwIfCancelled();
      final pack = await desk.run('assemble', [
        text.toJS,
        model.credit.toJS,
        ...parts,
      ], cancel: cancel);
      return (pack as JSUint8Array).toDart;
    },
    storage: _storage,
    cancel: cancel,
    terminateOnCancel: true,
  );

  @override
  Future<Json> predictArabic(
    CrispNlpModel model,
    String text,
    CancellationToken cancel,
    String candidates,
  ) => predictBrowserNlp(_storage, model, text, cancel, candidates: candidates);

  @override
  Future<Json> predictPassage(CrispNlpModel model, String text, CancellationToken cancel) =>
      predictBrowserNlp(_storage, model, text, cancel);

  @override
  bool get linksFast => false;

  @override
  Future<SentencePieces?> pieces(LinkJob job) => _beside((desk) async {
    final found = await desk.run('pieces', _linkValues(job));
    if (found == null) return null;
    final [source, translation] = [
      for (final l in jsonDecode((found as JSString).toDart) as List) (l as List).cast<String>(),
    ];
    return (source: source, translation: translation);
  });

  @override
  Future<Uint8List> link(
    LinkJob job,
    WordLinkModel model,
    void Function(double done) onProgress, {
    CancellationToken? cancel,
  }) => _beside(
    (desk) async {
      final pairs = await desk.run(
        'learn',
        _linkValues(job),
        tell: _share((done) => onProgress(done * learningShare)),
        cancel: cancel,
        transfer: true,
      );
      final all = [for (final p in (pairs as JSArray<JSAny?>).toDart) p as JSString];
      // Reading the model takes as long as some dozen sentences.
      // Each worker has its own encoder and weights.
      final most = (all.length / 50).ceil(),
          count = min(most, model.kept >= 150 ? 1 : spareWorkers);
      final judged = List<JSAny?>.filled(all.length, null);
      var done = 0;
      await Future.wait([
        for (var i = 0; i < count; i++)
          _beside(
            (helper) async {
              var at = i;
              await for (final j in helper.news('judge', [
                model.id.toJS,
                model.matching.name.toJS,
                for (var p = i; p < all.length; p += count) all[p],
              ], cancel: cancel)) {
                judged[at] = j;
                at += count;
                onProgress(learningShare + (1 - learningShare) * ++done / all.length);
              }
            },
            storage: _storage,
            cancel: cancel,
            terminateOnCancel: true,
          ),
      ]);
      cancel?.throwIfCancelled();
      final pack = await desk.run(
        'finish',
        [model.id.toJS, model.matching.name.toJS, ...judged],
        cancel: cancel,
        transfer: true,
      );
      return (pack as JSUint8Array).toDart;
    },
    storage: _storage,
    cancel: cancel,
    terminateOnCancel: true,
  );
}

class _DeskTranslator implements Translator {
  _DeskTranslator(this._models, this._id);

  final _BrowserModels _models;
  final String _id;

  @override
  Stream<Rendering> translate(List<String> sentences, {String? source, String? target}) => _models
      ._office
      .news('translate', [_id.toJS, target?.toJS, for (final s in sentences) s.toJS])
      .map((news) {
        final [text, ...links] = jsonDecode((news as JSString).toDart) as List;
        return (
          text: text as String,
          links: ScoredLinks(
            [
              for (final row in links.cast<List<dynamic>>())
                (source: row[0] as int, weight: (row[1] as num).toDouble()),
            ],
            [
              for (final row in links.cast<List<dynamic>>())
                (row.elementAtOrNull(2) as num?)?.toDouble(),
            ],
            alternatives: [
              for (final row in links.cast<List<dynamic>>())
                row.elementAtOrNull(3) as String? ?? '',
            ],
          ),
        );
      });
}

class _DeskEncoder implements Encoder {
  _DeskEncoder(this._models, this._id);

  final _BrowserModels _models;
  final String _id;

  @override
  Stream<Float32List> encode(List<String> texts) async* {
    // Reading the model takes as long as some dozen texts.
    final most = (texts.length / 50).ceil(), count = most < spareWorkers ? most : spareWorkers;
    final helpers = [for (var i = 1; i < count; i++) Desk(_models._storage)];
    final desks = [_models._office, ...helpers];
    final answers = [
      for (final (i, desk) in desks.indexed)
        StreamIterator(
          desk.news('encode', [
            _id.toJS,
            for (var t = i; t < texts.length; t += desks.length) texts[t].toJS,
          ]),
        ),
    ];
    try {
      for (var t = 0; t < texts.length; t++) {
        final answer = answers[t % desks.length];
        if (!await answer.moveNext()) throw StateError('The browser has stopped this work');
        yield (answer.current as JSFloat32Array).toDart;
      }
    } finally {
      for (final a in answers) {
        unawaited(a.cancel());
      }
      for (final h in helpers) {
        h.close();
      }
    }
  }
}

extension type _BrowserOcr(JSObject _) implements JSObject {
  external JSPromise<JSString> ocrImage(JSUint8Array bytes, JSString language, JSString lines);
}
