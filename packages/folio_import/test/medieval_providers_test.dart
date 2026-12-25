import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  group('MED-02 provider URI builders and scoped identifiers', () {
    test('builds and parses BSB/MDZ, SBB Berlin, and UB Frankfurt URLs', () {
      expect(
        bsbManifest('BSB00038569').toString(),
        'https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00038569/manifest',
      );
      expect(
        bsbRecordUrl('bsb00038569').toString(),
        'https://www.digitale-sammlungen.de/de/details/bsb00038569',
      );
      expect(
        sbbManifest('749031527').toString(),
        'https://content.staatsbibliothek-berlin.de/dc/PPN749031527/manifest',
      );
      expect(
        sbbRecordUrl('PPN749031527').toString(),
        'https://digital.staatsbibliothek-berlin.de/werkansicht/?PPN=PPN749031527',
      );
      expect(
        ubFrankfurtManifest('5123456').toString(),
        'https://sammlungen.ub.uni-frankfurt.de/i3f/v20/5123456/manifest',
      );
      expect(
        ubFrankfurtRecordUrl('5123456').toString(),
        'https://sammlungen.ub.uni-frankfurt.de/content/titleinfo/5123456',
      );

      final bsb = parseMedievalProviderUri(
        'https://www.digitale-sammlungen.de/de/details/bsb00106067',
      )!;
      expect(bsb.provider, MedievalProvider.bsb);
      expect(bsb.scopedId, 'bsb:bsb00106067');
      expect(bsb.manifestUrl, bsbManifest('bsb00106067'));

      final sbb = parseMedievalProviderUri(
        'https://content.staatsbibliothek-berlin.de/dc/PPN749031527/manifest',
      )!;
      expect(sbb.provider, MedievalProvider.sbb);
      expect(sbb.scopedId, 'sbb:PPN749031527');
      expect(sbb.recordUrl, sbbRecordUrl('PPN749031527'));

      final ubf = parseMedievalProviderUri(
        'https://sammlungen.ub.uni-frankfurt.de/i3f/v20/5123456/manifest',
      )!;
      expect(ubf.provider, MedievalProvider.ubFrankfurt);
      expect(ubf.scopedId, 'ubf:5123456');
      expect(ubf.recordUrl, ubFrankfurtRecordUrl('5123456'));

      expect(() => bsbManifest('not-a-bsb-id'), throwsFormatException);
      expect(() => sbbManifest('bad'), throwsFormatException);
      expect(() => ubFrankfurtManifest('../etc'), throwsFormatException);
      expect(parseMedievalProviderUri('https://example.org/manifest'), isNull);
    });
  });

  group('MED-02 IIIF links, structures/ranges, and three cleared pilot witnesses', () {
    String bsbPilotManifestJson() => jsonEncode({
      '@context': 'http://iiif.io/api/presentation/2/context.json',
      '@id': 'https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00038569/manifest',
      'label': 'Petrus Lombardus: Sententiarum libri quattuor, Liber I',
      'license': 'https://creativecommons.org/publicdomain/mark/1.0/',
      'attribution': 'Bayerische Staatsbibliothek München',
      'related': 'https://www.digitale-sammlungen.de/de/details/bsb00038569',
      'seeAlso': [
        {
          '@id': 'https://api.digitale-sammlungen.de/mets/bsb00038569',
          'format': 'application/xml',
          'label': 'METS/MODS',
        },
      ],
      'rendering': [
        {
          '@id': 'https://api.digitale-sammlungen.de/pdf/bsb00038569',
          'format': 'application/pdf',
          'label': 'PDF',
        },
      ],
      'metadata': [
        {'label': 'Author', 'value': 'Petrus Lombardus'},
        {
          'label': 'Metadata License',
          'value': 'https://creativecommons.org/publicdomain/zero/1.0/',
        },
      ],
      'sequences': [
        {
          'canvases': [
            {
              '@id': 'https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00038569/canvas/1',
              'label': '1r',
              'width': 2400,
              'height': 3400,
              'images': [
                {
                  'resource': {
                    '@id':
                        'https://api.digitale-sammlungen.de/iiif/image/v2/bsb00038569_00001/full/full/0/default.jpg',
                    'service': {
                      '@id': 'https://api.digitale-sammlungen.de/iiif/image/v2/bsb00038569_00001',
                    },
                  },
                },
              ],
            },
            {
              '@id': 'https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00038569/canvas/2',
              'label': '1v',
              'width': 2400,
              'height': 3400,
              'images': [
                {
                  'resource': {
                    '@id':
                        'https://api.digitale-sammlungen.de/iiif/image/v2/bsb00038569_00002/full/full/0/default.jpg',
                    'service': {
                      '@id': 'https://api.digitale-sammlungen.de/iiif/image/v2/bsb00038569_00002',
                    },
                  },
                },
              ],
            },
          ],
        },
      ],
      'structures': [
        {
          '@id': 'https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00038569/range/top',
          'viewingHint': 'top',
          'label': 'Contents',
          'ranges': [
            'https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00038569/range/r1',
          ],
        },
        {
          '@id': 'https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00038569/range/r1',
          'label': 'Prologus',
          'canvases': [
            'https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00038569/canvas/1',
            'https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00038569/canvas/2',
          ],
        },
      ],
    });

    String sbbPilotManifestJson() => jsonEncode({
      '@context': 'http://iiif.io/api/presentation/2/context.json',
      '@id': 'https://content.staatsbibliothek-berlin.de/dc/PPN749031527/manifest',
      'label': 'SBB Pilot: Scholastic Tractatus (15th c.)',
      'license': 'https://creativecommons.org/publicdomain/mark/1.0/',
      'attribution': 'Staatsbibliothek zu Berlin – Preußischer Kulturbesitz',
      'seeAlso': 'https://content.staatsbibliothek-berlin.de/dc/PPN749031527.mets.xml',
      'sequences': [
        {
          'canvases': [
            {
              '@id': 'https://content.staatsbibliothek-berlin.de/dc/PPN749031527/canvas/1',
              'label': 'fol. 1r',
              'images': [
                {
                  'resource': {
                    '@id':
                        'https://content.staatsbibliothek-berlin.de/dc/PPN749031527-0001/full/full/0/default.jpg',
                    'service': {
                      '@id': 'https://content.staatsbibliothek-berlin.de/dc/PPN749031527-0001',
                    },
                  },
                },
              ],
            },
            {
              '@id': 'https://content.staatsbibliothek-berlin.de/dc/PPN749031527/canvas/2',
              'label': 'fol. 1v',
              'images': [
                {
                  'resource': {
                    '@id':
                        'https://content.staatsbibliothek-berlin.de/dc/PPN749031527-0002/full/full/0/default.jpg',
                    'service': {
                      '@id': 'https://content.staatsbibliothek-berlin.de/dc/PPN749031527-0002',
                    },
                  },
                },
              ],
            },
          ],
        },
      ],
      'structures': [
        {
          '@id': 'https://content.staatsbibliothek-berlin.de/dc/PPN749031527/range/r0',
          'label': 'Quaestio prima',
          'canvases': ['https://content.staatsbibliothek-berlin.de/dc/PPN749031527/canvas/1'],
        },
      ],
    });

    String ubFrankfurtPilotManifestJson() => jsonEncode({
      'id': 'https://sammlungen.ub.uni-frankfurt.de/i3f/v20/5123456/manifest',
      'type': 'Manifest',
      'label': {
        'de': ['UB Frankfurt Pilot: Sermones de tempore (Ms. Barth. pilot)'],
      },
      'rights': 'https://creativecommons.org/publicdomain/mark/1.0/',
      'requiredStatement': {
        'label': {
          'de': ['Rechte'],
        },
        'value': {
          'de': ['Universitätsbibliothek Johann Christian Senckenberg Frankfurt am Main'],
        },
      },
      'homepage': [
        {
          'id': 'https://sammlungen.ub.uni-frankfurt.de/content/titleinfo/5123456',
          'label': {
            'de': ['Katalogeintrag'],
          },
          'format': 'text/html',
        },
      ],
      'seeAlso': [
        {
          'id': 'https://sammlungen.ub.uni-frankfurt.de/oai?verb=GetRecord&identifier=5123456',
          'format': 'application/xml',
        },
      ],
      'items': [
        {
          'id': 'https://sammlungen.ub.uni-frankfurt.de/i3f/v20/5123456/canvas/1',
          'type': 'Canvas',
          'label': {
            'none': ['2r'],
          },
          'items': [
            {
              'items': [
                {
                  'body': {
                    'id':
                        'https://sammlungen.ub.uni-frankfurt.de/i3f/v20/5123456/1/full/max/0/default.jpg',
                    'service': [
                      {'id': 'https://sammlungen.ub.uni-frankfurt.de/i3f/v20/5123456/1'},
                    ],
                  },
                },
              ],
            },
          ],
        },
        {
          'id': 'https://sammlungen.ub.uni-frankfurt.de/i3f/v20/5123456/canvas/2',
          'type': 'Canvas',
          'label': {
            'none': ['2v'],
          },
          'items': [
            {
              'items': [
                {
                  'body': {
                    'id':
                        'https://sammlungen.ub.uni-frankfurt.de/i3f/v20/5123456/2/full/max/0/default.jpg',
                    'service': [
                      {'id': 'https://sammlungen.ub.uni-frankfurt.de/i3f/v20/5123456/2'},
                    ],
                  },
                },
              ],
            },
          ],
        },
      ],
      'structures': [
        {
          'id': 'https://sammlungen.ub.uni-frankfurt.de/i3f/v20/5123456/range/top',
          'type': 'Range',
          'label': {
            'la': ['Sermo I'],
          },
          'items': [
            {
              'id':
                  'https://sammlungen.ub.uni-frankfurt.de/i3f/v20/5123456/canvas/1#xywh=0,0,1000,1000',
              'type': 'Canvas',
            },
            {
              'id': 'https://sammlungen.ub.uni-frankfurt.de/i3f/v20/5123456/range/sub1',
              'type': 'Range',
              'label': {
                'la': ['Explicit'],
              },
              'items': [
                {
                  'id': 'https://sammlungen.ub.uni-frankfurt.de/i3f/v20/5123456/canvas/2',
                  'type': 'Canvas',
                },
              ],
            },
          ],
        },
      ],
    });

    test('imports BSB, SBB, and UB Frankfurt cleared pilots and round-trips offline packs', () {
      final bsbManifestParsed = parseIiifManifest(bsbPilotManifestJson());
      expect(bsbManifestParsed.seeAlso.single.id, contains('/mets/bsb00038569'));
      expect(bsbManifestParsed.rendering.single.format, 'application/pdf');
      expect(bsbManifestParsed.homepage.single.id, bsbRecordUrl('bsb00038569').toString());
      expect(bsbManifestParsed.ranges.single.label, 'Contents');
      expect(bsbManifestParsed.ranges.single.children.single.label, 'Prologus');

      final bsbWitness = adaptMedievalManifest(
        bsbManifestParsed,
        retrievedAt: '2026-12-25T16:00:00Z',
        manifestChecksum: 'sha256-bsb-demo',
        reviewStatus: RightsReviewStatus.verified,
      );
      expect(bsbWitness.provider, MedievalProvider.bsb);
      expect(bsbWitness.sourceId, 'bsb:bsb00038569');
      expect(bsbWitness.validatePermissive(forStore: true).storeSafe, isTrue);

      final sbbWitness = adaptMedievalManifest(
        parseIiifManifest(sbbPilotManifestJson()),
        retrievedAt: '2026-12-25T16:00:00Z',
        metadataLicenceUri: 'https://creativecommons.org/publicdomain/zero/1.0/',
        metadataEvidenceUrl: 'https://lab.sbb.berlin/dc/',
        manifestChecksum: 'sha256-sbb-demo',
        reviewStatus: RightsReviewStatus.verified,
      );
      expect(sbbWitness.provider, MedievalProvider.sbb);
      expect(sbbWitness.sourceId, 'sbb:PPN749031527');
      expect(sbbWitness.validatePermissive(forStore: true).storeSafe, isTrue);

      final ubfManifestParsed = parseIiifManifest(ubFrankfurtPilotManifestJson());
      expect(ubfManifestParsed.version, 3);
      expect(ubfManifestParsed.ranges.single.label, 'Sermo I');
      expect(ubfManifestParsed.ranges.single.children.single.label, 'Explicit');

      final ubfWitness = adaptMedievalManifest(
        ubfManifestParsed,
        retrievedAt: '2026-12-25T16:00:00Z',
        metadataLicenceUri: 'https://creativecommons.org/publicdomain/zero/1.0/',
        metadataEvidenceUrl: 'https://sammlungen.ub.uni-frankfurt.de/wiki/digipolicy',
        manifestChecksum: 'sha256-ubf-demo',
        reviewStatus: RightsReviewStatus.verified,
      );
      expect(ubfWitness.provider, MedievalProvider.ubFrankfurt);
      expect(ubfWitness.sourceId, 'ubf:5123456');
      expect(ubfWitness.validatePermissive(forStore: true).storeSafe, isTrue);

      // Verify offline .folio pack round-trip for all three pilots: canvas
      // order, foliation, structural ranges, source links, rights & attribution.
      for (final (id, witness, expectedFolios, expectedSource, sampleText) in [
        (
          'bsb-00038569',
          bsbWitness,
          ['1r', '1v'],
          'https://www.digitale-sammlungen.de/de/details/bsb00038569',
          {'1r': 'Cupientes aliquid de penuria', '1v': 'ac tenuitate nostra'},
        ),
        (
          'sbb-ppn749031527',
          sbbWitness,
          ['fol. 1r', 'fol. 1v'],
          'https://digital.staatsbibliothek-berlin.de/werkansicht/?PPN=PPN749031527',
          {'fol. 1r': 'Utrum theologia sit scientia'},
        ),
        (
          'ubf-5123456',
          ubfWitness,
          ['2r', '2v'],
          'https://sammlungen.ub.uni-frankfurt.de/content/titleinfo/5123456',
          {'2r': 'Credo in unum Deum', '2v': 'Explicit sermo primus'},
        ),
      ]) {
        final bytes = witness
            .toOfflinePackBuilder(
              packId: id,
              language: 'la',
              forStore: true,
              folioTexts: sampleText,
            )
            .build();
        final pack = Pack.open(bytes);
        expect(pack.info.id, id);
        expect(pack.info.source, expectedSource);
        expect(pack.info.licence.storeSafe, isTrue);
        expect(pack.info.attribution, contains('images:'));
        expect(pack.info.attribution, contains('metadata:'));
        expect([for (var i = 0; i < pack.passageCount; i++) pack.refs[i]], expectedFolios);
        final pageAnnos = pack.annotations.where((a) => a.type == 'page').toList();
        expect(pageAnnos.map((a) => a.data['n']).toList(), expectedFolios);
        expect(pageAnnos.map((a) => a.data['index']).toList(), ['1', '2']);
        expect(pack.annotations.where((a) => a.type == 'range'), isNotEmpty);
        expect(pack.info.notes.any((n) => n.startsWith('sourceId: ${witness.sourceId}')), isTrue);
      }
    });

    test('fails closed and refuses offline packing when rights are unverified or restricted', () {
      // Unverified review status (e.g. Marsilius bsb00106067 before clearance).
      final unverified = adaptMedievalManifest(
        parseIiifManifest(bsbPilotManifestJson()),
        retrievedAt: '2026-12-25T16:00:00Z',
        reviewStatus: RightsReviewStatus.unverified,
      );
      expect(unverified.validatePermissive(forStore: true).allowed, isFalse);
      expect(
        () => unverified.toOfflinePackBuilder(packId: 'blocked-unverified', language: 'la'),
        throwsFormatException,
      );

      // Missing metadata licence even when images are PDM.
      final missingMetaLicence = adaptMedievalManifest(
        parseIiifManifest(sbbPilotManifestJson()),
        retrievedAt: '2026-12-25T16:00:00Z',
        reviewStatus: RightsReviewStatus.verified,
      );
      expect(missingMetaLicence.validatePermissive(forStore: true).allowed, isFalse);
      expect(
        () => missingMetaLicence.toOfflinePackBuilder(packId: 'blocked-meta', language: 'la'),
        throwsFormatException,
      );

      // NC-licensed images.
      final ncJson = bsbPilotManifestJson().replaceAll(
        'https://creativecommons.org/publicdomain/mark/1.0/',
        'https://creativecommons.org/licenses/by-nc/4.0/',
      );
      final ncWitness = adaptMedievalManifest(
        parseIiifManifest(ncJson),
        retrievedAt: '2026-12-25T16:00:00Z',
        reviewStatus: RightsReviewStatus.verified,
      );
      expect(ncWitness.validatePermissive(forStore: true).allowed, isFalse);
      expect(
        () => ncWitness.toOfflinePackBuilder(packId: 'blocked-nc', language: 'la'),
        throwsFormatException,
      );
    });
  });
}
