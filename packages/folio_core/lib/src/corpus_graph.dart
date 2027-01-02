import 'dart:convert';
import 'dart:typed_data';

import 'fold.dart';
import 'pack.dart';

/// Magic header for stand-off CrispFolio feature overlay packs (`.folio-layer`).
const _overlayMagic = 'FOLIOL1\n\n';

/// Bit flag in `graph.spans` high word marking a discontinuous slot set.
const _discontinuousFlag = 0x80000000;
const _endMask = 0x7FFFFFFF;

/// Sentinel for missing integer feature values in `Int32List` columns.
const int missingIntFeature = -2147483648;

int _align4(int n) => (n + 3) & ~3;

/// Metadata describing a single node, token, or edge feature in a [CorpusGraph].
class GraphFeatureMeta {
  const GraphFeatureMeta({
    required this.name,
    required this.valueType,
    this.isEdge = false,
    this.hasEdgeValues = false,
    this.isTokenLayer = false,
    this.description = '',
    this.source = '',
    this.domainStart = 0,
    this.domainLength = 0,
  });

  final String name;

  /// `'str'` or `'int'` (for edge features without values: `'none'`).
  final String valueType;
  final bool isEdge;
  final bool hasEdgeValues;
  final bool isTokenLayer;
  final String description;
  final String source;
  final int domainStart;
  final int domainLength;

  Map<String, Object?> toJson() => {
    'name': name,
    'valueType': valueType,
    'isEdge': isEdge,
    if (isEdge) 'hasEdgeValues': hasEdgeValues,
    'isTokenLayer': isTokenLayer,
    if (description.isNotEmpty) 'description': description,
    if (source.isNotEmpty) 'source': source,
    'domainStart': domainStart,
    'domainLength': domainLength,
  };
}

/// A directed edge between two nodes in a [CorpusGraph], with an optional label.
typedef GraphEdge = ({int from, int to, String? value});

/// Decoded zero-copy string table stored as `.o` (`Uint32List`) + `.s` UTF-8.
class _GraphStrings {
  _GraphStrings(this._offsets, this._data);

  final Uint32List _offsets;
  final Uint8List _data;
  List<String?>? _cache;

  int get length => _offsets.length - 1;

  String operator [](int i) {
    final c = _cache ??= List<String?>.filled(length, null);
    return c[i] ??= _decode(i);
  }

  String _decode(int i) {
    final start = _offsets[i], end = _offsets[i + 1];
    if (start == end) return '';
    for (var j = start; j < end; j++) {
      if (_data[j] >= 0x80) {
        return utf8.decode(Uint8List.sublistView(_data, start, end));
      }
    }
    return String.fromCharCodes(_data, start, end);
  }

  int find(String value) {
    var lo = 0, hi = length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      final cmp = this[mid].compareTo(value);
      if (cmp < 0) {
        lo = mid + 1;
      } else if (cmp > 0) {
        hi = mid;
      } else {
        return mid;
      }
    }
    return -1;
  }
}

class _EncodedNodeFeature {
  _EncodedNodeFeature({
    required this.meta,
    required this.domainStart,
    required this.domainLength,
    this.terms,
    this.col,
    this.intCol,
    this.counts,
    this.postOffsets,
    this.postData,
  });

  final GraphFeatureMeta meta;
  final int domainStart;
  final int domainLength;
  final _GraphStrings? terms;
  final List<int>? col;
  final Int32List? intCol;
  final Uint32List? counts;
  final Uint32List? postOffsets;
  final Uint8List? postData;

  bool get isInt => intCol != null;

  String? valueAt(int node) {
    final idx = node - domainStart;
    if (idx < 0 || idx >= domainLength) return null;
    if (intCol case final ic?) {
      final v = ic[idx];
      return v == missingIntFeature ? null : '$v';
    }
    final t = terms![col![idx]];
    return t.isEmpty ? null : t;
  }

  int? intAt(int node) {
    final idx = node - domainStart;
    if (idx < 0 || idx >= domainLength) return null;
    if (intCol case final ic?) {
      final v = ic[idx];
      return v == missingIntFeature ? null : v;
    }
    final t = terms![col![idx]];
    return t.isEmpty ? null : int.tryParse(t);
  }

  List<int> nodesWith(String value) {
    if (intCol case final ic?) {
      final target = int.tryParse(value);
      if (target == null || target == missingIntFeature) return const [];
      return [
        for (var i = 0; i < domainLength; i++)
          if (ic[i] == target) domainStart + i,
      ];
    }
    final t = terms!;
    final tid = t.find(value);
    if (tid < 0) return const [];
    if (postData != null && postOffsets != null) {
      return _decodeVarintPositions(
        postData!,
        postOffsets![tid],
        postOffsets![tid + 1],
        domainStart,
      );
    }
    final c = col!;
    return [
      for (var i = 0; i < domainLength; i++)
        if (c[i] == tid) domainStart + i,
    ];
  }

  Map<String, int> valueCounts({int? minNode, int? maxNode}) {
    final restricted =
        minNode != null &&
        maxNode != null &&
        (minNode > domainStart || maxNode < domainStart + domainLength);
    if (!restricted && !isInt && counts != null && terms != null) {
      final out = <String, int>{};
      for (var i = 0; i < terms!.length; i++) {
        final v = terms![i];
        if (v.isEmpty) continue;
        final cnt = counts![i];
        if (cnt > 0) out[v] = cnt;
      }
      return out;
    }
    final start = minNode == null ? domainStart : (minNode < domainStart ? domainStart : minNode);
    final end = maxNode == null
        ? domainStart + domainLength
        : (maxNode > domainStart + domainLength ? domainStart + domainLength : maxNode);
    final out = <String, int>{};
    for (var n = start; n < end; n++) {
      final v = valueAt(n);
      if (v != null && v.isNotEmpty) {
        out[v] = (out[v] ?? 0) + 1;
      }
    }
    return out;
  }
}

class _EncodedEdgeFeature {
  _EncodedEdgeFeature({
    required this.meta,
    required this.fwdOffsets,
    required this.fwdTargets,
    required this.revOffsets,
    required this.revSources,
    this.values,
    this.fwdValIds,
    this.revValIds,
  });

  final GraphFeatureMeta meta;
  final Uint32List fwdOffsets;
  final Uint32List fwdTargets;
  final Uint32List revOffsets;
  final Uint32List revSources;
  final _GraphStrings? values;
  final List<int>? fwdValIds;
  final List<int>? revValIds;

  List<GraphEdge> outOf(int node) {
    if (node < 0 || node + 1 >= fwdOffsets.length) return const [];
    final s = fwdOffsets[node], e = fwdOffsets[node + 1];
    if (s == e) return const [];
    return [
      for (var i = s; i < e; i++)
        (
          from: node,
          to: fwdTargets[i],
          value: values == null ? null : _nonEmpty(values![fwdValIds![i]]),
        ),
    ];
  }

  List<GraphEdge> into(int node) {
    if (node < 0 || node + 1 >= revOffsets.length) return const [];
    final s = revOffsets[node], e = revOffsets[node + 1];
    if (s == e) return const [];
    return [
      for (var i = s; i < e; i++)
        (
          from: revSources[i],
          to: node,
          value: values == null ? null : _nonEmpty(values![revValIds![i]]),
        ),
    ];
  }

  static String? _nonEmpty(String s) => s.isEmpty ? null : s;
}

List<int> _decodeVarintPositions(Uint8List data, int start, int end, int offsetBase) {
  final out = <int>[];
  var acc = 0;
  for (var i = start; i < end;) {
    var shift = 0;
    var b = data[i++];
    var delta = b & 0x7F;
    while (b >= 0x80) {
      if (i >= end || shift >= 28) throw const FormatException('Truncated graph postings');
      b = data[i++];
      delta |= (b & 0x7F) << (shift += 7);
    }
    acc += delta;
    out.add(offsetBase + acc);
  }
  return out;
}

/// A stand-off feature overlay pack (`.folio-layer`, magic `FOLIOL1\n\n`) that
/// attaches additional node types, node features, and edge features onto an
/// immutable base [Pack] while preserving separate provenance and licence tiers.
class GraphOverlay {
  GraphOverlay._(
    this._section, {
    required this.info,
    required this.baseId,
    required this.baseSha256,
    required this.tokenCount,
    required this.bytes,
    required this.sectionNames,
  });

