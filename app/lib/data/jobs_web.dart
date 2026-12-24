import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:folio_import/folio_import.dart' show entryOf, fromMirror, mirrorName;
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:http/http.dart' as http;

import 'build.dart';
import 'storage.dart';
import 'storage_web.dart' show exactly;

/// The long work of the app in browsers. It is done by a worker (see
/// worker.dart), or by the page itself where that is not possible. What goes in
/// and out are values of JavaScript, since they are sent between the two.
class Jobs {
  Jobs(this._storage);

  final Storage _storage;
  final _engines = <String, Object>{};

  /// Between 'learn' and 'finish'.
  TranslationLinks? _links;

  /// Does the work of the given [kind]. [tell] hears of progress and of parts of
  /// the result; it throws if the work is no longer wanted.
  Future<JSAny?> run(String kind, List<JSAny?> given, void Function(JSAny? news) tell) async {
    String text(int i) => (given[i] as JSString).toDart;
    int number(int i) => (given[i] as JSNumber).toDartInt;
    Uint8List bytes(int i) => (given[i] as JSUint8Array).toDart;
    List<String> texts(int from) => [for (final t in given.skip(from)) (t as JSString).toDart];

    switch (kind) {
      case 'pack':
        final done = await _pack(text(0), (bytes) => tell(bytes.toJS));
        return [exactly(done.bytes), jsonEncode(done.warnings).toJS].toJS;
      case 'model':
        return await _model(text(0), _seldom(tell));
      case 'link':
        final links = startLinking(_linkJob(given));
        await _paced(links.run(), _seldom(tell));
        return exactly(links.pack);
      case 'learn':
        final links = _links = startLinking(_linkJob(given));
        await _paced(links.learn(), _seldom(tell));
        return [
          for (final (:source, :target) in links.sentences)
            jsonEncode([source.words, source.gaps, target.words, target.gaps]).toJS,
        ].toJS;
      case 'judge':
        final matcher = WordMatcher.ofFile(await _read(text(0)));
        final clock = Stopwatch()..start();
        for (final pair in texts(1)) {
          final [a, b, c, d] = [
            for (final l in jsonDecode(pair) as List) (l as List).cast<String>(),
          ];
          for (final step in matcher.judge((words: a, gaps: b), (words: c, gaps: d))) {
            if (step != null) tell(step.toJS);
            if (clock.elapsedMilliseconds < 40) continue;
            await Future<void>.delayed(Duration.zero);
            clock.reset();
          }
        }
        return null;
      case 'finish':
        final links = _links!
          ..finish(linkModels.firstWhere((m) => m.id == text(0)), [
            for (final j in given.skip(1)) (j as JSFloat32Array).toDart,
          ]);
        return exactly(links.pack);
      case 'add':
        return exactly(
          addNow((
            add: Addition.values[number(0)],
            text: bytes(1),
            sources: [for (var i = 2; i < given.length; i++) bytes(i)],
            read: null,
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
        );
        return jsonEncode(result).toJS;
      case 'assemble':
        return exactly(
          TextAnalysis(bytes(0), text(1)).build([
            for (final t in texts(2))
              (jsonDecode(t) as Map).map((k, v) => MapEntry('$k', (v as List).cast<String>())),
          ]),
        );
      case 'translate':
        final engine = _engines[text(0)] ??= DartTranslator.ofFile(
          await _read(text(0)),
          fast: true,
          beams: 2,
        );
        final target = (given[1] as JSString?)?.toDart;
        await for (final r in (engine as Translator).translate(texts(2), target: target)) {
          tell(
            jsonEncode([
              r.text,
              for (final l in r.links) [l.source, l.weight],
            ]).toJS,
          );
        }
        return null;
      case 'encode':
        final engine = _engines[text(0)] ??= DartEncoder.ofFile(await _read(text(0)));
        await (engine as Encoder).encode(texts(1)).forEach((d) => tell(d.toJS));
        return null;
      case 'mark':
        final engine = _engines[text(0)] ??= DartMarker.ofFile(await _read(text(0)));
        for (final step in (engine as DartMarker).steps(texts(1))) {
          if (step == null) {
            await Future<void>.delayed(Duration.zero);
            continue;
          }
          return jsonEncode([
            for (final words in step)
              [
                for (final w in words) [w.text, w.share],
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
    return (
      source: bytes(0),
      translation: bytes(1),
      helpers: [for (var i = 2; i < given.length; i += 2) (bytes(i), bytes(i + 1))],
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
  static Future<void> _paced(Iterable<double> work, void Function(double) tell) async {
    final clock = Stopwatch()..start();
    for (final done in work) {
      if (clock.elapsedMilliseconds < 40) continue;
      tell(done);
      await Future<void>.delayed(Duration.zero);
      clock.reset();
    }
  }

  static Future<Download> _pack(String ticket, void Function(int bytes) onBytes) =>
      buildFromCatalogue(
        ticket,
        onBytes,
        client: entryOf(ticket).closedToBrowsers ? _Mirror() : null,
      );

  static String _name(String id) => 'model-$id.gguf';

  Future<Uint8List> _read(String id) async =>
      await _storage.read(_name(id)) ?? (throw UserError('The model is not on this device'));

  Future<JSAny?> _model(String id, void Function(double) tell) async {
    final client = http.Client(), memory = _Memory();
    try {
      final model = allModels.firstWhere((m) => m.id == id);
      await downloadModel(model, client, memory, onProgress: tell);
    } finally {
      client.close();
    }
    await _storage.write(_name(id), memory.bytes.takeBytes());
    return null;
  }
}

/// Fetches sources from this site whose own servers refuse web pages.
class _Mirror extends http.BaseClient {
  final _client = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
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
