import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/vetera_commentaries.dart';

void main(List<String> args) {
  final rows = (jsonDecode(File(args.single).readAsStringSync()) as List<Object?>)
      .cast<Map<String, Object?>>();
  var tokens = 0, passages = 0, failed = 0;
  for (final row in rows) {
    final name = row['name']! as String;
    try {
      final info = PackInfo(
        id: name,
        title: name,
        language: row['language']! as String,
        licence: Licence.parse(row['licence']! as String),
        attribution: 'Vetera Novis',
        source: 'https://veteranovis.org',
      );
      final pack = Pack.open(
        importVeteraSections(
          File(row['file']! as String).readAsStringSync(),
          info,
          kind: row['kind']! as String,
        ).pack.build(),
      );
      final refs = (row['refs']! as List<Object?>).cast<String>();
      if (pack.passageCount != refs.length ||
          refs.asMap().entries.any((x) => pack.refs[x.key] != x.value)) {
        throw FormatException('Reference mismatch: ${pack.passageCount}/${refs.length}');
      }
      tokens += pack.tokenCount;
      passages += pack.passageCount;
      print('OK $name ${pack.passageCount} ${pack.tokenCount}');
    } catch (e) {
      failed++;
      stderr.writeln('FAIL $name: $e');
    }
  }
  print('Witnesses ${rows.length - failed}/${rows.length}, $passages passages, $tokens tokens');
  if (failed > 0) exitCode = 1;
}
