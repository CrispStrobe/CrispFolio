import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';

import 'library.dart';

/// Packs stored as `<id>.folio` in one folder.
class FolderLibrary implements WritableLibrary {
  FolderLibrary(this.folder);

  /// `$FOLIO_HOME`, or `.crispfolio` in the home folder.
  factory FolderLibrary.standard() {
    final env = Platform.environment;
    final home = env['HOME'] ?? env['USERPROFILE'] ?? '.';
    return FolderLibrary(Directory(env['FOLIO_HOME'] ?? '$home/.crispfolio'));
  }

  final Directory folder;
  final _open = <String, Pack>{};

  static final _id = RegExp(r'^[a-z0-9][a-z0-9._-]*$');

  File _file(String id) {
    // Ids come from callers and must not lead out of the folder.
    if (!_id.hasMatch(id)) throw UserError('"$id" is not an id: use a-z, 0-9, "-", "_" and "."');
    return File('${folder.path}/$id.folio');
  }

  @override
  List<PackInfo> get packs {
    if (!folder.existsSync()) return const [];
    final files = folder.listSync().whereType<File>().where((f) => f.path.endsWith('.folio'));
    return [for (final f in files) _describe(f)]..sort((a, b) => a.id.compareTo(b.id));
  }

  static PackInfo _describe(File file) {
    final input = file.openSync();
    try {
      return PackInfo.peek(input.readSync(1 << 16)) ??
          PackInfo.peek(file.readAsBytesSync()) ??
          (throw FormatException('Damaged pack ${file.path}'));
    } finally {
      input.closeSync();
    }
  }

  @override
  Future<Pack> open(String id) async {
    final cached = _open[id];
    if (cached != null) return cached;
    final file = _file(id);
    if (!file.existsSync()) {
      throw UserError(
        'No text "$id". Installed: ${packs.isEmpty ? 'none' : packs.map((p) => p.id).join(', ')}',
      );
    }
    return _open[id] = Pack.open(await file.readAsBytes());
  }

  @override
  Future<void> store(Uint8List bytes) async => save(PackInfo.peek(bytes)!.id, bytes);

  /// Stores a pack. It appears complete or not at all.
  void save(String id, Uint8List bytes) {
    final target = _file(id);
    folder.createSync(recursive: true);
    final part = File('${target.path}.part')..writeAsBytesSync(bytes, flush: true);
    part.renameSync(target.path);
    _open.remove(id);
  }
}
