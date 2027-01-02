import 'dart:io';

import 'package:folio_core/folio_core.dart';

import 'standoff_alignment_store.dart';

/// Disk-backed [StandoffAlignmentStore] persisting compact gzipped exchange
/// documents under `<library>/alignments/<pairKey>.align.json.gz` using atomic
/// write-then-rename swaps (`PAIR-05`).
///
/// Also transparently reads uncompressed `<pairKey>.align.json` files placed in
/// `<library>/alignments/`.
class FolderStandoffAlignmentStore implements StandoffAlignmentStore {
  FolderStandoffAlignmentStore(Directory libraryFolder)
    : dir = Directory('${libraryFolder.path}/alignments');

  final Directory dir;

  static const _gzSuffix = '.align.json.gz';
  static const _jsonSuffix = '.align.json';

  File _gzFileFor(String pairKey) {
    if (!isValidStandoffPairKey(pairKey)) {
      throw FormatException('Unsafe stand-off alignment pair key "$pairKey"');
    }
    return File('${dir.path}/$pairKey$_gzSuffix');
  }

  File _jsonFileFor(String pairKey) {
    if (!isValidStandoffPairKey(pairKey)) {
      throw FormatException('Unsafe stand-off alignment pair key "$pairKey"');
    }
    return File('${dir.path}/$pairKey$_jsonSuffix');
  }

  @override
  Future<AlignmentExchangeDocument?> readAlignment(String editionA, String editionB) async {
    final key = standoffPairKey(editionA, editionB);
    final gz = _gzFileFor(key);
    if (await gz.exists()) {
      return decodeStandoffAlignmentBytes(await gz.readAsBytes());
    }
    final plain = _jsonFileFor(key);
    if (await plain.exists()) {
      return decodeStandoffAlignmentBytes(await plain.readAsBytes());
    }
    return null;
  }

  @override
  Future<void> writeAlignment(AlignmentExchangeDocument doc) async {
    final key = standoffPairKey(doc.provenance.sourceEditionId, doc.provenance.targetEditionId);
    final target = _gzFileFor(key);
    await dir.create(recursive: true);
    final tmp = File('${target.path}.tmp.${DateTime.now().microsecondsSinceEpoch}');
    final encoded = encodeStandoffAlignmentGzip(doc);
    await tmp.writeAsBytes(encoded, flush: true);
    await tmp.rename(target.path);
    // Clean up any stale plain JSON variant for the same pair key.
    final plain = _jsonFileFor(key);
    if (await plain.exists()) {
      await plain.delete();
    }
  }

  @override
  Future<bool> deleteAlignment(String editionA, String editionB) async {
    final key = standoffPairKey(editionA, editionB);
    var existed = false;
    final gz = _gzFileFor(key);
    if (await gz.exists()) {
      await gz.delete();
      existed = true;
    }
    final plain = _jsonFileFor(key);
    if (await plain.exists()) {
      await plain.delete();
      existed = true;
    }
    return existed;
  }

  @override
  Future<List<AlignmentExchangeDocument>> listAlignments({String? editionId}) async {
    if (!await dir.exists()) return const [];
    final filter = editionId?.trim() ?? '';
    final byKey = <String, AlignmentExchangeDocument>{};
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      final String key;
      if (name.endsWith(_gzSuffix)) {
        key = name.substring(0, name.length - _gzSuffix.length);
      } else if (name.endsWith(_jsonSuffix)) {
        key = name.substring(0, name.length - _jsonSuffix.length);
      } else {
        continue;
      }
      if (!isValidStandoffPairKey(key)) continue;
      // Prefer .align.json.gz if both somehow exist.
      if (byKey.containsKey(key) && name.endsWith(_jsonSuffix)) continue;
      try {
        final doc = decodeStandoffAlignmentBytes(await entity.readAsBytes());
        if (filter.isEmpty ||
            doc.provenance.sourceEditionId == filter ||
            doc.provenance.targetEditionId == filter) {
          byKey[key] = doc;
        }
      } on FormatException {
        // Ignore corrupt/orphan files rather than blocking other pairs.
      }
    }
    final keys = byKey.keys.toList()..sort();
    return [for (final k in keys) byKey[k]!];
  }
}
