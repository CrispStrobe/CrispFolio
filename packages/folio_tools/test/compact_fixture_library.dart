import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';

import '../../folio_core/test/compact_lexical_fixture.dart';

/// Exercise the real offline command path with a tiny, in-memory Arabic pack.
class CompactFixtureLibrary extends MemoryLibrary implements CompactLexicalLibrary {
  CompactFixtureLibrary._(this.pack, List<Pack> texts) : super(texts);

  static Future<CompactFixtureLibrary> openFixture([List<Pack> texts = const []]) async {
    final pack = await CompactLexicalPack.fromBytes(base64Decode(compactFixtureA));
    return CompactFixtureLibrary._(pack, texts);
  }

  final CompactLexicalPack pack;
  String? sourceId;
  @override
  Future<CompactLexicalResult> lookupCompact(
    CompactLexicalAsset asset,
    String word, {
    required CompactLexicalQuery field,
    required bool fold,
    required int offset,
    required int limit,
  }) async {
    sourceId = asset.id;
    final page = await pack.lookupPage(
      'ar',
      word,
      field: field,
      fold: fold,
      offset: offset,
      limit: limit,
    );
    return (source: pack.source, page: page);
  }
}
