import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';

/// The packs a user has. The app, the command line and the web each provide
/// their own storage behind this interface.
abstract interface class Library {
  List<PackInfo> get packs;
  Future<Pack> open(String id);
}

/// A library that can also take in packs.
abstract interface class WritableLibrary implements Library {
  /// Stores a pack in place of the one with the same id.
  Future<void> store(Uint8List bytes);
}

/// A library that persists local named [SearchScope]s and local query history
/// (CAT-07). Kept separate from reading workspaces and never synced remotely.
abstract interface class SearchScopeLibrary implements Library {
  SearchScopeStore get searchScopes;
  Future<void> saveSearchScopes();
}

/// A library of packs already in memory.
class MemoryLibrary implements WritableLibrary, SearchScopeLibrary {
  MemoryLibrary(Iterable<Pack> packs, {SearchScopeStore? searchScopes})
    : _packs = {for (final p in packs) p.info.id: p},
      searchScopes = searchScopes ?? SearchScopeStore();

  final Map<String, Pack> _packs;

  @override
  final SearchScopeStore searchScopes;

  @override
  Future<void> saveSearchScopes() async {}

  @override
  List<PackInfo> get packs => [for (final p in _packs.values) p.info];

  @override
  Future<void> store(Uint8List bytes) async {
    final pack = Pack.open(bytes);
    _packs[pack.info.id] = pack;
  }

  @override
  Future<Pack> open(String id) async => _packs[id] ?? (throw UserError('No text "$id"'));
}

/// A library that can open a pack for a one-off scan (such as searching all
/// texts) without evicting or retaining packs in its cache.
abstract interface class TransientLibrary implements Library {
  Future<Pack> openTransient(String id);
}

/// Opens [id] without adding it to the cache when [library] supports it.
Future<Pack> openOnce(Library library, String id) =>
    library is TransientLibrary ? library.openTransient(id) : library.open(id);

/// A least-recently-used cache bounded by total byte size. Always keeps the
/// most recently inserted entry even if it alone exceeds [maxBytes].
class PackCache<V> {
  PackCache({this.maxBytes = 128 * 1024 * 1024});

  final int maxBytes;
  final _entries = <String, (V value, int bytes)>{};
  var _total = 0;

  int get length => _entries.length;
  int get totalBytes => _total;
  bool containsKey(String id) => _entries.containsKey(id);

  V? get(String id) {
    final entry = _entries.remove(id);
    if (entry == null) return null;
    _entries[id] = entry;
    return entry.$1;
  }

  void put(String id, V value, int bytes) {
    remove(id);
    _entries[id] = (value, bytes);
    _total += bytes;
    while (_entries.length > 1 && _total > maxBytes) {
      final oldest = _entries.keys.first;
      final evicted = _entries.remove(oldest)!;
      _total -= evicted.$2;
    }
  }

  V? remove(String id) {
    final entry = _entries.remove(id);
    if (entry == null) return null;
    _total -= entry.$2;
    return entry.$1;
  }
}

/// A mistake in the request, worded for the person who made it.
class UserError implements Exception {
  UserError(this.message);

  final String message;

  @override
  String toString() => message;
}
