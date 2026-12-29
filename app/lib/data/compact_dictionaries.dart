import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;

import 'storage.dart';

const _chunkSize = 256 * 1024;

/// Offline CRLEX2 sources on the same filesystem or IndexedDB as the library.
/// Only [install] accesses the network. A completed installation is marked
/// ready after its stored bytes, source identity and all notices pass review.
class CompactDictionaries implements CompactLexicalLibrary {
  CompactDictionaries(this._storage, {this.isOfflineOnly});

  final Storage _storage;
  final bool Function()? isOfflineOnly;
  final _opened = <String, _Snapshot>{};
  final _pending = <String, Future<void>>{};

  // Serialize mutations and verification of the same bundle. A cancelled
  // request must never delete the chunks of the next successful installation.
  Future<T> _serial<T>(_Bundle bundle, Future<T> Function() task) {
    final key = bundle.marker;
    final previous = _pending[key] ?? Future<void>.value();
    final work = previous.then((_) => task());
    final done = work.then<void>((_) {}, onError: (Object _) {});
    _pending[key] = done;
    unawaited(
      done.whenComplete(() {
        if (identical(_pending[key], done)) _pending.remove(key);
      }),
    );
    return work;
  }

  /// A cheap readiness check for menus. Opening also verifies the content.
  Future<bool> installed(CompactLexicalAsset asset) => _ready(_Bundle(asset));

  Future<bool> _ready(_Bundle bundle) async {
    final bytes = await _storage.read(bundle.marker);
    return bytes != null && bytes.length == 1 && bytes.first == 1;
  }

  Future<void> install(
    CompactLexicalAsset asset, {
    http.Client? client,
    CancellationToken? cancel,
    void Function(int done, int total)? onProgress,
  }) {
    final bundle = _Bundle(asset);
    return _serial(bundle, () async {
      cancel?.throwIfCancelled();
      if (!Licence.parse(asset.licence).storeSafe) {
        throw FormatException('Unsupported compact licence for ${asset.id}');
      }
      if (await _ready(bundle)) {
        await _snapshot(bundle);
        return;
      }
      if (isOfflineOnly?.call() ?? false) {
        throw UserError('Offline-only mode is enabled');
      }

      final network = client ?? http.Client();
      final written = <String>[];
      final abort = Completer<void>();
      final detach = cancel?.onCancel(() {
        if (!abort.isCompleted) abort.complete();
      });
      final total = asset.files.values.fold<int>(0, (n, f) => n + f.bytes);
      var done = 0;
      try {
        for (final file in bundle.files.values) {
          cancel?.throwIfCancelled();
          final request = http.AbortableRequest(
            'GET',
            asset.fileUri(file.name),
            abortTrigger: abort.future,
          );
          const timeout = Duration(minutes: 2);
          final response = await network.send(request).timeout(timeout);
          if (response.statusCode != 200) {
            final sub = response.stream.listen((_) {});
            await sub.cancel();
            throw UserError('Download failed for ${file.name} (HTTP ${response.statusCode})');
          }
          // Check actual decoded bytes, since HTTP may compress text files.
          final stream = response.stream.timeout(timeout);
          var received = 0, used = 0, index = 0;
          var part = Uint8List(min(file.size, _chunkSize));
          await for (final bytes in cancel?.bind(stream) ?? stream) {
            if (bytes.length > file.size - received) {
              throw FormatException('Oversized file ${file.name}');
            }
            var start = 0;
            while (start < bytes.length) {
              cancel?.throwIfCancelled();
              final n = min(bytes.length - start, part.length - used);
              part.setRange(used, used + n, bytes, start);
              received += n;
              used += n;
              start += n;
              if (used == part.length) {
                final key = file.key(index++);
                written.add(key);
                await _storage.write(key, part);
                done += used;
                onProgress?.call(done, total);
                used = 0;
                part = Uint8List(min(_chunkSize, file.size - received));
              }
            }
          }
          if (received != file.size) {
            throw FormatException('Truncated file ${file.name}');
          }
        }
        final snapshot = await bundle.verify(_storage, cancel);
        cancel?.throwIfCancelled();
        await _storage.write(bundle.marker, Uint8List.fromList([1]));
        cancel?.throwIfCancelled();
        _opened[bundle.marker] = snapshot;
      } catch (_) {
        if (!abort.isCompleted) abort.complete();
        _opened.remove(bundle.marker);
        await _storage.delete(bundle.marker);
        for (final name in written) {
          await _storage.delete(name);
        }
        cancel?.throwIfCancelled();
        rethrow;
      } finally {
        detach?.call();
        if (client == null) network.close();
      }
    });
  }

  Future<void> remove(CompactLexicalAsset asset) {
    final bundle = _Bundle(asset);
    return _serial(bundle, () async {
      await _storage.delete(bundle.marker);
      _opened.remove(bundle.marker);
      for (final file in bundle.files.values) {
        for (var i = 0; i * _chunkSize < file.size; i++) {
          await _storage.delete(file.key(i));
        }
      }
    });
  }

  Future<_Snapshot> _snapshot(_Bundle bundle) async {
    if (!await _ready(bundle)) {
      _opened.remove(bundle.marker);
      throw UserError('Dictionary is not installed: ${bundle.asset.id}');
    }
    return _opened[bundle.marker] ??= await bundle.verify(_storage);
  }

