/// Read the full locally materialized SCTA and Graz priority payloads.
library;

import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/scta.dart';
import 'package:folio_import/src/tei.dart';

Future<void> main(List<String> args) async {
  final entries =
      (jsonDecode(File('tool/scta_priority_audit.json').readAsStringSync())
              as Map<String, dynamic>)['payloads']
          as List<dynamic>;
  for (final entry in entries) {
    final id = entry['reader_id'] as String;
    final raw = await File('${args.single}/$id.xml').readAsBytes();
    if (sha256.convert(raw).toString() != entry['sha256']) {
      throw StateError('Wrong source: $id');
    }
    final info = PackInfo(
      id: id,
      title: id,
      language: entry['path'].toString().split('/').last.split('-').first,
      licence: Licence.parse(entry['licence'] as String),
      attribution: 'Source attribution is retained in the receipt',
      source: 'https://scta.info',
    );
    final source = utf8.decode(raw);
    final imported = id.startsWith('scta.')
        ? importScta(source, info)
        : importTei(source, info, paragraphs: true);
    final pack = Pack.open(imported.pack.build());
    if (pack.passageCount < 1 || pack.tokenCount < 1 || pack.info.licence.storeSafe) {
      throw StateError('Invalid pack: $id');
    }
    print('$id: ${pack.passageCount} passages, ${pack.tokenCount} reader tokens');
  }
}