  factory GraphOverlay.open(Uint8List bytes) {
    if (Endian.host != Endian.little) throw UnsupportedError('big-endian host');
    if (bytes.length < _overlayMagic.length + 4 ||
        latin1.decode(Uint8List.sublistView(bytes, 0, _overlayMagic.length)) != _overlayMagic) {
      throw const FormatException('Not a CrispFolio overlay pack');
    }
    final data = bytes.offsetInBytes % 4 == 0 ? bytes : Uint8List.fromList(bytes);
    final length = ByteData.sublistView(data).getUint32(_overlayMagic.length, Endian.little);
    final headerStart = _overlayMagic.length + 4;
    if (headerStart + length > data.length) {
      throw const FormatException('Truncated overlay pack');
    }
    final header = jsonDecode(
      utf8.decode(Uint8List.sublistView(data, headerStart, headerStart + length)),
    );
    if (header is! Map<String, Object?>) {
      throw const FormatException('Not a CrispFolio overlay pack');
    }
    final infoJson = header['info'];
    final baseId = header['baseId'];
    final tokens = header['tokens'];
    final table = header['sections'];
    if (infoJson is! Map<String, Object?> ||
        baseId is! String ||
        tokens is! int ||
        tokens < 0 ||
        table is! Map<String, Object?>) {
      throw const FormatException('Invalid overlay metadata');
    }
    final base = _align4(headerStart + length);
    if (base > data.length) throw const FormatException('Truncated overlay pack');
    Uint8List? section(String name) {
      final raw = table[name];
      if (raw == null) return null;
      if (raw is! List<Object?> || raw.length != 2 || raw[0] is! int || raw[1] is! int) {
        throw const FormatException('Truncated overlay pack');
      }
      final off = raw[0]! as int, size = raw[1]! as int;
      if (off < 0 || size < 0 || off % 4 != 0 || size > data.length - base - off) {
        throw const FormatException('Truncated overlay pack');
      }
      return Uint8List.sublistView(data, base + off, base + off + size);
    }

    return GraphOverlay._(
      section,
      info: PackInfo.fromJson(infoJson),
      baseId: baseId,
      baseSha256: header['baseSha256'] as String?,
      tokenCount: tokens,
      bytes: data.asUnmodifiableView(),
      sectionNames: List.unmodifiable(table.keys),
    );
  }

  final PackInfo info;
  final String baseId;
  final String? baseSha256;
  final int tokenCount;
  final Uint8List bytes;
  final Uint8List? Function(String) _section;
  final List<String> sectionNames;

  Uint8List? rawSection(String name) => _section(name);
}

/// Internal backing store for one graph layer (either the base pack's native
/// `graph.*` sections, a synthesized virtual projection, or an overlay).
class _GraphStore {
  _GraphStore({
    required this.slotCount,
    required this.slotType,
    required this.nodeCount,
    required this.types,
    required this.typeRanges,
    required this.spans,
    required this.discontIdx,
    required this.discontOffsets,
    required this.discontSlots,
    required this.slotNodesOffsets,
    required this.slotNodesData,
    required this.nodeFeatures,
    required this.edgeFeatures,
    required this.config,
  });

  factory _GraphStore.fromSections(
    int slotCount,
    Uint8List? Function(String) section, {
    String sourceLabel = '',
  }) {
    final metaBytes = section('graph.meta');
    if (metaBytes == null) throw const FormatException('Missing graph.meta');
    final meta = jsonDecode(utf8.decode(metaBytes)) as Map<String, Object?>;
    final slotType = meta['slotType'] as String? ?? 'word';
    final nodeCount = meta['nodeCount'] as int? ?? slotCount;
    final types = (meta['types'] as List<Object?>).cast<String>();
    final rawRanges = (meta['typeRanges'] as List<Object?>).cast<List<Object?>>();
    final typeRanges = <String, (int, int)>{
      for (var i = 0; i < types.length; i++)
        types[i]: (rawRanges[i][0]! as int, rawRanges[i][1]! as int),
    };

    Uint32List words(String name) {
      final b = section(name);
      if (b == null) return Uint32List(0);
      if (b.length % 4 != 0) throw FormatException('Misaligned section $name');
      return b.buffer.asUint32List(b.offsetInBytes, b.length ~/ 4);
    }

    _GraphStrings strings(String prefix) {
      final o = words('$prefix.o');
      final s = section('$prefix.s') ?? Uint8List(0);
      return _GraphStrings(o, s);
    }

    final spans = words('graph.spans');
    final discontIdx = words('graph.discont.idx');
    final discontOffsets = words('graph.discont.o');
    final discontSlots = words('graph.discont.s');
    final slotNodesOffsets = words('graph.slot_nodes.o');
    final slotNodesData = words('graph.slot_nodes.d');

    final nodeFeatures = <String, _EncodedNodeFeature>{};
    final rawNf = (meta['nodeFeatures'] as Map<String, Object?>?) ?? const {};
    for (final MapEntry(:key, :value) in rawNf.entries) {
      final fm = value! as Map<String, Object?>;
      final valueType = fm['valueType'] as String? ?? 'str';
      final desc = fm['description'] as String? ?? '';
      final domainStart = fm['domainStart'] as int? ?? 0;
      final domainLength = fm['domainLength'] as int? ?? nodeCount;
      final fMeta = GraphFeatureMeta(
        name: key,
        valueType: valueType,
        description: desc,
        source: sourceLabel,
        domainStart: domainStart,
        domainLength: domainLength,
      );
      if (valueType == 'int') {
        final raw = section('graph.nf.$key.i') ?? Uint8List(0);
        if (raw.length % 4 != 0) throw FormatException('Misaligned int feature $key');
        final ic = raw.buffer.asInt32List(raw.offsetInBytes, raw.length ~/ 4);
        nodeFeatures[key] = _EncodedNodeFeature(
          meta: fMeta,
          domainStart: domainStart,
          domainLength: domainLength,
          intCol: ic,
        );
      } else {
        final terms = strings('graph.nf.$key');
        final colBytes = section('graph.nf.$key.c') ?? Uint8List(0);
        final wide = terms.length > 0x10000;
        final List<int> col = wide
            ? colBytes.buffer.asUint32List(colBytes.offsetInBytes, domainLength)
            : colBytes.buffer.asUint16List(colBytes.offsetInBytes, domainLength);
        final counts = section('graph.nf.$key.n') != null ? words('graph.nf.$key.n') : null;
        final postOffsets = section('graph.nf.$key.p') != null ? words('graph.nf.$key.p') : null;
        final postData = section('graph.nf.$key.d');
        nodeFeatures[key] = _EncodedNodeFeature(
          meta: fMeta,
          domainStart: domainStart,
          domainLength: domainLength,
          terms: terms,
          col: col,
          counts: counts,
          postOffsets: postOffsets,
          postData: postData,
        );
      }
    }

    final edgeFeatures = <String, _EncodedEdgeFeature>{};
    final rawEf = (meta['edgeFeatures'] as Map<String, Object?>?) ?? const {};
    for (final MapEntry(:key, :value) in rawEf.entries) {
      final fm = value! as Map<String, Object?>;
      final hasValues = fm['hasValues'] as bool? ?? false;
      final desc = fm['description'] as String? ?? '';
      final fMeta = GraphFeatureMeta(
        name: key,
        valueType: hasValues ? 'str' : 'none',
        isEdge: true,
        hasEdgeValues: hasValues,
        description: desc,
        source: sourceLabel,
        domainStart: 0,
        domainLength: nodeCount,
      );
      final fo = words('graph.ef.$key.fo');
      final fd = words('graph.ef.$key.fd');
      final ro = words('graph.ef.$key.ro');
      final rd = words('graph.ef.$key.rd');
      _GraphStrings? vals;
      List<int>? fv, rv;
      if (hasValues) {
        vals = strings('graph.ef.$key.v');
        final wide = vals.length > 0x10000;
        final fvb = section('graph.ef.$key.fv') ?? Uint8List(0);
        final rvb = section('graph.ef.$key.rv') ?? Uint8List(0);
        fv = wide
            ? fvb.buffer.asUint32List(fvb.offsetInBytes, fd.length)
            : fvb.buffer.asUint16List(fvb.offsetInBytes, fd.length);
        rv = wide
            ? rvb.buffer.asUint32List(rvb.offsetInBytes, rd.length)
            : rvb.buffer.asUint16List(rvb.offsetInBytes, rd.length);
      }
      edgeFeatures[key] = _EncodedEdgeFeature(
        meta: fMeta,
        fwdOffsets: fo,
        fwdTargets: fd,
        revOffsets: ro,
        revSources: rd,
        values: vals,
        fwdValIds: fv,
        revValIds: rv,
      );
    }

    final rawConfig = (meta['config'] as Map<String, Object?>?) ?? const {};
    final config = {for (final e in rawConfig.entries) e.key: '${e.value}'};

    return _GraphStore(
      slotCount: slotCount,
      slotType: slotType,
      nodeCount: nodeCount,
      types: List.unmodifiable(types),
      typeRanges: Map.unmodifiable(typeRanges),
      spans: spans,
      discontIdx: discontIdx,
      discontOffsets: discontOffsets,
      discontSlots: discontSlots,
      slotNodesOffsets: slotNodesOffsets,
      slotNodesData: slotNodesData,
      nodeFeatures: nodeFeatures,
      edgeFeatures: edgeFeatures,
      config: Map.unmodifiable(config),
    );
  }

  final int slotCount;
  final String slotType;
  final int nodeCount;
  final List<String> types;
  final Map<String, (int, int)> typeRanges;
  final Uint32List spans;
  final Uint32List discontIdx;
  final Uint32List discontOffsets;
  final Uint32List discontSlots;
  final Uint32List slotNodesOffsets;
  final Uint32List slotNodesData;
  final Map<String, _EncodedNodeFeature> nodeFeatures;
  final Map<String, _EncodedEdgeFeature> edgeFeatures;
  final Map<String, String> config;
}

