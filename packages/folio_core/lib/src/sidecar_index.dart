import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'methods_appendix.dart';
import 'pack.dart';
import 'similar.dart';
import 'text_reuse.dart';

// ---------------------------------------------------------------------------
// Shared binary framing helpers (magic + u32 json header + binary payload)
// ---------------------------------------------------------------------------

const _cidxMagic = 'CIDX1\n\n';
const _ridxMagic = 'RIDX1\n\n';
const _annMagic = 'ANN1\n\n\n';

Uint8List _frameSidecar(String magic, Map<String, Object?> header, Uint8List payload) {
  assert(magic.length == 7);
  final headerBytes = utf8.encode(jsonEncode(header));
  final total = 7 + 4 + headerBytes.length + payload.length;
  final out = Uint8List(total);
  for (var i = 0; i < 7; i++) {
    out[i] = magic.codeUnitAt(i);
  }
  ByteData.sublistView(out, 7, 11).setUint32(0, headerBytes.length, Endian.little);
  out.setRange(11, 11 + headerBytes.length, headerBytes);
  out.setRange(11 + headerBytes.length, total, payload);
  return out;
}

(Map<String, Object?> header, Uint8List payload) _unframeSidecar(
  Uint8List bytes,
  String expectedMagic,
  String label,
) {
  if (bytes.length < 11) throw FormatException('Truncated $label sidecar');
  final magic = latin1.decode(Uint8List.sublistView(bytes, 0, 7));
  if (magic != expectedMagic) throw FormatException('Invalid $label sidecar magic "$magic"');
  final headerLen = ByteData.sublistView(bytes, 7, 11).getUint32(0, Endian.little);
  if (11 + headerLen > bytes.length) throw FormatException('Corrupt $label header length');
  final decoded = jsonDecode(utf8.decode(Uint8List.sublistView(bytes, 11, 11 + headerLen)));
  if (decoded is! Map<String, Object?>) throw FormatException('Corrupt $label header JSON');
  return (decoded, Uint8List.sublistView(bytes, 11 + headerLen));
}

void _writeVarint(BytesBuilder out, int value) {
  var v = value < 0 ? 0 : value;
  while (v >= 0x80) {
    out.addByte((v & 0x7f) | 0x80);
    v >>= 7;
  }
  out.addByte(v);
}

int _readVarint(Uint8List bytes, List<int> cursor) {
  var result = 0;
  var shift = 0;
  var pos = cursor[0];
  while (pos < bytes.length) {
    final b = bytes[pos++];
    result |= (b & 0x7f) << shift;
    if ((b & 0x80) == 0) {
      cursor[0] = pos;
      return result;
    }
    shift += 7;
  }
  cursor[0] = pos;
  return result;
}

// ---------------------------------------------------------------------------
// 1. CorpusSidecarIndex (.folio-cidx): Multi-pack inverted postings + UD feat.*
// ---------------------------------------------------------------------------

/// Metadata tracked per pack inside a [CorpusSidecarIndex].
class SidecarPackMeta {
  const SidecarPackMeta({
    required this.id,
    required this.sha256,
    required this.language,
    required this.tokenCount,
    required this.passageCount,
  });

  final String id;
  final String sha256;
  final String language;
  final int tokenCount;
  final int passageCount;

  Map<String, Object?> toJson() => {
    'id': id,
    'sha256': sha256,
    'language': language,
    'tokens': tokenCount,
    'passages': passageCount,
  };

  factory SidecarPackMeta.fromJson(Map<String, Object?> j) => SidecarPackMeta(
    id: (j['id'] as String?) ?? '',
    sha256: (j['sha256'] as String?) ?? '',
    language: (j['language'] as String?) ?? 'und',
    tokenCount: (j['tokens'] as int?) ?? 0,
    passageCount: (j['passages'] as int?) ?? 0,
  );
}

/// Statistics describing how an incremental sidecar update was performed.
class SidecarUpdateStats {
  const SidecarUpdateStats({
    required this.totalPacks,
    required this.reusedPacks,
    required this.indexedPacks,
    required this.removedPacks,
  });

  final int totalPacks;
  final int reusedPacks;
  final int indexedPacks;
  final int removedPacks;

  Map<String, Object?> toJson() => {
    'total_packs': totalPacks,
    'reused_packs': reusedPacks,
    'indexed_packs': indexedPacks,
    'removed_packs': removedPacks,
  };
}

/// One posting hit inside [CorpusSidecarIndex].
typedef CorpusPosting = ({String packId, int token});

/// Persistent multi-pack inverted posting index (`.folio-cidx`) indexing
/// `lemma`, `word`, `pos`, `relation`, and decomposed Universal Dependencies
/// morphological features (`feat.Case`, `feat.Voice`, `feat.Tense`, etc.) with
/// per-pack SHA-256 freshness tracking for incremental updates (DH-40).
class CorpusSidecarIndex {
  CorpusSidecarIndex._(this.packs, this._perPackPostings);

  /// Indexed packs ordered by pack ID.
  final List<SidecarPackMeta> packs;

  /// Per-pack inverted postings: `packId -> column -> value -> sorted token positions`.
  final Map<String, Map<String, Map<String, List<int>>>> _perPackPostings;

  /// Convenience map of `packId -> sha256`.
  Map<String, String> get packDigests => {for (final p in packs) p.id: p.sha256};

  /// All distinct indexed columns across the corpus (e.g. `lemma`, `pos`, `feat.Voice`).
  List<String> get columns {
    final cols = <String>{};
    for (final byCol in _perPackPostings.values) {
      cols.addAll(byCol.keys);
    }
    return cols.toList()..sort();
  }

  /// Total distinct `(column, value)` postings entries across all packs.
  int get postingEntryCount {
    var total = 0;
    for (final byCol in _perPackPostings.values) {
      for (final byVal in byCol.values) {
        total += byVal.length;
      }
    }
    return total;
  }

