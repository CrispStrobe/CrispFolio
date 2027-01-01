import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:http/http.dart' as http;

import 'library.dart';
import 'standoff_alignment_store.dart';

/// Pinned immutable Hugging Face dataset commit in `cstr/crispfolio-sources`
/// for the verified stand-off alignment catalog (`alignments/index.json`, 24 pairs:
/// Wave 1 + Wave 2 CSLS).
const defaultStandoffCatalogRevision = '29854ec8947bc277f22f965e495ac191befc1964';

/// Relative path of the stand-off alignment catalog index within the dataset.
const defaultStandoffCatalogIndexPath = 'alignments/index.json';

final _sha1CommitPattern = RegExp(r'^[a-f0-9]{40}$');
final _sha256Pattern = RegExp(r'^[a-f0-9]{64}$');
final _safeAlignmentPathPattern = RegExp(r'^alignments/[a-zA-Z0-9._-]+\.align\.json(\.gz)?$');

/// Builds the base URI for an immutable pinned snapshot of
/// `cstr/crispfolio-sources` on Hugging Face.
Uri standoffCatalogBaseUri({String revision = defaultStandoffCatalogRevision}) {
  if (!_sha1CommitPattern.hasMatch(revision)) {
    throw FormatException(
      'Stand-off catalog revision must be an immutable 40-character hex commit SHA (got "$revision").',
    );
  }
  return Uri.https('huggingface.co', '/datasets/cstr/crispfolio-sources/resolve/$revision/');
}

Uri _resolveCatalogUri(Uri? baseUri, String revision, String relativePath) {
  final root = baseUri ?? standoffCatalogBaseUri(revision: revision);
  final normalizedRoot = root.path.endsWith('/') ? root : root.replace(path: '${root.path}/');
  return normalizedRoot.resolve(relativePath);
}

/// One published, digest-pinned stand-off alignment entry from
/// `alignments/index.json` (`PAIR-05B`).
class RemoteStandoffAlignmentEntry {
  const RemoteStandoffAlignmentEntry({
    required this.id,
    required this.author,
    required this.work,
    required this.sourceEditionId,
    required this.targetEditionId,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.path,
    required this.bytes,
    required this.sha256,
    required this.encoder,
    required this.paragraphUnitsAligned,
    required this.sentenceUnitsAligned,
    required this.wordLinksTotal,
    required this.wordLinksSure,
    this.terminologyAnchorHits = 0,
    this.updated = '',
  });

  final String id;
  final String author;
  final String work;
  final String sourceEditionId;
  final String targetEditionId;
  final String sourceLanguage;
  final String targetLanguage;
  final String path;
  final int bytes;
  final String sha256;
  final String encoder;
  final int paragraphUnitsAligned;
  final int sentenceUnitsAligned;
  final int wordLinksTotal;
  final int wordLinksSure;
  final int terminologyAnchorHits;
  final String updated;

  /// Canonical order-independent pair key matching [StandoffAlignmentStore].
  String get pairKey => standoffPairKey(sourceEditionId, targetEditionId);

  /// Whether this catalog entry aligns ([editionA], [editionB]) in either order.
  bool matchesPair(String editionA, String editionB) =>
      (sourceEditionId == editionA && targetEditionId == editionB) ||
      (sourceEditionId == editionB && targetEditionId == editionA);

  /// Resolves the download URI for this alignment artifact under [baseUri] or
  /// the pinned `cstr/crispfolio-sources` [revision].
  Uri fileUri({Uri? baseUri, String revision = defaultStandoffCatalogRevision}) =>
      _resolveCatalogUri(baseUri, revision, path);

