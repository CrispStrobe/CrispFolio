import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' hide Storage;

import 'storage.dart';

const _store = 'files';

/// Chunk size stored per IndexedDB entry (Chromium rejects single entries >133 MB).
const idbChunkSize = 100000000;

/// Incrementally writes a large file to storage chunk by chunk.
abstract interface class ChunkedWriter {
  Future<void> writeChunk(Uint8List chunk);
  Future<void> finish();
  Future<void> abort();
}

/// A [Storage] that supports streaming chunked writes without buffering whole
/// files in memory.
abstract interface class ChunkedStorage implements Storage {
  Future<ChunkedWriter> startWrite(String name);
}

Future<Storage> openStorage() async {
  final request = (globalContext['indexedDB'] as IDBFactory).open('crispfolio', 1);
  request.onupgradeneeded = ((Event _) {
    (request.result as IDBDatabase).createObjectStore(_store);
  }).toJS;
  final database = await _result(request) as IDBDatabase;
  // Ask the browser not to clear downloaded texts when space gets short. Workers
  // use the same database and need not ask.
  if (!globalContext.has('window')) return _DatabaseStorage(database);
  unawaited(window.navigator.storage.persist().toDart.then((_) {}, onError: (_) {}));
  return _DatabaseStorage(database);
}

Future<JSAny?> _result(IDBRequest request) {
  final done = Completer<JSAny?>();
  request.onsuccess = ((Event _) => done.complete(request.result)).toJS;
  request.onerror = ((Event _) {
    done.completeError(StateError(request.error?.message ?? 'The browser refused to store data'));
  }).toJS;
  return done.future;
}

class _DatabaseStorage implements ChunkedStorage, BatchStorage {
  _DatabaseStorage(this._database);

  final IDBDatabase _database;

  @override
  String? get folder => null;

  static JSString _part(String name, int i) => '$name/$i'.toJS;

  @override
  Future<Uint8List?> read(String name) async {
    // A transaction ends as soon as it has nothing to do.
    IDBObjectStore files() => _database.transaction(_store.toJS, 'readonly').objectStore(_store);
    final value = await _result(files().get(name.toJS));
    if (!value.isA<JSNumber>()) return (value as JSUint8Array?)?.toDart;
    final count = (value as JSNumber).toDartInt;
    if (count <= 0) return null;
    final rest = files();
    final parts = await Future.wait([
      for (var i = 0; i < count; i++) _result(rest.get(_part(name, i))),
    ]);
    final all = BytesBuilder(copy: false);
    for (final p in parts) {
      if (p == null || !p.isA<JSUint8Array>()) return null;
      all.add((p as JSUint8Array).toDart);
    }
    return all.takeBytes();
  }

  @override
  Future<Map<String, Uint8List?>> readMany(Iterable<String> names) async {
    final keys = names.toSet().toList();
    if (keys.isEmpty) return const {};
    // Queue all lookups on one readonly transaction before awaiting.
    final files = _database.transaction(_store.toJS, 'readonly').objectStore(_store);
    final requests = [for (final name in keys) _result(files.get(name.toJS))];
    final values = await Future.wait(requests);
    final out = <String, Uint8List?>{};
    final chunked = <(String, int)>[];
    for (var i = 0; i < keys.length; i++) {
      final name = keys[i];
      final value = values[i];
      if (value.isA<JSNumber>()) {
        final count = (value as JSNumber).toDartInt;
        if (count > 0) {
          chunked.add((name, count));
        } else {
          out[name] = null;
        }
      } else {
        out[name] = (value as JSUint8Array?)?.toDart;
      }
    }
    if (chunked.isNotEmpty) {
      final rest = _database.transaction(_store.toJS, 'readonly').objectStore(_store);
      final groups = [
        for (final (name, count) in chunked)
          Future.wait([for (var i = 0; i < count; i++) _result(rest.get(_part(name, i)))]),
      ];
      final resolved = await Future.wait(groups);
      for (var c = 0; c < chunked.length; c++) {
        final (name, _) = chunked[c];
        final all = BytesBuilder(copy: false);
        var ok = true;
        for (final p in resolved[c]) {
          if (p == null || !p.isA<JSUint8Array>()) {
            ok = false;
            break;
          }
          all.add((p as JSUint8Array).toDart);
        }
        out[name] = ok ? all.takeBytes() : null;
      }
    }
    return out;
  }

