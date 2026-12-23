import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:http/http.dart' as http;

import 'build.dart';
import 'storage.dart';

/// Browsers have no isolates: the page stands still while a pack is built.
Future<Built> downloadPack(String id, void Function(int bytes) onBytes) =>
    buildFromCatalogue(id, onBytes);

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

Future<Uint8List> findLemmas(LemmaJob job) async {
  // Let the page show that something is going on first.
  await Future<void>.delayed(const Duration(milliseconds: 100));
  return withLemmas(job.text, job.sources);
}

ModelStore openModels(Storage storage) => _BrowserModels(storage);

class _BrowserModels implements ModelStore {
  _BrowserModels(this._storage);

  final Storage _storage;
  static String _name(String id) => 'model-$id.gguf';

  /// Converting a model takes more memory than browsers give a page.
  @override
  bool canHold(TranslationModel model) => !model.convert && model.native == null;

  @override
  Future<Set<String>> installed() async {
    final list = await _storage.read('models.json');
    return list == null ? {} : (jsonDecode(utf8.decode(list)) as List).cast<String>().toSet();
  }

  Future<void> _save(Set<String> ids) =>
      _storage.write('models.json', utf8.encode(jsonEncode([...ids])));

  @override
  Future<void> get(TranslationModel model, void Function(double done) onProgress) async {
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

  @override
  Future<Translator> open(String id) async {
    final bytes = await _storage.read(_name(id));
    if (bytes == null) throw UserError('The translation model is not on this device');
    return DartTranslator.ofFile(bytes, fast: true, beams: 2);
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
