import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';

import 'library.dart';

/// Storage backend for persistent stand-off [AlignmentExchangeDocument] files
/// (`.align.json` / `.align.json.gz`, `PAIR-05`).
abstract interface class StandoffAlignmentStore {
  /// Reads the stored stand-off alignment for ([editionA], [editionB]) in
  /// either order, or returns `null` if none is stored.
  Future<AlignmentExchangeDocument?> readAlignment(String editionA, String editionB);

  /// Persists [doc] under its canonical pair key (order-independent).
  Future<void> writeAlignment(AlignmentExchangeDocument doc);

  /// Deletes the stored stand-off alignment for ([editionA], [editionB]) in
  /// either order. Returns `true` if a record existed.
  Future<bool> deleteAlignment(String editionA, String editionB);

  /// Lists all stored stand-off alignments, optionally filtered to pairs
  /// involving [editionId].
  Future<List<AlignmentExchangeDocument>> listAlignments({String? editionId});
}

/// Mixin interface for [Library] implementations that persist stand-off
/// alignment exchange documents alongside installed packs (`PAIR-05`).
abstract interface class StandoffAlignmentLibrary implements Library {
  StandoffAlignmentStore get standoffAlignmentStore;
}

/// Decodes raw UTF-8 JSON or gzip-compressed `.align.json.gz` bytes into an
/// [AlignmentExchangeDocument]. Works on both native platforms and the web.
AlignmentExchangeDocument decodeStandoffAlignmentBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('Stand-off alignment input is empty.');
  }
  final payload = bytes.length >= 2 && bytes[0] == 0x1f && bytes[1] == 0x8b
      ? GZipDecoder().decodeBytes(bytes)
      : bytes;
  final text = utf8.decode(payload);
  return _parseStandoffJson(text);
}

/// Decodes either a JSON string or a base64-encoded JSON / `.align.json.gz`
/// payload into an [AlignmentExchangeDocument].
AlignmentExchangeDocument decodeStandoffAlignmentInput(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Stand-off alignment input is empty.');
  }
  if (trimmed.startsWith('{')) {
    return _parseStandoffJson(trimmed);
  }
  try {
    final decoded = base64Decode(trimmed.replaceAll(RegExp(r'\s+'), ''));
    return decodeStandoffAlignmentBytes(decoded);
  } on FormatException {
    throw const FormatException(
      'Invalid stand-off alignment payload: expected JSON or gzipped .align.json.gz bytes.',
    );
  }
}

AlignmentExchangeDocument _parseStandoffJson(String text) {
  final decoded = jsonDecode(text);
  if (decoded is! Map<Object?, Object?>) {
    throw const FormatException('Stand-off alignment JSON must be an object.');
  }
  final doc = AlignmentExchangeDocument.fromJson(decoded.cast<String, Object?>());
  if (!isValidStandoffEditionId(doc.provenance.sourceEditionId) ||
      !isValidStandoffEditionId(doc.provenance.targetEditionId) ||
      doc.provenance.sourceEditionId == doc.provenance.targetEditionId) {
    throw FormatException(
      'Stand-off alignment provenance must name two distinct valid edition IDs '
      '(got "${doc.provenance.sourceEditionId}" and "${doc.provenance.targetEditionId}").',
    );
  }
  return doc;
}

/// Encodes [doc] as compact gzip-compressed UTF-8 JSON (`.align.json.gz`).
Uint8List encodeStandoffAlignmentGzip(AlignmentExchangeDocument doc) {
  final raw = utf8.encode(doc.encodeJson());
  return Uint8List.fromList(GZipEncoder().encode(raw));
}

/// Hydrates any persisted stand-off alignment between [source] and [target]
/// from [library] onto both packs in memory.
///
/// Safe to call repeatedly: returns any already-registered [StandoffAlignment]
/// without re-reading storage.
Future<StandoffAlignment?> hydrateStandoffAlignment(
  Library library,
  Pack source,
  Pack target, {
  double sureThreshold = defaultStandoffSureThreshold,
}) async {
  if (StandoffAlignment.of(source, target) case final existing?) {
    return existing;
  }
  if (library is! StandoffAlignmentLibrary) return null;
  final doc = await library.standoffAlignmentStore.readAlignment(source.info.id, target.info.id);
  if (doc == null) return null;
  final ok = StandoffAlignment.register(source, target, doc, sureThreshold: sureThreshold);
  return ok ? StandoffAlignment.of(source, target) : null;
}

/// In-memory [StandoffAlignmentStore] used by [MemoryLibrary] and unit tests.
/// Stores deep JSON copies so callers cannot mutate persisted documents in place.
class MemoryStandoffAlignmentStore implements StandoffAlignmentStore {
  final Map<String, String> _blobs = {};

  @override
  Future<AlignmentExchangeDocument?> readAlignment(String editionA, String editionB) async {
    final key = standoffPairKey(editionA, editionB);
    final raw = _blobs[key];
    if (raw == null) return null;
    return _parseStandoffJson(raw);
  }

  @override
  Future<void> writeAlignment(AlignmentExchangeDocument doc) async {
    final key = standoffPairKey(doc.provenance.sourceEditionId, doc.provenance.targetEditionId);
    _blobs[key] = doc.encodeJson();
  }

  @override
  Future<bool> deleteAlignment(String editionA, String editionB) async {
    final key = standoffPairKey(editionA, editionB);
    return _blobs.remove(key) != null;
  }

  @override
  Future<List<AlignmentExchangeDocument>> listAlignments({String? editionId}) async {
    final filter = editionId?.trim() ?? '';
    final entries = _blobs.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    final out = <AlignmentExchangeDocument>[];
    for (final entry in entries) {
      final doc = _parseStandoffJson(entry.value);
      if (filter.isEmpty ||
          doc.provenance.sourceEditionId == filter ||
          doc.provenance.targetEditionId == filter) {
        out.add(doc);
      }
    }
    return out;
  }
}
