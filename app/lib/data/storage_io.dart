import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'storage.dart';

Future<Storage> openStorage() async {
  final folder = Directory('${(await getApplicationSupportDirectory()).path}/texts');
  await folder.create(recursive: true);
  return _FolderStorage(folder);
}

/// Opens a folder-backed [Storage] directly at [folder].
Storage openFolderStorage(Directory folder) => _FolderStorage(folder);

class _FolderStorage implements Storage {
  _FolderStorage(this._folder);

  final Directory _folder;
  final _pending = <String, Future<void>>{};
  var _writeSeq = 0;

  @override
  String get folder => _folder.path;

  static final _safeName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]*$');

  File _file(String name) {
    if (!_safeName.hasMatch(name) || name.contains('..')) {
      throw ArgumentError.value(name, 'name', 'Invalid storage file name');
    }
    return File('${_folder.path}/$name');
  }

  /// Serialises mutations for the same file [name] so overlapping writes or
  /// deletes cannot race on temp files or reorder final state.
  Future<T> _serialise<T>(String name, Future<T> Function() action) {
    final previous = _pending[name] ?? Future<void>.value();
    final run = previous.then((_) => action(), onError: (_) => action());
    final done = run.then((_) {}, onError: (_) {});
    _pending[name] = done;
    unawaited(
      done.whenComplete(() {
        if (identical(_pending[name], done)) _pending.remove(name);
      }),
    );
    return run;
  }

  @override
  Future<Uint8List?> read(String name) async {
    try {
      return await _file(name).readAsBytes();
    } on PathNotFoundException {
      return null;
    }
  }

  @override
  Future<void> write(String name, Uint8List bytes) {
    final target = _file(name);
    return _serialise(name, () async {
      // Complete or not at all, even if the app is closed meanwhile.
      final temp = _file('$name.${_writeSeq++}.part');
      try {
        await temp.writeAsBytes(bytes, flush: true);
        await temp.rename(target.path);
      } catch (_) {
        if (await temp.exists()) await temp.delete();
        rethrow;
      }
    });
  }

  @override
  Future<void> delete(String name) {
    final file = _file(name);
    return _serialise(name, () async {
      if (await file.exists()) await file.delete();
    });
  }
}
