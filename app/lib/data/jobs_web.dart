import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart' show ensureLatinMorphologyLoaded, latinMorphologyLoaded;
import 'package:folio_import/folio_import.dart' show entryOf, fromMirror, mirrorName;
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:http/http.dart' as http;

import 'build.dart';
import 'storage.dart';
import 'storage_web.dart' show ChunkedStorage, ChunkedWriter, exactly, idbChunkSize;

/// The long work of the app in browsers. It is done by a worker (see
/// worker.dart), or by the page itself where that is not possible. What goes in
/// and out are values of JavaScript, since they are sent between the two.
class Jobs {
  Jobs(this._storage);

  static const _maxEngines = 2;

  final Storage _storage;
  final _engines = <String, Object>{};

  /// Between 'learn' and 'finish'.
  TranslationLinks? _links;

  Future<T> _engine<T extends Object>(String key, Future<T> Function() load) async {
    final existing = _engines.remove(key);
    if (existing is T) {
      _engines[key] = existing;
      return existing;
    }
    while (_engines.length >= _maxEngines) {
      _engines.remove(_engines.keys.first);
    }
    final created = await load();
    _engines[key] = created;
    return created;
  }

  /// Does the work of the given [kind]. [tell] hears of progress and of parts of
  /// the result; it throws if the work is no longer wanted.
  Future<JSAny?> run(
    String kind,
    List<JSAny?> given,
    void Function(JSAny? news) tell, {
    CancellationToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    String text(int i) => (given[i] as JSString).toDart;
    int number(int i) => (given[i] as JSNumber).toDartInt;
    Uint8List bytes(int i) => (given[i] as JSUint8Array).toDart;
    List<String> texts(int from) => [for (final t in given.skip(from)) (t as JSString).toDart];

    switch (kind) {
      case 'pack':
        final done = await _pack(text(0), (bytes) => tell(bytes.toJS), cancel: cancel);
        return [exactly(done.bytes), jsonEncode(done.warnings).toJS].toJS;
      case 'model':
        return await _model(text(0), _seldom(tell), cancel: cancel);
      case 'link':
        if (!latinMorphologyLoaded) await ensureLatinMorphologyLoaded();
        final links = startLinking(_linkJob(given));
        await _paced(links.run(), _seldom(tell), cancel: cancel);
        cancel?.throwIfCancelled();
        return exactly(links.pack);
      case 'pieces':
        final pieces = piecesNow(_linkJob(given));
        return pieces == null ? null : jsonEncode([pieces.source, pieces.translation]).toJS;
      case 'learn':
        if (!latinMorphologyLoaded) await ensureLatinMorphologyLoaded();
        final links = _links = startLinking(_linkJob(given))..useNumbers = false;
        await _paced(links.learn(), _seldom(tell), cancel: cancel);
        cancel?.throwIfCancelled();
        return [
          for (final (:source, :target) in links.sentences)
            jsonEncode([source.words, source.gaps, target.words, target.gaps]).toJS,
        ].toJS;
      case 'judge':
        final matcher = WordMatcher.ofFile(await _read(text(0)));
        final clock = Stopwatch()..start();
        final method = WordMatching.values.byName(text(1));
        for (final pair in texts(2)) {
          cancel?.throwIfCancelled();
          final [a, b, c, d] = [
            for (final l in jsonDecode(pair) as List) (l as List).cast<String>(),
          ];
          for (final step in matcher.judge(
            (words: a, gaps: b),
            (words: c, gaps: d),
            matching: method,
          )) {
            cancel?.throwIfCancelled();
            if (step != null) tell(step.toJS);
            if (clock.elapsedMilliseconds < 40) continue;
            await Future<void>.delayed(Duration.zero);
            clock.reset();
          }
        }
        return null;
      case 'finish':
        final links = _links!;
        _links = null;
        links.finish(
          linkModels
              .firstWhere((m) => m.id == text(0))
              .withMatching(WordMatching.values.byName(text(1))),
          [for (final j in given.skip(2)) (j as JSFloat32Array).toDart],
        );
        return exactly(links.pack);
      case 'add':
        return exactly(
          addNow((
            add: Addition.values[number(0)],
            text: bytes(1),
            read: readingsFromJson((given[2] as JSString?)?.toDart),
            sources: [for (var i = 3; i < given.length; i++) bytes(i)],
          )),
        );
      case 'divide':
        final work = TextAnalysis(bytes(0), '');
        // Starting takes as long as some thousand words.
        final most = (work.text.tokenCount / 3000).ceil(), wanted = number(1);
        final parts = work.parts(wanted < most ? wanted : most);
        return [
          for (final (from, to) in parts) ...[from.toJS, to.toJS],
        ].toJS;
      case 'analyse':
        AnalysedPart? result;
        final work = TextAnalysis(
          bytes(0),
          '',
        ).run(await _read(text(1)), number(2), number(3), onlyNames: number(4) == 1);
        await _paced(
          work.map((step) {
            result = step.$2;
            return step.$1;
          }),
          _seldom(tell),
          cancel: cancel,
        );
        cancel?.throwIfCancelled();
        return jsonEncode(result).toJS;
      case 'assemble':
        return exactly(
          TextAnalysis(bytes(0), text(1)).build([
            for (final t in texts(2))
              (jsonDecode(t) as Map).map((k, v) => MapEntry('$k', (v as List).cast<String>())),
          ]),
        );
      case 'translate':
        final id = text(0);
        final engine = await _engine<Translator>(
          'translate:$id',
          () async => DartTranslator.ofFile(await _read(id), fast: true, beams: 2),
        );
        final target = (given[1] as JSString?)?.toDart;
        await for (final r in engine.translate(texts(2), target: target)) {
          cancel?.throwIfCancelled();
          tell(
            jsonEncode([
              r.text,
              for (final (i, l) in r.links.indexed)
                [
                  l.source,
                  l.weight,
                  if (r.links case ScoredLinks<Object?> scored) ...[
                    scored.scores[i],
                    scored.alternatives?[i],
                  ],
                ],
            ]).toJS,
          );
        }
        return null;
      case 'encode':
        final id = text(0);
        final engine = await _engine<Encoder>(
          'encode:$id',
          () async => DartEncoder.ofFile(await _read(id)),
        );
        await for (final d in engine.encode(texts(1))) {
          cancel?.throwIfCancelled();
          tell(d.toJS);
        }
        return null;
      case 'markMishnah':
      case 'mark':
        final engine = _engines[text(0)] ??= await () async {
          final file = await _read(text(0));
          return RuleMarker.isRules(file) ? RuleMarker.ofFile(file) : DartMarker.ofFile(file);
        }();
        final steps = engine is RuleMarker
            ? [
                [for (final t in texts(1)) engine.read(t, mishnah: kind == 'markMishnah')],
              ]
            : (engine as DartMarker).steps(texts(1));
        for (final step in steps) {
          if (step == null) {
            await Future<void>.delayed(Duration.zero);
            continue;
          }
          return jsonEncode([
            for (final words in step)
              [
                for (final w in words)
                  [w.text, w.share, w.weakest ?? w.share, w.others, w.letterScores],
              ],
          ]).toJS;
        }
        return null;
      default:
        throw ArgumentError.value(kind);
    }
  }

  static LinkJob _linkJob(List<JSAny?> given) {
    Uint8List bytes(int i) => (given[i] as JSUint8Array).toDart;
    Float32List numbers(int i) => (given[i] as JSFloat32Array).toDart;
    return (
      source: bytes(0),
      translation: bytes(1),
      directions: given[2] == null
          ? null
          : (source: numbers(2), translation: numbers(3), width: (given[4] as JSNumber).toDartInt),
      morphology: (given[5] as JSBoolean).toDart,
      helpers: [for (var i = 6; i < given.length; i += 2) (bytes(i), bytes(i + 1))],
    );
  }

  /// Tells of progress in steps of half a percent.
  static void Function(double) _seldom(void Function(JSAny?) tell) {
    var told = 0.0;
    return (done) {
      if (done - told >= 0.005) tell((told = done).toJS);
    };
  }

  /// Leaves time for other things now and then: for the page, if there is no
  /// worker, and else for word that the work is no longer wanted.
  static Future<void> _paced(
    Iterable<double> work,
    void Function(double) tell, {
    CancellationToken? cancel,
  }) async {
    final clock = Stopwatch()..start();
    for (final done in work) {
      cancel?.throwIfCancelled();
      if (clock.elapsedMilliseconds < 40) continue;
      tell(done);
      await Future<void>.delayed(Duration.zero);
      clock.reset();
    }
  }

  static Future<Download> _pack(
    String ticket,
    void Function(int bytes) onBytes, {
    CancellationToken? cancel,
  }) => buildFromCatalogue(
    ticket,
    onBytes,
    client: entryOf(ticket).closedToBrowsers ? _Mirror(entryOf(ticket).made) : null,
    cancel: cancel,
  );

  static String _name(String id) => 'model-$id.gguf';

  Future<Uint8List> _read(String id) async =>
      await _storage.read(_name(id)) ?? (throw UserError('The model is not on this device'));

  Future<JSAny?> _model(String id, void Function(double) tell, {CancellationToken? cancel}) async {
    final model = allModels.firstWhere((m) => m.id == id);
    final client = http.Client();
    final storage = _storage;
    if (storage is ChunkedStorage) {
      final writer = await storage.startWrite(_name(id));
      final workshop = _ChunkedWorkshop(writer, idbChunkSize);
      try {
        await downloadModel(model, client, workshop, onProgress: tell, cancel: cancel);
        cancel?.throwIfCancelled();
        await workshop.finish();
      } catch (_) {
        await writer.abort();
        rethrow;
      } finally {
        client.close();
      }
      return null;
    }
    final memory = _Memory();
    try {
      await downloadModel(model, client, memory, onProgress: tell, cancel: cancel);
      cancel?.throwIfCancelled();
    } finally {
      client.close();
    }
    await storage.write(_name(id), memory.bytes.takeBytes());
    return null;
  }
}

/// Fetches sources from this site whose own servers refuse web pages. The
/// finished pack at [_made] is on this site under its own address.
class _Mirror extends http.BaseClient {
  _Mirror(this._made);

