import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/native.dart';
import 'package:http/http.dart' as http;

import 'analyse_io.dart';
import 'cancel.dart';
import 'compact_lexical_assets.dart';
import 'compact_lexical_io.dart';
import 'crisp_nlp_io.dart';
import 'download.dart';
import 'font_rules/rule_marker.dart';
import 'library.dart';
import 'link_models.dart';
import 'marks.dart';
import 'meaning.dart';
import 'mmap.dart';
import 'models.dart';
import 'services.dart';
import 'commentary_map_store.dart';
import 'commentary_map_store_io.dart';
import 'edition_concordance_store.dart';
import 'edition_concordance_store_io.dart';
import 'sidecar_manager.dart';
import 'sidecar_manager_io.dart';
import 'standoff_alignment_store.dart';
import 'standoff_alignment_store_io.dart';
import 'study_job_store.dart';
import 'study_job_store_io.dart';
import 'whole_texts.dart' show Listener;

/// Packs stored as `<id>.folio` in one folder.
class FolderLibrary
    implements
        WritableLibrary,
        SearchScopeLibrary,
        GraphOverlayLibrary,
        SidecarIndexLibrary,
        StudyJobLibrary,
        StandoffAlignmentLibrary,
        CommentaryMapLibrary,
        EditionConcordanceLibrary,
        CompactLexicalLibrary,
        TransientLibrary,
        ModelLibrary,
        MeaningLibrary,
        LinkingLibrary,
        MarkingLibrary,
        ServiceLibrary,
        Listener,
        Closeable {
  FolderLibrary(this.folder, {int cacheBytes = 256 * 1024 * 1024, this.useMmap = true})
    : _open = PackCache<Pack>(maxBytes: cacheBytes),
      sidecarStore = FolderSidecarStore(folder),
      studyJobStore = FolderStudyJobStore(folder),
      standoffAlignmentStore = FolderStandoffAlignmentStore(folder),
      commentaryMapStore = FolderCommentaryMapStore(folder),
      editionConcordanceStore = FolderEditionConcordanceStore(folder);

  /// `$FOLIO_HOME`, or `.crispfolio` in the home folder.
  factory FolderLibrary.standard() {
    final env = Platform.environment;
    final home = env['HOME'] ?? env['USERPROFILE'] ?? '.';
    return FolderLibrary(Directory(env['FOLIO_HOME'] ?? '$home/.crispfolio'));
  }

  final Directory folder;
  final bool useMmap;
  final PackCache<Pack> _open;

  @override
  final SidecarStore sidecarStore;

  @override
  final StudyJobStore studyJobStore;

  @override
  final StandoffAlignmentStore standoffAlignmentStore;

  @override
  final CommentaryMapStore commentaryMapStore;

  @override
  final EditionConcordanceStore editionConcordanceStore;

  SearchScopeStore? _searchScopes;

  File get _searchScopesFile => File('${folder.path}/search_scopes.json');

  @override
  SearchScopeStore get searchScopes {
    if (_searchScopes case final existing?) return existing;
    final store = SearchScopeStore();
    if (_searchScopesFile.existsSync()) {
      try {
        final decoded = jsonDecode(_searchScopesFile.readAsStringSync());
        if (decoded is Map<Object?, Object?>) {
          store.restore(decoded.cast<String, Object?>());
        }
      } on FormatException {
        // Recover cleanly from a corrupt local file rather than blocking CLI/MCP.
      }
    }
    return _searchScopes = store;
  }

  @override
  Future<void> saveSearchScopes() async {
    folder.createSync(recursive: true);
    _searchScopesFile.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(searchScopes.toJson())}\n',
    );
  }

  @override
  Future<CompactLexicalResult> lookupCompact(
    CompactLexicalAsset asset,
    String word, {
    required CompactLexicalQuery field,
    required bool fold,
    required int offset,
    required int limit,
  }) => lookupCompactFolder(
    folder,
    asset,
    word,
    field: field,
    fold: fold,
    offset: offset,
    limit: limit,
  );

  /// How often each text was stored, so that what was read before is not kept.
  final _stored = <String, int>{};

  /// Number of packs currently retained in memory.
  int get cachedCount => _open.length;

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

  void _checkId(String id) {
    // Ids come from callers and must not lead out of the folder.
    if (!_id.hasMatch(id) || id.contains('..')) {
      throw UserError('"$id" is not an id: use a-z, 0-9, "-", "_" and "."');
    }
  }

  File _file(String id) {
    _checkId(id);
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

  Future<Pack> _readPack(String id) async {
    final file = _file(id);
    if (!file.existsSync()) {
      throw UserError(
        'No text "$id". Installed: ${packs.isEmpty ? 'none' : packs.map((p) => p.id).join(', ')}',
      );
    }
    // Its other language may come to stand beside it.
    if (sameVolume(id).isNotEmpty) await WordPairs.load();
    final mapped = useMmap ? mmapReadOnlyFile(file.path) : null;
    return Pack.open(mapped ?? await file.readAsBytes());
  }

  @override
  Future<Pack> open(String id) async {
    final cached = _open.get(id);
    if (cached != null) return cached;
    final stored = _stored[id];
    final pack = await _readPack(id);
    if (_stored[id] == stored) _open.put(id, pack, pack.byteLength);
    return pack;
  }

  @override
  Future<Pack> openTransient(String id) async => _open.get(id) ?? await _readPack(id);

  /// Reads only the `FOLIO1` prefix and JSON header of [id] to return its
  /// stored layer names without mapping or allocating token/index arrays.
  Future<Set<String>> inspectLayerNames(String id) async {
    final cached = _open.get(id);
    if (cached != null) return cached.layerNames.toSet();
    final file = _file(id);
    if (!file.existsSync()) {
      throw UserError('No text "$id".');
    }
    final raf = await file.open();
    try {
      final lazy = await LazyPackReader.open((offset, length) async {
        await raf.setPosition(offset);
        return raf.read(length);
      });
      return lazy.layerNames.toSet();
    } finally {
      await raf.close();
    }
  }

  @override
  Future<void> store(Uint8List bytes) async => save(PackInfo.peek(bytes)!.id, bytes);

  /// Stores a pack. It appears complete or not at all.
  void save(String id, Uint8List bytes) {
    final target = _file(id);
    folder.createSync(recursive: true);
    final part = File('${target.path}.part')..writeAsBytesSync(bytes, flush: true);
    part.renameSync(target.path);
    _stored[id] = (_stored[id] ?? 0) + 1;
    _open.remove(id);
  }

  Directory _overlaysDir(String textId) {
    _checkId(textId);
    return Directory('${folder.path}/overlays/$textId');
  }

  File _overlayFile(String textId, String overlayId) {
    _checkId(textId);
    _checkId(overlayId);
    return File('${folder.path}/overlays/$textId/$overlayId.folio-layer');
  }

  @override
  Future<List<GraphOverlay>> overlaysOf(String textId) async {
    final dir = _overlaysDir(textId);
    if (!dir.existsSync()) return const [];
    final sorted =
        dir.listSync().whereType<File>().where((f) => f.path.endsWith('.folio-layer')).toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    final out = <GraphOverlay>[];
    for (final f in sorted) {
      final mapped = useMmap ? mmapReadOnlyFile(f.path) : null;
      out.add(GraphOverlay.open(mapped ?? await f.readAsBytes()));
    }
    return out;
  }

  @override
  Future<void> saveOverlay(String textId, Uint8List bytes) async {
    final overlay = GraphOverlay.open(bytes);
    final target = _overlayFile(textId, overlay.info.id);
    target.parent.createSync(recursive: true);
    final part = File('${target.path}.part')..writeAsBytesSync(bytes, flush: true);
    part.renameSync(target.path);
  }

  @override
  Future<bool> deleteOverlay(String textId, String overlayId) async {
    final target = _overlayFile(textId, overlayId);
    if (!target.existsSync()) return false;
    target.deleteSync();
    return true;
  }

  /// Where the model [id] is or would be.
  File modelFile(String id) {
    _checkId(id);
    return File('${folder.path}/models/$id.gguf');
  }

  @override
  Set<String> get installedModels => {
    for (final m in allModels)
      if (modelFile(m.id).existsSync() && canRun(m)) m.id,
  };

  /// Whether the native library that [model] needs, if any, is here.
  static bool canRun(LocalModel model) => model is CrispNlpModel
      ? crispNlpExecutable != null
      : model.native == null || nativeLibrary('crispasr') != null;

  @override
  Future<Uint8List> analyse(Uint8List text, AnalysisModel model, {CancellationToken? cancel}) =>
      analyseText(
        text,
        modelFile(model.id).path,
        model.credit,
        workers: model.workers(Platform.numberOfProcessors.clamp(1, 8)),
        onlyNames: model.names,
        cancel: cancel ?? CancellationToken.current,
      );

  final _engines = <String, Translator>{};
  final _encoders = <String, Encoder>{};
  final _matchers = <String, NativeMatcher>{};

  /// Releases all cached translation and embedding engines held by this library.
  @override
  Future<void> close() async {
    final active = <Object>[..._engines.values, ..._encoders.values, ..._matchers.values];
    _engines.clear();
    _encoders.clear();
    _matchers.clear();
    for (final engine in active) {
      if (engine is Closeable) await engine.close();
    }
  }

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
  Future<Encoder> encoder(MeaningSearchModel model) async => _encoders[model.id] ??= () {
    final path = modelFile(model.id).path;
    final threads = Platform.numberOfProcessors;
    if (nativeLibrary('crispembed') case final library?) {
      return NativeEncoder(library, path, threads: _nativeThreads);
    }
    return IsolateEncoder(path, workers: (threads - 1).clamp(1, 6));
  }();

  @override
  bool get judgesFast => matchingLibrary != null;

  /// Without the native library of CrispEmbed, each worker holds the model in
  /// memory, unpacked to twice its size.
  @override
  Stream<Float32List> judge(WordLinkModel model, List<SentencePair> pairs) {
    final path = modelFile(model.id).path, processors = Platform.numberOfProcessors;
    if (matchingLibrary case final library?) {
      final matcher = _matchers[model.id] ??= NativeMatcher(library, path, threads: _nativeThreads);
      return matcher.judge(pairs, matching: model.matching);
    }
    return matchWords(path, pairs, workers: processors.clamp(1, 4), matching: model.matching);
  }

  @override
  Future<List<List<Reading>>> mark(MarkModel model, List<String> texts, {int? workers}) {
    final path = modelFile(model.id).path;
    if (model.rules) return Isolate.run(() => _byRules(path, texts, model.mishnah));
    final most = (workers ?? Platform.numberOfProcessors - 1).clamp(1, 6);
    if (nativeLibrary('crispembed') case final library? when NativeMarker.isIn(library)) {
      return NativeMarker(library, path).mark(texts, workers: most);
    }
    return markTexts(path, texts, workers: most);
  }

  static List<List<Reading>> _byRules(String path, List<String> texts, bool mishnah) {
    final marker = RuleMarker.ofFile(File(path).readAsBytesSync());
    return [for (final t in texts) marker.read(t, mishnah: mishnah)];
  }

  File _directions(String text, String model) {
    _checkId(text);
    _checkId(model);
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

  @override
  Future<Uint8List?> finishedDirections(Uri address) async {
    final client = http.Client();
    try {
      return await fetchFile(address, client);
    } finally {
      client.close();
    }
  }

  /// Downloads [model] into this library.
  Future<void> getModel(
    LocalModel model,
    http.Client client, {
    void Function(double done)? onProgress,
    Duration pause = const Duration(seconds: 1),
    CancellationToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    final target = modelFile(model.id);
    target.parent.createSync(recursive: true);
    final resumable = !model.convert && model.parts == 1;
    // Only what came from the same address can be continued.
    final address = sha256.convert(utf8.encode(model.address)).toString().substring(0, 12);
    final part = File('${target.path}${resumable ? '.$address' : ''}.part');
    for (final old in target.parent.listSync().whereType<File>()) {
      final name = old.uri.pathSegments.last;
      if (name.startsWith('${model.id}.gguf.') &&
          (name.endsWith('.part') || name.endsWith('.part.source')) &&
          !old.path.startsWith(part.path)) {
        old.deleteSync();
      }
    }
    final workshop = FileWorkshop(part, resume: resumable);
    var finished = false;
    try {
      await downloadModel(
        model,
        client,
        workshop,
        onProgress: onProgress,
        pause: pause,
        cancel: cancel,
      );
      for (final Object? engine in [
        _engines.remove(model.id),
        _encoders.remove(model.id),
        _matchers.remove(model.id),
      ]) {
        if (engine is Closeable) await engine.close();
      }
      workshop.finish(target);
      finished = true;
    } finally {
      workshop.close(keepPart: resumable && !finished);
    }
  }
}

/// Puts a model together on the disk.
class FileWorkshop implements ResumableWorkshop {
  FileWorkshop(this._part, {bool resume = false})
    : _out = _part.openSync(mode: resume ? FileMode.append : FileMode.write);

  final File _part;
  final RandomAccessFile _out;
  late final _weights = File('${_part.path}.weights');
  late final _source = File('${_part.path}.source');
  RandomAccessFile? _in;
  bool _open = true;

  @override
  int get resumeOffset => _out.lengthSync();

  /// Kept beside the partial file, since another run may go on with it.
  @override
  FileMark? get source {
    if (!_source.existsSync()) return null;
    try {
      final known = jsonDecode(_source.readAsStringSync()) as Map<String, Object?>;
      return (etag: known['etag'] as String?, size: known['size'] as int?);
    } on FormatException {
      return null;
    }
  }

  @override
  set source(FileMark? mark) => mark == null
      ? _forgetSource()
      : _source.writeAsStringSync(jsonEncode({'etag': mark.etag, 'size': mark.size}));

  void _forgetSource() {
    if (_source.existsSync()) _source.deleteSync();
  }

  @override
  Future<void> reset() async {
    _forgetSource();
    _out.truncateSync(0);
    _out.setPositionSync(0);
  }

  @override
  Future<String> digestSha256() async {
    _out.flushSync();
    return (await sha256.bind(_part.openRead()).first).toString();
  }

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
    _forgetSource();
  }

  /// Leaves nothing behind but the finished file (or the partial file when
  /// [keepPart] is true so a later attempt can resume).
  void close({bool keepPart = false}) {
    if (_open) _out.closeSync();
    _in?.closeSync();
    if (!keepPart) {
      if (_part.existsSync()) _part.deleteSync();
      _forgetSource();
    }
    if (_weights.existsSync()) _weights.deleteSync();
  }
}

/// The threads of the native library wait for each other all the time. With one
/// for each processor, a single other busy program makes it 30 times slower.
final int _nativeThreads = (Platform.numberOfProcessors ~/ 2).clamp(1, 8);