  factory RemoteStandoffAlignmentEntry.fromJson(Map<String, Object?> json) {
    final id = (json['id'] as String? ?? '').trim();
    final sourceEditionId = (json['sourceId'] as String? ?? '').trim();
    final targetEditionId = (json['targetId'] as String? ?? '').trim();
    final path = (json['path'] as String? ?? '').trim();
    final digest = (json['sha256'] as String? ?? '').trim().toLowerCase();
    final bytes = (json['bytes'] as num?)?.toInt() ?? 0;

    if (id.isEmpty) {
      throw const FormatException('Remote stand-off alignment entry is missing "id".');
    }
    if (!isValidStandoffEditionId(sourceEditionId) ||
        !isValidStandoffEditionId(targetEditionId) ||
        sourceEditionId == targetEditionId) {
      throw FormatException(
        'Remote stand-off alignment "$id" has invalid edition pair '
        '("$sourceEditionId", "$targetEditionId").',
      );
    }
    if (!_safeAlignmentPathPattern.hasMatch(path)) {
      throw FormatException('Remote stand-off alignment "$id" has unsafe path "$path".');
    }
    if (!_sha256Pattern.hasMatch(digest)) {
      throw FormatException('Remote stand-off alignment "$id" has invalid sha256 "$digest".');
    }
    if (bytes <= 0) {
      throw FormatException('Remote stand-off alignment "$id" has invalid byte size $bytes.');
    }

    return RemoteStandoffAlignmentEntry(
      id: id,
      author: (json['author'] as String? ?? '').trim(),
      work: (json['work'] as String? ?? '').trim(),
      sourceEditionId: sourceEditionId,
      targetEditionId: targetEditionId,
      sourceLanguage: (json['sourceLanguage'] as String? ?? '').trim(),
      targetLanguage: (json['targetLanguage'] as String? ?? '').trim(),
      path: path,
      bytes: bytes,
      sha256: digest,
      encoder: (json['encoder'] as String? ?? '').trim(),
      paragraphUnitsAligned: (json['paragraphUnitsAligned'] as num?)?.toInt() ?? 0,
      sentenceUnitsAligned: (json['sentenceUnitsAligned'] as num?)?.toInt() ?? 0,
      wordLinksTotal: (json['wordLinksTotal'] as num?)?.toInt() ?? 0,
      wordLinksSure: (json['wordLinksSure'] as num?)?.toInt() ?? 0,
      terminologyAnchorHits: (json['terminologyAnchorHits'] as num?)?.toInt() ?? 0,
      updated: (json['updated'] as String? ?? '').trim(),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'author': author,
    'work': work,
    'source_edition_id': sourceEditionId,
    'target_edition_id': targetEditionId,
    'pair_key': pairKey,
    'source_language': sourceLanguage,
    'target_language': targetLanguage,
    'path': path,
    'bytes': bytes,
    'sha256': sha256,
    'encoder': encoder,
    'paragraph_units_aligned': paragraphUnitsAligned,
    'sentence_units_aligned': sentenceUnitsAligned,
    'word_links_total': wordLinksTotal,
    'word_links_sure': wordLinksSure,
    'terminology_anchor_hits': terminologyAnchorHits,
    if (updated.isNotEmpty) 'updated': updated,
  };
}

/// Parsed remote stand-off alignment catalog (`alignments/index.json`).
class RemoteStandoffAlignmentIndex {
  const RemoteStandoffAlignmentIndex({
    required this.schemaVersion,
    required this.updated,
    required this.entries,
  });

  final int schemaVersion;
  final String updated;
  final List<RemoteStandoffAlignmentEntry> entries;

  /// Order-independent lookup for an alignment pairing [editionA] and [editionB].
  RemoteStandoffAlignmentEntry? findForPair(String editionA, String editionB) {
    for (final entry in entries) {
      if (entry.matchesPair(editionA, editionB)) return entry;
    }
    return null;
  }

  /// Lookup by catalog pair identifier (e.g. `ghazali-munqidh-ar-en`).
  RemoteStandoffAlignmentEntry? findById(String id) {
    final target = id.trim();
    for (final entry in entries) {
      if (entry.id == target) return entry;
    }
    return null;
  }

  /// Returns all catalog entries involving [editionId] on either side.
  List<RemoteStandoffAlignmentEntry> forEdition(String editionId) {
    final target = editionId.trim();
    if (target.isEmpty) return entries;
    return [
      for (final entry in entries)
        if (entry.sourceEditionId == target || entry.targetEditionId == target) entry,
    ];
  }