/// Stand-off annotated corpus graph view over a [Pack] (and any optional
/// [GraphOverlay] modules).
///
/// Follows Text-Fabric's graph model:
/// - Slots are tokens `0 .. slotCount - 1` (type [slotType], e.g. `'word'`).
/// - Higher-level structural, linguistic, layout, and apparatus units are
///   numbered non-slot nodes `slotCount .. nodeCount - 1`, grouped contiguously
///   by `otype` and mapped to contiguous or discontinuous slot sets (`oslots`).
/// - Features attach to slots (reusing `FOLIO1` token layers) and non-slot
///   nodes; directed optional-valued edges connect any pair of nodes.
/// - Legacy packs without native `graph.*` sections are seamlessly projected
///   so passages, annotations, token layers, and `wordLayers` (`head`, `refers`,
///   `subject`, `frame`) are all queryable through the same API.
class CorpusGraph {
  CorpusGraph._(this.pack, this._store, this._overlays);

  static final _cache = Expando<CorpusGraph>();

  /// Opens (and caches) the [CorpusGraph] for [pack].
  ///
  /// When [overlays] are supplied, merges their nodes, node features, and edge
  /// features on top of [pack] without mutating [pack.bytes].
  factory CorpusGraph.of(Pack pack, {List<GraphOverlay> overlays = const []}) {
    if (overlays.isEmpty) {
      return _cache[pack] ??= CorpusGraph._(pack, _loadOrSynthesize(pack), const []);
    }
    return CorpusGraph._withOverlays(pack, overlays);
  }

  factory CorpusGraph._withOverlays(Pack pack, List<GraphOverlay> overlays) {
    for (final o in overlays) {
      if (o.tokenCount != pack.tokenCount) {
        throw FormatException(
          'Overlay "${o.info.id}" token count (${o.tokenCount}) does not match '
          'base pack "${pack.info.id}" (${pack.tokenCount})',
        );
      }
    }
    final base = CorpusGraph.of(pack);
    final overlayStores = [
      for (final overlay in overlays)
        _GraphStore.fromSections(pack.tokenCount, overlay.rawSection, sourceLabel: overlay.info.id),
    ];
    final mergedConfig = <String, String>{
      ...base.config,
      for (final oStore in overlayStores) ...oStore.config,
    };
    final builder = CorpusGraphBuilder(
      slotCount: base.slotCount,
      slotType: base.slotType,
      config: mergedConfig,
    );
    // Copy existing base non-slot nodes and features.
    final baseNodeMap = <int, int>{for (var s = 0; s < base.slotCount; s++) s: s};
    for (final type in base.nodeTypes) {
      if (type == base.slotType) continue;
      for (final n in base.nodesOfType(type)) {
        baseNodeMap[n] = builder.addNode(type, base.slotsOf(n));
      }
    }
    for (final fn in base._store.nodeFeatures.keys) {
      final f = base._store.nodeFeatures[fn]!;
      for (var n = f.domainStart; n < f.domainStart + f.domainLength; n++) {
        final mapped = baseNodeMap[n];
        if (mapped == null) continue;
        if (f.isInt) {
          final iv = f.intAt(n);
          if (iv != null) {
            builder.setIntNodeFeature(fn, mapped, iv, description: f.meta.description);
          }
        } else {
          final sv = f.valueAt(n);
          if (sv != null) {
            builder.setNodeFeature(fn, mapped, sv, description: f.meta.description);
          }
        }
      }
    }
    for (final en in base._store.edgeFeatures.keys) {
      final ef = base._store.edgeFeatures[en]!;
      for (var n = 0; n < base.nodeCount; n++) {
        final from = baseNodeMap[n];
        if (from == null) continue;
        for (final edge in ef.outOf(n)) {
          final to = baseNodeMap[edge.to];
          if (to != null) {
            builder.addEdge(en, from, to, value: edge.value, description: ef.meta.description);
          }
        }
      }
    }
    // Layer each overlay on top.
    for (final oStore in overlayStores) {
      final oMap = <int, int>{for (var s = 0; s < pack.tokenCount; s++) s: s};
      for (final type in oStore.types) {
        if (type == oStore.slotType) continue;
        final (start, end) = oStore.typeRanges[type]!;
        for (var n = start; n < end; n++) {
          oMap[n] = builder.addNode(type, _slotsFromStore(oStore, n));
        }
      }
      for (final MapEntry(key: fn, value: f) in oStore.nodeFeatures.entries) {
        for (var n = f.domainStart; n < f.domainStart + f.domainLength; n++) {
          final mapped = oMap[n];
          if (mapped == null) continue;
          if (f.isInt) {
            final iv = f.intAt(n);
            if (iv != null) {
              builder.setIntNodeFeature(fn, mapped, iv, description: f.meta.description);
            }
          } else {
            final sv = f.valueAt(n);
            if (sv != null) {
              builder.setNodeFeature(fn, mapped, sv, description: f.meta.description);
            }
          }
        }
      }
      for (final MapEntry(key: en, value: ef) in oStore.edgeFeatures.entries) {
        for (var n = 0; n < oStore.nodeCount; n++) {
          final from = oMap[n];
          if (from == null) continue;
          for (final edge in ef.outOf(n)) {
            final to = oMap[edge.to];
            if (to != null) {
              builder.addEdge(en, from, to, value: edge.value, description: ef.meta.description);
            }
          }
        }
      }
    }
    final mergedSections = builder.buildSections();
    final mergedStore = _GraphStore.fromSections(
      pack.tokenCount,
      (name) => mergedSections[name],
      sourceLabel: pack.info.id,
    );
    return CorpusGraph._(pack, mergedStore, List.unmodifiable([for (final o in overlays) o.info]));
  }

  static _GraphStore _loadOrSynthesize(Pack pack) {
    if (pack.hasGraph) {
      return _GraphStore.fromSections(pack.tokenCount, pack.rawSection, sourceLabel: pack.info.id);
    }
    return _synthesizeFromPack(pack);
  }

  /// Projects a legacy `FOLIO1` pack without `graph.*` sections into a full
  /// [CorpusGraph] exposing passages, dotted section hierarchies, annotations,
  /// and `wordLayers` (`head`/`relation`, `refers`, `subject`, `frame`).
  static _GraphStore _synthesizeFromPack(Pack pack) {
    final builder = CorpusGraphBuilder(
      slotCount: pack.tokenCount,
      slotType: 'word',
      config: {
        'sectionTypes': 'section,passage',
        'sectionFeatures': 'ref,ref',
        'synthetic': 'true',
      },
    );

    // 1. Passage nodes & top-level section groupings from dotted refs.
    final sectionRanges = <String, (int start, int end)>{};
    for (var p = 0; p < pack.passageCount; p++) {
      final s = pack.start(p), e = pack.end(p);
      if (e <= s) continue;
      final ref = pack.refs[p];
      final node = builder.addContiguousNode('passage', s, e);
      builder.setNodeFeature('ref', node, ref, description: 'Canonical passage reference');
      final dot = ref.indexOf('.');
      if (dot > 0) {
        final top = ref.substring(0, dot);
        final prev = sectionRanges[top];
        sectionRanges[top] = prev == null
            ? (s, e)
            : (s < prev.$1 ? s : prev.$1, e > prev.$2 ? e : prev.$2);
      }
    }
    for (final MapEntry(key: sec, value: (s, e)) in sectionRanges.entries) {
      if (e > s) {
        final node = builder.addContiguousNode('section', s, e);
        builder.setNodeFeature('ref', node, sec, description: 'Top-level section reference');
      }
    }

    // 2. Span annotations as typed nodes (preserving overlapping ranges).
    for (final ann in pack.annotations) {
      final s = ann.start.clamp(0, pack.tokenCount);
      final e = (ann.end <= ann.start ? ann.start + 1 : ann.end).clamp(0, pack.tokenCount);
      if (e <= s) continue;
      final nodeType = ann.type == 'word' ? 'ann_word' : ann.type;
      final node = builder.addContiguousNode(nodeType, s, e);
      for (final MapEntry(:key, :value) in ann.data.entries) {
        if (value.isNotEmpty) {
          builder.setNodeFeature(key, node, value);
        }
      }
    }

    // 3. Token-pointer `wordLayers` (`head`, `refers`, `subject`, `frame`) as directed edges.
    final relLayer = pack.layer('relation');
    for (final edgeName in wordLayers) {
      final layer = pack.layer(edgeName);
      if (layer == null) continue;
      for (var t = 0; t < pack.tokenCount; t++) {
        final raw = layer.value(t);
        if (raw.isEmpty) continue;
        final rel = edgeName == 'head' ? relLayer?.value(t) : null;
        for (final part in raw.split(' ')) {
          final target = int.tryParse(part);
          if (target != null && target >= 0 && target < pack.tokenCount) {
            builder.addEdge(
              edgeName,
              t,
              target,
              value: (rel != null && rel.isNotEmpty) ? rel : null,
              description: edgeName == 'head'
                  ? 'Syntactic dependency head'
                  : 'Token relation ($edgeName)',
            );
          }
        }
      }
    }

    final sections = builder.buildSections();
    return _GraphStore.fromSections(
      pack.tokenCount,
      (name) => sections[name],
      sourceLabel: pack.info.id,
    );
  }

