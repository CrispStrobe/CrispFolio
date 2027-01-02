import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

import 'commentary_map_store.dart';
import 'edition_concordance_store.dart';
import 'sidecar_manager.dart';
import 'standoff_alignment_store.dart';
import 'study_job_store.dart';

/// The packs a user has. The app, the command line and the web each provide
/// their own storage behind this interface.
abstract interface class Library {
  List<PackInfo> get packs;
  Future<Pack> open(String id);
}

/// A library that can also take in packs.
abstract interface class WritableLibrary implements Library {
  /// Stores a pack in place of the one with the same id.
  Future<void> store(Uint8List bytes);
}

/// A library that persists local named [SearchScope]s and local query history
/// (CAT-07). Kept separate from reading workspaces and never synced remotely.
abstract interface class SearchScopeLibrary implements Library {
  SearchScopeStore get searchScopes;
  Future<void> saveSearchScopes();
}

/// A library that stores stand-off [GraphOverlay] (`.folio-layer`) files
/// anchored to installed base texts while preserving independent licences.
abstract interface class GraphOverlayLibrary implements Library {
  Future<List<GraphOverlay>> overlaysOf(String textId);
  Future<void> saveOverlay(String textId, Uint8List bytes);
  Future<bool> deleteOverlay(String textId, String overlayId);
}

/// Validate against the exact edition before changing any stored annotations.
Future<GraphOverlay> attachGraphOverlay(
  GraphOverlayLibrary library,
  Uint8List bytes, {
  String? expectedText,
  bool forStore = storeBuild,
  bool replace = false,
}) async {
  final layer = GraphOverlay.open(bytes);
  if (!layer.info.licence.availableInCorpus(forStore: forStore)) {
    throw UserError('This layer is unavailable in this edition of the app.');
  }
  if (expectedText != null && layer.baseId != expectedText) {
    throw UserError('This layer belongs to a different edition.');
  }
  final pack = await library.open(layer.baseId);
  checkOverlayAnchor(pack, layer);
  final existing = await library.overlaysOf(layer.baseId);
  final others = existing.where((o) => o.info.id != layer.info.id).toList();
  if (!replace && others.length != existing.length) {
    throw UserError('This annotation layer is already attached.');
  }
  // Also reject malformed graph sections before saving the file.
  CorpusGraph.of(pack, overlays: [...others, layer]);
  await library.saveOverlay(layer.baseId, bytes);
  return layer;
}

void checkOverlayAnchor(Pack pack, GraphOverlay layer) {
  if (layer.baseId != pack.info.id ||
      layer.tokenCount != pack.tokenCount ||
      (layer.baseSha256 != null && sha256.convert(pack.bytes).toString() != layer.baseSha256)) {
    throw UserError('This layer belongs to a different edition.');
  }
}

/// Returns all installed stand-off [GraphOverlay]s for [textId] permitted under
/// [forStore] licence rules, or empty if [library] does not manage overlays.
Future<List<GraphOverlay>> overlaysFor(
  Library library,
  String textId, {
  bool forStore = false,
}) async {
  if (library is! GraphOverlayLibrary) return const [];
  final all = await library.overlaysOf(textId);
  if (!forStore) return all;
  return [
    for (final o in all)
      if (o.info.licence.availableInCorpus(forStore: true)) o,
  ];
}

/// A library of packs already in memory.
class MemoryLibrary
    implements
        WritableLibrary,
        SearchScopeLibrary,
        GraphOverlayLibrary,
        SidecarIndexLibrary,
        StudyJobLibrary,
        StandoffAlignmentLibrary,
        CommentaryMapLibrary,
        EditionConcordanceLibrary {
  MemoryLibrary(
    Iterable<Pack> packs, {
    SearchScopeStore? searchScopes,
    Map<String, List<GraphOverlay>> overlays = const {},
    SidecarStore? sidecarStore,
    StudyJobStore? studyJobStore,
    StandoffAlignmentStore? standoffAlignmentStore,
    CommentaryMapStore? commentaryMapStore,
    EditionConcordanceStore? editionConcordanceStore,
  }) : _packs = {for (final p in packs) p.info.id: p},
       searchScopes = searchScopes ?? SearchScopeStore(),
       _overlays = {for (final e in overlays.entries) e.key: List<GraphOverlay>.of(e.value)},
       sidecarStore = sidecarStore ?? MemorySidecarStore(),
       studyJobStore = studyJobStore ?? MemoryStudyJobStore(),
       standoffAlignmentStore = standoffAlignmentStore ?? MemoryStandoffAlignmentStore(),
       commentaryMapStore = commentaryMapStore ?? MemoryCommentaryMapStore(),
       editionConcordanceStore = editionConcordanceStore ?? MemoryEditionConcordanceStore();

  final Map<String, Pack> _packs;
  final Map<String, List<GraphOverlay>> _overlays;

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

  @override
  final SearchScopeStore searchScopes;

  @override
  Future<void> saveSearchScopes() async {}

  @override
  Future<List<GraphOverlay>> overlaysOf(String textId) async =>
      List.unmodifiable(_overlays[textId] ?? const <GraphOverlay>[]);

  @override
  Future<void> saveOverlay(String textId, Uint8List bytes) async {
    final overlay = GraphOverlay.open(bytes);
    final list = _overlays.putIfAbsent(textId, () => []);
    list.removeWhere((o) => o.info.id == overlay.info.id);
    list.add(overlay);
  }

  @override
  Future<bool> deleteOverlay(String textId, String overlayId) async {
    final list = _overlays[textId];
    if (list == null) return false;
    final before = list.length;
    list.removeWhere((o) => o.info.id == overlayId);
    return list.length < before;
  }

  @override
  List<PackInfo> get packs => [for (final p in _packs.values) p.info];

  @override
  Future<void> store(Uint8List bytes) async {
    final pack = Pack.open(bytes);
    _packs[pack.info.id] = pack;
  }

  @override
  Future<Pack> open(String id) async => _packs[id] ?? (throw UserError('No text "$id"'));
}

/// A library that can open a pack for a one-off scan (such as searching all
/// texts) without evicting or retaining packs in its cache.
abstract interface class TransientLibrary implements Library {
  Future<Pack> openTransient(String id);
}

/// Opens [id] without adding it to the cache when [library] supports it.
Future<Pack> openOnce(Library library, String id) =>
    library is TransientLibrary ? library.openTransient(id) : library.open(id);

/// A least-recently-used cache bounded by total byte size. Always keeps the
/// most recently inserted entry even if it alone exceeds [maxBytes].
class PackCache<V> {
  PackCache({this.maxBytes = 128 * 1024 * 1024});

  final int maxBytes;
  final _entries = <String, (V value, int bytes)>{};
  var _total = 0;

  int get length => _entries.length;
  int get totalBytes => _total;
  bool containsKey(String id) => _entries.containsKey(id);

  V? get(String id) {
    final entry = _entries.remove(id);
    if (entry == null) return null;
    _entries[id] = entry;
    return entry.$1;
  }

  void put(String id, V value, int bytes) {
    remove(id);
    _entries[id] = (value, bytes);
    _total += bytes;
    while (_entries.length > 1 && _total > maxBytes) {
      final oldest = _entries.keys.first;
      final evicted = _entries.remove(oldest)!;
      _total -= evicted.$2;
    }
  }

  V? remove(String id) {
    final entry = _entries.remove(id);
    if (entry == null) return null;
    _total -= entry.$2;
    return entry.$1;
  }
}

/// A mistake in the request, worded for the person who made it.
class UserError implements Exception {
  UserError(this.message);

  final String message;

  @override
  String toString() => message;
}