  factory RemoteStandoffAlignmentIndex.fromJson(Map<String, Object?> json) {
    final version = (json['schemaVersion'] as num?)?.toInt() ?? 0;
    if (version < 1) {
      throw FormatException('Unsupported stand-off alignment index schemaVersion: $version');
    }
    final rawList = json['alignments'];
    if (rawList is! List) {
      throw const FormatException('Stand-off alignment index is missing "alignments" list.');
    }
    final parsed = <RemoteStandoffAlignmentEntry>[];
    for (final item in rawList) {
      if (item is! Map<Object?, Object?>) {
        throw const FormatException('Each entry in "alignments" must be a JSON object.');
      }
      parsed.add(RemoteStandoffAlignmentEntry.fromJson(item.cast<String, Object?>()));
    }
    return RemoteStandoffAlignmentIndex(
      schemaVersion: version,
      updated: (json['updated'] as String? ?? '').trim(),
      entries: List.unmodifiable(parsed),
    );
  }
}

/// Downloads and parses the published stand-off alignment catalog index
/// (`alignments/index.json`) from [baseUri] or the pinned dataset [revision].
///
/// Explicit download only: callers in the Reader must gate this on `!offlineOnly`.
Future<RemoteStandoffAlignmentIndex> fetchRemoteStandoffIndex({
  http.Client? client,
  Uri? baseUri,
  String revision = defaultStandoffCatalogRevision,
}) async {
  final uri = _resolveCatalogUri(baseUri, revision, defaultStandoffCatalogIndexPath);
  final ownedClient = client == null ? http.Client() : null;
  final effectiveClient = client ?? ownedClient!;
  try {
    final response = await effectiveClient.get(uri);
    if (response.statusCode != 200) {
      throw FormatException(
        'Failed to download stand-off alignment index ($uri): HTTP ${response.statusCode}.',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<Object?, Object?>) {
      throw const FormatException('Stand-off alignment index must be a JSON object.');
    }
    return RemoteStandoffAlignmentIndex.fromJson(decoded.cast<String, Object?>());
  } finally {
    ownedClient?.close();
  }
}

/// Downloads a single published `.align.json.gz` artifact, verifies both its
/// exact byte length and SHA-256 digest against [entry] BEFORE decoding, and
/// verifies that the decoded provenance matches [entry]'s edition pair.
Future<AlignmentExchangeDocument> fetchRemoteStandoffAlignment(
  RemoteStandoffAlignmentEntry entry, {
  http.Client? client,
  Uri? baseUri,
  String revision = defaultStandoffCatalogRevision,
}) async {
  final uri = entry.fileUri(baseUri: baseUri, revision: revision);
  final ownedClient = client == null ? http.Client() : null;
  final effectiveClient = client ?? ownedClient!;
  try {
    final response = await effectiveClient.get(uri);
    if (response.statusCode != 200) {
      throw FormatException(
        'Failed to download stand-off alignment "${entry.id}" ($uri): HTTP ${response.statusCode}.',
      );
    }
    final bytes = response.bodyBytes;
    if (bytes.length != entry.bytes) {
      throw FormatException(
        'Byte-length mismatch for stand-off alignment "${entry.id}": '
        'expected ${entry.bytes} bytes, got ${bytes.length}.',
      );
    }
    final actualSha = sha256.convert(bytes).toString();
    if (actualSha != entry.sha256) {
      throw FormatException(
        'SHA-256 mismatch for stand-off alignment "${entry.id}": '
        'expected ${entry.sha256}, got $actualSha.',
      );
    }
    final doc = decodeStandoffAlignmentBytes(bytes);
    if (!entry.matchesPair(doc.provenance.sourceEditionId, doc.provenance.targetEditionId)) {
      throw FormatException(
        'Stand-off alignment "${entry.id}" provenance pair '
        '(${doc.provenance.sourceEditionId} <-> ${doc.provenance.targetEditionId}) '
        'does not match catalog entry (${entry.sourceEditionId} <-> ${entry.targetEditionId}).',
      );
    }
    return doc;
  } finally {
    ownedClient?.close();
  }
}

/// Result of downloading, verifying, persisting, and hydrating a remote
/// stand-off alignment into a [Library].
class RemoteStandoffSyncResult {
  const RemoteStandoffSyncResult({
    required this.entry,
    required this.document,
    required this.summary,
    required this.hydrated,
    required this.sourceInstalled,
    required this.targetInstalled,
    this.note,
  });

  final RemoteStandoffAlignmentEntry entry;
  final AlignmentExchangeDocument document;
  final StandoffAlignmentSummary summary;
  final bool hydrated;
  final bool sourceInstalled;
  final bool targetInstalled;
  final String? note;
}

/// Downloads and SHA-256-verifies [entry], persists it in [library]'s
/// [StandoffAlignmentStore], and hydrates it immediately if both editions are
/// installed.
Future<RemoteStandoffSyncResult> syncRemoteStandoffAlignment(
  Library library,
  RemoteStandoffAlignmentEntry entry, {
  http.Client? client,
  Uri? baseUri,
  String revision = defaultStandoffCatalogRevision,
  double sureThreshold = defaultStandoffSureThreshold,
}) async {
  if (library is! StandoffAlignmentLibrary) {
    throw const FormatException('This library does not support persistent stand-off alignments.');
  }
  final doc = await fetchRemoteStandoffAlignment(
    entry,
    client: client,
    baseUri: baseUri,
    revision: revision,
  );
  await library.standoffAlignmentStore.writeAlignment(doc);
  final summary = summarizeStandoffAlignment(doc);
  final installedIds = {for (final p in library.packs) p.id};
  final srcId = doc.provenance.sourceEditionId;
  final tgtId = doc.provenance.targetEditionId;
  final srcInstalled = installedIds.contains(srcId);
  final tgtInstalled = installedIds.contains(tgtId);
  var hydrated = false;
  String? note;
  if (srcInstalled && tgtInstalled) {
    final source = await library.open(srcId);
    final target = await library.open(tgtId);
    hydrated = StandoffAlignment.register(source, target, doc, sureThreshold: sureThreshold);
    if (!hydrated) {
      note =
          'Saved to store, but installed edition revisions do not match provenance '
          '(${doc.provenance.sourceRevision} / ${doc.provenance.targetRevision}).';
    }
  } else {
    note = 'Saved to store. Install both "$srcId" and "$tgtId" to activate parallel views.';
  }
  return RemoteStandoffSyncResult(
    entry: entry,
    document: doc,
    summary: summary,
    hydrated: hydrated,
    sourceInstalled: srcInstalled,
    targetInstalled: tgtInstalled,
    note: note,
  );
}