  final Pack pack;
  final _GraphStore _store;
  final List<PackInfo> _overlays;

  /// Attached stand-off overlays (with their own licences and attributions).
  List<PackInfo> get overlays => _overlays;

  /// Whether this graph comes from native `FOLIO1` binary graph sections rather
  /// than a synthesized projection of a legacy pack.
  bool get isNative => pack.hasGraph;

  /// Total number of slot tokens (`0 .. slotCount - 1`).
  int get slotCount => _store.slotCount;

  /// Name of the slot node type (e.g. `'word'`).
  String get slotType => _store.slotType;

  /// Total number of nodes (slots + non-slot nodes).
  int get nodeCount => _store.nodeCount;

  /// All node types in the graph, with [slotType] first.
  List<String> get nodeTypes => _store.types;

  /// Preserved `@config` / `otext` configuration metadata.
  Map<String, String> get config => _store.config;

  /// Half-open node ID range `[start, end)` for [type], or null if unknown.
  (int start, int end)? typeRange(String type) => _store.typeRanges[type];

  /// Number of nodes of [type].
  int nodeCountOfType(String type) {
    final r = _store.typeRanges[type];
    return r == null ? 0 : r.$2 - r.$1;
  }

  /// All node IDs of [type] in ascending order.
  Iterable<int> nodesOfType(String type) sync* {
    final r = _store.typeRanges[type];
    if (r == null) return;
    for (var n = r.$1; n < r.$2; n++) {
      yield n;
    }
  }

  /// Whether [node] is a slot token (`0 <= node < slotCount`).
  bool isSlot(int node) => node >= 0 && node < slotCount;

  /// The node type (`otype`) of [node].
  String nodeType(int node) {
    if (node < 0 || node >= nodeCount) {
      throw RangeError.range(node, 0, nodeCount - 1, 'node');
    }
    if (node < slotCount) return slotType;
    for (final t in _store.types) {
      if (t == slotType) continue;
      final (s, e) = _store.typeRanges[t]!;
      if (node >= s && node < e) return t;
    }
    return slotType;
  }

  /// Inclusive first slot covered by [node].
  int firstSlot(int node) {
    if (node < slotCount) return node;
    return _store.spans[(node - slotCount) * 2];
  }

  /// Inclusive last slot covered by [node].
  int lastSlot(int node) {
    if (node < slotCount) return node;
    return (_store.spans[(node - slotCount) * 2 + 1] & _endMask) - 1;
  }

  /// Whether [node] covers a single contiguous range of slots.
  bool isContiguous(int node) {
    if (node < slotCount) return true;
    return (_store.spans[(node - slotCount) * 2 + 1] & _discontinuousFlag) == 0;
  }

  /// Whether [node] has gaps (non-contiguous slot set).
  bool isDiscontinuous(int node) => !isContiguous(node);

  /// Ordered slot IDs belonging to [node].
  List<int> slotsOf(int node) => _slotsFromStore(_store, node);

  static List<int> _slotsFromStore(_GraphStore store, int node) {
    if (node < store.slotCount) return [node];
    final k = node - store.slotCount;
    final start = store.spans[k * 2];
    final rawEnd = store.spans[k * 2 + 1];
    if ((rawEnd & _discontinuousFlag) == 0) {
      return [for (var s = start; s < rawEnd; s++) s];
    }
    final pos = _binarySearchU32(store.discontIdx, k);
    if (pos < 0) return [for (var s = start; s < (rawEnd & _endMask); s++) s];
    final oStart = store.discontOffsets[pos], oEnd = store.discontOffsets[pos + 1];
    return Uint32List.sublistView(store.discontSlots, oStart, oEnd);
  }

  /// Number of slots belonging to [node].
  int slotCountOf(int node) {
    if (node < slotCount) return 1;
    final k = node - slotCount;
    final start = _store.spans[k * 2];
    final rawEnd = _store.spans[k * 2 + 1];
    if ((rawEnd & _discontinuousFlag) == 0) return rawEnd - start;
    final pos = _binarySearchU32(_store.discontIdx, k);
    if (pos < 0) return (rawEnd & _endMask) - start;
    return _store.discontOffsets[pos + 1] - _store.discontOffsets[pos];
  }

  /// Whether [node] contains [slot].
  bool containsSlot(int node, int slot) {
    if (node < slotCount) return node == slot;
    final k = node - slotCount;
    final start = _store.spans[k * 2];
    final rawEnd = _store.spans[k * 2 + 1];
    final end = rawEnd & _endMask;
    if (slot < start || slot >= end) return false;
    if ((rawEnd & _discontinuousFlag) == 0) return true;
    final pos = _binarySearchU32(_store.discontIdx, k);
    if (pos < 0) return true;
    final slots = Uint32List.sublistView(
      _store.discontSlots,
      _store.discontOffsets[pos],
      _store.discontOffsets[pos + 1],
    );
    return _binarySearchU32(slots, slot) >= 0;
  }

  /// Whether every slot of [inner] is contained in [outer] (`outer [[ inner`).
  bool containsNode(int outer, int inner) {
    if (outer == inner) return true;
    final oFirst = firstSlot(outer), oLast = lastSlot(outer);
    final iFirst = firstSlot(inner), iLast = lastSlot(inner);
    if (iFirst < oFirst || iLast > oLast) return false;
    if (isContiguous(outer)) return true;
    final oSlots = slotsOf(outer);
    final iSlots = slotsOf(inner);
    var oi = 0;
    for (final s in iSlots) {
      while (oi < oSlots.length && oSlots[oi] < s) {
        oi++;
      }
      if (oi >= oSlots.length || oSlots[oi] != s) return false;
    }
    return true;
  }

  /// Whether [a] and [b] share at least one slot (`a && b`).
  bool overlapsNode(int a, int b) {
    final aFirst = firstSlot(a), aLast = lastSlot(a);
    final bFirst = firstSlot(b), bLast = lastSlot(b);
    if (aLast < bFirst || bLast < aFirst) return false;
    if (isContiguous(a) && isContiguous(b)) return true;
    final aSlots = slotsOf(a), bSlots = slotsOf(b);
    var i = 0, j = 0;
    while (i < aSlots.length && j < bSlots.length) {
      if (aSlots[i] == bSlots[j]) return true;
      aSlots[i] < bSlots[j] ? i++ : j++;
    }
    return false;
  }

  /// Whether [a] and [b] occupy the exact same set of slots (`a == b`).
  bool sameSlots(int a, int b) {
    if (a == b) return true;
    if (firstSlot(a) != firstSlot(b) ||
        lastSlot(a) != lastSlot(b) ||
        slotCountOf(a) != slotCountOf(b)) {
      return false;
    }
    if (isContiguous(a) && isContiguous(b)) return true;
    final sa = slotsOf(a), sb = slotsOf(b);
    for (var i = 0; i < sa.length; i++) {
      if (sa[i] != sb[i]) return false;
    }
    return true;
  }

  /// Whether [a] and [b] overlap across boundaries without either containing the other.
  bool crossesBoundary(int a, int b) =>
      overlapsNode(a, b) && !containsNode(a, b) && !containsNode(b, a);

  /// Canonical Text-Fabric slot-order comparison: earlier [firstSlot] first,
  /// wider span first on ties, then node ID.
  int compareCanonical(int a, int b) {
    final fa = firstSlot(a), fb = firstSlot(b);
    if (fa != fb) return fa.compareTo(fb);
    final ca = slotCountOf(a), cb = slotCountOf(b);
    if (ca != cb) return cb.compareTo(ca);
    return a.compareTo(b);
  }

  /// Surface text of [node], inserting ` … ` across discontinuities.
  String textOf(int node) {
    final slots = slotsOf(node);
    if (slots.isEmpty) return '';
    final textLayer = pack.layer('text');
    final afterLayer = pack.layer('after');
    if (textLayer == null) return '';
    final buf = StringBuffer();
    for (var i = 0; i < slots.length; i++) {
      final s = slots[i];
      if (i > 0 && s != slots[i - 1] + 1) {
        buf.write(' … ');
      }
      buf.write(textLayer.value(s));
      if (i + 1 < slots.length && slots[i + 1] == s + 1 && afterLayer != null) {
        buf.write(afterLayer.value(s));
      }
    }
    return buf.toString().trim();
  }

  /// Declared Text-Fabric `otext` display formats (`@fmt:<name>=<template>`).
  /// Always includes at least `text-orig-full`.
  late final Map<String, String> textFormats = Map.unmodifiable(() {
    final out = <String, String>{};
    for (final e in config.entries) {
      if (e.key.startsWith('fmt:') && e.key.length > 4) {
        out[e.key.substring(4)] = e.value;
      }
    }
    if (out.isEmpty) out['text-orig-full'] = '{text}{after}';
    return out;
  }());

  static final _fmtPlaceholder = RegExp(r'\{([^}]+)\}');

