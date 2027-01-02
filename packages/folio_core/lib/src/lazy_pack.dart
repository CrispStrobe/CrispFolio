import 'dart:convert';
import 'dart:typed_data';

import 'pack.dart';

const _folioMagic = 'FOLIO1\n\n';

int _align4(int n) => (n + 3) & ~3;

/// Async byte-range reader backing lazy section paging (e.g. Web OPFS,
/// IndexedDB chunk stores, HTTP Range, or random-access files).
typedef ByteRangeReader = Future<Uint8List> Function(int offset, int length);

/// On-demand, section-level lazy reader for `FOLIO1` packs (`GRAPH-03`).
///
/// Reads only the 12-byte prefix + JSON header on open, then fetches and caches
/// individual 4-byte-aligned sections up to [maxCacheBytes] without copying
/// untouched layers or graph sections into memory.
class LazyPackReader {
  LazyPackReader._(
    this._sections,
    this._readRange, {
    required this.info,
    required this.tokenCount,
    required this.layerNames,
    required this.baseOffset,
    required this.maxCacheBytes,
  });

  /// Opens a `FOLIO1` pack by reading only its prefix and JSON header.
  static Future<LazyPackReader> open(
    ByteRangeReader readRange, {
    int maxCacheBytes = 32 * 1024 * 1024,
  }) async {
    final prefix = await readRange(0, 12);
    if (prefix.length < 12 || latin1.decode(Uint8List.sublistView(prefix, 0, 8)) != _folioMagic) {
      throw const FormatException('Not a CrispFolio pack');
    }
    final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.little);
    final headerBytes = await readRange(12, headerLen);
    if (headerBytes.length < headerLen) {
      throw const FormatException('Truncated pack header');
    }
    final header = jsonDecode(utf8.decode(headerBytes));
    if (header is! Map<String, Object?>) {
      throw const FormatException('Not a CrispFolio pack');
    }
    final infoJson = header['info'];
    final tokens = header['tokens'];
    final layersRaw = header['layers'];
    final table = header['sections'];
    if (infoJson is! Map<String, Object?> ||
        tokens is! int ||
        tokens < 0 ||
        layersRaw is! List<Object?> ||
        table is! Map<String, Object?>) {
      throw const FormatException('Invalid pack header');
    }
    final sections = <String, (int, int)>{};
    for (final e in table.entries) {
      final raw = e.value;
      if (raw is! List<Object?> || raw.length != 2 || raw[0] is! int || raw[1] is! int) {
        throw const FormatException('Invalid pack section table');
      }
      sections[e.key] = (raw[0]! as int, raw[1]! as int);
    }
    return LazyPackReader._(
      Map.unmodifiable(sections),
      readRange,
      info: PackInfo.fromJson(infoJson),
      tokenCount: tokens,
      layerNames: List.unmodifiable(layersRaw.cast<String>()),
      baseOffset: _align4(12 + headerLen),
      maxCacheBytes: maxCacheBytes,
    );
  }

  final PackInfo info;
  final int tokenCount;
  final List<String> layerNames;
  final int baseOffset;
  final Map<String, (int offset, int size)> _sections;
  final ByteRangeReader _readRange;
  final int maxCacheBytes;

  final _cache = <String, Uint8List>{};
  int _cachedBytes = 0;

  List<String> get sectionNames => List.unmodifiable(_sections.keys);
  bool hasSection(String name) => _sections.containsKey(name);
  bool get hasGraph => _sections.containsKey('graph.meta');
  int get cachedBytes => _cachedBytes;
  int get cachedSectionCount => _cache.length;

  /// Byte length of section [name], or null if absent.
  int? sectionSize(String name) => _sections[name]?.$2;

  /// Loads section [name] on demand (and caches it within [maxCacheBytes]).
  Future<Uint8List?> readSection(String name) async {
    final existing = _cache.remove(name);
    if (existing != null) {
      _cache[name] = existing;
      return existing;
    }
    final entry = _sections[name];
    if (entry == null) return null;
    final (relOffset, size) = entry;
    final raw = await _readRange(baseOffset + relOffset, size);
    if (raw.length < size) throw FormatException('Truncated section "$name"');
    final aligned = raw.offsetInBytes % 4 == 0 ? raw : Uint8List.fromList(raw);
    _cache[name] = aligned;
    _cachedBytes += aligned.length;
    while (_cache.length > 1 && _cachedBytes > maxCacheBytes) {
      final oldest = _cache.keys.first;
      final evicted = _cache.remove(oldest)!;
      _cachedBytes -= evicted.length;
    }
    return aligned;
  }

  /// Reads only `graph.meta` JSON without touching any data arrays.
  Future<Map<String, Object?>?> readGraphMeta() async {
    final bytes = await readSection('graph.meta');
    if (bytes == null) return null;
    return (jsonDecode(utf8.decode(bytes)) as Map<String, Object?>);
  }

  /// Drops all cached sections to release memory.
  void clearCache() {
    _cache.clear();
    _cachedBytes = 0;
  }
}