  /// Total indexed tokens across all packs in this sidecar.
  int get totalTokens => packs.fold<int>(0, (s, p) => s + p.tokenCount);

  /// Builds or incrementally updates a [CorpusSidecarIndex] over [targetPacks].
  ///
  /// When [existing] is supplied, any pack whose `sha256Hex(pack.bytes)` matches
  /// [existing] is reused without re-scanning its token layers.
  static ({CorpusSidecarIndex index, SidecarUpdateStats stats}) update(
    List<Pack> targetPacks, {
    CorpusSidecarIndex? existing,
    void Function(int done, int total, String packId)? onProgress,
  }) {
    final existingById = existing == null
        ? const <String, SidecarPackMeta>{}
        : {for (final p in existing.packs) p.id: p};
    final targetIds = {for (final p in targetPacks) p.info.id};
    final removed = existingById.keys.where((id) => !targetIds.contains(id)).length;

    final metas = <SidecarPackMeta>[];
    final postings = <String, Map<String, Map<String, List<int>>>>{};
    var reused = 0;
    var indexed = 0;

    final sortedPacks = [...targetPacks]..sort((a, b) => a.info.id.compareTo(b.info.id));
    for (var i = 0; i < sortedPacks.length; i++) {
      final pack = sortedPacks[i];
      final id = pack.info.id;
      final digest = sha256Hex(pack.bytes);
      final prev = existingById[id];
      if (prev != null &&
          prev.sha256 == digest &&
          existing != null &&
          existing._perPackPostings.containsKey(id)) {
        metas.add(prev);
        postings[id] = existing._perPackPostings[id]!;
        reused++;
      } else {
        metas.add(
          SidecarPackMeta(
            id: id,
            sha256: digest,
            language: pack.info.language,
            tokenCount: pack.tokenCount,
            passageCount: pack.passageCount,
          ),
        );
        postings[id] = _indexOnePack(pack);
        indexed++;
      }
      onProgress?.call(i + 1, sortedPacks.length, id);
    }

    return (
      index: CorpusSidecarIndex._(metas, postings),
      stats: SidecarUpdateStats(
        totalPacks: metas.length,
        reusedPacks: reused,
        indexedPacks: indexed,
        removedPacks: removed,
      ),
    );
  }

  static Map<String, Map<String, List<int>>> _indexOnePack(Pack pack) {
    final cols = <String, Map<String, List<int>>>{};
    void add(String col, String val, int pos) {
      if (val.isEmpty || val == '_') return;
      final byVal = cols.putIfAbsent(col, () => {});
      (byVal[val] ??= []).add(pos);
    }

    final n = pack.tokenCount;
    final wordLayer = pack.layer('word') ?? pack.layer('form') ?? pack.layer('text');
    final lemmaLayer = pack.layer('lemma~') ?? pack.layer('lemma');
    final posLayer = pack.layer('pos');
    final relLayer = pack.layer('relation');
    final morphLayer = pack.layer('morph');

    for (var t = 0; t < n; t++) {
      if (wordLayer != null) {
        final v = wordLayer.value(t).trim().toLowerCase();
        if (v.isNotEmpty) add('word', v, t);
      }
      if (lemmaLayer != null) {
        final v = lemmaLayer.value(t).trim().toLowerCase();
        if (v.isNotEmpty) add('lemma', v, t);
      }
      if (posLayer != null) {
        final v = posLayer.value(t).trim();
        if (v.isNotEmpty) add('pos', v, t);
      }
      if (relLayer != null) {
        final v = relLayer.value(t).trim();
        if (v.isNotEmpty) add('relation', v, t);
      }
      if (morphLayer != null) {
        final raw = morphLayer.value(t).trim();
        if (raw.isNotEmpty && raw != '_') {
          for (final pair in raw.split('|')) {
            final eq = pair.indexOf('=');
            if (eq <= 0 || eq >= pair.length - 1) continue;
            final key = pair.substring(0, eq).trim();
            final vals = pair.substring(eq + 1).trim();
            if (key.isEmpty || vals.isEmpty) continue;
            for (final v in vals.split(',')) {
              final clean = v.trim();
              if (clean.isNotEmpty) add('feat.$key', clean, t);
            }
          }
        }
      }
    }
    return cols;
  }

  /// Looks up every token position matching `[column] == [value]` across all
  /// indexed packs (or restricted to [packIds]).
  List<CorpusPosting> lookup(String column, String value, {Set<String>? packIds}) {
    final normCol = column.trim();
    final normVal = (normCol == 'word' || normCol == 'lemma')
        ? value.trim().toLowerCase()
        : value.trim();
    final out = <CorpusPosting>[];
    for (final p in packs) {
      if (packIds != null && !packIds.contains(p.id)) continue;
      final hits = _perPackPostings[p.id]?[normCol]?[normVal];
      if (hits == null) continue;
      for (final tok in hits) {
        out.add((packId: p.id, token: tok));
      }
    }
    return out;
  }

  /// Intersects postings for multiple `(column, value)` constraints on the same
  /// token position across all indexed packs (e.g. `pos=VERB` & `feat.Voice=Pass`).
  List<CorpusPosting> query(
    List<({String column, String value})> constraints, {
    Set<String>? packIds,
    int? limit,
  }) {
    if (constraints.isEmpty) return const [];
    final out = <CorpusPosting>[];
    for (final p in packs) {
      if (packIds != null && !packIds.contains(p.id)) continue;
      final byCol = _perPackPostings[p.id];
      if (byCol == null) continue;
      final lists = <List<int>>[];
      var missing = false;
      for (final c in constraints) {
        final col = c.column.trim();
        final val = (col == 'word' || col == 'lemma')
            ? c.value.trim().toLowerCase()
            : c.value.trim();
        final hits = byCol[col]?[val];
        if (hits == null || hits.isEmpty) {
          missing = true;
          break;
        }
        lists.add(hits);
      }
      if (missing) continue;
      // Sort shortest posting list first for fast multi-way merge intersection.
      lists.sort((a, b) => a.length.compareTo(b.length));
      var current = lists.first;
      for (var k = 1; k < lists.length && current.isNotEmpty; k++) {
        current = _intersectSorted(current, lists[k]);
      }
      for (final tok in current) {
        out.add((packId: p.id, token: tok));
        if (limit != null && out.length >= limit) return out;
      }
    }
    return out;
  }

