import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_import/folio_import.dart';
import 'package:http/http.dart' as http;

import 'library.dart';

/// Loads the sources of [entry] and builds its pack. [onBytes] hears how much
/// has arrived in total. The pack records a checksum of all sources.
Future<ImportResult> download(
  CatalogueEntry entry,
  http.Client client, {
  void Function(int bytes)? onBytes,
}) async {
  final digests = <String, Digest>{};
  var total = 0;
  final ImportResult result;
  try {
    result = await entry.build((address) async {
      final response = await client.send(http.Request('GET', address));
      if (response.statusCode != 200) {
        throw UserError('$address answered ${response.statusCode}');
      }
      final parts = BytesBuilder(copy: false);
      await for (final part in response.stream) {
        parts.add(part);
        onBytes?.call(total += part.length);
      }
      final bytes = parts.takeBytes();
      digests['$address'] = sha256.convert(bytes);
      return utf8.decode(bytes);
    });
  } on http.ClientException catch (e) {
    throw UserError('Download failed: ${e.message}');
  }
  // One number for all files, whatever order they arrived in.
  final all = [for (final a in digests.keys.toList()..sort()) '$a ${digests[a]}'].join('\n');
  result.pack.info.revision = 'sha256:${sha256.convert(utf8.encode(all))}';
  return result;
}
