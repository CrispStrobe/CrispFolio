import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  const validShaA = '4600207f4333245dc77836e0aa46b9cb310094f23ce0ce1a545d34d8d96844e1';
  const validShaB = '39c1eba3a2bfcd1443400b398f909c92109ca858c4e83bd2781a7f5a7544abac';

  RightsRecord clearedRecord({
    required RightsLayer layer,
    String licenceUri = 'https://creativecommons.org/publicdomain/mark/1.0/',
    String sourceId = 'bsb00106067',
    String attribution = 'Bayerische Staatsbibliothek',
    RightsReviewStatus reviewStatus = RightsReviewStatus.verified,
    String evidenceUrl = 'https://www.digitale-sammlungen.de/de/details/bsb00106067',
  }) => RightsRecord.fromLicenceUri(
    layer: layer,
    licenceUri: licenceUri,
    evidenceUrl: evidenceUrl,
    retrievedAt: '2026-12-25',
    sourceId: sourceId,
    rightsHolder: attribution,
    attribution: attribution,
    reviewStatus: reviewStatus,
  );

  group('MED-12 Permissive open source-pack manifest', () {
    test('builds deterministic canonical JSON with sorted assets and aggregated attribution', () {
      final assetB = SourcePackAsset(
        assetId: 'bsb00106067-manifest',
        path: 'manifests/bsb00106067.json',
        sourceUrl: 'https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00106067/manifest',
        sha256Hex: validShaA,
        byteLength: 4096,
        mimeType: 'application/json',
        storageClass: AssetStorageClass.gitMetadata,
        requiredLayers: const {RightsLayer.metadata},
        rights: [
          clearedRecord(
            layer: RightsLayer.metadata,
            licenceUri: 'https://creativecommons.org/publicdomain/zero/1.0/',
            attribution: 'Bayerische Staatsbibliothek (CC0)',
          ),
        ],
      );

      final assetA = SourcePackAsset(
        assetId: 'bsb00038569-folio-1r',
        path: 'scans/bsb00038569/f001r.jpg',
        sourceUrl:
            'https://api.digitale-sammlungen.de/iiif/image/v2/bsb00038569_00001/full/full/0/default.jpg',
        sha256Hex: validShaB,
        byteLength: 1024 * 1024,
        mimeType: 'image/jpeg',
        storageClass: AssetStorageClass.approvedOfflineStorage,
        requiredLayers: const {RightsLayer.images, RightsLayer.metadata},
        rights: [
          clearedRecord(
            layer: RightsLayer.images,
            licenceUri: 'https://creativecommons.org/licenses/by/4.0/',
            sourceId: 'bsb00038569',
            attribution: 'Staatliche Bibliothek Ansbach (CC BY 4.0)',
          ),
          clearedRecord(
            layer: RightsLayer.metadata,
            licenceUri: 'https://creativecommons.org/publicdomain/zero/1.0/',
            sourceId: 'bsb00038569',
            attribution: 'Bayerische Staatsbibliothek',
          ),
        ],
      );

      // Build in two different input orders -> canonical JSON must be byte-identical.
      final pack1 = SourcePackManifest.buildPermissive(
        packId: 'medieval-sentences-v1',
        version: '0.1.0',
        generatedAt: '2026-12-25T18:00:00Z',
        assets: [assetB, assetA],
      );
      final pack2 = SourcePackManifest.buildPermissive(
        packId: 'medieval-sentences-v1',
        version: '0.1.0',
        generatedAt: '2026-12-25T18:00:00Z',
        assets: [assetA, assetB],
      );

      expect(pack1.toCanonicalJson(), pack2.toCanonicalJson());
      expect(pack1.assets.map((a) => a.assetId), ['bsb00038569-folio-1r', 'bsb00106067-manifest']);
      expect(pack1.totalBytes, 4096 + 1024 * 1024);
      expect(pack1.attribution, contains('Staatliche Bibliothek Ansbach'));

      // Round-trip via fromJson re-validates cleanly.
      final reloaded = SourcePackManifest.fromJson(
        jsonDecode(pack1.toCanonicalJson()) as Map<String, Object?>,
      );
      expect(reloaded.toCanonicalJson(), pack1.toCanonicalJson());
    });

    test(
      'fails closed on NC, SA, ND, unverified, or missing-layer assets (zero restricted leaks)',
      () {
        for (final badUri in [
          'https://creativecommons.org/licenses/by-nc/4.0/',
          'https://creativecommons.org/licenses/by-sa/4.0/',
          'https://creativecommons.org/licenses/by-nd/4.0/',
          'https://rightsstatements.org/vocab/NoC-NC/1.0/',
        ]) {
          final restricted = SourcePackAsset(
            assetId: 'restricted-scan',
            path: 'scans/bad.jpg',
            sourceUrl: 'https://example.org/bad.jpg',
            sha256Hex: validShaA,
            byteLength: 50000,
            mimeType: 'image/jpeg',
            storageClass: AssetStorageClass.approvedOfflineStorage,
            requiredLayers: const {RightsLayer.images},
            rights: [clearedRecord(layer: RightsLayer.images, licenceUri: badUri)],
          );
          expect(
            () => SourcePackManifest.buildPermissive(
              packId: 'pack-test',
              version: '0.1.0',
              generatedAt: '2026-12-25T00:00:00Z',
              assets: [restricted],
            ),
            throwsFormatException,
            reason: 'Must reject restricted licence $badUri',
          );
        }

        // Unverified reviewStatus must be rejected even if URI is CC0.
        final unverified = SourcePackAsset(
          assetId: 'unverified-scan',
          path: 'scans/unverified.jpg',
          sourceUrl: 'https://example.org/u.jpg',
          sha256Hex: validShaA,
          byteLength: 1000,
          mimeType: 'image/jpeg',
          storageClass: AssetStorageClass.approvedOfflineStorage,
          requiredLayers: const {RightsLayer.images},
          rights: [
            clearedRecord(
              layer: RightsLayer.images,
              licenceUri: 'https://creativecommons.org/publicdomain/zero/1.0/',
              reviewStatus: RightsReviewStatus.unverified,
            ),
          ],
        );
        expect(
          () => SourcePackManifest.buildPermissive(
            packId: 'pack-test',
            version: '0.1.0',
            generatedAt: '2026-12-25T00:00:00Z',
            assets: [unverified],
          ),
          throwsFormatException,
        );

        // Missing required images layer (only metadata cleared) must be rejected.
        final metadataOnlyForScan = SourcePackAsset(
          assetId: 'missing-image-rights',
          path: 'scans/missing.jpg',
          sourceUrl: 'https://example.org/m.jpg',
          sha256Hex: validShaA,
          byteLength: 1000,
          mimeType: 'image/jpeg',
          storageClass: AssetStorageClass.approvedOfflineStorage,
          requiredLayers: const {RightsLayer.images, RightsLayer.metadata},
          rights: [
            clearedRecord(
              layer: RightsLayer.metadata,
              licenceUri: 'https://creativecommons.org/publicdomain/zero/1.0/',
            ),
          ],
        );
        expect(
          () => SourcePackManifest.buildPermissive(
            packId: 'pack-test',
            version: '0.1.0',
            generatedAt: '2026-12-25T00:00:00Z',
            assets: [metadataOnlyForScan],
          ),
          throwsFormatException,
        );
      },
    );

    test(
      'blocks binary/oversized files in gitMetadata and rejects unsafe paths or bad checksums',
      () {
        // Image placed in gitMetadata must be rejected.
        final imageInGit = SourcePackAsset(
          assetId: 'scan-in-git',
          path: 'scans/f1r.jpg',
          sourceUrl: 'https://example.org/f1r.jpg',
          sha256Hex: validShaA,
          byteLength: 1024,
          mimeType: 'image/jpeg',
          storageClass: AssetStorageClass.gitMetadata,
          requiredLayers: const {RightsLayer.images},
          rights: [clearedRecord(layer: RightsLayer.images)],
        );
        expect(
          () => SourcePackManifest.buildPermissive(
            packId: 'pack-test',
            version: '0.1.0',
            generatedAt: '2026-12-25T00:00:00Z',
            assets: [imageInGit],
          ),
          throwsFormatException,
        );

        // Oversized JSON placed in gitMetadata must be rejected.
        final oversizedJson = SourcePackAsset(
          assetId: 'huge-json',
          path: 'manifests/huge.json',
          sourceUrl: 'https://example.org/huge.json',
          sha256Hex: validShaA,
          byteLength: SourcePackManifest.defaultMaxGitAssetBytes + 1,
          mimeType: 'application/json',
          storageClass: AssetStorageClass.gitMetadata,
          requiredLayers: const {RightsLayer.metadata},
          rights: [clearedRecord(layer: RightsLayer.metadata)],
        );
        expect(
          () => SourcePackManifest.buildPermissive(
            packId: 'pack-test',
            version: '0.1.0',
            generatedAt: '2026-12-25T00:00:00Z',
            assets: [oversizedJson],
          ),
          throwsFormatException,
        );

        // Path traversal and invalid SHA-256 rejected at construction.
        expect(
          () => SourcePackAsset(
            assetId: 'bad-path',
            path: '../escape.json',
            sourceUrl: 'https://example.org/x.json',
            sha256Hex: validShaA,
            byteLength: 10,
            mimeType: 'application/json',
            storageClass: AssetStorageClass.gitMetadata,
            rights: const [],
          ),
          throwsFormatException,
        );
        expect(
          () => SourcePackAsset(
            assetId: 'bad-sha',
            path: 'manifests/ok.json',
            sourceUrl: 'https://example.org/x.json',
            sha256Hex: 'not-a-sha256',
            byteLength: 10,
            mimeType: 'application/json',
            storageClass: AssetStorageClass.gitMetadata,
            rights: const [],
          ),
          throwsFormatException,
        );
      },
    );
  });
}
