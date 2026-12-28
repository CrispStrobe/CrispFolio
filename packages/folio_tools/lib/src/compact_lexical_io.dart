import 'dart:io';

import 'package:folio_core/folio_core.dart';

import 'compact_lexical_assets.dart';

/// Native one-off lookup. All files remain open for the duration of this
/// verified immutable-source query, then handles are closed even on error.
Future<CompactLexicalResult> lookupCompactFolder(
  Directory folder,
  CompactLexicalAsset asset,
  String word, {
  CompactLexicalQuery field = CompactLexicalQuery.lemma,
  bool fold = true,
  int offset = 0,
  int limit = 50,
}) async {
  final opened = <RandomAccessFile>[];
  try {
    final pack = await asset.openVerified((path) async {
      final file = File('${folder.path}/$path');
      if (!file.existsSync()) return null;
      final handle = file.openSync();
      opened.add(handle);
      return CompactAssetFile(handle.lengthSync(), (offset, length) async {
        // Synchronous seek/read pair serializes access to this handle.
        handle.setPositionSync(offset);
        return handle.readSync(length);
      });
    });
    final result = await pack.lookupPage(
      asset.language,
      word,
      field: field,
      fold: fold,
      offset: offset,
      limit: limit,
    );
    return (source: pack.source, page: result);
  } finally {
    for (final handle in opened) {
      handle.closeSync();
    }
  }
}
