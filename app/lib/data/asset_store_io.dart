import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

final _paths = <String, String>{};
String? location(String url) => _paths[url];

Future<Directory> _folder() async {
  final support = await getApplicationSupportDirectory();
  return Directory.fromUri(support.uri.resolve('folio-voices-v1/')).create(recursive: true);
}

String _path(Directory root, String url) {
  final key = sha256.convert(utf8.encode(url)).toString();
  final suffix = url.toLowerCase().endsWith('.gguf') ? '.gguf' : '';
  return root.uri.resolve('$key$suffix').toFilePath();
}

Future<Set<String>> installed() async {
  final root = await _folder();
  final result = <String, String>{};
  await for (final entry in root.list(followLinks: false)) {
    if (entry is! File || !entry.path.endsWith('.json')) continue;
    try {
      final receipt = jsonDecode(await entry.readAsString());
      if (receipt case {'url': final String url, 'bytes': final int bytes}) {
        final path = _path(root, url);
        if (entry.path == '$path.json' && bytes > 0 && await File(path).length() == bytes) {
          result[url] = path;
        }
      }
    } on FileSystemException {
      continue;
    } on FormatException {
      continue;
    }
  }
  _paths
    ..clear()
    ..addAll(result);
  return result.keys.toSet();
}

Future<Stream<List<int>>?> read(String url) async {
  final file = File(_path(await _folder(), url));
  if (!await file.exists() || !await File('${file.path}.json').exists()) return null;
  _paths[url] = file.path;
  return file.openRead();
}

Future<void> save(String url, int bytes, Stream<List<int>> source) async {
  final root = await _folder();
  final path = _path(root, url);
  final stage = await root.createTemp('pending-');
  try {
    final data = File.fromUri(stage.uri.resolve('data'));
    final writer = await data.open(mode: FileMode.write);
    try {
      await for (final chunk in source) {
        await writer.writeFrom(chunk);
      }
      await writer.flush();
    } finally {
      await writer.close();
    }
    final receipt = File.fromUri(stage.uri.resolve('receipt'));
    await receipt.writeAsString(jsonEncode({'url': url, 'bytes': bytes}), flush: true);
    await data.rename(path);
    await receipt.rename('$path.json');
    _paths[url] = path;
  } finally {
    await stage.delete(recursive: true);
  }
}

Future<void> remove(String url) async {
  final path = _path(await _folder(), url);
  _paths.remove(url);
  for (final file in [File('$path.json'), File(path)]) {
    if (await file.exists()) await file.delete();
  }
}
