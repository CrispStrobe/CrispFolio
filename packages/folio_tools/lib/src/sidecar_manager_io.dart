import 'dart:io';
import 'dart:typed_data';

import 'sidecar_manager.dart';

/// Disk-backed [SidecarStore] storing `.folio-cidx`, `.folio-ridx`, and
/// `.folio-ann` sidecar files under `<library>/indexes/` using atomic
/// write-then-rename swaps (DH-40).
class FolderSidecarStore implements SidecarStore {
  FolderSidecarStore(Directory libraryFolder) : dir = Directory('${libraryFolder.path}/indexes');

  final Directory dir;

  static final _safeName = RegExp(r'^[A-Za-z0-9._-]+$');

  File _fileFor(String fileName) {
    if (!_safeName.hasMatch(fileName) || fileName.contains('..')) {
      throw FormatException('Unsafe sidecar filename "$fileName"');
    }
    return File('${dir.path}/$fileName');
  }

  @override
  Future<Uint8List?> readSidecar(String fileName) async {
    final f = _fileFor(fileName);
    if (!await f.exists()) return null;
    return f.readAsBytes();
  }

  @override
  Future<void> writeSidecar(String fileName, Uint8List bytes) async {
    final target = _fileFor(fileName);
    await dir.create(recursive: true);
    final tmp = File('${target.path}.tmp.${DateTime.now().microsecondsSinceEpoch}');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(target.path);
  }

  @override
  Future<bool> deleteSidecar(String fileName) async {
    final f = _fileFor(fileName);
    if (!await f.exists()) return false;
    await f.delete();
    return true;
  }

  @override
  Future<List<({String name, int bytes})>> listSidecars() async {
    if (!await dir.exists()) return const [];
    final out = <({String name, int bytes})>[];
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      if (name.endsWith('.folio-cidx') ||
          name.endsWith('.folio-ridx') ||
          name.endsWith('.folio-ann')) {
        final stat = await entity.stat();
        out.add((name: name, bytes: stat.size));
      }
    }
    out.sort((a, b) => a.name.compareTo(b.name));
    return out;
  }
}