  /// Parses a compact conjunction expression such as `pos=VERB & feat.Voice=Pass`
  /// or `lemma=creo & feat.Tense=Past` and executes [query].
  List<CorpusPosting> parseAndQuery(String expr, {Set<String>? packIds, int? limit}) {
    final constraints = <({String column, String value})>[];
    for (final part in expr.split('&')) {
      final clean = part.trim();
      if (clean.isEmpty) continue;
      final eq = clean.indexOf('=');
      if (eq <= 0 || eq >= clean.length - 1) {
        throw FormatException('Expected column=value constraint, got "$clean"');
      }
      final col = clean.substring(0, eq).trim();
      var val = clean.substring(eq + 1).trim();
      if ((val.startsWith('"') && val.endsWith('"')) ||
          (val.startsWith("'") && val.endsWith("'"))) {
        val = val.substring(1, val.length - 1);
      }
      constraints.add((column: col, value: val));
    }
    return query(constraints, packIds: packIds, limit: limit);
  }

  static List<int> _intersectSorted(List<int> a, List<int> b) {
    final out = <int>[];
    var i = 0, j = 0;
    while (i < a.length && j < b.length) {
      final va = a[i], vb = b[j];
      if (va == vb) {
        out.add(va);
        i++;
        j++;
      } else if (va < vb) {
        i++;
      } else {
        j++;
      }
    }
    return out;
  }

  /// Serializes this sidecar index to compact delta-varint `.folio-cidx` bytes.
  Uint8List toBytes() {
    final payload = BytesBuilder(copy: false);
    final packHeaders = <Map<String, Object?>>[];

    for (final meta in packs) {
      final byCol = _perPackPostings[meta.id] ?? const <String, Map<String, List<int>>>{};
      final colNames = byCol.keys.toList()..sort();
      final colDescriptors = <Map<String, Object?>>[];
      for (final col in colNames) {
        final byVal = byCol[col]!;
        final vals = byVal.keys.toList()..sort();
        final startOffset = payload.length;
        _writeVarint(payload, vals.length);
        for (final val in vals) {
          final vBytes = utf8.encode(val);
          _writeVarint(payload, vBytes.length);
          payload.add(vBytes);
          final positions = byVal[val]!;
          _writeVarint(payload, positions.length);
          var prev = 0;
          for (final pos in positions) {
            _writeVarint(payload, pos - prev);
            prev = pos;
          }
        }
        colDescriptors.add({'name': col, 'offset': startOffset, 'terms': vals.length});
      }
      packHeaders.add({...meta.toJson(), 'columns': colDescriptors});
    }

    return _frameSidecar(_cidxMagic, {'version': 1, 'packs': packHeaders}, payload.takeBytes());
  }

  /// Deserializes a `.folio-cidx` binary buffer.
  factory CorpusSidecarIndex.open(Uint8List bytes) {
    final (header, payload) = _unframeSidecar(bytes, _cidxMagic, 'CIDX');
    final rawPacks = (header['packs'] as List<Object?>?) ?? const [];
    final metas = <SidecarPackMeta>[];
    final postings = <String, Map<String, Map<String, List<int>>>>{};

    for (final item in rawPacks) {
      if (item is! Map<String, Object?>) continue;
      final meta = SidecarPackMeta.fromJson(item);
      metas.add(meta);
      final byCol = <String, Map<String, List<int>>>{};
      final rawCols = (item['columns'] as List<Object?>?) ?? const [];
      for (final colItem in rawCols) {
        if (colItem is! Map<String, Object?>) continue;
        final colName = (colItem['name'] as String?) ?? '';
        final offset = (colItem['offset'] as int?) ?? 0;
        final cursor = [offset];
        final termCount = _readVarint(payload, cursor);
        final byVal = <String, List<int>>{};
        for (var t = 0; t < termCount; t++) {
          final strLen = _readVarint(payload, cursor);
          final val = utf8.decode(Uint8List.sublistView(payload, cursor[0], cursor[0] + strLen));
          cursor[0] += strLen;
          final posCount = _readVarint(payload, cursor);
          final positions = List<int>.filled(posCount, 0);
          var prev = 0;
          for (var p = 0; p < posCount; p++) {
            prev += _readVarint(payload, cursor);
            positions[p] = prev;
          }
          byVal[val] = positions;
        }
        byCol[colName] = byVal;
      }
      postings[meta.id] = byCol;
    }
    return CorpusSidecarIndex._(metas, postings);
  }

  Map<String, Object?> summaryJson() => {
    'kind': 'cidx',
    'packs': packs.length,
    'total_tokens': totalTokens,
    'columns': columns,
    'posting_entries': postingEntryCount,
    'pack_ids': [for (final p in packs) p.id],
  };
}

// ---------------------------------------------------------------------------
// 2. ReuseSidecarIndex (.folio-ridx): Persistent character & word winnowing shingles
// ---------------------------------------------------------------------------

/// Persistent multi-pack winnowing shingle sidecar index (`.folio-ridx`) for
/// Passim / Text-PAIR text-reuse seeding with SHA-256 incremental updates (DH-40).
class ReuseSidecarIndex {
  ReuseSidecarIndex._(
    this.feature,
    this.shingleSize,
    this.charShingleSize,
    this.winnowWindow,
    this.maxShingleFreq,
    this.packs,
    this._packFingerprints,
  );

  final ReuseFeature feature;
  final int shingleSize;
  final int charShingleSize;
  final int winnowWindow;
  final int maxShingleFreq;
  final List<SidecarPackMeta> packs;

  /// Per-pack winnowed fingerprints encoded as interleaved `[hash0, pos0, hash1, pos1, ...]`.
  final Map<String, Int32List> _packFingerprints;

