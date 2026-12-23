import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'storage.dart';

Future<Storage> openStorage() async {
  final folder = Directory('${(await getApplicationSupportDirectory()).path}/texts');
  await folder.create(recursive: true);
  return _FolderStorage(folder);
}

class _FolderStorage implements Storage {
  _FolderStorage(this._folder);

  final Directory _folder;

  @override
  String get folder => _folder.path;

  File _file(String name) => File('${_folder.path}/$name');

  @override
  Future<Uint8List?> read(String name) async {
    final file = _file(name);
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<void> write(String name, Uint8List bytes) async {
    // Complete or not at all, even if the app is closed meanwhile.
    final part = await _file('$name.part').writeAsBytes(bytes, flush: true);
    await part.rename(_file(name).path);
  }

  @override
  Future<void> delete(String name) async {
    final file = _file(name);
    if (await file.exists()) await file.delete();
  }
}
