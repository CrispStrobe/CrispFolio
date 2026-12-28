import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart' show storeBuild;
import 'package:folio_import/folio_import.dart';
import 'package:http/http.dart' as http;

import 'cancel.dart';
import 'library.dart';
import 'persistently.dart';

/// A finished pack, with what the importer could not read.
typedef Download = ({Uint8List bytes, Map<String, int> warnings});

/// Loads the sources of [entry] and builds its pack, or loads the finished
/// pack. With [fresh], the sources serve even if there is a finished pack; they
/// also do if that is not to be had. [onBytes] hears how much has arrived in total. The pack records a
/// checksum of all sources.
Future<Download> download(
  CatalogueEntry entry,
  http.Client client, {
  void Function(int bytes)? onBytes,
  Duration timeout = const Duration(minutes: 2),
  Duration pause = const Duration(seconds: 1),
  String? expectedSha256,
  bool fresh = false,
  CancellationToken? cancel,
}) async {
  cancel?.throwIfCancelled();
  final digests = <String, Digest>{};
  var total = 0;
  Future<Uint8List> load(Uri address, [(int, int)? range]) async {
    cancel?.throwIfCancelled();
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
      cancel: cancel,
      onBytes: (n) => onBytes?.call(total += n),
    );
  }

  final ImportResult result;
  try {
    if (entry.made case final address? when !(fresh && entry.canBuild)) {
      final Uint8List raw;
      try {
        raw = await load(address);
      } on UserError {
        if (!entry.canBuild) rethrow;
        return await download(
          entry,
          client,
          onBytes: onBytes,
          timeout: timeout,
          pause: pause,
          fresh: true,
          cancel: cancel,
        );
      }
      cancel?.throwIfCancelled();
      final pins = <String>[?entry.madeSha256, ?expectedSha256];
      if (pins.isNotEmpty) {
        final actual = sha256.convert(raw).toString();
        if (pins.any((pin) => actual != pin.toLowerCase())) {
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
  } on CancelledException {
    rethrow;
  } on http.ClientException catch (e) {
    if (cancel?.isCancelled ?? false) throw const CancelledException();
    throw UserError('Download failed: ${e.message}');
  } on TimeoutException {
    if (cancel?.isCancelled ?? false) throw const CancelledException();
    throw UserError('Download timed out');
  }
  cancel?.throwIfCancelled();
  // One number for all files, whatever order they arrived in.
  final all = [for (final a in digests.keys.toList()..sort()) '$a ${digests[a]}'].join('\n');
  result.pack.info.revision = 'sha256:${sha256.convert(utf8.encode(all))}';
  return (bytes: result.pack.build(), warnings: result.warnings);
}

/// Uses the same edition builder, checksums and credits as a network download.
/// No other URL, partial response or unreviewed archive can enter this path.
Future<Download> verifiedLocalArchive(
  CatalogueEntry entry,
  Uint8List bytes, {
  CancellationToken? cancel,
}) async {
  final info = entry.info();
  if (!info.licence.availableInCorpus(forStore: storeBuild) ||
      entry.verifiedArchive == null ||
      bytes.length > 64 * 1024 * 1024) {
    throw FormatException('The text differs from the verified copy of ${info.title}');
  }
  final client = _ArchiveClient(entry.verifiedArchive!, bytes);
  try {
    return await download(entry, client, fresh: true, cancel: cancel);
  } finally {
    client.close();
  }
}

class _ArchiveClient extends http.BaseClient {
  _ArchiveClient(this.url, this.bytes);
  final Uri url;
  final Uint8List bytes;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url != url || request.headers.containsKey('Range')) {
      throw UserError('Checksum mismatch for ${request.url}');
    }
    return http.StreamedResponse(Stream.value(bytes), 200, contentLength: bytes.length);
  }
}

/// The file at [address], or null if it is not to be had.
Future<Uint8List?> fetchFile(
  Uri address,
  http.Client client, {
  Duration timeout = const Duration(minutes: 2),
  Duration pause = const Duration(seconds: 1),
}) async {
  try {
    return await _fetchBytes(client, http.Request('GET', address), timeout: timeout, pause: pause);
  } on UserError {
    return null;
  } on http.ClientException {
    return null;
  } on TimeoutException {
    return null;
  }
}

/// Loads what [request] asks for, and again after a while if the server is too
/// busy or the connection breaks. A text can consist of hundreds of files, and
/// one refusal should not lose them. [onBytes] hears how much more has arrived;
/// what a broken attempt brought is taken back.
Future<Uint8List> _fetchBytes(
  http.Client client,
  http.Request request, {
  (int, int)? range,
  required Duration timeout,
  required Duration pause,
  CancellationToken? cancel,
  void Function(int bytes)? onBytes,
}) => persistently(pause, () async {
  final again = http.Request(request.method, request.url)..headers.addAll(request.headers);
  final response = await answerTo(
    client,
    again,
    timeout,
    good: {200, if (range != null) 206},
    cancel: cancel,
  );
  final parts = BytesBuilder(copy: false);
  final stream = cancel?.bind(response.stream.timeout(timeout)) ?? response.stream.timeout(timeout);
  try {
    await for (final part in stream) {
      cancel?.throwIfCancelled();
      parts.add(part);
      onBytes?.call(part.length);
    }
  } on Object {
    onBytes?.call(-parts.length);
    rethrow;
  }
  final bytes = parts.takeBytes();
  // Some servers send the whole file all the same.
  if (range == null || response.statusCode == 206) return bytes;
  return Uint8List.sublistView(bytes, range.$1, range.$1 + range.$2);
}, cancel: cancel);