  Map<String, String> get packDigests => {for (final p in packs) p.id: p.sha256};

  int get totalFingerprints =>
      _packFingerprints.values.fold<int>(0, (s, list) => s + (list.length ~/ 2));

  /// Builds or incrementally updates a [ReuseSidecarIndex] over [targetPacks].
  static ({ReuseSidecarIndex index, SidecarUpdateStats stats}) update(
    List<Pack> targetPacks, {
    ReuseSidecarIndex? existing,
    ReuseRecipe recipe = const ReuseRecipe(),
    void Function(int done, int total, String packId)? onProgress,
  }) {
    final sameConfig =
        existing != null &&
        existing.feature == recipe.feature &&
        existing.shingleSize == recipe.shingleSize &&
        existing.charShingleSize == recipe.charShingleSize &&
        existing.winnowWindow == recipe.winnowWindow;

    final existingById = sameConfig
        ? {for (final p in existing.packs) p.id: p}
        : const <String, SidecarPackMeta>{};
    final targetIds = {for (final p in targetPacks) p.info.id};
    final removed = existingById.keys.where((id) => !targetIds.contains(id)).length;

    final metas = <SidecarPackMeta>[];
    final fps = <String, Int32List>{};
    var reused = 0;
    var indexed = 0;

    final sortedPacks = [...targetPacks]..sort((a, b) => a.info.id.compareTo(b.info.id));
    for (var i = 0; i < sortedPacks.length; i++) {
      final pack = sortedPacks[i];
      final id = pack.info.id;
      final digest = sha256Hex(pack.bytes);
      final prev = existingById[id];
      if (sameConfig &&
          prev != null &&
          prev.sha256 == digest &&
          existing._packFingerprints.containsKey(id)) {
        metas.add(prev);
        fps[id] = existing._packFingerprints[id]!;
        reused++;
      } else {
        metas.add(
          SidecarPackMeta(
            id: id,
            sha256: digest,
            language: pack.info.language,
            tokenCount: pack.tokenCount,
            passageCount: pack.passageCount,
          ),
        );
        fps[id] = _winnowPack(pack, recipe);
        indexed++;
      }
      onProgress?.call(i + 1, sortedPacks.length, id);
    }

    return (
      index: ReuseSidecarIndex._(
        recipe.feature,
        recipe.shingleSize,
        recipe.charShingleSize,
        recipe.winnowWindow,
        recipe.maxShingleFreq,
        metas,
        fps,
      ),
      stats: SidecarUpdateStats(
        totalPacks: metas.length,
        reusedPacks: reused,
        indexedPacks: indexed,
        removedPacks: removed,
      ),
    );
  }

  /// Returns candidate `(sourcePackId, sourcePos, targetPos)` seed pairs for
  /// [targetPackId] using the persisted shingle fingerprints (filtering boilerplate
  /// shingles whose corpus frequency exceeds [maxShingleFreq]).
  List<({String sourcePackId, int sourcePos, int targetPos})> candidateSeeds(
    String targetPackId, {
    bool excludeSelf = true,
  }) {
    final targetFp = _packFingerprints[targetPackId];
    if (targetFp == null || targetFp.isEmpty) return const [];

    // Build transient postings over persisted fingerprints.
    final postings = <int, List<({String packId, int pos})>>{};
    for (final entry in _packFingerprints.entries) {
      if (excludeSelf && entry.key == targetPackId) continue;
      final list = entry.value;
      for (var i = 0; i + 1 < list.length; i += 2) {
        (postings[list[i]] ??= []).add((packId: entry.key, pos: list[i + 1]));
      }
    }
    postings.removeWhere((_, hits) => hits.length > maxShingleFreq);

    final out = <({String sourcePackId, int sourcePos, int targetPos})>[];
    for (var i = 0; i + 1 < targetFp.length; i += 2) {
      final hash = targetFp[i];
      final tPos = targetFp[i + 1];
      final hits = postings[hash];
      if (hits == null) continue;
      for (final h in hits) {
        out.add((sourcePackId: h.packId, sourcePos: h.pos, targetPos: tPos));
      }
    }
    return out;
  }

  static Int32List _winnowPack(Pack pack, ReuseRecipe recipe) {
    final lang = pack.info.language;
    final hasLemma = pack.layerNames.contains('lemma~');
    final hasDomain = pack.layerNames.contains('domain~');
    final layer = switch (recipe.feature) {
      ReuseFeature.surface => pack.layer('text')!,
      ReuseFeature.spelling || ReuseFeature.char => pack.layer('word') ?? pack.layer('form')!,
      ReuseFeature.lemma => pack.layer('lemma~') ?? pack.layer('form')!,
      ReuseFeature.domain =>
        hasDomain
            ? pack.layer('domain~')!
            : (hasLemma ? pack.layer('lemma~')! : pack.layer('form')!),
      ReuseFeature.auto =>
        hasLemma ? pack.layer('lemma~')! : (pack.layer('word') ?? pack.layer('form')!),
    };
    final useSpelling =
        recipe.feature == ReuseFeature.spelling ||
        recipe.feature == ReuseFeature.char ||
        (recipe.feature == ReuseFeature.auto && !hasLemma);
    final tokens = [
      for (var t = 0; t < pack.tokenCount; t++)
        () {
          final v = layer.value(t);
          return v.isEmpty ? '' : (useSpelling ? spellingKey(v, lang) : v);
        }(),
    ];

    final raw = recipe.feature == ReuseFeature.char
        ? _winnowChar(tokens, recipe.charShingleSize, recipe.winnowWindow)
        : _winnowTokens(tokens, recipe.shingleSize, recipe.winnowWindow);
    final out = Int32List(raw.length * 2);
    for (var i = 0; i < raw.length; i++) {
      out[i * 2] = raw[i].hash;
      out[i * 2 + 1] = raw[i].pos;
    }
    return out;
  }

