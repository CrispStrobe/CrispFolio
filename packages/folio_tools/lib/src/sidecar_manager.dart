import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';

import 'cancel.dart';
import 'library.dart';
import 'meaning.dart';

/// Byte storage backend for persistent multi-pack sidecar indexes
/// (`.folio-cidx`, `.folio-ridx`, `.folio-ann`) (DH-40).
abstract interface class SidecarStore {
  Future<Uint8List?> readSidecar(String fileName);
  Future<void> writeSidecar(String fileName, Uint8List bytes);
  Future<bool> deleteSidecar(String fileName);
  Future<List<({String name, int bytes})>> listSidecars();
}

/// Optional capability interface on a [Library] exposing persistent [SidecarStore]
/// storage (implemented by `FolderLibrary` on disk and `MemoryLibrary` in memory).
abstract interface class SidecarIndexLibrary implements Library {
  SidecarStore get sidecarStore;
}

/// In-memory [SidecarStore] used by `MemoryLibrary`, Web fallbacks, and unit tests.
class MemorySidecarStore implements SidecarStore {
  final Map<String, Uint8List> _files = {};

  @override
  Future<Uint8List?> readSidecar(String fileName) async => _files[fileName];

  @override
  Future<void> writeSidecar(String fileName, Uint8List bytes) async {
    _files[fileName] = Uint8List.fromList(bytes);
  }

  @override
  Future<bool> deleteSidecar(String fileName) async => _files.remove(fileName) != null;

  @override
  Future<List<({String name, int bytes})>> listSidecars() async {
    final names = _files.keys.toList()..sort();
    return [for (final n in names) (name: n, bytes: _files[n]!.length)];
  }
}

/// Manages incremental persistent sidecar indexes (`.folio-cidx`, `.folio-ridx`,
/// `.folio-ann`) for a [Library] (DH-40).
///
/// Tracks per-pack SHA-256 digests so unchanged packs are reused verbatim on
/// subsequent builds, while modified or added packs are incrementally re-indexed
/// and removed packs are pruned automatically.
class LibraryIndexManager {
  LibraryIndexManager(this.library, {SidecarStore? store})
    : store =
          store ?? (library is SidecarIndexLibrary ? library.sidecarStore : MemorySidecarStore());

  final Library library;
  final SidecarStore store;

  static const cidxFileName = 'corpus.folio-cidx';
  static String ridxFileName(ReuseFeature feature) => 'reuse_${feature.name}.folio-ridx';
  static const annFileName = 'semantic.folio-ann';

  /// Loads the persisted `.folio-cidx` inverted index if present and valid.
  Future<CorpusSidecarIndex?> openCorpusIndex() async {
    final raw = await store.readSidecar(cidxFileName);
    if (raw == null) return null;
    try {
      return CorpusSidecarIndex.open(raw);
    } on FormatException {
      return null;
    }
  }

  /// Loads the persisted `.folio-ridx` winnowing shingle index for [feature].
  Future<ReuseSidecarIndex?> openReuseIndex({ReuseFeature feature = ReuseFeature.auto}) async {
    final raw = await store.readSidecar(ridxFileName(feature));
    if (raw == null) return null;
    try {
      return ReuseSidecarIndex.open(raw);
    } on FormatException {
      return null;
    }
  }

  /// Loads the persisted `.folio-ann` HNSW vector index if present and valid.
  Future<AnnSidecarIndex?> openAnnIndex() async {
    final raw = await store.readSidecar(annFileName);
    if (raw == null) return null;
    try {
      return AnnSidecarIndex.open(raw);
    } on FormatException {
      return null;
    }
  }

