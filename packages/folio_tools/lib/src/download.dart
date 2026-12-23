import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_import/folio_import.dart';
import 'package:http/http.dart' as http;

import 'library.dart';

/// A finished pack, with what the importer could not read.
typedef Download = ({Uint8List bytes, Map<String, int> warnings});

/// Loads the sources of [entry] and builds its pack, or loads the finished
/// pack. [onBytes] hears how much has arrived in total. The pack records a
/// checksum of all sources.
Future<Download> download(
  CatalogueEntry entry,
  http.Client client, {
  void Function(int bytes)? onBytes,
}) async {
  final digests = <String, Digest>{};
  var total = 0;
  Future<Uint8List> load(Uri address) async {
    final response = await client.send(http.Request('GET', address));
    if (response.statusCode != 200) {
      throw UserError('$address answered ${response.statusCode}');
    }
    final parts = BytesBuilder(copy: false);
    await for (final part in response.stream) {
      parts.add(part);
      onBytes?.call(total += part.length);
    }
    return parts.takeBytes();
  }

  final ImportResult result;
  try {
    if (entry.made case final address?) {
      return (bytes: unpacked(await load(address)), warnings: const <String, int>{});
    }
    result = await entry.build((address) async {
      final bytes = await load(address);
      digests['$address'] = sha256.convert(bytes);
      return bytes;
    });
  } on http.ClientException catch (e) {
    throw UserError('Download failed: ${e.message}');
  }
  // One number for all files, whatever order they arrived in.
  final all = [for (final a in digests.keys.toList()..sort()) '$a ${digests[a]}'].join('\n');
  result.pack.info.revision = 'sha256:${sha256.convert(utf8.encode(all))}';
  return (bytes: result.pack.build(), warnings: result.warnings);
}