  Future<CompactLexicalPack> open(CompactLexicalAsset asset) {
    final bundle = _Bundle(asset);
    return _serial(bundle, () async => (await _snapshot(bundle)).pack);
  }

  @override
  Future<CompactLexicalResult> lookupCompact(
    CompactLexicalAsset asset,
    String word, {
    required CompactLexicalQuery field,
    required bool fold,
    required int offset,
    required int limit,
  }) async {
    final pack = await open(asset);
    final page = await pack.lookupPage(
      asset.language,
      word,
      field: field,
      fold: fold,
      offset: offset,
      limit: limit,
    );
    return (source: pack.source, page: page);
  }

  /// Retrieve any reviewed UTF-8 companion, including a forms table.
  Future<String> text(CompactLexicalAsset asset, String fileName) {
    final bundle = _Bundle(asset);
    if (!bundle.files.containsKey(fileName) || fileName == 'dictionary.clx') {
      throw ArgumentError.value(fileName, 'fileName');
    }
    return _serial(bundle, () async {
      final snapshot = await _snapshot(bundle);
      final file = snapshot.files[fileName]!;
      return utf8.decode(await file.read(0, file.size));
    });
  }

  Future<String> notices(CompactLexicalAsset asset) async => [
    for (final name in asset.files.keys)
      if (name != 'dictionary.clx' && name != 'manifest.json' && !name.endsWith('.tsv'))
        '$name\n${await text(asset, name)}',
  ].join('\n\n');
}

typedef _Snapshot = ({CompactLexicalPack pack, Map<String, _File> files});

/// Names depend on all reviewed files and source metadata. A new revision
/// cannot silently reuse the marker or any chunks of an earlier edition.
class _Bundle {
  _Bundle(this.asset) {
    final names = asset.files.keys.toList()..sort();
    final key = sha256.convert(
      utf8.encode(
        jsonEncode([
          asset.id,
          asset.language,
          asset.licence,
          asset.sourceRevision,
          asset.sourceSha256,
          for (final name in names) [name, asset.files[name]!.bytes, asset.files[name]!.sha256],
        ]),
      ),
    );
    marker = 'clx2-$key.ready';
    files = {
      for (final (i, name) in names.indexed)
        name: _File('clx2-$key-$i', name, asset.files[name]!.bytes),
    };
  }

  final CompactLexicalAsset asset;
  late final String marker;
  late final Map<String, _File> files;

  Future<_Snapshot> verify(Storage storage, [CancellationToken? cancel]) async {
    final pack = await asset.openVerified((path) async {
      final name = path.substring(asset.folder.length + 1);
      final file = files[name]!..storage = storage;
      return CompactAssetFile(file.size, (offset, length) {
        cancel?.throwIfCancelled();
        return file.read(offset, length);
      });
    });
    // The returned reader outlives the install dialog and its cancellation token.
    cancel = null;
    return (pack: pack, files: files);
  }
}

/// Keep large storage transactions, but verify accessed ranges in small
/// pages. A random index probe need not hash 256 KiB for a 4 KiB read.
/// Digests are established during the complete SHA-256 pass in the asset verifier.
class _File {
  _File(this.prefix, this.name, this.size);
  final String prefix, name;
  final int size;
  late final Storage storage;
  static const _page = 16 * 1024;
  final _digests = <int, Digest>{};
  final _cache = <int, ({Uint8List bytes, Set<int> checked})>{};

  String key(int i) => '$prefix-$i';

  Future<Uint8List> _part(int i, int from, int length) async {
    final cached = _cache.remove(i);
    final bytes = cached?.bytes ?? await storage.read(key(i));
    if (bytes == null || bytes.length != min(_chunkSize, size - i * _chunkSize)) {
      throw FormatException('Missing or truncated data for $name');
    }
    final checked = cached?.checked ?? <int>{};
    for (var start = from ~/ _page * _page; start < from + length; start += _page) {
      if (checked.contains(start)) continue;
      final data = Uint8List.sublistView(bytes, start, min(start + _page, bytes.length));
      final digest = sha256.convert(data);
      final at = i * _chunkSize + start;
      if ((_digests[at] ??= digest) != digest) {
        throw FormatException('Stored data changed for $name');
      }
      checked.add(start);
    }
    if (name == 'dictionary.clx') {
      _cache[i] = (bytes: bytes, checked: checked);
      if (_cache.length > 8) _cache.remove(_cache.keys.first);
    }
    return bytes;
  }

  Future<Uint8List> read(int offset, int length) async {
    if (offset < 0 || length < 0 || length > size - offset) {
      throw RangeError('Range outside $name');
    }
    // Return a precise copy so a retained 4 KiB reader page cannot pin the
    // entire underlying chunk after eviction.
    final out = Uint8List(length);
    var copied = 0;
    while (copied < length) {
      final start = offset + copied;
      final within = start % _chunkSize;
      final n = min(_chunkSize - within, length - copied);
      final data = await _part(start ~/ _chunkSize, within, n);
      out.setRange(copied, copied + n, data, within);
      copied += n;
    }
    return out;
  }
}
