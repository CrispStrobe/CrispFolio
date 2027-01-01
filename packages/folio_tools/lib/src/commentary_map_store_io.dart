import 'dart:io';

import 'package:folio_core/folio_core.dart';

import 'commentary_map_store.dart';

/// Disk-backed [CommentaryMapStore] persisting compact gzipped declarative maps
/// under `<library>/commentary-maps/<id>.commentary-map.json.gz` using atomic
/// write-then-rename swaps.
///
/// Also transparently reads uncompressed `<id>.commentary-map.json` or `<id>.json`
/// files placed in `<library>/commentary-maps/`.
class FolderCommentaryMapStore implements CommentaryMapStore {
  FolderCommentaryMapStore(Directory libraryFolder)
    : dir = Directory('${libraryFolder.path}/commentary-maps');

  final Directory dir;

  static const _gzSuffix = '.commentary-map.json.gz';
  static const _jsonSuffix = '.commentary-map.json';
  static const _plainSuffix = '.json';

  File _fileFor(String id, String suffix) {
    if (!isValidCommentaryMapId(id)) {
      throw FormatException('Unsafe commentary map id "$id"');
    }
    return File('${dir.path}/$id$suffix');
  }

  @override
  Future<CommentaryMapDocument?> readMap(String id) async {
    if (!isValidCommentaryMapId(id)) return null;
    for (final suffix in const [_gzSuffix, _jsonSuffix, _plainSuffix]) {
      final f = _fileFor(id, suffix);
      if (await f.exists()) {
        return decodeCommentaryMapBytes(await f.readAsBytes(), fallbackId: id);
      }
    }
    return null;
  }

  @override
  Future<void> writeMap(CommentaryMapDocument doc) async {
    final target = _fileFor(doc.id, _gzSuffix);
    await dir.create(recursive: true);
    final tmp = File('${target.path}.tmp.${DateTime.now().microsecondsSinceEpoch}');
    await tmp.writeAsBytes(encodeCommentaryMapGzip(doc), flush: true);
    await tmp.rename(target.path);
    for (final staleSuffix in const [_jsonSuffix, _plainSuffix]) {
      final stale = _fileFor(doc.id, staleSuffix);
      if (await stale.exists()) {
        await stale.delete();
      }
    }
  }

  @override
  Future<bool> deleteMap(String id) async {
    if (!isValidCommentaryMapId(id)) return false;
    var existed = false;
    for (final suffix in const [_gzSuffix, _jsonSuffix, _plainSuffix]) {
      final f = _fileFor(id, suffix);
      if (await f.exists()) {
        await f.delete();
        existed = true;
      }
    }
    return existed;
  }

  @override
  Future<List<CommentaryMapDocument>> listMaps({
    String? packId,
    String? workId,
    Iterable<String> packIds = const [],
  }) async {
    if (!await dir.exists()) return const [];
    final hasFilter =
        (packId != null && packId.trim().isNotEmpty) ||
        (workId != null && workId.trim().isNotEmpty) ||
        packIds.any((p) => p.trim().isNotEmpty);
    final byId = <String, CommentaryMapDocument>{};
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      final String id;
      final bool isGz;
      if (name.endsWith(_gzSuffix)) {
        id = name.substring(0, name.length - _gzSuffix.length);
        isGz = true;
      } else if (name.endsWith(_jsonSuffix)) {
        id = name.substring(0, name.length - _jsonSuffix.length);
        isGz = false;
      } else if (name.endsWith(_plainSuffix)) {
        id = name.substring(0, name.length - _plainSuffix.length);
        isGz = false;
      } else {
        continue;
      }
      if (!isValidCommentaryMapId(id)) continue;
      if (byId.containsKey(id) && !isGz) continue;
      try {
        final doc = decodeCommentaryMapBytes(await entity.readAsBytes(), fallbackId: id);
        if (!hasFilter || doc.matchesWork(packId: packId, workId: workId, packIds: packIds)) {
          byId[id] = doc;
        }
      } on FormatException {
        // Ignore corrupt/orphan files rather than blocking other maps.
      }
    }
    final ids = byId.keys.toList()..sort();
    return [for (final id in ids) byId[id]!];
  }
}
