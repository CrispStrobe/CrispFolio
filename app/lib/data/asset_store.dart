import 'dart:async';

import 'package:crypto/crypto.dart' as crypto;
import 'package:folio_tools/folio_tools.dart' show CancelledException;
import 'package:http/http.dart' as http;

import 'asset_store_stub.dart'
    if (dart.library.io) 'asset_store_io.dart'
    if (dart.library.js_interop) 'asset_store_web.dart'
    as store;

final _pinned = RegExp(
  r'^https://huggingface\.co/(?:datasets/)?[\w.-]+/[\w.-]+/resolve/[a-f0-9]{40}/[^?#\s\\]+$',
);

bool validAssetUrl(String url) {
  if (!_pinned.hasMatch(url)) return false;
  try {
    // Check the original segments before Uri normalizes traversal components.
    final ascii = url.replaceAllMapped(RegExp(r'[^\x00-\x7f]+'), (m) => Uri.encodeComponent(m[0]!));
    return ascii.substring('https://huggingface.co/'.length).split('/').every((part) {
      final s = Uri.decodeComponent(part);
      return s.isNotEmpty && s != '.' && s != '..' && !s.contains(RegExp(r'[/\\\x00-\x1f]'));
    });
  } on ArgumentError {
    return false;
  } on FormatException {
    return false;
  }
}

String assetUrlKey(String url) {
  if (!validAssetUrl(url)) {
    throw ArgumentError.value(url, 'url', 'Expected a pinned Hugging Face URL');
  }
  return Uri.parse(url).toString();
}

Future<Set<String>> installedAssets() async =>
    (await store.installed()).where(validAssetUrl).map(assetUrlKey).toSet();

/// Native path after installedAssets or installAsset. Browser workers use the URL.
String? assetLocation(String url) => validAssetUrl(url) ? store.location(assetUrlKey(url)) : null;

final _pending = <String, Future<void>>{};

Future<void> _serial(String url, Future<void> Function(String key) work) async {
  url = assetUrlKey(url);
  final previous = _pending[url];
  final done = Completer<void>();
  _pending[url] = done.future;
  try {
    if (previous != null) await previous;
    await work(url);
  } finally {
    if (_pending[url] == done.future) unawaited(_pending.remove(url));
    done.complete();
  }
}

Future<void> removeAsset(String url) => _serial(url, store.remove);

class AssetException implements Exception {
  const AssetException();
}

class _Hash implements Sink<crypto.Digest> {
  late String value;
  @override
  void add(crypto.Digest digest) => value = digest.toString();
  @override
  void close() {}
}

/// The destination can commit only after the stream ends successfully.
Stream<List<int>> _checked(
  Stream<List<int>> source,
  int bytes,
  String sha256,
  bool Function(double) progress,
) async* {
  final digest = _Hash();
  final hash = crypto.sha256.startChunkedConversion(digest);
  var count = 0;
  try {
    await for (final chunk in source) {
      count += chunk.length;
      if (count > bytes) throw const AssetException();
      hash.add(chunk);
      if (count < bytes && !progress(count / bytes)) throw const CancelledException();
      yield chunk;
    }
  } finally {
    hash.close();
  }
  if (count != bytes || digest.value != sha256) {
    throw const AssetException();
  }
  if (!progress(1)) throw const CancelledException();
}

/// Return false from [progress] to abort, including while waiting for the server.
Future<void> installAsset(String url, int bytes, String sha256, bool Function(double) progress) =>
    _serial(url, (url) async {
      if (bytes < 1 || !RegExp(r'^[a-f0-9]{64}$').hasMatch(sha256)) {
        throw ArgumentError('Expected a positive length and a SHA-256 digest');
      }
      if (!progress(0)) throw const CancelledException();
      final existing = await store.read(url);
      if (existing != null) {
        try {
          await _checked(existing, bytes, sha256, progress).drain<void>();
          return;
        } on AssetException {
          // Replace a damaged copy only after verifying the replacement.
        }
      }

      await downloadCheckedAsset(
        url,
        bytes,
        sha256,
        progress,
        (source) => store.save(url, bytes, source),
      );
    });

/// Stream a pinned file into a staging area. Only commit after successful EOF.
Future<void> downloadCheckedAsset(
  String url,
  int bytes,
  String sha256,
  bool Function(double) progress,
  Future<void> Function(Stream<List<int>>) receive,
) async {
  url = assetUrlKey(url);
  if (!progress(0)) throw const CancelledException();
  final client = http.Client();
  final stop = Completer<void>();
  var fraction = 0.0;
  final poll = Timer.periodic(const Duration(milliseconds: 500), (_) {
    if (!stop.isCompleted && !progress(fraction)) stop.complete();
  });
  try {
    final request = http.AbortableRequest('GET', Uri.parse(url), abortTrigger: stop.future);
    final response = await client.send(request).timeout(const Duration(seconds: 60));
    if (response.statusCode != 200) {
      throw const AssetException();
    }
    await receive(
      _checked(response.stream, bytes, sha256, (ratio) {
        fraction = ratio;
        if (ratio == 1) poll.cancel();
        return !stop.isCompleted && progress(ratio);
      }),
    );
  } on http.RequestAbortedException {
    throw const CancelledException();
  } finally {
    poll.cancel();
    if (!stop.isCompleted) stop.complete();
    client.close();
  }
}
