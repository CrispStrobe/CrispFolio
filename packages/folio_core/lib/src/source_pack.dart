import 'dart:convert';

import 'rights.dart';

/// Storage destination for an asset in an open source-pack release (`MED-12`).
enum AssetStorageClass {
  /// Small metadata, manifests, or text indices allowed in Git.
  gitMetadata,

  /// Large scans, facsimiles, or binary archives stored only in approved
  /// external release storage (e.g. `cstr/crispfolio-sources` or local cache).
  approvedOfflineStorage,
}

final _sha256Pattern = RegExp(r'^[0-9a-f]{64}$');

/// One curated asset included in a reproducible permissive source-pack release.
class SourcePackAsset {
  SourcePackAsset({
    required this.assetId,
    required this.path,
    required this.sourceUrl,
    required this.sha256Hex,
    required this.byteLength,
    required this.mimeType,
    required this.storageClass,
    required this.rights,
    this.requiredLayers = const {RightsLayer.images, RightsLayer.metadata},
  }) {
    if (assetId.trim().isEmpty) {
      throw const FormatException('SourcePackAsset.assetId must not be empty');
    }
    final cleanPath = path.trim();
    if (cleanPath.isEmpty ||
        cleanPath.startsWith('/') ||
        cleanPath.contains('..') ||
        cleanPath.contains(r'\')) {
      throw FormatException('Unsafe SourcePackAsset.path "$path"');
    }
    if (!_sha256Pattern.hasMatch(sha256Hex.trim().toLowerCase())) {
      throw FormatException('Invalid SHA-256 checksum "$sha256Hex" on asset "$assetId"');
    }
    if (byteLength < 0) {
      throw FormatException('Negative byteLength on asset "$assetId"');
    }
  }

  final String assetId;
  final String path;
  final String sourceUrl;
  final String sha256Hex;
  final int byteLength;
  final String mimeType;
  final AssetStorageClass storageClass;
  final List<RightsRecord> rights;
  final Set<RightsLayer> requiredLayers;

  bool get isImageOrBinary =>
      mimeType.startsWith('image/') ||
      mimeType == 'application/pdf' ||
      mimeType == 'application/zip' ||
      mimeType == 'application/octet-stream';

  Map<String, Object?> toJson() => {
    'assetId': assetId,
    'path': path,
    'sourceUrl': sourceUrl,
    'sha256': sha256Hex.toLowerCase(),
    'byteLength': byteLength,
    'mimeType': mimeType,
    'storageClass': storageClass.name,
    'requiredLayers': [for (final l in requiredLayers) l.name]..sort(),
    'rights': [for (final r in rights) r.toJson()],
  };

  static SourcePackAsset fromJson(Map<String, Object?> j) {
    final storageName = j['storageClass'] as String? ?? 'approvedOfflineStorage';
    final rawLayers = j['requiredLayers'] as List<Object?>? ?? const ['images', 'metadata'];
    final rawRights = j['rights'] as List<Object?>? ?? const [];
    return SourcePackAsset(
      assetId: j['assetId'] as String? ?? '',
      path: j['path'] as String? ?? '',
      sourceUrl: j['sourceUrl'] as String? ?? '',
      sha256Hex: j['sha256'] as String? ?? '',
      byteLength: j['byteLength'] as int? ?? 0,
      mimeType: j['mimeType'] as String? ?? '',
      storageClass: AssetStorageClass.values.firstWhere(
        (s) => s.name == storageName,
        orElse: () => throw FormatException('Unknown storageClass "$storageName"'),
      ),
      requiredLayers: {
        for (final item in rawLayers)
          if (item is String)
            RightsLayer.values.firstWhere(
              (l) => l.name == item,
              orElse: () => throw FormatException('Unknown rights layer "$item"'),
            ),
      },
      rights: [
        for (final item in rawRights)
          if (item is Map<String, Object?>) RightsRecord.fromJson(item),
      ],
    );
  }
}

/// Reproducible permissive source-pack release manifest (`MED-12`).
///
/// Guarantees fail-closed that:
/// 1. Zero restricted (NC, SA, ND), unverified, or evidence-less assets leak
///    into the release manifest.
/// 2. Large binary assets or scans never enter `gitMetadata` storage.
/// 3. Output ordering and JSON serialization are deterministic.
class SourcePackManifest {
  const SourcePackManifest._({
    required this.packId,
    required this.version,
    required this.generatedAt,
    required this.assets,
    required this.attribution,
    required this.storeSafe,
  });

