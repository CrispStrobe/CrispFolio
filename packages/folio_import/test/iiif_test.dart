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

    IiifManifest v2(List<(String, Map<String, Object?>)> canvases) => parseIiifManifest(
      jsonEncode({
        'label': 'M',
        'sequences': [
          {
            'canvases': [
              for (final (label, resource) in canvases)
                {
                  'label': label,
                  'images': [
                    {'resource': resource},
                  ],
                },
            ],
          },
        ],
      }),
    );
    IiifCanvas v3(Map<String, Object?> body, {Object? label, int? height}) => parseIiifManifest(
      jsonEncode({
        'items': [
          {
            'label': label,
            'height': height,
            'items': [
              {
                'items': [
                  {'body': body},
                ],
              },
            ],
          },
        ],
      }),
    ).canvases.single;
    IiifManifest labelled(List<String> labels) => v2([
      for (final l in labels) (l, {'@id': 'https://x.org/$l.jpg'}),
    ]);

    test('the first of several images of a canvas is taken', () {
      final image = {
        'id': 'https://x.org/1r/full/max/0/default.jpg',
        'service': [
          {'id': 'https://x.org/1r', 'type': 'ImageService3'},
        ],
      };
      expect(
        v3({
          'type': 'Choice',
          'items': [
            image,
            {'id': 'https://x.org/uv.jpg'},
          ],
        }).imageUrl,
        'https://x.org/1r/full/,2200/0/default.jpg',
      );
      expect(
        v2([
          (
            '1r',
            {
              '@type': 'oa:Choice',
              'default': {'@id': 'https://x.org/1r.jpg'},
              'item': <Object>[],
            },
          ),
        ]).canvases.single.imageUrl,
        'https://x.org/1r.jpg',
      );
    });

    test('no image is asked for larger than it is', () {
      Map<String, Object?> body(String size, int height) => {
        'id': 'https://x.org/1r/full/$size/0/default.jpg',
        'height': height,
        'service': [
          {'id': 'https://x.org/1r', 'type': 'ImageService3', 'profile': 'level2'},
        ],
      };
      expect(
        '${v3(body('max', 1200)).imageUriForHeight(2000)}',
        'https://x.org/1r/full/max/0/default.jpg',
      );
      // Here the manifest shows a small copy of a large image.
      expect(
        '${v3(body('726,1024', 1024), height: 2740).imageUriForHeight(2000)}',
        'https://x.org/1r/full/,2000/0/default.jpg',
      );
      expect(
        '${v3(body('726,1024', 1024), height: 1500).imageUriForHeight(2000)}',
        'https://x.org/1r/full/,1500/0/default.jpg',
      );
    });

    test('image services that are old or only have fixed sizes', () {
      Uri uri(Map<String, Object?> service) => v2([
        (
          '1r',
          {
            '@id': 'https://x.org/1r/full/full/0/native.jpg',
            'height': 4000,
            'service': {'@id': 'https://x.org/1r', ...service},
          },
        ),
      ]).canvases.single.imageUriForHeight(2000);
      expect(
        '${uri({'profile': 'http://iiif.io/api/image/2/level0.json'})}',
        'https://x.org/1r/full/full/0/native.jpg',
      );
      expect(
        '${uri({'@context': 'http://library.stanford.edu/iiif/image-api/1.1/context.json'})}',
        'https://x.org/1r/full/,2000/0/native.jpg',
      );
      expect(
        '${uri({
          'profile': [
            'http://iiif.io/api/image/2/level2.json',
            {
              'formats': ['jpg'],
            },
          ],
        })}',
        'https://x.org/1r/full/,2000/0/default.jpg',
      );
    });

    test('ranges and single folios can be mixed', () {
      final m = labelled(['cover', '1r', '1v', '2r', '2v', '3r', '3v']);
      Iterable<String> chosen(String spec) => selectIiifCanvases(m, spec).map((c) => c.label);
      expect(chosen('1r-2r,3v'), ['1r', '1v', '2r', '3v']);
      expect(chosen('3v, 1R'), ['1r', '3v']);
      expect(chosen('1,1r'), ['cover', '1r']);
      expect(() => chosen('1r,9r'), throwsFormatException);
      expect(() => chosen('1r-9r'), throwsFormatException);
      expect(chosen('6-99'), ['3r', '3v']);
    });

    test('a number is a position only if no folio has that name', () {
      final m = labelled(['Einband', 'Vorsatz', '1', '2', '3', '4']);
      Iterable<int> chosen(String spec) => selectIiifCanvases(m, spec).map((c) => c.index);
      expect(chosen('3'), [5]);
      expect(chosen('1,2'), [3, 4]);
      expect(chosen('2-4'), [4, 5, 6]);
      expect(chosen('6'), [6]);
      expect(() => chosen('3-9'), throwsFormatException);
    });

    test('an empty label gives the position', () {
      expect(
        v3(
          {'id': 'https://x.org/a.jpg'},
          label: {
            'none': [''],
          },
        ).label,
        '1',
      );
      expect(v3({'id': 'https://x.org/a.jpg'}, label: <String, Object?>{}).label, '1');
    });
  });
}