  /// Renders [node] using a named Text-Fabric `otext` display format (Text-Fabric
  /// `T.text(node, fmt=...)` parity), inserting [gap] across discontinuities.
  ///
  /// Supports `{feat}`, fallback chains `{feat1/feat2}`, and default literals
  /// `{feat:default}` (e.g. `{g_cons_utf8}{trailer: }`). When [fmt] is null or
  /// empty, returns the immutable surface text via [textOf].
  String formatText(int node, {String? fmt, String gap = ' … '}) {
    if (fmt == null || fmt.isEmpty) {
      return gap == ' … ' ? textOf(node) : textOf(node).replaceAll(' … ', gap);
    }
    final template = textFormats[fmt];
    if (template == null) {
      throw FormatException(
        'Unknown text format "$fmt". Available: ${textFormats.keys.join(', ')}',
      );
    }
    final slots = slotsOf(node);
    if (slots.isEmpty) return '';
    final textLayer = pack.layer('text');
    final afterLayer = pack.layer('after');
    final parts = <({String? literal, List<String> names, String fallback})>[];
    var pos = 0;
    for (final m in _fmtPlaceholder.allMatches(template)) {
      if (m.start > pos) {
        parts.add((literal: template.substring(pos, m.start), names: const [], fallback: ''));
      }
      final raw = m.group(1)!;
      final colon = raw.indexOf(':');
      final namesPart = colon < 0 ? raw : raw.substring(0, colon);
      final fallback = colon < 0 ? '' : raw.substring(colon + 1);
      final names = namesPart.split('/').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
      parts.add((literal: null, names: names, fallback: fallback));
      pos = m.end;
    }
    if (pos < template.length) {
      parts.add((literal: template.substring(pos), names: const [], fallback: ''));
    }

    String resolveSlotFeature(String name, int slot) {
      if (featureValue(name, slot) case final v? when v.isNotEmpty) return v;
      if ((name == 'text' || name == 'surface') && textLayer != null) {
        return textLayer.value(slot);
      }
      if ((name == 'after' || name == 'trailer') && afterLayer != null) {
        return afterLayer.value(slot);
      }
      return '';
    }

    final runs = <String>[];
    var buf = StringBuffer();
    for (var i = 0; i < slots.length; i++) {
      final s = slots[i];
      if (i > 0 && s != slots[i - 1] + 1) {
        runs.add(buf.toString().trim());
        buf = StringBuffer();
      }
      for (final p in parts) {
        if (p.literal != null) {
          buf.write(p.literal);
          continue;
        }
        var picked = '';
        for (final name in p.names) {
          final v = resolveSlotFeature(name, s);
          if (v.isNotEmpty) {
            picked = v;
            break;
          }
        }
        buf.write(picked.isNotEmpty ? picked : p.fallback);
      }
    }
    runs.add(buf.toString().trim());
    return runs.join(gap).trim();
  }

  /// Canonical passage reference at the start of [node], if the pack has passages.
  String? passageRefOf(int node) {
    if (pack.passageCount == 0 || slotCount == 0) return null;
    final s = firstSlot(node);
    if (s < 0 || s >= pack.tokenCount) return null;
    return pack.refs[pack.passageOf(s)];
  }

  /// All nodes containing [slot] (optionally filtered to [type]).
  List<int> nodesAtSlot(int slot, {String? type}) {
    if (slot < 0 || slot >= slotCount) return const [];
    final out = <int>[];
    if (type == null || type == slotType) out.add(slot);
    if (type == slotType) return out;
    if (slot + 1 < _store.slotNodesOffsets.length) {
      final s = _store.slotNodesOffsets[slot];
      final e = _store.slotNodesOffsets[slot + 1];
      final range = type == null ? null : _store.typeRanges[type];
      for (var i = s; i < e; i++) {
        final n = _store.slotNodesData[i];
        if (range == null || (n >= range.$1 && n < range.$2)) {
          out.add(n);
        }
      }
    }
    return out;
  }

  /// Enclosing nodes containing all slots of [node] (excluding [node] itself).
  List<int> levUp(int node, {String? type}) {
    if (type == slotType) return const [];
    final f = firstSlot(node);
    final candidates = nodesAtSlot(f, type: type);
    if (candidates.isEmpty) return const [];
    final out = <int>[];
    for (final c in candidates) {
      if (c == node || isSlot(c)) continue;
      if (containsNode(c, node)) out.add(c);
    }
    out.sort(compareCanonical);
    return out;
  }

  /// Embedded nodes whose slots are all contained in [node] (excluding [node]).
  List<int> levDown(int node, {String? type}) {
    if (isSlot(node)) return const [];
    final slots = slotsOf(node);
    if (type == slotType) return List<int>.of(slots);
    final seen = <int>{};
    final out = <int>[];
    if (type == null) {
      out.addAll(slots);
      seen.addAll(slots);
    }
    final range = type == null ? null : _store.typeRanges[type];
    for (final s in slots) {
      if (s + 1 >= _store.slotNodesOffsets.length) continue;
      final a = _store.slotNodesOffsets[s], b = _store.slotNodesOffsets[s + 1];
      for (var i = a; i < b; i++) {
        final c = _store.slotNodesData[i];
        if (c == node || !seen.add(c)) continue;
        if (range != null && (c < range.$1 || c >= range.$2)) continue;
        if (containsNode(node, c)) out.add(c);
      }
    }
    out.sort(compareCanonical);
    return out;
  }

  /// All nodes sharing at least one slot with [node] (excluding [node]).
  List<int> overlapping(int node, {String? type}) {
    final slots = slotsOf(node);
    final seen = <int>{node};
    final out = <int>[];
    final range = type == null ? null : _store.typeRanges[type];
    for (final s in slots) {
      if ((type == null || type == slotType) && seen.add(s)) {
        out.add(s);
      }
      if (type == slotType) continue;
      if (s + 1 >= _store.slotNodesOffsets.length) continue;
      final a = _store.slotNodesOffsets[s], b = _store.slotNodesOffsets[s + 1];
      for (var i = a; i < b; i++) {
        final c = _store.slotNodesData[i];
        if (!seen.add(c)) continue;
        if (range != null && (c < range.$1 || c >= range.$2)) continue;
        out.add(c);
      }
    }
    out.sort(compareCanonical);
    return out;
  }

  /// Nodes of [type] (defaulting to the type of [node]) that start strictly after
  /// [node] ends (`firstSlot(n) > lastSlot(node)`), ordered nearest-first in
  /// canonical slot order (Text-Fabric `L.n` parity).
  List<int> nextNodes(int node, {String? type, int limit = 1}) {
    if (limit <= 0) return const [];
    final targetType = type ?? nodeType(node);
    final afterSlot = lastSlot(node);
    if (targetType == slotType) {
      final out = <int>[];
      for (var s = afterSlot + 1; s < slotCount && out.length < limit; s++) {
        out.add(s);
      }
      return out;
    }
    final range = _store.typeRanges[targetType];
    if (range == null) return const [];
    final out = <int>[];
    for (var s = afterSlot + 1; s < slotCount && out.length < limit; s++) {
      if (s + 1 >= _store.slotNodesOffsets.length) break;
      final a = _store.slotNodesOffsets[s], b = _store.slotNodesOffsets[s + 1];
      if (a >= b) continue;
      List<int>? atSlot;
      for (var i = a; i < b; i++) {
        final c = _store.slotNodesData[i];
        if (c >= range.$1 && c < range.$2 && firstSlot(c) == s) {
          (atSlot ??= <int>[]).add(c);
        }
      }
      if (atSlot == null) continue;
      if (atSlot.length > 1) atSlot.sort(compareCanonical);
      for (final c in atSlot) {
        out.add(c);
        if (out.length >= limit) break;
      }
    }
    return out;
  }

  /// Nodes of [type] (defaulting to the type of [node]) that end strictly before
  /// [node] starts (`lastSlot(n) < firstSlot(node)`), ordered nearest-first
  /// (Text-Fabric `L.p` parity).
  List<int> prevNodes(int node, {String? type, int limit = 1}) {
    if (limit <= 0) return const [];
    final targetType = type ?? nodeType(node);
    final beforeSlot = firstSlot(node);
    if (targetType == slotType) {
      final out = <int>[];
      for (var s = beforeSlot - 1; s >= 0 && out.length < limit; s--) {
        out.add(s);
      }
      return out;
    }
    final range = _store.typeRanges[targetType];
    if (range == null) return const [];
    final out = <int>[];
    for (var s = beforeSlot - 1; s >= 0 && out.length < limit; s--) {
      if (s + 1 >= _store.slotNodesOffsets.length) continue;
      final a = _store.slotNodesOffsets[s], b = _store.slotNodesOffsets[s + 1];
      if (a >= b) continue;
      List<int>? atSlot;
      for (var i = a; i < b; i++) {
        final c = _store.slotNodesData[i];
        if (c >= range.$1 && c < range.$2 && lastSlot(c) == s) {
          (atSlot ??= <int>[]).add(c);
        }
      }
      if (atSlot == null) continue;
      if (atSlot.length > 1) atSlot.sort((x, y) => compareCanonical(y, x));
      for (final c in atSlot) {
        out.add(c);
        if (out.length >= limit) break;
      }
    }
    return out;
  }

