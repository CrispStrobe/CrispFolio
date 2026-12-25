import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:http/http.dart' as http;

import 'library.dart';

/// Cached HTTP response for conditional IIIF manifest retrieval (`ETag` /
/// `Last-Modified` + SHA-256 integrity checksum).
class CachedIiifResponse {
  const CachedIiifResponse({
    required this.url,
    required this.body,
    required this.sha256Hex,
    required this.retrievedAt,
    this.etag,
    this.lastModified,
  });

  final String url;
  final String body;
  final String sha256Hex;
  final String retrievedAt;
  final String? etag;
  final String? lastModified;

  Map<String, Object?> toJson() => {
    'url': url,
    'body': body,
    'sha256': sha256Hex,
    'retrievedAt': retrievedAt,
    if (etag != null && etag!.isNotEmpty) 'etag': etag,
    if (lastModified != null && lastModified!.isNotEmpty) 'lastModified': lastModified,
  };

  static CachedIiifResponse fromJson(Map<String, Object?> j) {
    final url = j['url'], body = j['body'], hash = j['sha256'], retrievedAt = j['retrievedAt'];
    if (url is! String || body is! String || hash is! String || retrievedAt is! String) {
      throw const FormatException('Invalid cached IIIF response JSON');
    }
    return CachedIiifResponse(
      url: url,
      body: body,
      sha256Hex: hash,
      retrievedAt: retrievedAt,
      etag: j['etag'] as String?,
      lastModified: j['lastModified'] as String?,
    );
  }
}

/// Pure-Dart storage interface for conditional IIIF manifest caching.
abstract interface class IiifHttpCache {
  Future<CachedIiifResponse?> read(String url);
  Future<void> write(CachedIiifResponse entry);
}

/// In-memory [IiifHttpCache] for tests and ephemeral sessions.
class MemoryIiifCache implements IiifHttpCache {
  final Map<String, CachedIiifResponse> _entries = {};

  @override
  Future<CachedIiifResponse?> read(String url) async => _entries[url];

  @override
  Future<void> write(CachedIiifResponse entry) async {
    _entries[entry.url] = entry;
  }

  int get length => _entries.length;
}

/// Result of a conditional IIIF manifest fetch.
class ConditionalIiifResult {
  const ConditionalIiifResult({
    required this.manifest,
    required this.response,
    required this.fromCache,
  });

  final IiifManifest manifest;
  final CachedIiifResponse response;

  /// True when the server replied `304 Not Modified` and the cached body was
  /// reused without re-downloading.
  final bool fromCache;
}

/// Fetches an IIIF Presentation manifest using polite conditional HTTP requests
/// (`If-None-Match` / `If-Modified-Since`), verifies that the JSON parses as an
/// IIIF manifest before caching, and records a SHA-256 checksum and UTC
/// retrieval timestamp (`MED-02`).
Future<ConditionalIiifResult> fetchIiifManifestConditional(
  Uri uri, {
  http.Client? client,
  IiifHttpCache? cache,
  int maxHeight = 2200,
  DateTime Function()? now,
  String userAgent = 'CrispFolio/1.0 (+https://github.com/CrispStrobe/CrispFolio)',
}) async {
  final key = uri.toString();
  final cached = cache == null ? null : await cache.read(key);
  final headers = <String, String>{
    'Accept': 'application/ld+json, application/json',
    'User-Agent': userAgent,
    if (cached?.etag != null && cached!.etag!.isNotEmpty) 'If-None-Match': cached.etag!,
    if (cached?.lastModified != null && cached!.lastModified!.isNotEmpty)
      'If-Modified-Since': cached.lastModified!,
  };

  final ownClient = client == null;
  final httpClient = client ?? http.Client();
  try {
    final response = await httpClient.get(uri, headers: headers);
    if (response.statusCode == 304 && cached != null) {
      final manifest = parseIiifManifest(cached.body, maxHeight: maxHeight);
      return ConditionalIiifResult(manifest: manifest, response: cached, fromCache: true);
    }
    if (response.statusCode != 200) {
      throw UserError('Cannot fetch IIIF manifest $uri (HTTP ${response.statusCode})');
    }
    final bytes = response.bodyBytes;
    final body = utf8.decode(bytes);
    final manifest = parseIiifManifest(body, maxHeight: maxHeight);
    final timestamp = (now ?? DateTime.now)().toUtc().toIso8601String();
    final entry = CachedIiifResponse(
      url: key,
      body: body,
      sha256Hex: sha256.convert(bytes).toString(),
      retrievedAt: timestamp,
      etag: response.headers['etag'],
      lastModified: response.headers['last-modified'],
    );
    if (cache != null) await cache.write(entry);
    return ConditionalIiifResult(manifest: manifest, response: entry, fromCache: false);
  } finally {
    if (ownClient) httpClient.close();
  }
}

/// Fetches a medieval witness manifest via conditional HTTP and adapts it into
/// a [MedievalWitness] with checksum and retrieval timestamp populated.
Future<({MedievalWitness witness, bool fromCache})> fetchMedievalWitness(
  Uri manifestUri, {
  http.Client? client,
  IiifHttpCache? cache,
  int maxHeight = 2200,
  String? recordUrl,
  String? imageEvidenceUrl,
  String? metadataLicenceUri,
  String? metadataEvidenceUrl,
  RightsReviewStatus reviewStatus = RightsReviewStatus.unverified,
  DateTime Function()? now,
}) async {
  final fetched = await fetchIiifManifestConditional(
    manifestUri,
    client: client,
    cache: cache,
    maxHeight: maxHeight,
    now: now,
  );
  final witness = adaptMedievalManifest(
    fetched.manifest,
    retrievedAt: fetched.response.retrievedAt,
    manifestUrl: manifestUri.toString(),
    recordUrl: recordUrl,
    imageEvidenceUrl: imageEvidenceUrl,
    metadataLicenceUri: metadataLicenceUri,
    metadataEvidenceUrl: metadataEvidenceUrl,
    manifestChecksum: fetched.response.sha256Hex,
    reviewStatus: reviewStatus,
  );
  return (witness: witness, fromCache: fetched.fromCache);
}