  static List<({int hash, int pos})> _winnowTokens(List<String> tokens, int k, int w) {
    if (tokens.length < k || k <= 0) return const [];
    final hashes = List<int>.filled(tokens.length - k + 1, -1);
    for (var i = 0; i <= tokens.length - k; i++) {
      var h = 0x811c9dc5;
      var empty = false;
      for (var j = 0; j < k; j++) {
        final s = tokens[i + j];
        if (s.isEmpty) {
          empty = true;
          break;
        }
        for (var c = 0; c < s.length; c++) {
          h ^= s.codeUnitAt(c);
          h = (h * 0x01000193) & 0x7fffffff;
        }
        h ^= 0x1f;
        h = (h * 0x01000193) & 0x7fffffff;
      }
      hashes[i] = empty ? -1 : h;
    }
    return _winnow(hashes, w);
  }

  static List<({int hash, int pos})> _winnowChar(List<String> tokens, int k, int w) {
    if (tokens.isEmpty || k <= 1) return const [];
    final chars = <int>[];
    final charToTok = <int>[];
    for (var t = 0; t < tokens.length; t++) {
      final s = tokens[t];
      if (s.isEmpty) continue;
      if (chars.isNotEmpty) {
        chars.add(0x20);
        charToTok.add(t);
      }
      for (var c = 0; c < s.length; c++) {
        chars.add(s.codeUnitAt(c));
        charToTok.add(t);
      }
    }
    if (chars.length < k) return const [];
    final hashes = List<int>.filled(chars.length - k + 1, -1);
    for (var i = 0; i <= chars.length - k; i++) {
      var h = 0x811c9dc5;
      var nonSpace = 0;
      for (var j = 0; j < k; j++) {
        final cu = chars[i + j];
        if (cu != 0x20) nonSpace++;
        h ^= cu;
        h = (h * 0x01000193) & 0x7fffffff;
      }
      hashes[i] = nonSpace >= 3 ? h : -1;
    }
    final picked = _winnow(hashes, math.max(2, w));
    final out = <({int hash, int pos})>[];
    int? lastH, lastT;
    for (final p in picked) {
      final tok = charToTok[p.pos];
      if (p.hash == lastH && tok == lastT) continue;
      out.add((hash: p.hash, pos: tok));
      lastH = p.hash;
      lastT = tok;
    }
    return out;
  }

  static List<({int hash, int pos})> _winnow(List<int> hashes, int w) {
    final win = math.max(1, w);
    if (win == 1 || hashes.length <= win) {
      return [
        for (var i = 0; i < hashes.length; i++)
          if (hashes[i] >= 0) (hash: hashes[i], pos: i),
      ];
    }
    final out = <({int hash, int pos})>[];
    var last = -1;
    for (var start = 0; start <= hashes.length - win; start++) {
      var minIdx = -1;
      var minHash = 0x7fffffff;
      for (var j = start; j < start + win; j++) {
        final h = hashes[j];
        if (h >= 0 && h <= minHash) {
          minHash = h;
          minIdx = j;
        }
      }
      if (minIdx >= 0 && minIdx != last) {
        out.add((hash: minHash, pos: minIdx));
        last = minIdx;
      }
    }
    return out;
  }

  /// Serializes this sidecar index to `.folio-ridx` bytes.
  Uint8List toBytes() {
    final payload = BytesBuilder(copy: false);
    final packHeaders = <Map<String, Object?>>[];
    for (final meta in packs) {
      final fp = _packFingerprints[meta.id] ?? Int32List(0);
      final offset = payload.length;
      final raw = ByteData(fp.length * 4);
      for (var i = 0; i < fp.length; i++) {
        raw.setInt32(i * 4, fp[i], Endian.little);
      }
      payload.add(raw.buffer.asUint8List());
      packHeaders.add({...meta.toJson(), 'offset': offset, 'count': fp.length ~/ 2});
    }
    return _frameSidecar(_ridxMagic, {
      'version': 1,
      'feature': feature.name,
      'shingle_size': shingleSize,
      'char_shingle_size': charShingleSize,
      'winnow_window': winnowWindow,
      'max_shingle_freq': maxShingleFreq,
      'packs': packHeaders,
    }, payload.takeBytes());
  }

  /// Deserializes a `.folio-ridx` binary buffer.
  factory ReuseSidecarIndex.open(Uint8List bytes) {
    final (header, payload) = _unframeSidecar(bytes, _ridxMagic, 'RIDX');
    final feature = ReuseFeature.values.firstWhere(
      (f) => f.name == header['feature'],
      orElse: () => ReuseFeature.auto,
    );
    final shingleSize = (header['shingle_size'] as int?) ?? 3;
    final charShingleSize = (header['char_shingle_size'] as int?) ?? 5;
    final winnowWindow = (header['winnow_window'] as int?) ?? 2;
    final maxShingleFreq = (header['max_shingle_freq'] as int?) ?? 120;
    final rawPacks = (header['packs'] as List<Object?>?) ?? const [];
    final metas = <SidecarPackMeta>[];
    final fps = <String, Int32List>{};
    for (final item in rawPacks) {
      if (item is! Map<String, Object?>) continue;
      final meta = SidecarPackMeta.fromJson(item);
      metas.add(meta);
      final offset = (item['offset'] as int?) ?? 0;
      final count = (item['count'] as int?) ?? 0;
      final arr = Int32List(count * 2);
      final bd = ByteData.sublistView(payload, offset, offset + count * 8);
      for (var i = 0; i < count * 2; i++) {
        arr[i] = bd.getInt32(i * 4, Endian.little);
      }
      fps[meta.id] = arr;
    }
    return ReuseSidecarIndex._(
      feature,
      shingleSize,
      charShingleSize,
      winnowWindow,
      maxShingleFreq,
      metas,
      fps,
    );
  }

  Map<String, Object?> summaryJson() => {
    'kind': 'ridx',
    'feature': feature.name,
    'packs': packs.length,
    'fingerprints': totalFingerprints,
    'pack_ids': [for (final p in packs) p.id],
  };
}

