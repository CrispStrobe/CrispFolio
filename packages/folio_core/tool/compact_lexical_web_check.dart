// Standalone VM and JavaScript smoke test; no dart:io or Flutter.
import 'dart:convert';

import '../lib/src/compact_lexical_pack.dart';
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
  if ((await p.lookup('ar', 'كتب', field: CompactLexicalQuery.root)).length !=
      2)
    throw StateError('wrong root result');
  final whole = await p.lookup('ar', 'كتب', field: CompactLexicalQuery.root);
  final first = await p.lookupPage(
    'ar',
    'كتب',
    field: CompactLexicalQuery.root,
    limit: 1,
  );
  final second = await p.lookupPage(
    'ar',
    'كتب',
    field: CompactLexicalQuery.root,
    offset: 1,
    limit: 1,
  );
  final beyond = await p.lookupPage(
    'ar',
    'كتب',
    field: CompactLexicalQuery.root,
    offset: 999,
  );
  if (first.total != 2 ||
      !first.hasMore ||
      second.hasMore ||
      beyond.hasMore ||
      beyond.entries.isNotEmpty ||
      jsonEncode([...first.entries, ...second.entries]) != jsonEncode(whole)) {
    throw StateError('pagination mismatch');
  }
  try {
    await CompactLexicalPack.fromBytes(base64Decode(compactFixtureB));
    throw StateError('Tier B allowed by default');
  } on FormatException {
    /* expected */
  }
  print('CRLEX2 web-compatible fixture OK');
}
