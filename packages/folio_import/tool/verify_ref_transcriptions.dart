/// Verify the actual converted ReF text layer bytes and passage references.
library;

import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/tei.dart';

Future<void> main(List<String> args) async {
  final registry = jsonDecode(
    File('tool/ref_transcriptions_audit.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  var passages = 0;
  for (final e in registry['editions'] as List<dynamic>) {
    final id = e['id'] as String;
    final raw = await File('${args.single}/$id.xml').readAsBytes();
    if (sha256.convert(raw).toString() != e['sha256']) {
      throw StateError('Wrong source bytes: $id');
    }
    final info = PackInfo(
      id: 'ref-transcriptions.$id',
      author: e['author'] as String,
      title: e['title'] as String,
      language: 'de',
      licence: Licence.parse(e['licence'] as String),
      attribution: e['credit'] as String,
      source: e['source_url'] as String,
    );
    final pack = Pack.open(importTei(utf8.decode(raw), info).pack.build());
    if (pack.passageCount != e['blocks'] ||
        pack.tokenCount < 1 ||
        pack.info.licence.storeSafe) {
      throw StateError('Invalid ReF pack: $id (${pack.passageCount}/${e['blocks']})');
    }
    for (final ref in [e['first'], e['last']]) {
      if (pack.find(ref as String).isEmpty) throw StateError('Missing reference: $ref');
    }
    passages += pack.passageCount;
    print('$id: ${pack.passageCount} passages, ${pack.tokenCount} reader tokens');
  }
  print('Verified $passages passages');
}