// ---------------------------------------------------------------------------
// 3. AnnSidecarIndex (.folio-ann): Pure-Dart HNSW Vector Index
// ---------------------------------------------------------------------------

/// Metadata for one embedded passage vector inside [AnnSidecarIndex].
typedef AnnNodeMeta = ({String packId, int passage, int start, int end});

/// One nearest-neighbor hit returned by [AnnSidecarIndex.search].
typedef AnnSearchHit = ({String packId, int passage, int start, int end, double cosine});

/// Pure-Dart Hierarchical Navigable Small World (**HNSW**) approximate
/// nearest-neighbor vector sidecar index (`.folio-ann`) for sub-quadratic
/// cross-lingual paraphrase and semantic search across multi-pack corpora (DH-40).
class AnnSidecarIndex {
  AnnSidecarIndex._(
    this.dims,
    this.m,
    this.efConstruction,
    this.packDigests,
    this.nodes,
    this._vectors,
    this._levels,
    this._entryPoint,
    this._maxLevel,
  );

  final int dims;
  final int m;
  final int efConstruction;
  final Map<String, String> packDigests;
  final List<AnnNodeMeta> nodes;

  /// Contiguous unit-normalized vectors: node `i` occupies `[i*dims .. (i+1)*dims)`.
  final Float32List _vectors;

  /// `_levels[level][nodeId]` -> neighbor node IDs at that HNSW layer.
  final List<List<List<int>>> _levels;
  final int _entryPoint;
  final int _maxLevel;

  int get vectorCount => nodes.length;
  int get layerCount => _levels.length;

  /// Builds or incrementally reuses an [AnnSidecarIndex] from per-pack
  /// `(sha256, pieces)` vector bundles. If [existing] has identical pack digests
  /// and parameters, returns [existing] immediately (`reusedPacks == totalPacks`).
  static ({AnnSidecarIndex index, SidecarUpdateStats stats}) build(
    Map<String, ({String sha256, List<EmbeddedPiece> pieces})> packVectors, {
    AnnSidecarIndex? existing,
    int m = 12,
    int efConstruction = 48,
    int seed = 42,
  }) {
    final sortedIds = packVectors.keys.toList()..sort();
    final newDigests = {for (final id in sortedIds) id: packVectors[id]!.sha256};

    if (existing != null &&
        existing.m == m &&
        existing.efConstruction == efConstruction &&
        existing.packDigests.length == newDigests.length &&
        newDigests.entries.every((e) => existing.packDigests[e.key] == e.value)) {
      return (
        index: existing,
        stats: SidecarUpdateStats(
          totalPacks: sortedIds.length,
          reusedPacks: sortedIds.length,
          indexedPacks: 0,
          removedPacks: 0,
        ),
      );
    }

    final nodes = <AnnNodeMeta>[];
    final rawVecs = <Float32List>[];
    var dims = 0;
    for (final id in sortedIds) {
      for (final p in packVectors[id]!.pieces) {
        if (p.vector.isEmpty) continue;
        if (dims == 0) dims = p.vector.length;
        if (p.vector.length != dims) continue;
        nodes.add((packId: id, passage: p.passage, start: p.start, end: p.end));
        rawVecs.add(_normalize(p.vector));
      }
    }

    final n = nodes.length;
    final flat = Float32List(n * dims);
    for (var i = 0; i < n; i++) {
      flat.setRange(i * dims, (i + 1) * dims, rawVecs[i]);
    }

    if (n == 0 || dims == 0) {
      return (
        index: AnnSidecarIndex._(
          dims,
          m,
          efConstruction,
          newDigests,
          const [],
          flat,
          const [],
          -1,
          -1,
        ),
        stats: SidecarUpdateStats(
          totalPacks: sortedIds.length,
          reusedPacks: 0,
          indexedPacks: sortedIds.length,
          removedPacks: existing == null
              ? 0
              : existing.packDigests.keys.where((k) => !newDigests.containsKey(k)).length,
        ),
      );
    }

    // Build deterministic HNSW multi-layer navigable graph.
    final rng = math.Random(seed);
    final mL = 1.0 / math.log(math.max(2, m));
    final nodeLevels = List<int>.filled(n, 0);
    var maxLevel = 0;
    for (var i = 0; i < n; i++) {
      final u = math.max(1e-9, rng.nextDouble());
      final lvl = (-math.log(u) * mL).floor().clamp(0, 6);
      nodeLevels[i] = lvl;
      if (lvl > maxLevel) maxLevel = lvl;
    }

    final levels = List.generate(maxLevel + 1, (_) => List.generate(n, (_) => <int>[]));
    var entryPoint = 0;
    var curMaxLevel = nodeLevels[0];

    double sim(int a, int b) {
      final oa = a * dims, ob = b * dims;
      var dot = 0.0;
      for (var d = 0; d < dims; d++) {
        dot += flat[oa + d] * flat[ob + d];
      }
      return dot;
    }

    int greedyDescent(int qIdx, int ep, int layer) {
      var curr = ep;
      var currSim = sim(qIdx, curr);
      var improved = true;
      while (improved) {
        improved = false;
        for (final nbr in levels[layer][curr]) {
          final s = sim(qIdx, nbr);
          if (s > currSim) {
            curr = nbr;
            currSim = s;
            improved = true;
          }
        }
      }
      return curr;
    }

    List<({int id, double score})> searchLayer(int qIdx, int ep, int ef, int layer) {
      final visited = <int>{ep};
      final candidates = <({int id, double score})>[(id: ep, score: sim(qIdx, ep))];
      final results = <({int id, double score})>[candidates.first];

      while (candidates.isNotEmpty) {
        candidates.sort((a, b) => b.score.compareTo(a.score));
        final best = candidates.removeAt(0);
        results.sort((a, b) => b.score.compareTo(a.score));
        if (results.length >= ef && best.score < results[ef - 1].score) break;

        for (final nbr in levels[layer][best.id]) {
          if (!visited.add(nbr)) continue;
          final s = sim(qIdx, nbr);
          if (results.length < ef || s > results.last.score) {
            final item = (id: nbr, score: s);
            candidates.add(item);
            results.add(item);
            if (results.length > ef) {
              results.sort((a, b) => b.score.compareTo(a.score));
              results.removeRange(ef, results.length);
            }
          }
        }
      }
      results.sort((a, b) => b.score.compareTo(a.score));
      return results;
    }

    for (var i = 1; i < n; i++) {
      final lvl = nodeLevels[i];
      var ep = entryPoint;
      for (var l = curMaxLevel; l > lvl; l--) {
        ep = greedyDescent(i, ep, l);
      }
      final top = math.min(lvl, curMaxLevel);
      for (var l = top; l >= 0; l--) {
        final found = searchLayer(i, ep, efConstruction, l);
        final maxLinks = l == 0 ? m * 2 : m;
        final chosen = found.take(maxLinks).map((e) => e.id).toList();
        levels[l][i] = chosen;
        for (final nbr in chosen) {
          final nbrList = levels[l][nbr];
          if (!nbrList.contains(i)) {
            nbrList.add(i);
            if (nbrList.length > maxLinks) {
              nbrList.sort((a, b) => sim(nbr, b).compareTo(sim(nbr, a)));
              nbrList.removeRange(maxLinks, nbrList.length);
            }
          }
        }
        if (found.isNotEmpty) ep = found.first.id;
      }
      if (lvl > curMaxLevel) {
        entryPoint = i;
        curMaxLevel = lvl;
      }
    }

    final reusedCount = existing == null
        ? 0
        : sortedIds.where((id) => existing.packDigests[id] == newDigests[id]).length;
    final removedCount = existing == null
        ? 0
        : existing.packDigests.keys.where((k) => !newDigests.containsKey(k)).length;

    return (
      index: AnnSidecarIndex._(
        dims,
        m,
        efConstruction,
        newDigests,
        nodes,
        flat,
        levels,
        entryPoint,
        curMaxLevel,
      ),
      stats: SidecarUpdateStats(
        totalPacks: sortedIds.length,
        reusedPacks: reusedCount,
        indexedPacks: sortedIds.length - reusedCount,
        removedPacks: removedCount,
      ),
    );
  }