  /// All nodes overlapping the half-open slot interval `[startSlot, endSlot)`,
  /// optionally filtered to [type], sorted in canonical order.
  List<int> nodesAtSlotRange(int startSlot, int endSlot, {String? type}) {
    final lo = startSlot < 0 ? 0 : startSlot;
    final hi = endSlot > slotCount ? slotCount : endSlot;
    if (lo >= hi) return const [];
    if (type == slotType) return [for (var s = lo; s < hi; s++) s];
    final range = type == null ? null : _store.typeRanges[type];
    if (type != null && range == null) return const [];
    final seen = <int>{};
    final out = <int>[];
    for (var s = lo; s < hi; s++) {
      if (type == null && seen.add(s)) out.add(s);
      if (s + 1 >= _store.slotNodesOffsets.length) continue;
      final a = _store.slotNodesOffsets[s], b = _store.slotNodesOffsets[s + 1];
      for (var i = a; i < b; i++) {
        final c = _store.slotNodesData[i];
        if (!seen.add(c)) continue;
        if (range != null && (c < range.$1 || c >= range.$2)) continue;
        out.add(c);
      }
    }
    out.sort(compareCanonical);
    return out;
  }

  /// Resolves a passage or section reference (e.g. `GEN.1.1`, `JHN 1:1-5`) via
  /// [Pack.resolve] and returns all covering graph nodes (optionally filtered to
  /// [type]), sorted in canonical order (Text-Fabric `T.nodeFromSection` parity).
  List<int> nodesAtRef(String ref, {String? type}) {
    final passages = pack.resolve(ref);
    if (passages.isEmpty) return const [];
    final range = type == null || type == slotType ? null : _store.typeRanges[type];
    if (type != null && type != slotType && range == null) return const [];
    final seen = <int>{};
    final out = <int>[];
    for (final p in passages) {
      final lo = pack.start(p), hi = pack.end(p);
      for (var s = lo; s < hi; s++) {
        if ((type == null || type == slotType) && seen.add(s)) out.add(s);
        if (type == slotType) continue;
        if (s + 1 >= _store.slotNodesOffsets.length) continue;
        final a = _store.slotNodesOffsets[s], b = _store.slotNodesOffsets[s + 1];
        for (var i = a; i < b; i++) {
          final c = _store.slotNodesData[i];
          if (!seen.add(c)) continue;
          if (range != null && (c < range.$1 || c >= range.$2)) continue;
          out.add(c);
        }
      }
    }
    out.sort(compareCanonical);
    return out;
  }

  /// All queryable node feature names (combining `FOLIO1` token layers and
  /// graph node features).
  late final List<String> nodeFeatureNames = List.unmodifiable(() {
    final names = <String>{
      for (final l in pack.layerNames)
        if (!l.endsWith('~') &&
            l != 'camelCandidates' &&
            l != 'marks' &&
            !wordLayers.contains(l) &&
            !l.startsWith('alignment-score:') &&
            !l.startsWith('link:'))
          l,
      ..._store.nodeFeatures.keys,
    };
    return names.toList()..sort();
  }());

  /// Metadata for node/token feature [name], or null if not present.
  GraphFeatureMeta? nodeFeatureMeta(String name) {
    if (_store.nodeFeatures[name] case final f?) return f.meta;
    if (pack.hasLayer(name)) {
      return GraphFeatureMeta(
        name: name,
        valueType: 'str',
        isTokenLayer: true,
        source: pack.info.id,
        domainStart: 0,
        domainLength: slotCount,
      );
    }
    return null;
  }

  /// String value of [feature] on [node], or null if unset/empty.
  String? featureValue(String feature, int node) {
    if (_store.nodeFeatures[feature] case final f?) {
      final v = f.valueAt(node);
      if (v != null) return v;
    }
    if (node >= 0 && node < slotCount) {
      final layer = pack.layer(feature);
      if (layer != null) {
        final v = layer.value(node);
        return v.isEmpty ? null : v;
      }
    }
    return null;
  }

  /// Integer value of [feature] on [node], or null if absent or non-integer.
  int? intFeatureValue(String feature, int node) {
    if (_store.nodeFeatures[feature] case final f?) {
      final v = f.intAt(node);
      if (v != null) return v;
    }
    final s = featureValue(feature, node);
    return s == null ? null : int.tryParse(s);
  }

  /// All non-empty node/token feature key-value pairs on [node].
  Map<String, String> nodeFeaturesOf(int node) {
    final out = <String, String>{};
    for (final name in nodeFeatureNames) {
      final v = featureValue(name, node);
      if (v != null && v.isNotEmpty) out[name] = v;
    }
    return out;
  }

  /// Fast indexed lookup of all nodes having `feature == value` (optionally
  /// restricted to [type]). Set [folded] to true to match accent/case-folded
  /// token layers when available.
  List<int> nodesWithFeature(String feature, String value, {String? type, bool folded = false}) {
    final range = type == null ? null : _store.typeRanges[type];
    if (type != null && range == null) return const [];
    final out = <int>{};

    if (_store.nodeFeatures[feature] case final f?) {
      if (!folded) {
        for (final n in f.nodesWith(value)) {
          if (range == null || (n >= range.$1 && n < range.$2)) out.add(n);
        }
      } else {
        final target = fold(value, pack.info.language);
        final s = range == null
            ? f.domainStart
            : (range.$1 > f.domainStart ? range.$1 : f.domainStart);
        final e = range == null
            ? f.domainStart + f.domainLength
            : (range.$2 < f.domainStart + f.domainLength
                  ? range.$2
                  : f.domainStart + f.domainLength);
        for (var n = s; n < e; n++) {
          final v = f.valueAt(n);
          if (v != null && fold(v, pack.info.language) == target) out.add(n);
        }
      }
    }

    if (type == null || type == slotType) {
      final effectiveLayer = folded && pack.hasLayer('$feature~')
          ? '$feature~'
          : (folded && feature == 'text' && pack.hasLayer('form') ? 'form' : feature);
      final layer = pack.layer(effectiveLayer);
      if (layer != null) {
        final queryVal = folded
            ? fold(
                value,
                effectiveLayer.endsWith('~') &&
                        const {'gloss~', 'sense~', 'domain~'}.contains(effectiveLayer)
                    ? 'en'
                    : pack.info.language,
              )
            : value;
        if (layer.indexed) {
          final lo = layer.terms.lowerBound(queryVal);
          if (lo < layer.terms.length && layer.terms[lo] == queryVal) {
            final cnt = layer.count(lo);
            final buf = Uint32List(cnt);
            final written = layer.positions(lo, buf, 0);
            for (var i = 0; i < written; i++) {
              out.add(buf[i]);
            }
          }
        } else {
          for (var t = 0; t < slotCount; t++) {
            final v = layer.value(t);
            if (folded ? fold(v, pack.info.language) == queryVal : v == queryVal) {
              out.add(t);
            }
          }
        }
      }
    }
    return out.toList()..sort();
  }

  /// Value frequency distribution of [feature] (optionally restricted to [type]).
  Map<String, int> featureValueCounts(String feature, {String? type}) {
    final range = type == null ? null : _store.typeRanges[type];
    if (type != null && range == null) return const {};
    final out = <String, int>{};

    if (_store.nodeFeatures[feature] case final f?) {
      final counts = f.valueCounts(minNode: range?.$1, maxNode: range?.$2);
      for (final e in counts.entries) {
        out[e.key] = (out[e.key] ?? 0) + e.value;
      }
    }
    if (type == null || type == slotType) {
      final layer = pack.layer(feature);
      if (layer != null && !_store.nodeFeatures.containsKey(feature)) {
        if (layer.indexed) {
          for (var i = 0; i < layer.terms.length; i++) {
            final term = layer.terms[i];
            if (term.isEmpty) continue;
            final cnt = layer.count(i);
            if (cnt > 0) out[term] = (out[term] ?? 0) + cnt;
          }
        } else {
          for (var t = 0; t < slotCount; t++) {
            final v = layer.value(t);
            if (v.isNotEmpty) out[v] = (out[v] ?? 0) + 1;
          }
        }
      }
    }
    return out;
  }

  /// All directed edge feature names in this graph.
  List<String> get edgeFeatureNames => List.unmodifiable(_store.edgeFeatures.keys.toList()..sort());

  /// Metadata for edge feature [name], or null if not present.
  GraphFeatureMeta? edgeFeatureMeta(String name) => _store.edgeFeatures[name]?.meta;

  /// Outgoing edges of type [edge] starting at [from].
  List<GraphEdge> edgesOut(String edge, int from) =>
      _store.edgeFeatures[edge]?.outOf(from) ?? const [];

  /// Incoming edges of type [edge] targeting [to].
  List<GraphEdge> edgesIn(String edge, int to) => _store.edgeFeatures[edge]?.into(to) ?? const [];

  /// Total number of directed edges in edge feature [edge].
  int edgeCount(String edge) => _store.edgeFeatures[edge]?.fwdTargets.length ?? 0;

  /// Exact frequency table of edge labels for directed edge feature [edge].
  /// Unlabelled edges are counted under `'(unlabelled)'`.
  Map<String, int> edgeValueCounts(String edge) {
    final ef = _store.edgeFeatures[edge];
    if (ef == null) return const {};
    final total = ef.fwdTargets.length;
    if (total == 0) return const {};
    final valIds = ef.fwdValIds;
    final strings = ef.values;
    if (valIds == null || strings == null) {
      return {'(unlabelled)': total};
    }
    final out = <String, int>{};
    for (var i = 0; i < total; i++) {
      final raw = strings[valIds[i]];
      final label = raw.isEmpty ? '(unlabelled)' : raw;
      out[label] = (out[label] ?? 0) + 1;
    }
    return out;
  }

