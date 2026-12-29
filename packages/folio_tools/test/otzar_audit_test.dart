import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../../../tool/licence_check.dart' show validOtzarAudit;

void main() {
  test('Otzar rights metadata has bounded records and no embedded texts', () {
    const path = 'tool/otzar_upstream_rights_audit.json';
    final file = File(path).existsSync() ? File(path) : File('../../$path');
    final audit = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    expect(validOtzarAudit(audit), isTrue);
    final rows = audit['direct']! as List<Object?>;
    final row = rows.first! as Map<String, Object?>;
    bool valid(Map<String, Object?> fields) => validOtzarAudit({
      ...audit,
      'direct': [
        {...row, ...fields},
      ],
    });
    expect(valid({'text': 'not metadata'}), isFalse);
    expect(valid({'title': 'x' * 4097}), isFalse);
    expect(
      valid({
        'source_parts': [
          {'text': 'not metadata'},
        ],
      }),
      isFalse,
    );
    expect(
      valid({
        'title': {'passage': 'not metadata'},
      }),
      isFalse,
    );
  });
}