  /// Queries the top-[k] approximate nearest neighbors to [queryVector] using
  /// multi-layer HNSW descent + beam search (`efSearch`).
  List<AnnSearchHit> search(
    Float32List queryVector, {
    int k = 10,
    int efSearch = 48,
    String? excludePackId,
    double minCosine = -1.0,
  }) {
    if (nodes.isEmpty || dims == 0 || _entryPoint < 0 || queryVector.length != dims) {
      return const [];
    }
    final q = _normalize(queryVector);
    double simQ(int idx) {
      final off = idx * dims;
      var dot = 0.0;
      for (var d = 0; d < dims; d++) {
        dot += q[d] * _vectors[off + d];
      }
      return dot;
    }

    var ep = _entryPoint;
    var epSim = simQ(ep);
    for (var l = _maxLevel; l > 0; l--) {
      var improved = true;
      while (improved) {
        improved = false;
        for (final nbr in _levels[l][ep]) {
          final s = simQ(nbr);
          if (s > epSim) {
            ep = nbr;
            epSim = s;
            improved = true;
          }
        }
      }
    }

    final ef = math.max(efSearch, k * 2);
    final visited = <int>{ep};
    final candidates = <({int id, double score})>[(id: ep, score: epSim)];
    final results = <({int id, double score})>[candidates.first];

    while (candidates.isNotEmpty) {
      candidates.sort((a, b) => b.score.compareTo(a.score));
      final best = candidates.removeAt(0);
      results.sort((a, b) => b.score.compareTo(a.score));
      if (results.length >= ef && best.score < results[ef - 1].score) break;

      for (final nbr in _levels[0][best.id]) {
        if (!visited.add(nbr)) continue;
        final s = simQ(nbr);
        if (results.length < ef || s > results.last.score) {
          final item = (id: nbr, score: s);
          candidates.add(item);
          results.add(item);
          if (results.length > ef) {
            results.sort((a, b) => b.score.compareTo(a.score));
            results.removeRange(ef, results.length);
          }
        }
      }
    }

    results.sort((a, b) => b.score.compareTo(a.score));
    final out = <AnnSearchHit>[];
    for (final r in results) {
      if (r.score < minCosine) break;
      final meta = nodes[r.id];
      if (excludePackId != null && meta.packId == excludePackId) continue;
      out.add((
        packId: meta.packId,
        passage: meta.passage,
        start: meta.start,
        end: meta.end,
        cosine: r.score,
      ));
      if (out.length >= k) break;
    }
    return out;
  }

