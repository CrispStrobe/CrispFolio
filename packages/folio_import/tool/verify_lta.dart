/// Locally verify selected downloaded LTA reader packs against the audit.
///
/// `dart run packages/folio_import/tool/verify_lta.dart <directory> [LTA IDs...]`
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/lta.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty) throw ArgumentError('Supply the download directory');
  final audit =
      jsonDecode(File('tool/medieval_lta_expansion_audit.json').readAsStringSync())
          as Map<String, dynamic>;
  final entries = (audit['editions'] as List<dynamic>).cast<Map<String, dynamic>>();
  final ids = args.skip(1).toSet();
  for (final e in entries.where(
    (e) => e['decision'] == 'publish-tier-b' && (ids.isEmpty || ids.contains(e['id'])),
  )) {
    final id = e['id'] as String;
    final raw = await File('${args.first}/$id.xml').readAsBytes();
    if (sha256.convert(raw).toString() != e['sha256']) {
      throw StateError('Wrong payload: $id');
    }
    final info = PackInfo(
      id: 'lta.$id',
      title: e['title'] as String,
      author: e['author'] as String,
      language: 'la',
      licence: Licence.parse(e['licence'] as String),
      attribution: 'Latin Text Archive, BBAW',
      source: e['source_url'] as String,
    );
    final pack = Pack.open(importLta(utf8.decode(raw), info).pack.build());
    final lemma = pack.layer('lemma');
    final lemmaCount = lemma == null
        ? 0
        : [
            for (var i = 0; i < pack.tokenCount; i++)
              if (lemma.value(i).isNotEmpty) i,
          ].length;
    if (pack.passageCount == 0 ||
        pack.tokenCount == 0 ||
        lemmaCount == 0 ||
        pack.info.licence.storeSafe ||
        !pack.info.licence.openCorpus) {
      throw StateError('Invalid reader pack: $id');
    }
    print(
      '$id: ${pack.passageCount} passages, ${pack.tokenCount} reader tokens, $lemmaCount lemma links',
    );
  }
}
