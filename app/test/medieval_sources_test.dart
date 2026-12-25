import 'dart:convert';

import 'package:crispfolio/pages/medieval_sources_page.dart';
import 'package:flutter_test/flutter_test.dart';

const pd = 'https://creativecommons.org/publicdomain/mark/1.0/';
const nc = 'https://rightsstatements.org/vocab/NoC-NC/1.0/';
const base = 'https://api.digitale-sammlungen.de';
const source = MedievalWitness({
  'id': 'test',
  'author': 'Marsilius of Inghen',
  'title': 'Quaestiones',
  'shelfmark': 'Ansbach Ms. lat. 62',
  'group': 'Sentences commentaries',
  'provider': 'mdz',
  'status': 'cleared',
  'manifest': '$base/manifest',
  'canvases': 1,
  'image_rights': pd,
  'credit': 'Ansbach; BSB',
});

Map<String, Object?> manifest({String? rights = pd, String? pageRights, String? image}) => {
  '@id': '$base/manifest',
  if (rights != null) 'license': rights,
  'sequences': [
    {
      'canvases': [
        {
          '@id': '$base/canvas/1',
          'label': '1r',
          if (pageRights != null) 'license': pageRights,
          'images': [
            {
              'resource': {'@id': image ?? '$base/image.jpg'},
            },
          ],
        },
      ],
    },
  ],
};

void main() {
  test('permissive witness opens and searches by author, shelfmark and group', () {
    expect(source.cleared, isTrue);
    expect(source.matches('Marsilius Sentences 62'), isTrue);
    expect(source.matches('Tauler'), isFalse);
    final checked = checkedMedievalManifest(source, jsonEncode(manifest()));
    expect(checked.canvases.single.label, '1r');
  });

  test('missing, restricted and conflicting rights fail closed', () {
    for (final m in [manifest(rights: null), manifest(rights: nc), manifest(pageRights: nc)]) {
      expect(() => checkedMedievalManifest(source, jsonEncode(m)), throwsFormatException);
    }
    expect(
      () => checkedMedievalManifest(
        source,
        jsonEncode(manifest(image: 'https://example.test/other.jpg')),
      ),
      throwsFormatException,
    );
    final pending = MedievalWitness({...source.data, 'status': 'pending'});
    expect(pending.cleared, isFalse);
    expect(() => checkedMedievalManifest(pending, jsonEncode(manifest())), throwsFormatException);
  });
}