  /// Runs fast HNSW paraphrase retrieval across all indexed [packs] without
  /// $O(N^2)$ all-pairs vector comparison.
  List<ReuseMatch> paraphraseMatches(
    Map<String, Pack> packsById, {
    double minCosine = 0.72,
    int kPerNode = 6,
    int limit = 100,
    bool unattributedOnly = false,
  }) {
    if (nodes.isEmpty || dims == 0) return const [];
    final attrByPack = {for (final e in packsById.entries) e.key: explicitCitationRanges(e.value)};
    final seen = <String>{};
    final out = <ReuseMatch>[];

    for (var i = 0; i < nodes.length; i++) {
      final srcMeta = nodes[i];
      final srcPack = packsById[srcMeta.packId];
      if (srcPack == null) continue;
      final vec = Float32List.sublistView(_vectors, i * dims, (i + 1) * dims);
      final hits = search(vec, k: kPerNode, excludePackId: srcMeta.packId, minCosine: minCosine);
      for (final h in hits) {
        final tgtPack = packsById[h.packId];
        if (tgtPack == null) continue;
        // Canonicalize undirected pair order.
        final aKey = '${srcMeta.packId}:${srcMeta.start}-${srcMeta.end}';
        final bKey = '${h.packId}:${h.start}-${h.end}';
        final pairKey = aKey.compareTo(bKey) <= 0 ? '$aKey|$bKey' : '$bKey|$aKey';
        if (!seen.add(pairKey)) continue;

        final attributed = isSpanAttributed(h.start, h.end, attrByPack[h.packId] ?? const []);
        if (unattributedOnly && attributed) continue;

        out.add(
          ReuseMatch(
            sourceId: srcMeta.packId,
            targetId: h.packId,
            sourceStart: srcMeta.start,
            sourceEnd: srcMeta.end,
            targetStart: h.start,
            targetEnd: h.end,
            sourceRef: srcPack.refs[srcMeta.passage],
            targetRef: tgtPack.refs[h.passage],
            sourceText: _span(srcPack, srcMeta.start, srcMeta.end),
            targetText: _span(tgtPack, h.start, h.end),
            score: h.cosine * 10.0,
            identity: h.cosine.clamp(0.0, 1.0),
            tier: 'paraphrase',
            alignedTokens: math.min(srcMeta.end - srcMeta.start, h.end - h.start),
            significance: h.cosine * 10.0,
            isAttributed: attributed,
          ),
        );
      }
    }
    out.sort((a, b) => b.score.compareTo(a.score));
    return out.take(limit).toList();
  }

  static String _span(Pack pack, int start, int end) {
    final text = pack.layer('text')!, after = pack.layer('after')!;
    final stop = math.min(end, pack.tokenCount);
    final buf = StringBuffer();
    for (var t = start; t < stop; t++) {
      buf.write(text.value(t));
      if (t + 1 < stop) buf.write(after.value(t).isEmpty ? ' ' : after.value(t));
    }
    return buf.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static Float32List _normalize(Float32List v) {
    var sum = 0.0;
    for (var i = 0; i < v.length; i++) {
      sum += v[i] * v[i];
    }
    final out = Float32List(v.length);
    if (sum <= 0) return out;
    final inv = 1.0 / math.sqrt(sum);
    for (var i = 0; i < v.length; i++) {
      out[i] = v[i] * inv;
    }
    return out;
  }

  /// Serializes this HNSW index to `.folio-ann` bytes.
  Uint8List toBytes() {
    final payload = BytesBuilder(copy: false);
    // 1. Float32 vectors
    final vecBytes = ByteData(_vectors.length * 4);
    for (var i = 0; i < _vectors.length; i++) {
      vecBytes.setFloat32(i * 4, _vectors[i], Endian.little);
    }
    payload.add(vecBytes.buffer.asUint8List());
    final graphOffset = payload.length;
    // 2. Varint-encoded HNSW adjacency lists per layer
    _writeVarint(payload, _levels.length);
    for (final layer in _levels) {
      for (final nbrs in layer) {
        _writeVarint(payload, nbrs.length);
        for (final id in nbrs) {
          _writeVarint(payload, id);
        }
      }
    }

    return _frameSidecar(_annMagic, {
      'version': 1,
      'dims': dims,
      'm': m,
      'ef_construction': efConstruction,
      'entry_point': _entryPoint,
      'max_level': _maxLevel,
      'graph_offset': graphOffset,
      'pack_digests': packDigests,
      'nodes': [
        for (final n in nodes) [n.packId, n.passage, n.start, n.end],
      ],
    }, payload.takeBytes());
  }

  /// Deserializes a `.folio-ann` binary buffer.
  factory AnnSidecarIndex.open(Uint8List bytes) {
    final (header, payload) = _unframeSidecar(bytes, _annMagic, 'ANN');
    final dims = (header['dims'] as int?) ?? 0;
    final m = (header['m'] as int?) ?? 12;
    final efConstruction = (header['ef_construction'] as int?) ?? 48;
    final entryPoint = (header['entry_point'] as int?) ?? -1;
    final maxLevel = (header['max_level'] as int?) ?? -1;
    final graphOffset = (header['graph_offset'] as int?) ?? 0;
    final rawDigests = (header['pack_digests'] as Map<Object?, Object?>?) ?? const {};
    final packDigests = {
      for (final e in rawDigests.entries)
        if (e.key is String && e.value is String) e.key! as String: e.value! as String,
    };
    final rawNodes = (header['nodes'] as List<Object?>?) ?? const [];
    final nodes = <AnnNodeMeta>[
      for (final item in rawNodes)
        if (item is List<Object?> && item.length >= 4)
          (
            packId: item[0]! as String,
            passage: item[1]! as int,
            start: item[2]! as int,
            end: item[3]! as int,
          ),
    ];

    final vecCount = nodes.length * dims;
    final vectors = Float32List(vecCount);
    if (vecCount > 0) {
      final bd = ByteData.sublistView(payload, 0, vecCount * 4);
      for (var i = 0; i < vecCount; i++) {
        vectors[i] = bd.getFloat32(i * 4, Endian.little);
      }
    }

    final cursor = [graphOffset];
    final layerCount = _readVarint(payload, cursor);
    final levels = <List<List<int>>>[];
    for (var l = 0; l < layerCount; l++) {
      final layer = <List<int>>[];
      for (var i = 0; i < nodes.length; i++) {
        final deg = _readVarint(payload, cursor);
        final nbrs = List<int>.filled(deg, 0);
        for (var k = 0; k < deg; k++) {
          nbrs[k] = _readVarint(payload, cursor);
        }
        layer.add(nbrs);
      }
      levels.add(layer);
    }

    return AnnSidecarIndex._(
      dims,
      m,
      efConstruction,
      packDigests,
      nodes,
      vectors,
      levels,
      entryPoint,
      maxLevel,
    );
  }

  Map<String, Object?> summaryJson() => {
    'kind': 'ann',
    'packs': packDigests.length,
    'vectors': vectorCount,
    'dims': dims,
    'layers': layerCount,
    'm': m,
    'pack_ids': packDigests.keys.toList()..sort(),
  };
}
