import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' hide Storage;

import 'storage.dart';

const _store = 'files';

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

class _DatabaseStorage implements Storage {
  _DatabaseStorage(this._database);

  final IDBDatabase _database;

  @override
  String? get folder => null;

  /// Chromium stores at most 133 MB at once. Larger files are stored in parts,
  /// and under their own name only how many there are.
  static const _most = 100000000;
  static JSString _part(String name, int i) => '$name/$i'.toJS;

  @override
  Future<Uint8List?> read(String name) async {
    // A transaction ends as soon as it has nothing to do.
    IDBObjectStore files() => _database.transaction(_store.toJS, 'readonly').objectStore(_store);
    final value = await _result(files().get(name.toJS));
    if (!value.isA<JSNumber>()) return (value as JSUint8Array?)?.toDart;
    final rest = files();
    final parts = await Future.wait([
      for (var i = 0; i < (value as JSNumber).toDartInt; i++) _result(rest.get(_part(name, i))),
    ]);
    final all = BytesBuilder(copy: false);
    for (final p in parts) {
      all.add((p as JSUint8Array).toDart);
    }
    return all.takeBytes();
  }

  @override
  Future<void> write(String name, Uint8List bytes) => _change((files) {
    _clear(files, name);
    if (bytes.length <= _most) {
      files.put(exactly(bytes), name.toJS);
      return;
    }
    final count = (bytes.length / _most).ceil();
    for (var i = 0; i < count; i++) {
      final end = (i + 1) * _most;
      final part = Uint8List.sublistView(bytes, i * _most, end < bytes.length ? end : null);
      files.put(exactly(part), _part(name, i));
    }
    files.put(count.toJS, name.toJS);
  });

  @override
  Future<void> delete(String name) => _change((files) => _clear(files, name));

  /// Deletes a file and all its parts, whose names begin with `name/`.
  static void _clear(IDBObjectStore files, String name) {
    files.delete(name.toJS);
    // Upper bound must be open so a sibling key named `${name}0` is not deleted.
    files.delete(IDBKeyRange.bound('$name/'.toJS, '${name}0'.toJS, false, true));
  }

  /// Waits until the change is stored for good. A request succeeds before that,
  /// and if its worker ended then, the change would be lost.
  Future<void> _change(void Function(IDBObjectStore files) make) {
    final work = _database.transaction(_store.toJS, 'readwrite'), done = Completer<void>();
    void fail(Event _) {
      if (done.isCompleted) return;
      done.completeError(StateError(work.error?.message ?? 'The browser refused to store data'));
    }

    work.oncomplete = ((Event _) => done.complete()).toJS;
    work.onabort = fail.toJS;
    make(work.objectStore(_store));
    return done.future;
  }
}

/// The bytes alone. A view of a larger buffer would be stored or sent with all of
/// it.
JSUint8Array exactly(Uint8List bytes) =>
    (bytes.lengthInBytes == bytes.buffer.lengthInBytes ? bytes : Uint8List.fromList(bytes)).toJS;
