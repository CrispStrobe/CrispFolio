import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';

import 'library.dart';

/// Storage backend for persistent declarative [EditionConcordanceDocument] files
/// (`.edition-concordance.json` / `.edition-concordance.json.gz`).
abstract interface class EditionConcordanceStore {
  /// Reads the stored concordance with [id], or returns `null` if absent.
  Future<EditionConcordanceDocument?> readConcordance(String id);

  /// Persists [doc] under its safe [EditionConcordanceDocument.id].
  Future<void> writeConcordance(EditionConcordanceDocument doc);

  /// Deletes the stored concordance with [id]. Returns `true` if one existed.
  Future<bool> deleteConcordance(String id);

  /// Lists all stored concordances, optionally filtered by [packId],
  /// [authorId], or [workId].
  Future<List<EditionConcordanceDocument>> listConcordances({
    String? packId,
    String? authorId,
    String? workId,
  });
}

/// Mixin interface for [Library] implementations that persist declarative
/// multi-edition concordances alongside installed packs.
abstract interface class EditionConcordanceLibrary implements Library {
  EditionConcordanceStore get editionConcordanceStore;
}

/// Decodes raw UTF-8 JSON, TSV, or gzip-compressed `.edition-concordance.json.gz`
/// bytes into an [EditionConcordanceDocument]. Works on native platforms and web.
EditionConcordanceDocument decodeEditionConcordanceBytes(
  List<int> bytes, {
  String? fallbackId,
  String title = '',
  String author = '',
  String licence = 'CC0-1.0',
}) {
  if (bytes.isEmpty) {
    throw const FormatException('Edition concordance input is empty.');
  }
  final payload = bytes.length >= 2 && bytes[0] == 0x1f && bytes[1] == 0x8b
      ? GZipDecoder().decodeBytes(bytes)
      : bytes;
  final text = utf8.decode(payload);
  final trimmed = text.trimLeft();
  if (trimmed.startsWith('{')) {
    return parseEditionConcordanceJson(text, fallbackId: fallbackId);
  }
  if (fallbackId == null || !isValidEditionConcordanceId(fallbackId)) {
    throw const FormatException(
      'Importing a TSV concordance requires a valid --id (lowercase letters, digits, ., _, -).',
    );
  }
  return parseEditionConcordanceTsv(
    text,
    id: fallbackId,
    title: title,
    author: author,
    licence: licence,
  );
}

/// Decodes JSON, TSV, or base64-encoded JSON/gzipped bytes into an
/// [EditionConcordanceDocument].
EditionConcordanceDocument decodeEditionConcordanceInput(
  String raw, {
  String? fallbackId,
  String title = '',
  String author = '',
  String licence = 'CC0-1.0',
}) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Edition concordance input is empty.');
  }
  if (trimmed.startsWith('{')) {
    return parseEditionConcordanceJson(trimmed, fallbackId: fallbackId);
  }
  if (trimmed.contains('\t') && trimmed.contains('\n')) {
    if (fallbackId == null || !isValidEditionConcordanceId(fallbackId)) {
      throw const FormatException(
        'Importing a TSV concordance requires a valid --id (lowercase letters, digits, ., _, -).',
      );
    }
    return parseEditionConcordanceTsv(
      trimmed,
      id: fallbackId,
      title: title,
      author: author,
      licence: licence,
    );
  }
  try {
    final decoded = base64Decode(trimmed.replaceAll(RegExp(r'\s+'), ''));
    return decodeEditionConcordanceBytes(
      decoded,
      fallbackId: fallbackId,
      title: title,
      author: author,
      licence: licence,
    );
  } on FormatException {
    throw const FormatException(
      'Invalid edition concordance payload: expected JSON, TSV, or gzipped .edition-concordance.json.gz.',
    );
  }
}

/// Encodes [doc] as compact gzip-compressed UTF-8 JSON.
Uint8List encodeEditionConcordanceGzip(EditionConcordanceDocument doc) {
  final raw = utf8.encode(doc.encodeJson());
  return Uint8List.fromList(GZipEncoder().encode(raw));
}

/// In-memory [EditionConcordanceStore] used by [MemoryLibrary] and unit tests.
class MemoryEditionConcordanceStore implements EditionConcordanceStore {
  final Map<String, String> _blobs = {};

  @override
  Future<EditionConcordanceDocument?> readConcordance(String id) async {
    final raw = _blobs[id];
    if (raw == null) return null;
    return parseEditionConcordanceJson(raw);
  }

  @override
  Future<void> writeConcordance(EditionConcordanceDocument doc) async {
    if (!isValidEditionConcordanceId(doc.id)) {
      throw FormatException('Unsafe edition concordance id "${doc.id}"');
    }
    _blobs[doc.id] = doc.encodeJson();
  }

  @override
  Future<bool> deleteConcordance(String id) async => _blobs.remove(id) != null;

  @override
  Future<List<EditionConcordanceDocument>> listConcordances({
    String? packId,
    String? authorId,
    String? workId,
  }) async {
    final ids = _blobs.keys.toList()..sort();
    final out = <EditionConcordanceDocument>[];
    for (final id in ids) {
      final doc = parseEditionConcordanceJson(_blobs[id]!);
      if (doc.matchesFilter(packId: packId, authorId: authorId, workId: workId)) {
        out.add(doc);
      }
    }
    return out;
  }
}
