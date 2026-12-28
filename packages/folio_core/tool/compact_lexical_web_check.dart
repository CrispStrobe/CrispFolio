// Standalone VM and JavaScript smoke test; no dart:io or Flutter.
import 'dart:convert';

import 'package:folio_core/src/compact_lexical_pack.dart';
import '../test/compact_lexical_fixture.dart';

Future<void> main() async {
  final a = base64Decode(compactFixtureA);
  final p = await CompactLexicalPack.fromBytes(a);
  final hits = await p.lookup('ar', 'يكتب');
  if (hits.length != 1 ||
      hits.single['lemma'] != 'كَتَبَ' ||
      (hits.single['relations'] as List).single['targetLemma'] != 'كِتَابَة') {
    throw StateError('wrong lexical result');
  }
  if ((await p.lookup('ar', 'كتب', field: CompactLexicalQuery.root)).length != 2) {
    throw StateError('wrong root result');
  }
  try {
    await CompactLexicalPack.fromBytes(base64Decode(compactFixtureB));
    throw StateError('Tier B allowed by default');
  } on FormatException {
    /* expected */
  }
  print('CRLEX2 web-compatible fixture OK');
}