  /// Incrementally builds or updates `.folio-cidx` across [packs] and writes it
  /// atomically to [store].
  Future<({CorpusSidecarIndex index, SidecarUpdateStats stats, int bytes})> buildCorpusIndex(
    List<Pack> packs, {
    bool rebuild = false,
    void Function(int done, int total, String packId)? onProgress,
    CancellationToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    final existing = rebuild ? null : await openCorpusIndex();
    final res = CorpusSidecarIndex.update(
      packs,
      existing: existing,
      onProgress: (done, total, id) {
        cancel?.throwIfCancelled();
        onProgress?.call(done, total, id);
      },
    );
    cancel?.throwIfCancelled();
    final bytes = res.index.toBytes();
    await store.writeSidecar(cidxFileName, bytes);
    return (index: res.index, stats: res.stats, bytes: bytes.length);
  }

  /// Incrementally builds or updates `.folio-ridx` across [packs] using [recipe].
  Future<({ReuseSidecarIndex index, SidecarUpdateStats stats, int bytes})> buildReuseIndex(
    List<Pack> packs, {
    ReuseRecipe recipe = const ReuseRecipe(),
    bool rebuild = false,
    void Function(int done, int total, String packId)? onProgress,
    CancellationToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    final existing = rebuild ? null : await openReuseIndex(feature: recipe.feature);
    final res = ReuseSidecarIndex.update(
      packs,
      existing: existing,
      recipe: recipe,
      onProgress: (done, total, id) {
        cancel?.throwIfCancelled();
        onProgress?.call(done, total, id);
      },
    );
    cancel?.throwIfCancelled();
    final bytes = res.index.toBytes();
    await store.writeSidecar(ridxFileName(recipe.feature), bytes);
    return (index: res.index, stats: res.stats, bytes: bytes.length);
  }

  /// Incrementally builds or updates `.folio-ann` (HNSW vector index) across
  /// [packs] that have prepared `MeaningIndex` semantic vectors (or supplied
  /// [overrideVectors] for offline/unit testing).
  Future<({AnnSidecarIndex index, SidecarUpdateStats stats, int bytes})> buildAnnIndex(
    List<Pack> packs, {
    bool rebuild = false,
    Map<String, List<EmbeddedPiece>>? overrideVectors,
    void Function(int done, int total, String packId)? onProgress,
    CancellationToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    final existing = rebuild ? null : await openAnnIndex();
    final vecMap = <String, ({String sha256, List<EmbeddedPiece> pieces})>{};
    for (var i = 0; i < packs.length; i++) {
      cancel?.throwIfCancelled();
      final p = packs[i];
      List<EmbeddedPiece>? pieces = overrideVectors?[p.info.id];
      if (pieces == null && library is MeaningLibrary) {
        final mIdx = await openMeaning(library as MeaningLibrary, p);
        if (mIdx != null && mIdx.done > 0) {
          pieces = mIdx.pieceVectors();
        }
      }
      if (pieces != null && pieces.isNotEmpty) {
        vecMap[p.info.id] = (sha256: sha256Hex(p.bytes), pieces: pieces);
      }
      onProgress?.call(i + 1, packs.length, p.info.id);
    }
    cancel?.throwIfCancelled();
    final res = AnnSidecarIndex.build(vecMap, existing: existing);
    final bytes = res.index.toBytes();
    await store.writeSidecar(annFileName, bytes);
    return (index: res.index, stats: res.stats, bytes: bytes.length);
  }

  /// Returns a machine-readable status inventory of all stored sidecar files.
  Future<Map<String, Object?>> status() async {
    final files = await store.listSidecars();
    final cidx = await openCorpusIndex();
    final ridxAuto = await openReuseIndex(feature: ReuseFeature.auto);
    final ridxChar = await openReuseIndex(feature: ReuseFeature.char);
    final ann = await openAnnIndex();
    return {
      'files': [
        for (final f in files) {'name': f.name, 'bytes': f.bytes},
      ],
      'total_bytes': files.fold<int>(0, (s, f) => s + f.bytes),
      if (cidx != null) 'cidx': cidx.summaryJson(),
      if (ridxAuto != null) 'ridx_auto': ridxAuto.summaryJson(),
      if (ridxChar != null) 'ridx_char': ridxChar.summaryJson(),
      if (ann != null) 'ann': ann.summaryJson(),
    };
  }

  /// Removes stored sidecars matching [kind] (`all`, `cidx`, `ridx`, or `ann`).
  Future<int> clear({String kind = 'all'}) async {
    final files = await store.listSidecars();
    var removed = 0;
    for (final f in files) {
      final match = switch (kind) {
        'all' => true,
        'cidx' => f.name.endsWith('.folio-cidx'),
        'ridx' => f.name.endsWith('.folio-ridx'),
        'ann' => f.name.endsWith('.folio-ann'),
        _ => false,
      };
      if (match && await store.deleteSidecar(f.name)) removed++;
    }
    return removed;
  }
}