  /// All outgoing edges from [from], grouped by edge feature name.
  Map<String, List<GraphEdge>> allEdgesOut(int from) => {
    for (final name in edgeFeatureNames)
      if (edgesOut(name, from) case final list when list.isNotEmpty) name: list,
  };

  /// All incoming edges into [to], grouped by edge feature name.
  Map<String, List<GraphEdge>> allEdgesIn(int to) => {
    for (final name in edgeFeatureNames)
      if (edgesIn(name, to) case final list when list.isNotEmpty) name: list,
  };
}

int _binarySearchU32(Uint32List list, int target) {
  var lo = 0, hi = list.length - 1;
  while (lo <= hi) {
    final mid = (lo + hi) >> 1;
    final v = list[mid];
    if (v == target) return mid;
    v < target ? lo = mid + 1 : hi = mid - 1;
  }
  return -1;
}

/// Builds aligned binary `graph.*` sections for embedding into `FOLIO1` packs
/// (via [writeTo]) or standalone `.folio-layer` overlays (via [GraphOverlayBuilder]).
class CorpusGraphBuilder {
  CorpusGraphBuilder({
    required this.slotCount,
    this.slotType = 'word',
    Map<String, String> config = const {},
  }) : _config = Map<String, String>.of(config);

  final int slotCount;
  final String slotType;
  final Map<String, String> _config;

  // Pending non-slot nodes, indexed by temporary ID starting at `slotCount`.
  final _nodeTypes = <String>[];
  final _nodeSlots = <List<int>>[];
  final _typeOrder = <String>[];
  final _typeSeen = <String>{};

  // Pending node features: featureName -> (nodeId -> value).
  final _strFeatures = <String, Map<int, String>>{};
  final _intFeatures = <String, Map<int, int>>{};
  final _featureDesc = <String, String>{};

  // Pending edges: edgeName -> list of (from, to, value?).
  final _edges = <String, List<GraphEdge>>{};
  final _edgeHasValues = <String, bool>{};
  final _edgeDesc = <String, String>{};

  /// Sets a configuration metadata key (e.g. `otext` fields).
  void setConfig(String key, String value) => _config[key] = value;

  /// Adds a non-slot node of [type] covering [slots] (may be discontinuous).
  /// Returns its builder node ID (usable for [setNodeFeature] and [addEdge]).
  int addNode(String type, List<int> slots) {
    if (type == slotType) {
      throw ArgumentError('Cannot add non-slot node with slotType "$slotType"');
    }
    final cleaned = slots.where((s) => s >= 0 && s < slotCount).toSet().toList()..sort();
    if (cleaned.isEmpty) {
      throw ArgumentError('Node of type "$type" has no valid slots in 0..${slotCount - 1}');
    }
    if (_typeSeen.add(type)) _typeOrder.add(type);
    final id = slotCount + _nodeTypes.length;
    _nodeTypes.add(type);
    _nodeSlots.add(cleaned);
    return id;
  }

  /// Adds a contiguous non-slot node covering `[startSlot, endSlotExclusive)`.
  int addContiguousNode(String type, int startSlot, int endSlotExclusive) {
    if (startSlot < 0 || endSlotExclusive <= startSlot || endSlotExclusive > slotCount) {
      throw RangeError(
        'Invalid contiguous span [$startSlot, $endSlotExclusive) for $slotCount slots',
      );
    }
    return addNode(type, [for (var s = startSlot; s < endSlotExclusive; s++) s]);
  }

  /// Assigns string [value] of [feature] on [node] (slot or non-slot builder ID).
  void setNodeFeature(String feature, int node, String value, {String? description}) {
    if (value.isEmpty) return;
    if (description != null && description.isNotEmpty) {
      _featureDesc[feature] = description;
    }
    (_strFeatures[feature] ??= {})[node] = value;
  }

  /// Assigns integer [value] of [feature] on [node].
  void setIntNodeFeature(String feature, int node, int value, {String? description}) {
    if (value == missingIntFeature) return;
    if (description != null && description.isNotEmpty) {
      _featureDesc[feature] = description;
    }
    (_intFeatures[feature] ??= {})[node] = value;
  }

  /// Adds a directed edge of type [edge] from [from] to [to], with optional [value].
  void addEdge(String edge, int from, int to, {String? value, String? description}) {
    if (description != null && description.isNotEmpty) {
      _edgeDesc[edge] = description;
    }
    final v = (value != null && value.isNotEmpty) ? value : null;
    if (v != null) _edgeHasValues[edge] = true;
    (_edges[edge] ??= []).add((from: from, to: to, value: v));
  }

