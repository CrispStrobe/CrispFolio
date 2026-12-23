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
  Future<Uint8List> load(Uri address, [(int, int)? range]) async {
    final request = http.Request('GET', address);
    if (range case (final from, final length)) {
      request.headers['Range'] = 'bytes=$from-${from + length - 1}';
    }
    final response = await _send(client, request);
    final parts = BytesBuilder(copy: false);
    await for (final part in response.stream) {
      parts.add(part);
      onBytes?.call(total += part.length);
    }
    final bytes = parts.takeBytes();
    // Some servers send the whole file all the same.
    if (range == null || response.statusCode == 206) return bytes;
    return Uint8List.sublistView(bytes, range.$1, range.$1 + range.$2);
  }

  final ImportResult result;
  try {
    if (entry.made case final address?) {
      return (bytes: unpacked(await load(address)), warnings: const <String, int>{});
    }
    result = await entry.build((address, {range}) async {
      final bytes = await load(address, range);
      digests[range == null ? '$address' : '$address#${range.$1}+${range.$2}'] = sha256.convert(
        bytes,
      );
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

/// Sends [request], and again after a while if the server is too busy. A text
/// can consist of hundreds of files, and one refusal should not lose them.
Future<http.StreamedResponse> _send(http.Client client, http.Request request) async {
  for (var turn = 1; ; turn++) {
    final again = http.Request(request.method, request.url)..headers.addAll(request.headers);
    final response = await client.send(again);
    final status = response.statusCode;
    if (status == 200 || status == 206 && request.headers.containsKey('Range')) return response;
    await response.stream.drain<void>();
    if (!const {429, 500, 502, 503, 504}.contains(status) || turn == 4) {
      throw UserError('${request.url} answered $status');
    }
    final wait = int.tryParse(response.headers['retry-after'] ?? '') ?? 0;
    await Future<void>.delayed(Duration(seconds: wait.clamp(1 << (turn - 1), 60)));
  }
}
