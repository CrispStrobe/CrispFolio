import 'dart:async';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:http/http.dart' as http;

import 'cancel.dart';
import 'library.dart';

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

/// Explicit installation of a reviewed source. The immutable directory only
/// becomes visible after every file has the pinned size and SHA-256, including
/// licence notices. Existing installs are verified, never overwritten.
Future<void> installCompactFolder(
  Directory folder,
  CompactLexicalAsset asset,
  http.Client client, {
  CancellationToken? cancel,
  void Function(int done, int total)? onProgress,
  Duration timeout = const Duration(minutes: 2),
}) async {
  cancel?.throwIfCancelled();
  final target = Directory('${folder.path}/${asset.folder}');
  if (target.existsSync()) {
    await lookupCompactFolder(folder, asset, '', limit: 1);
    return;
  }
  folder.createSync(recursive: true);
  final staging = await folder.createTemp('.compact-');
  final total = asset.files.values.fold<int>(0, (n, f) => n + f.bytes);
  var done = 0;
  try {
    for (final entry in asset.files.entries) {
      cancel?.throwIfCancelled();
      final uri = asset.fileUri(entry.key);
      final response = await client.send(http.Request('GET', uri)).timeout(timeout);
      if (response.statusCode != 200 ||
          (response.contentLength != null && response.contentLength != entry.value.bytes)) {
        // Release the response stream without buffering an error body.
        final sub = response.stream.listen((_) {});
        await sub.cancel();
        throw FormatException('Unexpected response for ${asset.id}/${entry.key}');
      }
      final path = File('${staging.path}/${asset.folder}/${entry.key}');
      path.parent.createSync(recursive: true);
      final out = await path.open(mode: FileMode.writeOnly);
      var received = 0;
      try {
        final bytes = response.stream.timeout(timeout);
        await for (final chunk in cancel?.bind(bytes) ?? bytes) {
          cancel?.throwIfCancelled();
          received += chunk.length;
          if (received > entry.value.bytes) throw const FormatException('Oversized lexical asset');
          await out.writeFrom(chunk);
          done += chunk.length;
          onProgress?.call(done, total);
        }
        if (received != entry.value.bytes) throw const FormatException('Truncated lexical asset');
        await out.flush();
      } finally {
        await out.close();
      }
    }
    cancel?.throwIfCancelled();
    // Verify complete immutable snapshot, before exposing any of it.
    await lookupCompactFolder(staging, asset, '', limit: 1);
    cancel?.throwIfCancelled();
    target.parent.createSync(recursive: true);
    if (target.existsSync()) throw StateError('Compact lexical source was installed concurrently');
    await Directory('${staging.path}/${asset.folder}').rename(target.path);
  } on http.ClientException catch (error) {
    cancel?.throwIfCancelled();
    throw UserError('Compact lexical download failed: ${error.message}');
  } on TimeoutException {
    cancel?.throwIfCancelled();
    throw UserError('Compact lexical download timed out: ${asset.id}');
  } finally {
    if (staging.existsSync()) await staging.delete(recursive: true);
  }
}