  /// Encodes all nodes, slot mappings, features, and edges into aligned binary
  /// sections (`graph.*`).
  Map<String, Uint8List> buildSections() {
    final sections = <String, Uint8List>{};
    final nonSlotCount = _nodeTypes.length;
    final totalNodes = slotCount + nonSlotCount;

    // 1. Group non-slot nodes contiguously by type, sorted in canonical slot order.
    final byType = <String, List<int>>{for (final t in _typeOrder) t: []};
    for (var i = 0; i < nonSlotCount; i++) {
      byType[_nodeTypes[i]]!.add(slotCount + i);
    }
    final remap = Int32List(totalNodes);
    for (var s = 0; s < slotCount; s++) {
      remap[s] = s;
    }
    final types = <String>[slotType, ..._typeOrder];
    final typeRanges = <List<int>>[
      [0, slotCount],
    ];
    final orderedSlots = <List<int>>[];
    var nextId = slotCount;
    for (final t in _typeOrder) {
      final list = byType[t]!;
      list.sort((a, b) {
        final sa = _nodeSlots[a - slotCount], sb = _nodeSlots[b - slotCount];
        final c1 = sa.first.compareTo(sb.first);
        if (c1 != 0) return c1;
        final c2 = sb.length.compareTo(sa.length);
        if (c2 != 0) return c2;
        return a.compareTo(b);
      });
      final start = nextId;
      for (final oldId in list) {
        remap[oldId] = nextId++;
        orderedSlots.add(_nodeSlots[oldId - slotCount]);
      }
      typeRanges.add([start, nextId]);
    }

    // 2. Write `graph.spans`, discontinuous CSR, and `graph.slot_nodes` CSR.
    final spans = Uint32List(nonSlotCount * 2);
    final discontIdx = <int>[];
    final discontOffsets = <int>[0];
    final discontSlots = <int>[];
    final slotNodeLists = List<List<int>>.generate(slotCount, (_) => <int>[]);

    for (var k = 0; k < nonSlotCount; k++) {
      final slots = orderedSlots[k];
      final nodeId = slotCount + k;
      final first = slots.first;
      final lastExcl = slots.last + 1;
      final contiguous = slots.length == lastExcl - first;
      spans[k * 2] = first;
      spans[k * 2 + 1] = contiguous ? lastExcl : (lastExcl | _discontinuousFlag);
      if (!contiguous) {
        discontIdx.add(k);
        discontSlots.addAll(slots);
        discontOffsets.add(discontSlots.length);
      }
      for (final s in slots) {
        slotNodeLists[s].add(nodeId);
      }
    }
    sections['graph.spans'] = spans.buffer.asUint8List();
    if (discontIdx.isNotEmpty) {
      sections['graph.discont.idx'] = Uint32List.fromList(discontIdx).buffer.asUint8List();
      sections['graph.discont.o'] = Uint32List.fromList(discontOffsets).buffer.asUint8List();
      sections['graph.discont.s'] = Uint32List.fromList(discontSlots).buffer.asUint8List();
    }
    final snOffsets = Uint32List(slotCount + 1);
    var totalSn = 0;
    for (var s = 0; s < slotCount; s++) {
      snOffsets[s] = totalSn;
      totalSn += slotNodeLists[s].length;
    }
    snOffsets[slotCount] = totalSn;
    final snData = Uint32List(totalSn);
    var snPos = 0;
    for (var s = 0; s < slotCount; s++) {
      final list = slotNodeLists[s]..sort();
      for (final n in list) {
        snData[snPos++] = n;
      }
    }
    sections['graph.slot_nodes.o'] = snOffsets.buffer.asUint8List();
    sections['graph.slot_nodes.d'] = snData.buffer.asUint8List();

    // 3. Encode node features (compact domain range `[minNode, maxNode]`).
    final nfMeta = <String, Map<String, Object?>>{};
    for (final MapEntry(key: name, value: rawMap) in _strFeatures.entries) {
      if (rawMap.isEmpty) continue;
      var minN = totalNodes, maxN = -1;
      final remapped = <int, String>{};
      for (final e in rawMap.entries) {
        if (e.key < 0 || e.key >= totalNodes) continue;
        final n = remap[e.key];
        remapped[n] = e.value;
        if (n < minN) minN = n;
        if (n > maxN) maxN = n;
      }
      if (remapped.isEmpty) continue;
      final len = maxN - minN + 1;
      final col = List<String>.filled(len, '');
      for (final e in remapped.entries) {
        col[e.key - minN] = e.value;
      }
      _writeStringFeature(sections, 'graph.nf.$name', col);
      nfMeta[name] = {
        'valueType': 'str',
        'domainStart': minN,
        'domainLength': len,
        if (_featureDesc[name] case final d? when d.isNotEmpty) 'description': d,
      };
    }

    for (final MapEntry(key: name, value: rawMap) in _intFeatures.entries) {
      if (rawMap.isEmpty || nfMeta.containsKey(name)) continue;
      var minN = totalNodes, maxN = -1;
      final remapped = <int, int>{};
      for (final e in rawMap.entries) {
        if (e.key < 0 || e.key >= totalNodes) continue;
        final n = remap[e.key];
        remapped[n] = e.value;
        if (n < minN) minN = n;
        if (n > maxN) maxN = n;
      }
      if (remapped.isEmpty) continue;
      final len = maxN - minN + 1;
      final col = Int32List(len)..fillRange(0, len, missingIntFeature);
      for (final e in remapped.entries) {
        col[e.key - minN] = e.value;
      }
      sections['graph.nf.$name.i'] = col.buffer.asUint8List();
      nfMeta[name] = {
        'valueType': 'int',
        'domainStart': minN,
        'domainLength': len,
        if (_featureDesc[name] case final d? when d.isNotEmpty) 'description': d,
      };
    }

    // 4. Encode edge features (forward + reverse CSR).
    final efMeta = <String, Map<String, Object?>>{};
    for (final MapEntry(key: name, value: rawEdges) in _edges.entries) {
      if (rawEdges.isEmpty) continue;
      final hasValues = _edgeHasValues[name] ?? false;
      final edges = <GraphEdge>[];
      for (final e in rawEdges) {
        if (e.from < 0 || e.from >= totalNodes || e.to < 0 || e.to >= totalNodes) continue;
        edges.add((from: remap[e.from], to: remap[e.to], value: e.value));
      }
      if (edges.isEmpty) continue;

      final valTerms = hasValues
          ? ({'', for (final e in edges) e.value ?? ''}.toList()..sort())
          : const <String>[];
      final valIds = {for (var i = 0; i < valTerms.length; i++) valTerms[i]: i};

      // Forward CSR sorted by (from, to).
      final fwd = [...edges]
        ..sort((a, b) => a.from != b.from ? a.from.compareTo(b.from) : a.to.compareTo(b.to));
      final fo = Uint32List(totalNodes + 1);
      final fd = Uint32List(fwd.length);
      final fv = hasValues ? Uint32List(fwd.length) : null;
      for (var i = 0; i < fwd.length; i++) {
        fo[fwd[i].from + 1]++;
        fd[i] = fwd[i].to;
        if (fv != null) fv[i] = valIds[fwd[i].value ?? '']!;
      }
      for (var n = 0; n < totalNodes; n++) {
        fo[n + 1] += fo[n];
      }

      // Reverse CSR sorted by (to, from).
      final rev = [...edges]
        ..sort((a, b) => a.to != b.to ? a.to.compareTo(b.to) : a.from.compareTo(b.from));
      final ro = Uint32List(totalNodes + 1);
      final rd = Uint32List(rev.length);
      final rv = hasValues ? Uint32List(rev.length) : null;
      for (var i = 0; i < rev.length; i++) {
        ro[rev[i].to + 1]++;
        rd[i] = rev[i].from;
        if (rv != null) rv[i] = valIds[rev[i].value ?? '']!;
      }
      for (var n = 0; n < totalNodes; n++) {
        ro[n + 1] += ro[n];
      }

      sections['graph.ef.$name.fo'] = fo.buffer.asUint8List();
      sections['graph.ef.$name.fd'] = fd.buffer.asUint8List();
      sections['graph.ef.$name.ro'] = ro.buffer.asUint8List();
      sections['graph.ef.$name.rd'] = rd.buffer.asUint8List();
      if (hasValues) {
        _writeStringTable(sections, 'graph.ef.$name.v', valTerms);
        final wide = valTerms.length > 0x10000;
        sections['graph.ef.$name.fv'] = wide
            ? fv!.buffer.asUint8List()
            : Uint16List.fromList(fv!).buffer.asUint8List();
        sections['graph.ef.$name.rv'] = wide
            ? rv!.buffer.asUint8List()
            : Uint16List.fromList(rv!).buffer.asUint8List();
      }
      efMeta[name] = {
        'hasValues': hasValues,
        if (_edgeDesc[name] case final d? when d.isNotEmpty) 'description': d,
      };
    }

    sections['graph.meta'] = utf8.encode(
      jsonEncode({
        'slotType': slotType,
        'nodeCount': totalNodes,
        'types': types,
        'typeRanges': typeRanges,
        'nodeFeatures': nfMeta,
        'edgeFeatures': efMeta,
        if (_config.isNotEmpty) 'config': _config,
      }),
    );
    return sections;
  }

  /// Writes all `graph.*` sections into [builder.extraSections].
  void writeTo(PackBuilder builder) {
    builder.extraSections.addAll(buildSections());
  }

  static void _writeStringTable(
    Map<String, Uint8List> sections,
    String prefix,
    List<String> values,
  ) {
    final data = BytesBuilder(copy: false);
    final offsets = Uint32List(values.length + 1);
    for (var i = 0; i < values.length; i++) {
      data.add(utf8.encode(values[i]));
      offsets[i + 1] = data.length;
    }
    sections['$prefix.o'] = offsets.buffer.asUint8List();
    sections['$prefix.s'] = data.takeBytes();
  }

  static void _writeStringFeature(
    Map<String, Uint8List> sections,
    String prefix,
    List<String> column,
  ) {
    final terms = column.toSet().toList()..sort();
    final ids = {for (var i = 0; i < terms.length; i++) terms[i]: i};
    final col = Uint32List(column.length);
    final counts = Uint32List(terms.length);
    for (var i = 0; i < column.length; i++) {
      counts[col[i] = ids[column[i]]!]++;
    }
    _writeStringTable(sections, prefix, terms);
    sections['$prefix.c'] = terms.length <= 0x10000
        ? Uint16List.fromList(col).buffer.asUint8List()
        : col.buffer.asUint8List();

    // Build varint-delta inverted postings per distinct value.
    final fill = Uint32List(terms.length + 1);
    for (var i = 0; i < terms.length; i++) {
      fill[i + 1] = fill[i] + counts[i];
    }
    final next = Uint32List.fromList(fill);
    final positions = Uint32List(column.length);
    for (var i = 0; i < col.length; i++) {
      positions[next[col[i]]++] = i;
    }
    final data = BytesBuilder(copy: false);
    final buffer = Uint8List(5 * 1024);
    final offsets = Uint32List(terms.length + 1);
    for (var t = 0; t < terms.length; t++) {
      var prev = 0, used = 0;
      for (var i = fill[t]; terms[t].isNotEmpty && i < fill[t + 1]; i++) {
        var delta = positions[i] - prev;
        prev = positions[i];
        while (delta >= 0x80) {
          buffer[used++] = (delta & 0x7F) | 0x80;
          delta >>= 7;
        }
        buffer[used++] = delta;
        if (used > buffer.length - 5) {
          data.add(Uint8List.fromList(Uint8List.sublistView(buffer, 0, used)));
          used = 0;
        }
      }
      if (used > 0) {
        data.add(Uint8List.fromList(Uint8List.sublistView(buffer, 0, used)));
      }
      offsets[t + 1] = data.length;
    }
    sections['$prefix.n'] = counts.buffer.asUint8List();
    sections['$prefix.p'] = offsets.buffer.asUint8List();
    sections['$prefix.d'] = data.takeBytes();
  }
}

/// Builds a standalone `.folio-layer` overlay pack ([GraphOverlay]).
class GraphOverlayBuilder {
  GraphOverlayBuilder({
    required this.info,
    required this.baseId,
    required int tokenCount,
    this.baseSha256,
    String slotType = 'word',
    Map<String, String> config = const {},
  }) : graph = CorpusGraphBuilder(slotCount: tokenCount, slotType: slotType, config: config);

  final PackInfo info;
  final String baseId;
  final String? baseSha256;
  final CorpusGraphBuilder graph;

  Uint8List build() {
    final sections = graph.buildSections();
    final table = <String, List<int>>{};
    var offset = 0;
    for (final e in sections.entries) {
      table[e.key] = [offset, e.value.length];
      offset = _align4(offset + e.value.length);
    }
    final header = utf8.encode(
      jsonEncode({
        'info': info,
        'baseId': baseId,
        if (baseSha256 != null) 'baseSha256': baseSha256,
        'tokens': graph.slotCount,
        'sections': table,
      }),
    );
    final base = _align4(_overlayMagic.length + 4 + header.length);
    final out = Uint8List(base + offset);
    out.setAll(0, ascii.encode(_overlayMagic));
    ByteData.sublistView(out).setUint32(_overlayMagic.length, header.length, Endian.little);
    out.setAll(_overlayMagic.length + 4, header);
    for (final e in sections.entries) {
      out.setAll(base + table[e.key]![0], e.value);
    }
    return out;
  }
}