  /// Default maximum size (256 KiB) for metadata files allowed in Git.
  static const defaultMaxGitAssetBytes = 256 * 1024;

  final String packId;
  final String version;
  final String generatedAt;
  final List<SourcePackAsset> assets;
  final String attribution;
  final bool storeSafe;

  int get totalBytes => assets.fold<int>(0, (sum, a) => sum + a.byteLength);

  /// Validates every [asset] fail-closed and constructs a deterministic
  /// permissive [SourcePackManifest].
  static SourcePackManifest buildPermissive({
    required String packId,
    required String version,
    required String generatedAt,
    required Iterable<SourcePackAsset> assets,
    bool forStore = true,
    int maxGitAssetBytes = defaultMaxGitAssetBytes,
  }) {
    if (packId.trim().isEmpty || version.trim().isEmpty || generatedAt.trim().isEmpty) {
      throw const FormatException('SourcePackManifest requires packId, version, and generatedAt');
    }

    final sorted = assets.toList()..sort((a, b) => a.assetId.compareTo(b.assetId));
    final seenIds = <String>{};
    final seenPaths = <String>{};
    final attributionLines = <String>{};

    for (final asset in sorted) {
      if (!seenIds.add(asset.assetId)) {
        throw FormatException('Duplicate assetId "${asset.assetId}" in source pack "$packId"');
      }
      if (!seenPaths.add(asset.path)) {
        throw FormatException('Duplicate asset path "${asset.path}" in source pack "$packId"');
      }
      if (asset.storageClass == AssetStorageClass.gitMetadata &&
          (asset.isImageOrBinary || asset.byteLength > maxGitAssetBytes)) {
        throw FormatException(
          'Asset "${asset.assetId}" (${asset.mimeType}, ${asset.byteLength} bytes) '
          'must use approvedOfflineStorage, not gitMetadata',
        );
      }

      final report = validatePermissiveRights(
        asset.rights,
        requiredLayers: asset.requiredLayers,
        forStore: forStore,
      );
      if (!report.allowed) {
        final summary = report.issues.map((i) => i.toString()).join('; ');
        throw FormatException(
          'Refusing restricted or uncleared asset "${asset.assetId}" in permissive pack '
          '"$packId": $summary',
        );
      }
      for (final line in report.formatAttribution().split('\n')) {
        if (line.trim().isNotEmpty) attributionLines.add(line);
      }
    }

    final orderedAttribution = attributionLines.toList()..sort();
    return SourcePackManifest._(
      packId: packId.trim(),
      version: version.trim(),
      generatedAt: generatedAt.trim(),
      assets: List.unmodifiable(sorted),
      attribution: orderedAttribution.join('\n'),
      storeSafe: forStore,
    );
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': 1,
    'packId': packId,
    'version': version,
    'generatedAt': generatedAt,
    'storeSafe': storeSafe,
    'assetCount': assets.length,
    'totalBytes': totalBytes,
    'attribution': attribution,
    'assets': [for (final a in assets) a.toJson()],
  };

  /// Deterministic pretty-printed JSON for reproducible release checksums.
  String toCanonicalJson() => const JsonEncoder.withIndent('  ').convert(toJson());

  /// Re-validates a decoded manifest JSON fail-closed on load.
  static SourcePackManifest fromJson(Map<String, Object?> j) {
    final rawAssets = j['assets'];
    if (rawAssets is! List) {
      throw const FormatException('SourcePackManifest JSON requires an "assets" list');
    }
    return buildPermissive(
      packId: j['packId'] as String? ?? '',
      version: j['version'] as String? ?? '',
      generatedAt: j['generatedAt'] as String? ?? '',
      forStore: j['storeSafe'] as bool? ?? true,
      assets: [
        for (final item in rawAssets)
          if (item is Map<String, Object?>) SourcePackAsset.fromJson(item),
      ],
    );
  }
}
