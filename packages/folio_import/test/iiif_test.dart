import 'dart:convert';

import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  group('IIIF Presentation manifests', () {
    test('parses IIIF v2 manifest (manuscripta.at style) and resolves licence', () {
      final raw = jsonEncode({
        '@context': 'http://iiif.io/api/presentation/2/context.json',
        '@id': 'https://manuscripta.at/diglit/iiif/AT5000-1018/manifest.json',
        'label': 'Klosterneuburg, Stiftsbibliothek, Cod. 1018',
        'license': 'https://creativecommons.org/licenses/by/4.0/',
        'attribution': 'Stiftsbibliothek Klosterneuburg / ÖAW',
        'metadata': [
          {'label': 'Signatur', 'value': 'Cod. 1018'},
          {'label': 'Datierung', 'value': '14. Jh.'},
        ],
        'sequences': [
          {
            'canvases': [
              {
                '@id': 'https://manuscripta.at/diglit/iiif/AT5000-1018/canvas/1r',
                'label': '1r',
                'width': 3000,
                'height': 4200,
                'images': [
                  {
                    'resource': {
                      '@id': 'https://manuscripta.at/iiif/AT5000-1018/001r/full/full/0/default.jpg',
                      'service': {'@id': 'https://manuscripta.at/iiif/AT5000-1018/001r'},
                    },
                  },
                ],
              },
              {
                '@id': 'https://manuscripta.at/diglit/iiif/AT5000-1018/canvas/1v',
                'label': '1v',
                'width': 3000,
                'height': 4200,
                'images': [
                  {
                    'resource': {
                      '@id': 'https://manuscripta.at/iiif/AT5000-1018/001v/full/full/0/default.jpg',
                      'service': {'@id': 'https://manuscripta.at/iiif/AT5000-1018/001v'},
                    },
                  },
                ],
              },
              {
                '@id': 'https://manuscripta.at/diglit/iiif/AT5000-1018/canvas/2r',
                'label': '2r',
                'images': [
                  {
                    'resource': {'@id': 'https://manuscripta.at/static/002r.jpg'},
                  },
                ],
              },
            ],
          },
        ],
      });

      final manifest = parseIiifManifest(raw, maxHeight: 2000);
      expect(manifest.version, 2);
      expect(manifest.title, 'Klosterneuburg, Stiftsbibliothek, Cod. 1018');
      expect(manifest.licence?.id, 'CC-BY-4.0');
      expect(manifest.metadata['Signatur'], 'Cod. 1018');
      expect(manifest.canvases, hasLength(3));
      expect(
        manifest.canvases.first.imageUrl,
        'https://manuscripta.at/iiif/AT5000-1018/001r/full/,2000/0/default.jpg',
      );
      expect(
        manifest.canvases.first.imageUriForHeight(1500).toString(),
        'https://manuscripta.at/iiif/AT5000-1018/001r/full/,1500/0/default.jpg',
      );
      expect(manifest.canvases[2].imageUrl, 'https://manuscripta.at/static/002r.jpg');

      expect(selectIiifCanvases(manifest, '1r-1v').map((c) => c.label), ['1r', '1v']);
      expect(selectIiifCanvases(manifest, '1r,2r').map((c) => c.label), ['1r', '2r']);
      expect(selectIiifCanvases(manifest, '2-3').map((c) => c.label), ['1v', '2r']);
    });

    test('parses IIIF v3 manifest with multilingual labels', () {
      final raw = jsonEncode({
        'id': 'https://example.org/iiif/melk-546/manifest',
        'label': {
          'de': ['Melk, Stiftsbibliothek, Cod. 546'],
        },
        'rights': 'http://creativecommons.org/publicdomain/mark/1.0/',
        'requiredStatement': {
          'label': {
            'en': ['Attribution'],
          },
          'value': {
            'de': ['Stift Melk'],
          },
        },
        'items': [
          {
            'id': 'https://example.org/iiif/melk-546/canvas/1',
            'label': {
              'none': ['12v'],
            },
            'width': 2500,
            'height': 3600,
            'items': [
              {
                'items': [
                  {
                    'body': {
                      'id': 'https://example.org/img/12v.jpg',
                      'service': [
                        {'id': 'https://example.org/iiif/12v'},
                      ],
                    },
                  },
                ],
              },
            ],
          },
        ],
      });

      final manifest = parseIiifManifest(raw, maxHeight: 1800);
      expect(manifest.version, 3);
      expect(manifest.title, 'Melk, Stiftsbibliothek, Cod. 546');
      expect(manifest.attribution, 'Stift Melk');
      expect(manifest.licence?.id, 'LicenseRef-Public-Domain');
      expect(manifest.canvases.single.label, '12v');
      expect(
        manifest.canvases.single.imageUrl,
        'https://example.org/iiif/12v/full/,1800/0/default.jpg',
      );
    });

    test('builds manuscripta.at manifest URI and validates inputs', () {
      expect(
        manuscriptaAtManifest('AT5000', '1018').toString(),
        'https://manuscripta.at/diglit/iiif/AT5000-1018/manifest.json',
      );
      expect(() => manuscriptaAtManifest('', '1018'), throwsFormatException);
    });

    test('rejects invalid IIIF JSON', () {
      expect(() => parseIiifManifest('{broken'), throwsFormatException);
      expect(() => parseIiifManifest('[]'), throwsFormatException);
      expect(() => parseIiifManifest('{}'), throwsFormatException);
    });
  });
}
