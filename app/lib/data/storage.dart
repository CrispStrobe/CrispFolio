import 'dart:typed_data';

import 'storage_io.dart' if (dart.library.js_interop) 'storage_web.dart' as platform;

/// Named files: a folder on devices, a database in browsers.
abstract interface class Storage {
  Future<Uint8List?> read(String name);
  Future<void> write(String name, Uint8List bytes);
  Future<void> delete(String name);

  /// The folder on devices, null elsewhere.
  String? get folder;
}

/// A [Storage] that can read several named files in a single batch.
abstract interface class BatchStorage implements Storage {
  Future<Map<String, Uint8List?>> readMany(Iterable<String> names);
}

Future<Storage> openStorage() => platform.openStorage();

class MemoryStorage implements Storage {
  final files = <String, Uint8List>{};

  @override
  String? get folder => null;

  @override
  Future<Uint8List?> read(String name) async => files[name];

  @override
  Future<void> write(String name, Uint8List bytes) async => files[name] = bytes;

  @override
  Future<void> delete(String name) async => files.remove(name);
}
