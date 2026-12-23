import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' hide Storage;

import 'storage.dart';

const _store = 'files';

Future<Storage> openStorage() async {
  final request = window.indexedDB.open('crispfolio', 1);
  request.onupgradeneeded = ((Event _) {
    (request.result as IDBDatabase).createObjectStore(_store);
  }).toJS;
  final database = await _result(request) as IDBDatabase;
  // Ask the browser not to clear downloaded texts when space gets short.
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

  IDBObjectStore _files(String mode) =>
      _database.transaction(_store.toJS, mode).objectStore(_store);

  @override
  Future<Uint8List?> read(String name) async {
    final value = await _result(_files('readonly').get(name.toJS));
    return (value as JSUint8Array?)?.toDart;
  }

  @override
  Future<void> write(String name, Uint8List bytes) =>
      _result(_files('readwrite').put(bytes.toJS, name.toJS));

  @override
  Future<void> delete(String name) => _result(_files('readwrite').delete(name.toJS));
}