  final Uri? _made;
  final _client = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url == _made) return _client.send(request);
    final answer = await _client.get(Uri.base.resolve('sources/${mirrorName(request.url)}'));
    final ok = answer.statusCode == 200;
    final bytes = ok ? fromMirror(request.url, answer.bodyBytes) : answer.bodyBytes;
    return http.StreamedResponse(Stream.value(bytes), answer.statusCode);
  }

  @override
  void close() => _client.close();
}

class _Memory implements ModelWorkshop {
  /// Keeps the parts as they are: a buffer that grows would end up at twice the size.
  final bytes = BytesBuilder(copy: false);

  @override
  Future<ReadPart> keep(Stream<List<int>> weights) =>
      throw UnsupportedError('Models are not converted in browsers');

  @override
  Future<void> write(Uint8List part) async => bytes.add(Uint8List.fromList(part));
}

/// Buffers incoming model bytes up to [_chunkSize] and flushes each chunk
/// directly to IndexedDB, keeping peak RAM bounded to ~1 chunk.
class _ChunkedWorkshop implements ModelWorkshop {
  _ChunkedWorkshop(this._writer, this._chunkSize);

  final ChunkedWriter _writer;
  final int _chunkSize;
  final _buffer = BytesBuilder(copy: false);

  @override
  Future<ReadPart> keep(Stream<List<int>> weights) =>
      throw UnsupportedError('Models are not converted in browsers');

  @override
  Future<void> write(Uint8List part) async {
    var offset = 0;
    while (offset < part.length) {
      final space = _chunkSize - _buffer.length;
      final take = part.length - offset < space ? part.length - offset : space;
      _buffer.add(Uint8List.fromList(Uint8List.sublistView(part, offset, offset + take)));
      offset += take;
      if (_buffer.length == _chunkSize) {
        await _writer.writeChunk(_buffer.takeBytes());
      }
    }
  }

  Future<void> finish() async {
    if (_buffer.isNotEmpty) {
      await _writer.writeChunk(_buffer.takeBytes());
    }
    await _writer.finish();
  }
}
