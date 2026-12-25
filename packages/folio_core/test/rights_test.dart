import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  group('classifyLicenceUri', () {
    test('classifies explicit permissive licences as green', () {
      for (final (uri, expectedId, needsAttr) in [
        ('https://creativecommons.org/publicdomain/mark/1.0/', 'LicenseRef-Public-Domain', false),
        ('https://creativecommons.org/publicdomain/zero/1.0/', 'CC0-1.0', false),
        ('https://creativecommons.org/licenses/by/4.0/', 'CC-BY-4.0', true),
        ('https://creativecommons.org/licenses/by/3.0/', 'CC-BY-3.0', true),
        ('https://www.etalab.gouv.fr/licence-ouverte-open-licence', 'LicenseRef-Etalab-2.0', true),
      ]) {
        final c = classifyLicenceUri(uri);
        expect(c.status, RightsStatus.green, reason: uri);
        expect(c.permissive, isTrue, reason: uri);
        expect(c.licence?.id, expectedId, reason: uri);
        expect(c.requiresAttribution, needsAttr, reason: uri);
      }
    });

    test('classifies NC, SA, ND, ODbL, and InC statements as red', () {
      for (final uri in [
        'https://creativecommons.org/licenses/by-nc/4.0/',
        'https://creativecommons.org/licenses/by-sa/4.0/',
        'https://creativecommons.org/licenses/by-nc-sa/4.0/',
        'https://creativecommons.org/licenses/by-nd/4.0/',
        'https://creativecommons.org/licenses/by-nc-nd/4.0/',
        'https://rightsstatements.org/vocab/NoC-NC/1.0/',
        'https://rightsstatements.org/vocab/InC/1.0/',
        'https://opendatacommons.org/licenses/odbl/1-0/',
        'All rights reserved',
      ]) {
        final c = classifyLicenceUri(uri);
        expect(c.status, RightsStatus.red, reason: uri);
        expect(c.permissive, isFalse, reason: uri);
      }
    });

    test('fails closed to amber on empty, unknown, or ambiguous statements', () {
      for (final uri in [
        '',
        '   ',
        'LicenseRef-Unknown',
        'https://rightsstatements.org/vocab/CNE/1.0/',
        'https://rightsstatements.org/vocab/UND/1.0/',
        'https://rightsstatements.org/vocab/NoC-OKLR/1.0/',
        'https://example.org/custom-terms',
      ]) {
        final c = classifyLicenceUri(uri);
        expect(c.status, RightsStatus.amber, reason: uri);
        expect(c.permissive, isFalse, reason: uri);
      }
    });
  });

  group('RightsRegistry & fail-closed validation (MED-01)', () {
    RightsRecord cleared({
      required RightsLayer layer,
      String licenceUri = 'https://creativecommons.org/publicdomain/mark/1.0/',
      String sourceId = 'bsb:bsb00038569',
      String attribution = 'Bayerische Staatsbibliothek München',
      String evidenceUrl = 'https://www.digitale-sammlungen.de/de/details/bsb00038569',
      String retrievedAt = '2026-12-25',
      RightsReviewStatus reviewStatus = RightsReviewStatus.verified,
    }) => RightsRecord.fromLicenceUri(
      layer: layer,
      licenceUri: licenceUri,
      evidenceUrl: evidenceUrl,
      retrievedAt: retrievedAt,
      sourceId: sourceId,
      rightsHolder: attribution,
      attribution: attribution,
      reviewStatus: reviewStatus,
    );

    test('admits verified PDM images + CC0 metadata and exports attribution', () {
      final reg = RightsRegistry([
        cleared(layer: RightsLayer.images),
        cleared(
          layer: RightsLayer.metadata,
          licenceUri: 'https://creativecommons.org/publicdomain/zero/1.0/',
        ),
      ]);

      final report = reg.validatePermissive(
        'bsb:bsb00038569',
        requiredLayers: {RightsLayer.images, RightsLayer.metadata},
        forStore: true,
      );
      expect(report.allowed, isTrue);
      expect(report.storeSafe, isTrue);
      expect(report.issues, isEmpty);

      final attr = report.formatAttribution();
      expect(attr, contains('images: Bayerische Staatsbibliothek München'));
      expect(attr, contains('Public Domain'));
      expect(attr, contains('metadata: Bayerische Staatsbibliothek München'));
      expect(attr, contains('CC0 1.0'));
      expect(attr, contains('evidence https://www.digitale-sammlungen.de/de/details/bsb00038569'));
      expect(attr, contains('retrieved 2026-12-25'));

      // JSON round-trip preserves all records and validation result.
      final roundTripped = RightsRegistry.fromJson(
        jsonDecode(jsonEncode(reg.toJson())) as Map<String, Object?>,
      );
      final report2 = roundTripped.validatePermissive(
        'bsb:bsb00038569',
        requiredLayers: {RightsLayer.images, RightsLayer.metadata},
        forStore: true,
      );
      expect(report2.allowed, isTrue);
      expect(report2.storeSafe, isTrue);
    });

    test('rejects NC images even when metadata is CC0', () {
      final reg = RightsRegistry([
        cleared(
          layer: RightsLayer.metadata,
          licenceUri: 'https://creativecommons.org/publicdomain/zero/1.0/',
        ),
        cleared(
          layer: RightsLayer.images,
          licenceUri: 'https://creativecommons.org/licenses/by-nc/4.0/',
        ),
      ]);
      final report = reg.validatePermissive(
        'bsb:bsb00038569',
        requiredLayers: {RightsLayer.images, RightsLayer.metadata},
        forStore: true,
      );
      expect(report.allowed, isFalse);
      expect(report.storeSafe, isFalse);
      expect(
        report.issues.any((i) => i.layer == RightsLayer.images && i.code == 'restrictive_licence'),
        isTrue,
      );
    });

    test('rejects SA and ND metadata or transcriptions', () {
      for (final uri in [
        'https://creativecommons.org/licenses/by-sa/4.0/',
        'https://creativecommons.org/licenses/by-nc-sa/4.0/',
        'https://creativecommons.org/licenses/by-nd/4.0/',
      ]) {
        final report = validatePermissiveRights(
          [
            cleared(layer: RightsLayer.images),
            cleared(layer: RightsLayer.metadata, licenceUri: uri),
          ],
          requiredLayers: {RightsLayer.images, RightsLayer.metadata},
          forStore: true,
        );
        expect(report.allowed, isFalse, reason: uri);
        expect(report.storeSafe, isFalse, reason: uri);
        expect(
          report.issues.any(
            (i) => i.layer == RightsLayer.metadata && i.code == 'restrictive_licence',
          ),
          isTrue,
          reason: uri,
        );
      }
    });

    test('rejects unknown or missing licence URI and missing evidence/date', () {
      final unknownImg = validatePermissiveRights(
        [
          cleared(
            layer: RightsLayer.metadata,
            licenceUri: 'https://creativecommons.org/publicdomain/zero/1.0/',
          ),
          cleared(layer: RightsLayer.images, licenceUri: ''),
        ],
        requiredLayers: {RightsLayer.images, RightsLayer.metadata},
        forStore: true,
      );
      expect(unknownImg.allowed, isFalse);
      expect(
        unknownImg.issues.map((i) => i.code),
        containsAll(['missing_licence_uri', 'unverified_status', 'not_store_safe']),
      );

      final missingEvidence = validatePermissiveRights(
        [cleared(layer: RightsLayer.images, evidenceUrl: '', retrievedAt: '')],
        requiredLayers: {RightsLayer.images},
      );
      expect(missingEvidence.allowed, isFalse);
      expect(
        missingEvidence.issues.map((i) => i.code),
        containsAll(['missing_evidence_url', 'missing_retrieval_date']),
      );

      final unverified = validatePermissiveRights(
        [cleared(layer: RightsLayer.images, reviewStatus: RightsReviewStatus.unverified)],
        requiredLayers: {RightsLayer.images},
      );
      expect(unverified.allowed, isFalse);
      expect(unverified.issues.map((i) => i.code), contains('review_not_verified'));
    });

    test('refuses spoofed green status when licence URI is NC or SA', () {
      final spoofed = RightsRecord(
        layer: RightsLayer.transcription,
        status: RightsStatus.green,
        licenceUri: 'https://creativecommons.org/licenses/by-nc-sa/4.0/',
        evidenceUrl: 'https://example.org/terms',
        retrievedAt: '2026-12-25',
        sourceId: 'scta:test',
        attribution: 'SCTA',
        commercialReuse: true,
        redistribution: true,
        reviewStatus: RightsReviewStatus.verified,
      );
      final report = validatePermissiveRights(
        [spoofed],
        requiredLayers: {RightsLayer.transcription},
        forStore: true,
      );
      expect(report.allowed, isFalse);
      expect(report.storeSafe, isFalse);
      expect(report.issues.any((i) => i.code == 'restrictive_licence'), isTrue);
    });

    test('requires attribution for CC BY and Etalab 2.0 layers', () {
      final missingAttr = validatePermissiveRights(
        [
          cleared(
            layer: RightsLayer.metadata,
            licenceUri: 'https://creativecommons.org/licenses/by/4.0/',
            attribution: '',
          ),
        ],
        requiredLayers: {RightsLayer.metadata},
      );
      expect(missingAttr.allowed, isFalse);
      expect(missingAttr.issues.map((i) => i.code), contains('missing_attribution'));

      final withAttr = validatePermissiveRights(
        [
          cleared(
            layer: RightsLayer.metadata,
            licenceUri: 'https://www.etalab.gouv.fr/licence-ouverte-open-licence',
            attribution: 'Biblissima+',
          ),
        ],
        requiredLayers: {RightsLayer.metadata},
        forStore: true,
      );
      expect(withAttr.allowed, isTrue);
      expect(withAttr.storeSafe, isTrue);
    });

    test('rejects missing required layers', () {
      final report = validatePermissiveRights(
        [
          cleared(
            layer: RightsLayer.metadata,
            licenceUri: 'https://creativecommons.org/publicdomain/zero/1.0/',
          ),
        ],
        requiredLayers: {RightsLayer.images, RightsLayer.metadata},
      );
      expect(report.allowed, isFalse);
      expect(
        report.issues.any((i) => i.layer == RightsLayer.images && i.code == 'missing_layer'),
        isTrue,
      );
    });
  });
}
