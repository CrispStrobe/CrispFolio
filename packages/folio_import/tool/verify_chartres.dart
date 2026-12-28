/// Verify the 17 audited Chartres/Anselm LTA XML files and lexical reader packs.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/lta.dart';

Future<void> main(List<String> args) async {
  final audit =
      jsonDecode(File('tool/medieval_lta_chartres_audit.json').readAsStringSync())
          as Map<String, dynamic>;
  for (final e in (audit['editions'] as List<dynamic>).where(
    (e) => e['decision'] == 'publish-tier-b',
  )) {
    final id = e['id'] as String;
    final raw = await File('${args.single}/$id.xml').readAsBytes();
    if (sha256.convert(raw).toString() != e['sha256']) throw StateError('Wrong source: $id');
    final info = PackInfo(
      id: 'author-expansion.lta-$id',
      author: e['author'] as String,
      title: e['title'] as String,
      language: 'la',
      licence: Licence.parse(e['licence'] as String),
      attribution: 'Latin Text Archive, BBAW',
      source: e['source_url'] as String,
    );
    final pack = Pack.open(importLta(utf8.decode(raw), info).pack.build());
    final lemma = pack.layer('lemma');
    if (pack.passageCount < 1 ||
        pack.tokenCount < 1 ||
        pack.info.licence.storeSafe ||
        lemma == null) {
      throw StateError('Invalid LTA pack: $id');
    }
    print('$id: ${pack.passageCount} passages, ${pack.tokenCount} reader tokens');
  }
}
