import 'dart:io';

import 'package:folio_core/folio_core.dart';

import 'edition_concordance_store.dart';

/// Disk-backed [EditionConcordanceStore] persisting compact gzipped declarative
/// concordances under `<library>/edition-concordances/<id>.edition-concordance.json.gz`
/// using atomic write-then-rename swaps.
class FolderEditionConcordanceStore implements EditionConcordanceStore {
  FolderEditionConcordanceStore(Directory libraryFolder)
    : dir = Directory('${libraryFolder.path}/edition-concordances');

  final Directory dir;

  static const _gzSuffix = '.edition-concordance.json.gz';
  static const _jsonSuffix = '.edition-concordance.json';
  static const _plainSuffix = '.json';

  File _fileFor(String id, String suffix) {
    if (!isValidEditionConcordanceId(id)) {
      throw FormatException('Unsafe edition concordance id "$id"');
    }
    return File('${dir.path}/$id$suffix');
  }

  @override
  Future<EditionConcordanceDocument?> readConcordance(String id) async {
    if (!isValidEditionConcordanceId(id)) return null;
    for (final suffix in const [_gzSuffix, _jsonSuffix, _plainSuffix]) {
      final f = _fileFor(id, suffix);
      if (await f.exists()) {
        return decodeEditionConcordanceBytes(await f.readAsBytes(), fallbackId: id);
      }
    }
    return null;
  }

  @override
  Future<void> writeConcordance(EditionConcordanceDocument doc) async {
    final target = _fileFor(doc.id, _gzSuffix);
    await dir.create(recursive: true);
    final tmp = File('${target.path}.tmp.${DateTime.now().microsecondsSinceEpoch}');
    await tmp.writeAsBytes(encodeEditionConcordanceGzip(doc), flush: true);
    await tmp.rename(target.path);
    for (final staleSuffix in const [_jsonSuffix, _plainSuffix]) {
      final stale = _fileFor(doc.id, staleSuffix);
      if (await stale.exists()) {
        await stale.delete();
      }
    }
  }

  @override
  Future<bool> deleteConcordance(String id) async {
    if (!isValidEditionConcordanceId(id)) return false;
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
  Future<List<EditionConcordanceDocument>> listConcordances({
    String? packId,
    String? authorId,
    String? workId,
  }) async {
    if (!await dir.exists()) return const [];
    final byId = <String, EditionConcordanceDocument>{};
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
      if (!isValidEditionConcordanceId(id)) continue;
      if (byId.containsKey(id) && !isGz) continue;
      try {
        final doc = decodeEditionConcordanceBytes(await entity.readAsBytes(), fallbackId: id);
        if (doc.matchesFilter(packId: packId, authorId: authorId, workId: workId)) {
          byId[id] = doc;
        }
      } on FormatException {
        continue;
      }
    }
    final ids = byId.keys.toList()..sort();
    return [for (final id in ids) byId[id]!];
  }
}
