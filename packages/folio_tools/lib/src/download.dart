import 'dart:async';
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
  Duration timeout = const Duration(minutes: 2),
  Duration pause = const Duration(seconds: 1),
  String? expectedSha256,
}) async {
  final digests = <String, Digest>{};
  var total = 0;
  Future<Uint8List> load(Uri address, [(int, int)? range]) async {
    final request = http.Request('GET', address);
    if (range case (final from, final length)) {
      request.headers['Range'] = 'bytes=$from-${from + length - 1}';
    }
    return _fetchBytes(
      client,
      request,
      range: range,
      timeout: timeout,
      pause: pause,
      onBytes: (n) => onBytes?.call(total += n),
    );
  }

  final ImportResult result;
  try {
    if (entry.made case final address?) {
      final raw = await load(address);
      if (expectedSha256 != null) {
        final actual = sha256.convert(raw).toString();
        if (actual != expectedSha256.toLowerCase()) {
          throw UserError('Checksum mismatch for $address');
        }
      }
      return (bytes: unpacked(raw), warnings: const <String, int>{});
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
  } on TimeoutException {
    throw UserError('Download timed out');
  }
  // One number for all files, whatever order they arrived in.
  final all = [for (final a in digests.keys.toList()..sort()) '$a ${digests[a]}'].join('\n');
  result.pack.info.revision = 'sha256:${sha256.convert(utf8.encode(all))}';
  return (bytes: result.pack.build(), warnings: result.warnings);
}

Future<Uint8List> _fetchBytes(
  http.Client client,
  http.Request request, {
  (int, int)? range,
  required Duration timeout,
  required Duration pause,
  void Function(int bytes)? onBytes,
}) async {
  for (var turn = 1; ; turn++) {
    try {
      final response = await _send(client, request, timeout: timeout, pause: pause);
      final parts = BytesBuilder(copy: false);
      await for (final part in response.stream.timeout(timeout)) {
        parts.add(part);
        onBytes?.call(part.length);
      }
      final bytes = parts.takeBytes();
      // Some servers send the whole file all the same.
      if (range == null || response.statusCode == 206) return bytes;
      return Uint8List.sublistView(bytes, range.$1, range.$1 + range.$2);
    } on http.ClientException {
      if (turn == 4) rethrow;
      await Future<void>.delayed(pause * (1 << (turn - 1)));
    } on TimeoutException {
      if (turn == 4) rethrow;
      await Future<void>.delayed(pause * (1 << (turn - 1)));
    }
  }
}

/// Sends [request], and again after a while if the server is too busy or fails
/// transiently. A text can consist of hundreds of files, and one refusal should
/// not lose them.
Future<http.StreamedResponse> _send(
  http.Client client,
  http.Request request, {
  required Duration timeout,
  required Duration pause,
}) async {
  for (var turn = 1; ; turn++) {
    final again = http.Request(request.method, request.url)..headers.addAll(request.headers);
    final http.StreamedResponse response;
    try {
      response = await client.send(again).timeout(timeout);
    } on http.ClientException {
      if (turn == 4) rethrow;
      await Future<void>.delayed(pause * (1 << (turn - 1)));
      continue;
    } on TimeoutException {
      if (turn == 4) rethrow;
      await Future<void>.delayed(pause * (1 << (turn - 1)));
      continue;
    }
    final status = response.statusCode;
    if (status == 200 || status == 206 && request.headers.containsKey('Range')) return response;
    await response.stream.drain<void>();
    if (!const {429, 500, 502, 503, 504}.contains(status) || turn == 4) {
      throw UserError('${request.url} answered $status');
    }
    final wait = int.tryParse(response.headers['retry-after'] ?? '') ?? 0;
    final backoff = pause.inMilliseconds == 0
        ? Duration.zero
        : Duration(seconds: wait.clamp(1 << (turn - 1), 60));
    await Future<void>.delayed(backoff);
  }
}
