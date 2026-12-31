/// Verify real Graz letter TEI against its audited bytes and reader output.
/// Run from repository root with the download directory as argument.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/tei.dart';

Future<void> main(List<String> args) async {
  final audit =
      jsonDecode(File('tool/hammer_correspondence_audit.json').readAsStringSync())
          as Map<String, dynamic>;
  for (final e in (audit['editions'] as List<dynamic>).where(
    (e) => e['decision'] == 'publish-tier-b',
  )) {
    final id = e['id'] as String;
    final raw = await File('${args.single}/letter-$id.xml').readAsBytes();
    if (sha256.convert(raw).toString() != e['sha256']) throw StateError('Wrong source: $id');
    final info = PackInfo(
      id: 'hammer-correspondence.$id',
      author: e['author'] as String,
      title: e['title'] as String,
      language: e['language'] as String,
      licence: Licence.parse(e['licence'] as String),
      attribution: e['credit'] as String,
      source: e['source_url'] as String,
    );
    final pack = Pack.open(importTei(utf8.decode(raw), info, paragraphs: true).pack.build());
    if (pack.passageCount < 1 || pack.tokenCount < 1 || pack.info.licence.storeSafe) {
      throw StateError('Invalid letter pack: $id');
    }
    final notes = pack.annotations.where((a) => a.type == 'note').length;
    print('$id: ${pack.passageCount} passages, ${pack.tokenCount} reader tokens, $notes notes');
  }
}