  @override
  Future<void> write(String name, Uint8List bytes) => _change((files) {
    if (bytes.length <= idbChunkSize) {
      _clearParts(files, name);
      files.put(exactly(bytes), name.toJS);
      return;
    }
    _clear(files, name);
    final count = (bytes.length / idbChunkSize).ceil();
    for (var i = 0; i < count; i++) {
      final end = (i + 1) * idbChunkSize;
      final part = Uint8List.sublistView(bytes, i * idbChunkSize, end < bytes.length ? end : null);
      files.put(exactly(part), _part(name, i));
    }
    files.put(count.toJS, name.toJS);
  });

  @override
  Future<ChunkedWriter> startWrite(String name) async {
    await delete(name);
    return _DatabaseChunkWriter(this, name);
  }

  @override
  Future<void> delete(String name) => _change((files) => _clear(files, name));

  /// Deletes all chunked parts of [name], whose names begin with `name/`.
  static void _clearParts(IDBObjectStore files, String name) {
    // Upper bound must be open so a sibling key named `${name}0` is not deleted.
    files.delete(IDBKeyRange.bound('$name/'.toJS, '${name}0'.toJS, false, true));
  }

  /// Deletes a file and all its parts, whose names begin with `name/`.
  static void _clear(IDBObjectStore files, String name) {
    files.delete(name.toJS);
    _clearParts(files, name);
  }

  /// Waits until the change is stored for good. A request succeeds before that,
  /// and if its worker ended then, the change would be lost.
  Future<void> _change(void Function(IDBObjectStore files) make) {
    final work = _database.transaction(_store.toJS, 'readwrite'), done = Completer<void>();
    void fail(Event _) {
      if (done.isCompleted) return;
      done.completeError(StateError(work.error?.message ?? 'The browser refused to store data'));
    }

    work.oncomplete = ((Event _) {
      if (!done.isCompleted) done.complete();
    }).toJS;
    work.onabort = fail.toJS;
    work.onerror = fail.toJS;
    make(work.objectStore(_store));
    return done.future;
  }
}

class _DatabaseChunkWriter implements ChunkedWriter {
  _DatabaseChunkWriter(this._storage, this._name);

  final _DatabaseStorage _storage;
  final String _name;
  var _count = 0;

  @override
  Future<void> writeChunk(Uint8List chunk) {
    final index = _count++;
    return _storage._change((files) {
      files.put(exactly(chunk), _DatabaseStorage._part(_name, index));
    });
  }

  @override
  Future<void> finish() => _storage._change((files) {
    files.put(_count.toJS, _name.toJS);
  });

  @override
  Future<void> abort() => _storage.delete(_name);
}

/// The bytes alone. A view of a larger buffer would be stored or sent with all of
/// it.
JSUint8Array exactly(Uint8List bytes) =>
    (bytes.lengthInBytes == bytes.buffer.lengthInBytes ? bytes : Uint8List.fromList(bytes)).toJS;

/// Collects unique full-buffer [JSArrayBuffer]s inside [value] (a typed array
/// or nested [JSArray]) for zero-copy `postMessage` transfer.
JSArray<JSObject> transferables(JSAny? value) {
  final buffers = <JSObject>[];
  void collect(JSAny? item) {
    if (item == null) return;
    if (item.isA<JSTypedArray>()) {
      final view = item as JSObject;
      final buffer = view['buffer'] as JSObject;
      final offset = (view['byteOffset'] as JSNumber).toDartInt;
      final length = (view['byteLength'] as JSNumber).toDartInt;
      final total = (buffer['byteLength'] as JSNumber).toDartInt;
      if (offset == 0 && length == total && !buffers.contains(buffer)) {
        buffers.add(buffer);
      }
    } else if (item.isA<JSArray>()) {
      for (final child in (item as JSArray<JSAny?>).toDart) {
        collect(child);
      }
    }
  }

  collect(value);
  return buffers.toJS;
}
