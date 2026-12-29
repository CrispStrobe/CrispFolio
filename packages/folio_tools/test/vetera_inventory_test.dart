import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../../../tool/licence_check.dart' show validVeteraInventory;

void main() {
  test('the checked catalogue fits the metadata limits', () {
    const path = 'tool/vetera_library_inventory.json';
    final file = File(path).existsSync() ? File(path) : File('../../$path');
    expect(validVeteraInventory(jsonDecode(file.readAsStringSync())), isTrue);
  });

  test('reject duplicate keys, unrecognised data and unbounded source credits', () {
    final row = <String, Object?>{
      'slug': 'example',
      'language': 'la',
      'work_url': 'https://veteranovis.org/works/example',
    };
    bool valid(List<Object?> rows) =>
        validVeteraInventory({'checked': '2026-12-29', 'catalogue_sha256': 'a' * 64, 'rows': rows});
    expect(valid([row]), isTrue);
    expect(valid([row, row]), isFalse);
    expect(
      valid([
        {...row, 'text': 'A passage'},
      ]),
      isFalse,
    );
    bool headings(List<String> ids) => valid([
      {
        ...row,
        'inspection': {
          'coverage': {'heading_only': ids},
        },
      },
    ]);
    expect(headings(['section-7127']), isTrue);
    expect(headings(['A passage']), isFalse);
    expect(headings(List.filled(65, 'section-1')), isFalse);
    for (final invalid in [
      {'text': 'A passage'},
      {'credit': 'x' * 1600},
    ]) {
      expect(
        valid([
          {
            ...row,
            'inspection': {
              'sources': [invalid],
            },
          },
        ]),
        isFalse,
      );
    }
  });
}
