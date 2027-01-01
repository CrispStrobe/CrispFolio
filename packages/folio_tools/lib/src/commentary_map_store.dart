import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';

import 'library.dart';

/// Storage backend for persistent declarative [CommentaryMapDocument] files
/// (`.commentary-map.json` / `.commentary-map.json.gz`).
abstract interface class CommentaryMapStore {
  /// Reads the stored commentary map with [id], or returns `null` if absent.
  Future<CommentaryMapDocument?> readMap(String id);

  /// Persists [doc] under its safe [CommentaryMapDocument.id].
  Future<void> writeMap(CommentaryMapDocument doc);

  /// Deletes the stored commentary map with [id]. Returns `true` if one existed.
  Future<bool> deleteMap(String id);

  /// Lists all stored commentary maps, optionally filtered to maps referencing
  /// [packId], [workId], or any ID in [packIds].
  Future<List<CommentaryMapDocument>> listMaps({
    String? packId,
    String? workId,
    Iterable<String> packIds = const [],
  });
}

/// Mixin interface for [Library] implementations that persist declarative
/// commentary maps alongside installed packs.
abstract interface class CommentaryMapLibrary implements Library {
  CommentaryMapStore get commentaryMapStore;
}

/// Decodes raw UTF-8 JSON or gzip-compressed `.commentary-map.json.gz` bytes
/// into a [CommentaryMapDocument]. Works on both native platforms and the web.
CommentaryMapDocument decodeCommentaryMapBytes(List<int> bytes, {String? fallbackId}) {
  if (bytes.isEmpty) {
    throw const FormatException('Commentary map input is empty.');
  }
  final payload = bytes.length >= 2 && bytes[0] == 0x1f && bytes[1] == 0x8b
      ? GZipDecoder().decodeBytes(bytes)
      : bytes;
  return parseCommentaryMapJson(utf8.decode(payload), fallbackId: fallbackId);
}

/// Decodes either a JSON string or base64-encoded JSON / `.commentary-map.json.gz`
/// payload into a [CommentaryMapDocument].
CommentaryMapDocument decodeCommentaryMapInput(String raw, {String? fallbackId}) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Commentary map input is empty.');
  }
  if (trimmed.startsWith('{')) {
    return parseCommentaryMapJson(trimmed, fallbackId: fallbackId);
  }
  try {
    final decoded = base64Decode(trimmed.replaceAll(RegExp(r'\s+'), ''));
    return decodeCommentaryMapBytes(decoded, fallbackId: fallbackId);
  } on FormatException {
    throw const FormatException(
      'Invalid commentary map payload: expected JSON or gzipped .commentary-map.json.gz bytes.',
    );
  }
}

/// Encodes [doc] as compact gzip-compressed UTF-8 JSON (`.commentary-map.json.gz`).
Uint8List encodeCommentaryMapGzip(CommentaryMapDocument doc) {
  final raw = utf8.encode(doc.encodeJson());
  return Uint8List.fromList(GZipEncoder().encode(raw));
}

/// In-memory [CommentaryMapStore] used by [MemoryLibrary] and unit tests.
class MemoryCommentaryMapStore implements CommentaryMapStore {
  final Map<String, String> _blobs = {};

  @override
  Future<CommentaryMapDocument?> readMap(String id) async {
    final raw = _blobs[id];
    if (raw == null) return null;
    return parseCommentaryMapJson(raw);
  }

  @override
  Future<void> writeMap(CommentaryMapDocument doc) async {
    if (!isValidCommentaryMapId(doc.id)) {
      throw FormatException('Unsafe commentary map id "${doc.id}"');
    }
    _blobs[doc.id] = doc.encodeJson();
  }

  @override
  Future<bool> deleteMap(String id) async => _blobs.remove(id) != null;

  @override
  Future<List<CommentaryMapDocument>> listMaps({
    String? packId,
    String? workId,
    Iterable<String> packIds = const [],
  }) async {
    final hasFilter =
        (packId != null && packId.trim().isNotEmpty) ||
        (workId != null && workId.trim().isNotEmpty) ||
        packIds.any((p) => p.trim().isNotEmpty);
    final ids = _blobs.keys.toList()..sort();
    final out = <CommentaryMapDocument>[];
    for (final id in ids) {
      final doc = parseCommentaryMapJson(_blobs[id]!);
      if (!hasFilter || doc.matchesWork(packId: packId, workId: workId, packIds: packIds)) {
        out.add(doc);
      }
    }
    return out;
  }
}
