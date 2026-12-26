import 'dart:convert';
import 'dart:io';

import 'package:crispfolio/pages/medieval_sources_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart' show EditionGapDashboard;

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
  'license': ?rights,
  'sequences': [
    {
      'canvases': [
        {
          '@id': '$base/canvas/1',
          'label': '1r',
          'license': ?pageRights,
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
  test('landmarks map only valid scan numbers to zero-based indices', () {
    final witness = MedievalWitness({
      ...source.data,
      'canvases': 217,
      'landmarks': {
        '0': 'before',
        '5': 'In II Sententiarum',
        '127': 'Quodlibet · 61r',
        '217': 'end',
        '218': 'after',
        '12': ' ',
        '16': 42,
        'bad': 'invalid',
      },
    });
    expect(witness.landmarks, {4: 'In II Sententiarum', 126: 'Quodlibet · 61r', 216: 'end'});
    expect(witness.matches('Quodlibet 61r'), isTrue);
    expect(source.landmarks, isEmpty);
  });

  test('only verified, complete codices expose one-based archived JPEGs', () {
    final doc =
        jsonDecode(File('assets/medieval_sources.json').readAsStringSync()) as Map<String, Object?>;
    final rows = (doc['witnesses']! as List<Object?>).cast<Map<String, Object?>>();
    final mirrors = rows
        .map(MedievalWitness.new)
        .where((w) => w.clearedIiif && w.archivedScan(0) != null);
    expect(mirrors.map((w) => w.count), unorderedEquals([400, 433, 217]));
    for (final w in mirrors) {
      expect(w.archivedScan(-1), isNull);
      expect(w.archivedScan(w.count), isNull);
      expect(w.archivedScan(0), endsWith('/mdz/${w.value('id')}/00001.jpg'));
      expect(w.archivedScan(w.count - 1), endsWith('/00${w.count}.jpg'));
      for (final change in [
        {'status': 'pending'},
        {'image_rights': nc},
        {'manifest': '$base/other'},
        {'canvases': 42},
        {'id': 'other'},
      ]) {
        expect(MedievalWitness({...w.data, ...change}).archivedScan(0), isNull);
      }
    }
  });

  test('PDF clearance is bound to the exact source and cannot authorise IIIF', () {
    final doc =
        jsonDecode(File('assets/medieval_sources.json').readAsStringSync()) as Map<String, Object?>;
    final rows = (doc['witnesses']! as List<Object?>).cast<Map<String, Object?>>();
    final pdf = MedievalWitness(rows.singleWhere((r) => r['id'] == 'wroclaw-if724'));
    expect(pdf.cleared, isTrue);
    expect(pdf.archivedScan(0), endsWith('/wroclaw/if724/document.pdf#page=166'));
    expect(pdf.archivedScan(1), isNull);
    expect(pdf.clearedIiif, isFalse);
    expect(() => checkedMedievalManifest(pdf, '{}'), throwsFormatException);
    for (final key in [
      'status',
      'credit',
      'image_rights',
      'source',
      'pdf_url',
      'pdf_sha256',
      'pdf_pages',
    ]) {
      final modified = MedievalWitness({...pdf.data, key: ''});
      expect(modified.cleared, isFalse);
      expect(modified.archivedScan(0), isNull);
      expect(MedievalReading.fromWitness(modified), isEmpty);
    }
    final readings = rows.map(MedievalWitness.new).expand(MedievalReading.fromWitness).toList();
    expect(readings.map((r) => r.info.id).toSet(), hasLength(readings.length));
    final scotus = readings.where((r) => r.witness.shelfmark == 'BSB Clm 8717');
    expect(scotus.map((r) => r.witness.openingIndex), [4, 126]);
    expect(
      readings
          .singleWhere(
            (r) => r.witness.openingIndex == 77 && r.witness.shelfmark == 'BSB Clm 13501',
          )
          .info
          .author,
      'Anonymous / disputed',
    );
  });

  test('opening scans use one-based canvas numbers within the witness', () {
    expect(source.openingIndex, 0);
    for (final scan in [null, 0, -1, 401, '28', 28.5]) {
      final item = MedievalWitness({...source.data, 'canvases': 400, 'opening_scan': scan});
      expect(item.openingIndex, 0);
    }
    final item = MedievalWitness({...source.data, 'canvases': 400, 'opening_scan': 28});
    expect(item.openingIndex, 27);
  });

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

  test(
    'EditionGapDashboard summarises curated medieval_sources.json without inflating canvases',
    () {
      final decoded = jsonDecode(
        File('assets/medieval_sources.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final records = (decoded['witnesses']! as List<Object?>).cast<Map<String, Object?>>();
      final dash = EditionGapDashboard.fromCuratedRecords(records);

      expect(dash.witnessCount, records.length);
      expect(dash.workCount, greaterThan(0));
      expect(dash.workCount, lessThanOrEqualTo(dash.witnessCount));
      expect(
        dash.clearedWitnessCount + dash.pendingWitnessCount + dash.restrictedWitnessCount,
        dash.witnessCount,
      );
      expect(dash.totalCanvases, greaterThan(dash.witnessCount));
    },
  );
}
