import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_import/folio_import.dart' show catalogue, fromMirror, mirrorName;
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:http/http.dart' as http;

import 'build.dart';
import 'storage.dart';

/// Browsers have no isolates: the page stands still while a pack is built.
Future<Download> downloadPack(String id, void Function(int bytes) onBytes) {
  final closed = catalogue.any((e) => e.closedToBrowsers && e.info().id == id);
  return buildFromCatalogue(id, onBytes, client: closed ? _Mirror() : null);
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

/// Links the words of a translation to its source and gives the new pack. The
/// work is cut into pieces, with time for the page between them.
Future<Uint8List> linkWords(LinkJob job, void Function(double done) onProgress) async {
  final links = startLinking(job);
  final clock = Stopwatch()..start();
  for (final done in links.run()) {
    if (clock.elapsedMilliseconds < 40) continue;
    onProgress(done);
    await Future<void>.delayed(Duration.zero);
    clock.reset();
  }
  return links.pack;
}

Future<Uint8List> addTo(TextJob job) async {
  // Let the page show that something is going on first.
  await Future<void>.delayed(const Duration(milliseconds: 100));
  return addNow(job);
}

ModelStore openModels(Storage storage) => _BrowserModels(storage);

class _BrowserModels implements ModelStore {
  _BrowserModels(this._storage);

  final Storage _storage;
  static String _name(String id) => 'model-$id.gguf';

  /// Converting a model for translation takes more memory than browsers give a
  /// page, and so do large models. Some servers refuse web pages.
  @override
  bool canHold(LocalModel model) =>
      (!model.convert || model.convertsInPassing) &&
      model.native == null &&
      model.megabytes < 200 &&
      !(model is AnalysisModel && model.closedToBrowsers);

  @override
  Future<Set<String>> installed() async {
    final list = await _storage.read('models.json');
    return list == null ? {} : (jsonDecode(utf8.decode(list)) as List).cast<String>().toSet();
  }

  Future<void> _save(Set<String> ids) =>
      _storage.write('models.json', utf8.encode(jsonEncode([...ids])));

  @override
  Future<void> get(LocalModel model, void Function(double done) onProgress) async {
    final client = http.Client(), memory = _Memory();
    try {
      await downloadModel(model, client, memory, onProgress: onProgress);
    } finally {
      client.close();
    }
    await _storage.write(_name(model.id), memory.bytes.takeBytes());
    await _save({...await installed(), model.id});
  }

  @override
  Future<void> remove(String id) async {
    await _save((await installed())..remove(id));
    await _storage.delete(_name(id));
  }

  Future<Uint8List> _read(String id) async =>
      await _storage.read(_name(id)) ?? (throw UserError('The model is not on this device'));

  @override
  Future<Translator> open(String id) async =>
      DartTranslator.ofFile(await _read(id), fast: true, beams: 2);

  @override
  Future<Encoder> openEncoder(String id) async => DartEncoder.ofFile(await _read(id));

  @override
  Future<Uint8List> analyse(
    Uint8List text,
    AnalysisModel model,
    void Function(double done) onProgress,
  ) async {
    final work = TextAnalysis(text, model.credit), clock = Stopwatch()..start();
    AnalysedPart? result;
    for (final (done, found) in work.run(await _read(model.id), 0, work.text.tokenCount)) {
      result = found;
      if (clock.elapsedMilliseconds < 40) continue;
      onProgress(done);
      await Future<void>.delayed(Duration.zero);
      clock.reset();
    }
    return work.build([result!]);
  }
}

class _Memory implements ModelWorkshop {
  final bytes = BytesBuilder();

  @override
  Future<ReadPart> keep(Stream<List<int>> weights) =>
      throw UnsupportedError('Models are not converted in browsers');

  @override
  Future<void> write(Uint8List part) async => bytes.add(part);
}
