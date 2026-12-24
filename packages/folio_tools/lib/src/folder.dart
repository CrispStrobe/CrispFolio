import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/native.dart';
import 'package:http/http.dart' as http;

import 'analyse_io.dart';
import 'library.dart';
import 'link_models.dart';
import 'marks.dart';
import 'meaning.dart';
import 'models.dart';
import 'services.dart';
import 'whole_texts.dart' show Listener;

/// Packs stored as `<id>.folio` in one folder.
class FolderLibrary
    implements
        WritableLibrary,
        ModelLibrary,
        MeaningLibrary,
        LinkingLibrary,
        MarkingLibrary,
        ServiceLibrary,
        Listener {
  FolderLibrary(this.folder);

  /// `$FOLIO_HOME`, or `.crispfolio` in the home folder.
  factory FolderLibrary.standard() {
    final env = Platform.environment;
    final home = env['HOME'] ?? env['USERPROFILE'] ?? '.';
    return FolderLibrary(Directory(env['FOLIO_HOME'] ?? '$home/.crispfolio'));
  }

  final Directory folder;
  final _open = <String, Pack>{};

  /// Whether a person gives the commands, not an assistant.
  bool byUser = false;

  @override
  void hear(String news) {
    if (byUser) stderr.writeln(news);
  }

  File get _services => File('${folder.path}/services.json');

  /// The services that the user has set up: name to `provider`, `model`,
  /// `address` and `variable`, the place of the key in the environment.
  Map<String, Map<String, String>> get services => {
    if (_services.existsSync())
      for (final MapEntry(:key, :value)
          in (jsonDecode(_services.readAsStringSync()) as Map<String, Object?>).entries)
        key: (value as Map<String, Object?>).cast<String, String>(),
  };

  set services(Map<String, Map<String, String>> all) {
    folder.createSync(recursive: true);
    _services.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(all)}\n');
  }

  /// A service is set up by the user, so that no assistant can choose where
  /// texts are sent. Besides those in [services], `service` is the one in the
  /// environment. Only a person can also name `provider/model` right away.
  @override
  TranslationService? serviceNamed(String name) {
    final env = Platform.environment;
    if (name == 'service') {
      return TranslationService.fromJson({
        'kind': env['FOLIO_SERVICE'],
        'address': env['FOLIO_SERVICE_ADDRESS'],
        'key': env['FOLIO_SERVICE_KEY'],
        'model': env['FOLIO_SERVICE_MODEL'],
      });
    }
    if (services[name] case final known?) return provided(known);
    final slash = name.indexOf('/');
    if (!byUser) return null;
    return provided({
      'provider': slash < 0 ? name : name.substring(0, slash),
      if (slash > 0) 'model': name.substring(slash + 1),
    });
  }

  /// The service that [choice] describes, with the key from the environment.
  TranslationService? provided(Map<String, String> choice) {
    final provider = providers.where((p) => p.id == choice['provider']).firstOrNull;
    if (provider == null) return null;
    final variable = choice['variable'] ?? provider.variable;
    final key = variable == null ? '' : Platform.environment[variable] ?? '';
    if (key.isEmpty && variable != null && provider.kind != ServiceKind.libre) {
      throw UserError('Put your key for ${provider.title} into the environment as $variable');
    }
    return TranslationService(
      provider.kind,
      address: choice['address'] ?? provider.address,
      key: key,
      model: choice['model'] ?? '',
    );
  }

  static final _id = RegExp(r'^[a-z0-9][a-z0-9._-]*$');

  File _file(String id) {
    // Ids come from callers and must not lead out of the folder.
    if (!_id.hasMatch(id)) throw UserError('"$id" is not an id: use a-z, 0-9, "-", "_" and "."');
    return File('${folder.path}/$id.folio');
  }

  @override
  List<PackInfo> get packs {
    if (!folder.existsSync()) return const [];
    final files = folder.listSync().whereType<File>().where((f) => f.path.endsWith('.folio'));
    return [for (final f in files) _describe(f)]..sort((a, b) => a.id.compareTo(b.id));
  }

  static PackInfo _describe(File file) {
    final input = file.openSync();
    try {
      return PackInfo.peek(input.readSync(1 << 16)) ??
          PackInfo.peek(file.readAsBytesSync()) ??
          (throw FormatException('Damaged pack ${file.path}'));
    } finally {
      input.closeSync();
    }
  }

  @override
  Future<Pack> open(String id) async {
    final cached = _open[id];
    if (cached != null) return cached;
    final file = _file(id);
    if (!file.existsSync()) {
      throw UserError(
        'No text "$id". Installed: ${packs.isEmpty ? 'none' : packs.map((p) => p.id).join(', ')}',
      );
    }
    return _open[id] = Pack.open(await file.readAsBytes());
  }

  @override
  Future<void> store(Uint8List bytes) async => save(PackInfo.peek(bytes)!.id, bytes);

  /// Stores a pack. It appears complete or not at all.
  void save(String id, Uint8List bytes) {
    final target = _file(id);
    folder.createSync(recursive: true);
    final part = File('${target.path}.part')..writeAsBytesSync(bytes, flush: true);
    part.renameSync(target.path);
    _open.remove(id);
  }

  /// Where the model [id] is or would be.
  File modelFile(String id) => File('${folder.path}/models/$id.gguf');

  @override
  Set<String> get installedModels => {
    for (final m in allModels)
      if (modelFile(m.id).existsSync() && canRun(m)) m.id,
  };

  /// Whether the native library that [model] needs, if any, is here.
  static bool canRun(LocalModel model) => model.native == null || nativeLibrary('crispasr') != null;

  @override
  Future<Uint8List> analyse(Uint8List text, AnalysisModel model) => analyseText(
    text,
    modelFile(model.id).path,
    model.credit,
    workers: model.workers(Platform.numberOfProcessors.clamp(1, 8)),
    onlyNames: model.names,
  );

  final _engines = <String, Translator>{};

  /// `$CRISPASR_LIBRARY` may name the native library of CrispASR, which is
  /// faster. Without it, the engine in Dart does the work where it can, since it
  /// also tells which words belong together.
  @override
  Future<Translator> translator(TranslationModel model) async => _engines[model.id] ??= () {
    final file = modelFile(model.id);
    final wanted = model.native != null || Platform.environment.containsKey('CRISPASR_LIBRARY');
    if (nativeLibrary('crispasr') case final library? when wanted) {
      return NativeTranslator(library, file.path, kind: model.native ?? 'marian');
    }
    return DartTranslator.ofFile(file.readAsBytesSync(), fast: true);
  }();

  /// The native library of CrispEmbed, if there is one, is
  /// about twice as fast as the engine in Dart, or more with a graphics card.
  @override
  Future<Encoder> encoder(MeaningSearchModel model) async {
    final path = modelFile(model.id).path;
    final threads = Platform.numberOfProcessors;
    if (nativeLibrary('crispembed') case final library?) {
      return NativeEncoder(library, path, threads: threads.clamp(1, 8));
    }
    return IsolateEncoder(path, workers: (threads - 1).clamp(1, 6));
  }

  /// Each worker holds the model in memory, unpacked to twice its size.
  @override
  Stream<Float32List> judge(WordLinkModel model, List<SentencePair> pairs) =>
      matchWords(modelFile(model.id).path, pairs, workers: Platform.numberOfProcessors.clamp(1, 4));

  @override
  Future<List<List<Reading>>> mark(MarkModel model, List<String> texts, {int? workers}) {
    final path = modelFile(model.id).path;
    if (nativeLibrary('crispembed') case final library? when NativeMarker.isIn(library)) {
      return NativeMarker(library, path).mark(texts);
    }
    final most = workers ?? Platform.numberOfProcessors - 1;
    return markWords(path, texts, workers: most.clamp(1, 6));
  }

  File _directions(String text, String model) {
    _file(text);
    return File('${folder.path}/meaning/$text.$model');
  }

  @override
  Future<Uint8List?> readDirections(String text, String model) async {
    final file = _directions(text, model);
    return file.existsSync() ? file.readAsBytes() : null;
  }

  @override
  Future<void> writeDirections(String text, String model, Uint8List bytes) async {
    final target = _directions(text, model);
    await target.parent.create(recursive: true);
    final part = await File('${target.path}.part').writeAsBytes(bytes, flush: true);
    await part.rename(target.path);
  }

  /// Downloads [model] into this library.
  Future<void> getModel(
    LocalModel model,
    http.Client client, {
    void Function(double done)? onProgress,
  }) async {
    final target = modelFile(model.id);
    target.parent.createSync(recursive: true);
    final workshop = FileWorkshop(File('${target.path}.part'));
    try {
      await downloadModel(model, client, workshop, onProgress: onProgress);
      workshop.finish(target);
    } finally {
      workshop.close();
    }
  }
}

/// Puts a model together on the disk.
class FileWorkshop implements ModelWorkshop {
  FileWorkshop(this._part) : _out = _part.openSync(mode: FileMode.write);

  final File _part;
  final RandomAccessFile _out;
  late final _weights = File('${_part.path}.weights');
  RandomAccessFile? _in;
  bool _open = true;

  @override
  Future<ReadPart> keep(Stream<List<int>> weights) async {
    final sink = _weights.openWrite();
    await sink.addStream(weights);
    await sink.close();
    final file = _in = _weights.openSync();
    return (int from, int to) async {
      file.setPositionSync(from);
      return file.readSync(to - from);
    };
  }

  @override
  Future<void> write(Uint8List part) async => _out.writeFromSync(part);

  void finish(File target) {
    _out.closeSync();
    _open = false;
    _part.renameSync(target.path);
  }

  /// Leaves nothing behind but the finished file.
  void close() {
    if (_open) _out.closeSync();
    _in?.closeSync();
    for (final f in [_part, _weights]) {
      if (f.existsSync()) f.deleteSync();
    }
  }
}
