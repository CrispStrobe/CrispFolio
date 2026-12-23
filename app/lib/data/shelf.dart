import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'build.dart' as build;
import 'storage.dart';

typedef Downloader = Future<build.Built> Function(String id, void Function(int bytes) onBytes);

/// An installed text as the library lists it.
class ShelfItem {
  ShelfItem(this.info, this.incipit, this.words);

  factory ShelfItem.of(Pack pack) => ShelfItem(pack.info, _incipit(pack), pack.tokenCount);

  factory ShelfItem.fromJson(Json j) =>
      ShelfItem(PackInfo.fromJson(j['info'] as Json), j['incipit'] as String, j['words'] as int);

  final PackInfo info;

  /// The opening words. Texts without a title were always listed this way.
  final String incipit;
  final int words;

  Json toJson() => {'info': info.toJson(), 'incipit': incipit, 'words': words};

  static String _incipit(Pack pack) {
    if (!const {'bible', 'plain'}.contains(pack.info.references)) return '';
    for (var p = 0; p < pack.passageCount; p++) {
      final start = pack.start(p), end = pack.end(p);
      final heading = pack.annotationsOf(p).any((a) => a.type == 'head' && a.end == end);
      if (heading || end - start < 2) continue;
      var to = start, words = 0;
      final after = pack.layer('after')!;
      while (to < end && words < 6) {
        if (after.value(to++).isNotEmpty) words++;
      }
      return pack.text(start, to).replaceAll(RegExp(r'[\s,.:;·/׃]+$'), '');
    }
    return '';
  }
}

/// The user's texts and settings.
class Shelf extends ChangeNotifier implements Library {
  Shelf(this._storage, {Downloader? downloader}) : _download = downloader ?? build.downloadPack;

  final Storage _storage;
  final Downloader _download;
  final _open = <String, Future<Pack>>{};

  List<ShelfItem> items = [];

  /// Bytes received so far, for texts being downloaded.
  final downloads = <String, int>{};

  ThemeMode theme = ThemeMode.system;
  double textSize = 19;

  /// Last place read, by text.
  Map<String, String> places = {};

  /// The text shown beside another one.
  Map<String, String> beside = {};

  @override
  List<PackInfo> get packs => [for (final i in items) i.info];

  bool has(String id) => items.any((i) => i.info.id == id);

  Future<void> load() async {
    final index = await _json('index.json');
    items = [for (final i in (index?['items'] as List? ?? const [])) ShelfItem.fromJson(i as Json)];
    final s = await _json('settings.json');
    if (s != null) {
      theme = ThemeMode.values.asNameMap()[s['theme']] ?? theme;
      textSize = (s['textSize'] as num?)?.toDouble() ?? textSize;
      places = {...?(s['places'] as Json?)?.cast()};
      beside = {...?(s['beside'] as Json?)?.cast()};
    }
    notifyListeners();
  }

  Future<Json?> _json(String name) async {
    final bytes = await _storage.read(name);
    return bytes == null ? null : jsonDecode(utf8.decode(bytes)) as Json;
  }

  Future<void> _save(String name, Json value) =>
      _storage.write(name, utf8.encode(jsonEncode(value)));

  Future<void> _saveIndex() => _save('index.json', {
    'items': [for (final i in items) i.toJson()],
  });

  Future<void> saveSettings({bool quiet = false}) {
    if (!quiet) notifyListeners();
    return _save('settings.json', {
      'theme': theme.name,
      'textSize': textSize,
      'places': places,
      'beside': beside,
    });
  }

  @override
  Future<Pack> open(String id) => _open[id] ??= () async {
    try {
      final bytes = has(id) ? await _storage.read('$id.folio') : null;
      if (bytes == null) throw UserError('The text "$id" is not installed');
      return Pack.open(bytes);
    } catch (_) {
      _open.remove(id)?.ignore();
      rethrow;
    }
  }();

  /// Downloads a text of the catalogue. Does nothing if that is under way.
  Future<Map<String, int>> install(CatalogueEntry entry) async {
    final id = entry.info().id;
    if (downloads.containsKey(id)) return const {};
    downloads[id] = 0;
    notifyListeners();
    try {
      final built = await _download(id, (bytes) {
        final before = downloads[id] ?? 0;
        downloads[id] = bytes;
        if (bytes ~/ 500000 != before ~/ 500000) notifyListeners();
      });
      await add(built.bytes);
      return built.warnings;
    } finally {
      downloads.remove(id);
      notifyListeners();
    }
  }

  Future<void> add(Uint8List bytes) async {
    final pack = Pack.open(bytes);
    final id = pack.info.id;
    await _storage.write('$id.folio', bytes);
    _open[id] = Future.value(pack);
    items = [
      for (final i in items)
        if (i.info.id != id) i,
      ShelfItem.of(pack),
    ];
    await _saveIndex();
    notifyListeners();
  }

  Future<void> remove(String id) async {
    items = [
      for (final i in items)
        if (i.info.id != id) i,
    ];
    _open.remove(id)?.ignore();
    beside.removeWhere((a, b) => a == id || b == id);
    await _saveIndex();
    await _storage.delete('$id.folio');
    notifyListeners();
  }
}

/// Makes the shelf available to all pages.
class ShelfScope extends InheritedNotifier<Shelf> {
  const ShelfScope({super.key, required Shelf shelf, required super.child})
    : super(notifier: shelf);

  static Shelf of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShelfScope>()!.notifier!;
}

/// What went wrong, in words for the reader.
String explain(Object error) => switch (error) {
  UserError(:final message) => message,
  FormatException(:final message) => message,
  _ => '$error',
};
