import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'alto.dart';
import 'report.dart';
import 'tei.dart';

/// Kind of a `.tf` feature file declared by its first header line.
enum TfFileKind { node, edge, config }

/// Parsed representation of one Text-Fabric (`.tf`) file.
class TfFile {
  TfFile({
    required this.name,
    required this.kind,
    required this.metadata,
    this.nodeValues = const {},
    this.edgeValues = const {},
  });

  final String name;
  final TfFileKind kind;
  final Map<String, String> metadata;

  /// For `@node` files: 1-based TF node ID -> string value.
  final Map<int, String> nodeValues;

  /// For `@edge` files: 1-based TF source node ID -> list of `(target, value?)`.
  final Map<int, List<({int to, String? value})>> edgeValues;

  bool get isInt => metadata['valueType'] == 'int';
  bool get hasEdgeValues => metadata.containsKey('edgeValues');
  String get description => metadata['description'] ?? '';
}

/// Parses a single `.tf` file's UTF-8 text according to the Text-Fabric format.
TfFile parseTfFile(String name, String content) {
  final lines = content.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n');
  if (lines.isEmpty) throw FormatException('Empty .tf file "$name"');

  final first = lines.first.trim();
  final kind = switch (first) {
    '@node' => TfFileKind.node,
    '@edge' => TfFileKind.edge,
    '@config' => TfFileKind.config,
    _ => throw FormatException('Expected @node, @edge or @config in "$name", found "$first"'),
  };

  final meta = <String, String>{};
  var bodyStart = lines.length;
  for (var i = 1; i < lines.length; i++) {
    final line = lines[i];
    if (line.trim().isEmpty) {
      bodyStart = i + 1;
      break;
    }
    if (!line.startsWith('@')) {
      bodyStart = i;
      break;
    }
    final eq = line.indexOf('=');
    if (eq < 0) {
      meta[line.substring(1).trim()] = '';
    } else {
      meta[line.substring(1, eq).trim()] = line.substring(eq + 1);
    }
  }

  if (kind == TfFileKind.config) {
    return TfFile(name: name, kind: kind, metadata: Map.unmodifiable(meta));
  }

  final bodyEnd = lines.length > bodyStart && lines.last.isEmpty ? lines.length - 1 : lines.length;

  if (kind == TfFileKind.node) {
    final values = <int, String>{};
    var cursor = 1;
    for (var i = bodyStart; i < bodyEnd; i++) {
      final line = lines[i];
      if (line.isEmpty) {
        // In Text-Fabric format, a blank body line represents an empty value
        // for the current sequential node and MUST advance the cursor.
        cursor++;
        continue;
      }
      final tab = line.indexOf('\t');
      if (tab < 0) {
        values[cursor] = _unescapeTf(line);
        cursor++;
      } else {
        final spec = line.substring(0, tab);
        final val = _unescapeTf(line.substring(tab + 1));
        final nodes = _parseNodeSpec(spec);
        for (final n in nodes) {
          if (val.isNotEmpty) values[n] = val;
          if (n >= cursor) cursor = n + 1;
        }
      }
    }
    return TfFile(name: name, kind: kind, metadata: Map.unmodifiable(meta), nodeValues: values);
  }

  // @edge file
  final hasValues = meta.containsKey('edgeValues');
  final edges = <int, List<({int to, String? value})>>{};
  var cursor = 1;
  for (var i = bodyStart; i < bodyEnd; i++) {
    final line = lines[i];
    if (line.isEmpty) {
      cursor++;
      continue;
    }
    final tab = line.indexOf('\t');
    final List<int> fromNodes;
    final String targetPart;
    if (tab < 0) {
      fromNodes = [cursor];
      targetPart = line;
      cursor++;
    } else {
      fromNodes = _parseNodeSpec(line.substring(0, tab));
      targetPart = line.substring(tab + 1);
      for (final n in fromNodes) {
        if (n >= cursor) cursor = n + 1;
      }
    }
    final targets = _parseEdgeTargets(targetPart, hasValues: hasValues);
    for (final from in fromNodes) {
      (edges[from] ??= []).addAll(targets);
    }
  }
  return TfFile(name: name, kind: kind, metadata: Map.unmodifiable(meta), edgeValues: edges);
}

List<int> _parseNodeSpec(String spec) {
  final out = <int>[];
  for (final part in spec.split(',')) {
    final trimmed = part.trim();
    if (trimmed.isEmpty) continue;
    final dash = trimmed.indexOf('-');
    if (dash < 0) {
      final n = int.tryParse(trimmed);
      if (n != null) out.add(n);
    } else {
      final a = int.tryParse(trimmed.substring(0, dash));
      final b = int.tryParse(trimmed.substring(dash + 1));
      if (a != null && b != null && b >= a) {
        for (var n = a; n <= b; n++) {
          out.add(n);
        }
      }
    }
  }
  return out;
}

List<(int start, int end)> _parseSlotRanges(String spec) {
  final out = <(int, int)>[];
  for (final part in spec.split(',')) {
    final trimmed = part.trim();
    if (trimmed.isEmpty) continue;
    final dash = trimmed.indexOf('-');
    if (dash < 0) {
      final n = int.tryParse(trimmed);
      if (n != null) out.add((n, n));
    } else {
      final a = int.tryParse(trimmed.substring(0, dash));
      final b = int.tryParse(trimmed.substring(dash + 1));
      if (a != null && b != null && b >= a) {
        out.add((a, b));
      }
    }
  }
  return out;
}

/// Fast compact parser for `oslots.tf` that preserves contiguous slot ranges
/// without expanding 10k-slot books/chapters into per-slot edge records.
Map<int, List<(int start, int end)>> _parseOslotsRanges(String content) {
  final lines = content.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n');
  if (lines.isEmpty || lines.first.trim() != '@edge') {
    throw const FormatException('Text-Fabric corpus requires oslots.tf (@edge)');
  }
  var bodyStart = lines.length;
  for (var i = 1; i < lines.length; i++) {
    final line = lines[i];
    if (line.trim().isEmpty) {
      bodyStart = i + 1;
      break;
    }
    if (!line.startsWith('@')) {
      bodyStart = i;
      break;
    }
  }
  final bodyEnd = lines.length > bodyStart && lines.last.isEmpty ? lines.length - 1 : lines.length;
  final out = <int, List<(int, int)>>{};
  var cursor = 1;
  for (var i = bodyStart; i < bodyEnd; i++) {
    final line = lines[i];
    if (line.isEmpty) {
      cursor++;
      continue;
    }
    final tab = line.indexOf('\t');
    final List<int> fromNodes;
    final String targetPart;
    if (tab < 0) {
      fromNodes = [cursor];
      targetPart = line;
      cursor++;
    } else {
      fromNodes = _parseNodeSpec(line.substring(0, tab));
      targetPart = line.substring(tab + 1);
      for (final n in fromNodes) {
        if (n >= cursor) cursor = n + 1;
      }
    }
    final ranges = _parseSlotRanges(targetPart);
    if (ranges.isEmpty) continue;
    for (final from in fromNodes) {
      final existing = out[from];
      if (existing == null) {
        out[from] = fromNodes.length == 1 ? ranges : List<(int, int)>.of(ranges);
      } else {
        existing.addAll(ranges);
      }
    }
  }
  return out;
}

List<({int to, String? value})> _parseEdgeTargets(String raw, {required bool hasValues}) {
  final out = <({int to, String? value})>[];
  for (final item in raw.split(',')) {
    final trimmed = item.trim();
    if (trimmed.isEmpty) continue;
    if (hasValues) {
      final eq = trimmed.indexOf('=');
      if (eq >= 0) {
        final toNodes = _parseNodeSpec(trimmed.substring(0, eq));
        final val = _unescapeTf(trimmed.substring(eq + 1));
        for (final to in toNodes) {
          out.add((to: to, value: val.isEmpty ? null : val));
        }
        continue;
      }
    }
    for (final to in _parseNodeSpec(trimmed)) {
      out.add((to: to, value: null));
    }
  }
  return out;
}

String _unescapeTf(String raw) {
  if (!raw.contains(r'\')) return raw;
  final buf = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final c = raw[i];
    if (c == r'\' && i + 1 < raw.length) {
      final next = raw[++i];
      switch (next) {
        case 'n':
          buf.write('\n');
        case 't':
          buf.write('\t');
        case r'\':
          buf.write(r'\');
        default:
          buf.write(next);
      }
    } else {
      buf.write(c);
    }
  }
  return buf.toString();
}

String _escapeTf(String raw) =>
    raw.replaceAll(r'\', r'\\').replaceAll('\t', r'\t').replaceAll('\n', r'\n');

String _featureBaseName(String filename) {
  final base = filename.split('/').last.split(r'\').last;
  return base.endsWith('.tf') ? base.substring(0, base.length - 3) : base;
}

/// Imports a Text-Fabric corpus (map of `filename.tf` -> UTF-8 contents) into
/// a CrispFolio `FOLIO1` pack with native `graph.*` sections.
///
/// Preserves all node types (`otype`), contiguous and discontinuous slot sets
/// (`oslots`), integer/string node features, directed/valued edge features,
/// and `otext` `@config` metadata.
ImportResult importTextFabric(
  Map<String, String> files,
  PackInfo info, {
  String? textFeature,
  String? afterFeature,
}) {
  final parsed = <String, TfFile>{};
  Map<int, List<(int start, int end)>>? oslotsRanges;
  for (final e in files.entries) {
    final name = _featureBaseName(e.key);
    if (name.isEmpty) continue;
    if (name == 'oslots') {
      oslotsRanges = _parseOslotsRanges(e.value);
      continue;
    }
    parsed[name] = parseTfFile(name, e.value);
  }

  final otype = parsed['otype'];
  if (otype == null || otype.kind != TfFileKind.node) {
    throw const FormatException('Text-Fabric corpus requires otype.tf (@node)');
  }
  if (oslotsRanges == null) {
    throw const FormatException('Text-Fabric corpus requires oslots.tf (@edge)');
  }
  final otext = parsed['otext'];
  final config = otext?.metadata ?? const <String, String>{};

  // Determine slotType and slotCount (nodes 1..slotCount with otype == slotType).
  final slotType = otype.nodeValues[1];
  if (slotType == null || slotType.isEmpty) {
    throw const FormatException('otype.tf does not define node 1 (slotType)');
  }
  var slotCount = 0;
  while (otype.nodeValues[slotCount + 1] == slotType) {
    slotCount++;
  }
  if (slotCount == 0) {
    throw const FormatException('Text-Fabric corpus has zero slots');
  }

  // Choose text and after features from explicit args, otext fmt hints, or heuristics.
  final (detectedText, detectedAfter) = _detectTextFeatures(parsed, config);
  final txtFeatName = textFeature ?? detectedText;
  final aftFeatName = afterFeature ?? detectedAfter;
  final txtFeat = txtFeatName == null ? null : parsed[txtFeatName];
  final aftFeat = aftFeatName == null ? null : parsed[aftFeatName];

  // Identify canonical passage divisions from otext sectionTypes/sectionFeatures.
  final sectionTypes = (config['sectionTypes'] ?? '')
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  final sectionFeatures = (config['sectionFeatures'] ?? '')
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  final result = ImportResult(PackBuilder(info));
  final pack = result.pack;

  // Compute slot-to-passage boundaries from the finest sectionType (if present).
  final passageStarts = <int, String>{};
  if (sectionTypes.isNotEmpty) {
    final finest = sectionTypes.last;
    final sectionNodes = <int>[
      for (final e in otype.nodeValues.entries)
        if (e.key > slotCount && e.value == finest) e.key,
    ]..sort();
    // Map higher section types via compact flat arrays per level.
    final higherLevels = <List<String?>>[];
    for (var level = 0; level < sectionTypes.length - 1; level++) {
      final t = sectionTypes[level];
      final fName = level < sectionFeatures.length ? sectionFeatures[level] : null;
      final f = fName == null ? null : parsed[fName];
      final bySlot = List<String?>.filled(slotCount, null);
      for (final e in otype.nodeValues.entries) {
        if (e.key <= slotCount || e.value != t) continue;
        final label = f?.nodeValues[e.key] ?? '${e.key}';
        final ranges = oslotsRanges[e.key];
        if (ranges == null) continue;
        for (final (ra, rb) in ranges) {
          final lo = ra < 1 ? 0 : ra - 1;
          final hi = rb > slotCount ? slotCount : rb;
          for (var s = lo; s < hi; s++) {
            bySlot[s] = label;
          }
        }
      }
      higherLevels.add(bySlot);
    }
    final leafFeatName = sectionFeatures.length >= sectionTypes.length
        ? sectionFeatures[sectionTypes.length - 1]
        : null;
    final leafFeat = leafFeatName == null ? null : parsed[leafFeatName];
    for (final node in sectionNodes) {
      final ranges = oslotsRanges[node];
      if (ranges == null || ranges.isEmpty) continue;
      var firstSlot = slotCount;
      for (final (ra, _) in ranges) {
        final s = ra - 1;
        if (s >= 0 && s < firstSlot) firstSlot = s;
      }
      if (firstSlot < 0 || firstSlot >= slotCount) continue;
      final parts = <String>[
        for (final levelArr in higherLevels) ?levelArr[firstSlot],
        leafFeat?.nodeValues[node] ?? '$node',
      ];
      passageStarts.putIfAbsent(firstSlot, () => parts.join('.'));
    }
  }
  if (!passageStarts.containsKey(0)) {
    passageStarts[0] = '1';
  }

  // Standard slot-level layers to mirror directly into FOLIO1 token columns.
  final lemmaFeat = parsed['lemma'] ?? parsed['lex_utf8'] ?? parsed['lex'];
  final posFeat = parsed['pos'] ?? parsed['sp'];
  final morphFeat = parsed['morph'];
  final glossFeat = parsed['gloss'];

  for (var s = 0; s < slotCount; s++) {
    final tfNode = s + 1;
    if (passageStarts[s] case final ref?) {
      pack.passage(ref);
    }
    final surface = txtFeat?.nodeValues[tfNode] ?? '$tfNode';
    final trailer = aftFeat?.nodeValues[tfNode] ?? (aftFeat == null ? ' ' : '');
    final layers = <String, String>{};
    if (lemmaFeat?.nodeValues[tfNode] case final v? when v.isNotEmpty) layers['lemma'] = v;
    if (posFeat?.nodeValues[tfNode] case final v? when v.isNotEmpty) layers['pos'] = v;
    if (morphFeat?.nodeValues[tfNode] case final v? when v.isNotEmpty) layers['morph'] = v;
    if (glossFeat?.nodeValues[tfNode] case final v? when v.isNotEmpty) layers['gloss'] = v;
    pack.token(surface, after: trailer, layers: layers);
  }

  // Build native CorpusGraph with ALL non-slot nodes, features, and edges.
  final gb = CorpusGraphBuilder(slotCount: slotCount, slotType: slotType, config: config);
  final tfToBuilder = <int, int>{for (var s = 0; s < slotCount; s++) s + 1: s};

  final nonSlotIds = [
    for (final e in otype.nodeValues.entries)
      if (e.key > slotCount) e.key,
  ]..sort();

  for (final tfNode in nonSlotIds) {
    final type = otype.nodeValues[tfNode]!;
    final ranges = oslotsRanges[tfNode];
    if (ranges == null || ranges.isEmpty) {
      result.warn('Skipped TF node $tfNode ($type) with empty oslots');
      continue;
    }
    if (ranges.length == 1) {
      final (ra, rb) = ranges.first;
      final start = ra < 1 ? 0 : ra - 1;
      final end = rb > slotCount ? slotCount : rb;
      if (end <= start) {
        result.warn('Skipped TF node $tfNode ($type) with empty oslots');
        continue;
      }
      tfToBuilder[tfNode] = gb.addContiguousNode(type, start, end);
    } else {
      final rawSlots = <int>[];
      for (final (ra, rb) in ranges) {
        final start = ra < 1 ? 0 : ra - 1;
        final end = rb > slotCount ? slotCount : rb;
        for (var s = start; s < end; s++) {
          rawSlots.add(s);
        }
      }
      if (rawSlots.isEmpty) {
        result.warn('Skipped TF node $tfNode ($type) with empty oslots');
        continue;
      }
      tfToBuilder[tfNode] = gb.addNode(type, rawSlots);
    }
  }

  // Attach all node features (preserving int vs str and descriptions).
  for (final MapEntry(key: name, value: file) in parsed.entries) {
    if (name == 'otype' || name == 'oslots' || name == 'otext') continue;
    if (file.kind == TfFileKind.node) {
      // Avoid duplicating slot-only features that already live verbatim in
      // FOLIO1's primary token columns (CorpusGraph reads them directly).
      if ((name == 'text' && txtFeatName == 'text' || name == 'after' && aftFeatName == 'after') &&
          file.nodeValues.keys.every((k) => k <= slotCount)) {
        continue;
      }
      for (final e in file.nodeValues.entries) {
        final bId = tfToBuilder[e.key];
        if (bId == null) continue;
        if (file.isInt) {
          final iv = int.tryParse(e.value);
          if (iv != null) {
            gb.setIntNodeFeature(name, bId, iv, description: file.description);
            continue;
          }
        }
        gb.setNodeFeature(name, bId, e.value, description: file.description);
      }
    } else if (file.kind == TfFileKind.edge) {
      for (final e in file.edgeValues.entries) {
        final from = tfToBuilder[e.key];
        if (from == null) continue;
        for (final target in e.value) {
          final to = tfToBuilder[target.to];
          if (to == null) continue;
          gb.addEdge(name, from, to, value: target.value, description: file.description);
        }
      }
    }
  }

  gb.writeTo(pack);
  return result;
}

(String?, String?) _detectTextFeatures(Map<String, TfFile> files, Map<String, String> config) {
  const textCandidates = ['text', 'g_word_utf8', 'unicode', 'word', 'surface', 'form'];
  const afterCandidates = ['after', 'trailer_utf8', 'trailer', 'punc'];
  // Check otext fmt:text-orig-full or first fmt:text-* entry.
  String? fmt = config['fmt:text-orig-full'];
  if (fmt == null) {
    for (final e in config.entries) {
      if (e.key.startsWith('fmt:text-')) {
        fmt = e.value;
        break;
      }
    }
  }
  if (fmt != null) {
    final matches = [
      for (final m in RegExp(r'\{([A-Za-z0-9_.-]+)\}').allMatches(fmt))
        if (files.containsKey(m[1]!)) m[1]!,
    ];
    if (matches.isNotEmpty) {
      // Handle 3-part patterns like `{before}{text}{after}` cleanly by
      // preferring known surface/trailer feature names over prefix features.
      final txt =
          matches.where((m) => textCandidates.contains(m)).firstOrNull ??
          (matches.length >= 3 ? matches[1] : matches.first);
      final aft =
          matches.where((m) => m != txt && afterCandidates.contains(m)).firstOrNull ??
          (matches.length > 1 && matches.last != txt ? matches.last : null);
      return (txt, aft);
    }
  }
  final txt = textCandidates.where(files.containsKey).firstOrNull;
  final aft = afterCandidates.where(files.containsKey).firstOrNull;
  return (txt, aft);
}

/// Exports any CrispFolio [Pack] (native graph or legacy) to a complete map of
/// Text-Fabric `.tf` files (`filename.tf` -> UTF-8 string).
Map<String, String> exportTextFabric(Pack pack, {List<GraphOverlay> overlays = const []}) {
  final g = CorpusGraph.of(pack, overlays: overlays);
  final out = <String, String>{};

  // 1. otype.tf
  final otypeBuf = StringBuffer()
    ..writeln('@node')
    ..writeln('@valueType=str')
    ..writeln('@writtenBy=CrispFolio')
    ..writeln();
  for (final t in g.nodeTypes) {
    final (start, end) = g.typeRange(t)!;
    if (end <= start) continue;
    final tfStart = start + 1, tfEnd = end;
    if (tfStart == tfEnd) {
      otypeBuf.writeln('$tfStart\t${_escapeTf(t)}');
    } else {
      otypeBuf.writeln('$tfStart-$tfEnd\t${_escapeTf(t)}');
    }
  }
  out['otype.tf'] = otypeBuf.toString();

  // 2. oslots.tf
  final oslotsBuf = StringBuffer()
    ..writeln('@edge')
    ..writeln('@valueType=str')
    ..writeln('@writtenBy=CrispFolio')
    ..writeln();
  for (var n = g.slotCount; n < g.nodeCount; n++) {
    final slots = g.slotsOf(n);
    if (slots.isEmpty) continue;
    oslotsBuf.writeln('${n + 1}\t${_compactRanges([for (final s in slots) s + 1])}');
  }
  out['oslots.tf'] = oslotsBuf.toString();

  // 3. otext.tf (@config) with PackInfo provenance.
  final otextBuf = StringBuffer()
    ..writeln('@config')
    ..writeln('@title=${pack.info.title}')
    ..writeln('@language=${pack.info.language}')
    ..writeln('@licence=${pack.info.licence.id}')
    ..writeln('@attribution=${pack.info.attribution}')
    ..writeln('@source=${pack.info.source}');
  if (pack.info.author != null) otextBuf.writeln('@author=${pack.info.author}');
  if (pack.info.edition != null) otextBuf.writeln('@edition=${pack.info.edition}');
  if (pack.info.revision != null) otextBuf.writeln('@revision=${pack.info.revision}');
  final cfg = <String, String>{'fmt:text-orig-full': '{text}{after}', ...g.config};
  for (final e in cfg.entries) {
    if (const {
      'title',
      'language',
      'licence',
      'attribution',
      'source',
      'author',
      'edition',
      'revision',
    }.contains(e.key)) {
      continue;
    }
    otextBuf.writeln('@${e.key}=${e.value}');
  }
  out['otext.tf'] = otextBuf.toString();

  // 4. All node/token features.
  for (final name in g.nodeFeatureNames) {
    final meta = g.nodeFeatureMeta(name);
    final valueType = meta?.valueType == 'int' ? 'int' : 'str';
    final buf = StringBuffer()
      ..writeln('@node')
      ..writeln('@valueType=$valueType');
    if (meta != null && meta.description.isNotEmpty) {
      buf.writeln('@description=${meta.description}');
    }
    buf.writeln();
    // Emit compact runs of identical consecutive values.
    var runStart = -1;
    var runEnd = -1;
    String? runVal;
    void flush() {
      if (runVal == null) return;
      final esc = _escapeTf(runVal!);
      if (runStart == runEnd) {
        buf.writeln('$runStart\t$esc');
      } else {
        buf.writeln('$runStart-$runEnd\t$esc');
      }
      runVal = null;
    }

    for (var n = 0; n < g.nodeCount; n++) {
      final v = g.featureValue(name, n);
      if (v == null || v.isEmpty) {
        flush();
        continue;
      }
      final tfNode = n + 1;
      if (runVal == v && tfNode == runEnd + 1) {
        runEnd = tfNode;
      } else {
        flush();
        runStart = tfNode;
        runEnd = tfNode;
        runVal = v;
      }
    }
    flush();
    out['$name.tf'] = buf.toString();
  }

  // 5. All edge features.
  for (final name in g.edgeFeatureNames) {
    final meta = g.edgeFeatureMeta(name);
    final hasValues = meta?.hasEdgeValues ?? false;
    final buf = StringBuffer()
      ..writeln('@edge')
      ..writeln('@valueType=str');
    if (hasValues) buf.writeln('@edgeValues');
    if (meta != null && meta.description.isNotEmpty) {
      buf.writeln('@description=${meta.description}');
    }
    buf.writeln();
    for (var n = 0; n < g.nodeCount; n++) {
      final list = g.edgesOut(name, n);
      if (list.isEmpty) continue;
      final specs = [
        for (final e in list)
          if (hasValues && e.value != null && e.value!.isNotEmpty)
            '${e.to + 1}=${_escapeTf(e.value!)}'
          else
            '${e.to + 1}',
      ];
      buf.writeln('${n + 1}\t${specs.join(',')}');
    }
    out['$name.tf'] = buf.toString();
  }

  return out;
}

String _compactRanges(List<int> sorted) {
  if (sorted.isEmpty) return '';
  final parts = <String>[];
  var start = sorted.first, prev = sorted.first;
  for (var i = 1; i < sorted.length; i++) {
    final v = sorted[i];
    if (v == prev + 1) {
      prev = v;
    } else {
      parts.add(start == prev ? '$start' : '$start-$prev');
      start = prev = v;
    }
  }
  parts.add(start == prev ? '$start' : '$start-$prev');
  return parts.join(',');
}

/// Imports a TEI P5 XML document with native overlapping-hierarchy `CorpusGraph`
/// sections attached, preserving logical divisions (`div`/`p`/`l`/`s`/`cl`/`q`),
/// passages, physical page breaks (`page`), speakers, and span annotations as
/// first-class queryable nodes without altering default flat [importTei] output.
ImportResult importTeiWithGraph(
  String source,
  PackInfo info, {
  Map<String, String> entities = const {},
  bool cited = false,
  bool everyParagraph = false,
  bool lines = false,
  bool paragraphs = false,
  Set<String> starts = const {},
  void Function(XmlElement text)? prepare,
  Map<XmlElement, String>? writers,
  bool headingsAbove = false,
}) {
  final result = importTei(
    source,
    info,
    entities: entities,
    cited: cited,
    everyParagraph: everyParagraph,
    lines: lines,
    paragraphs: paragraphs,
    starts: starts,
    prepare: prepare,
    writers: writers,
    headingsAbove: headingsAbove,
  );
  attachGraphFromPackBuilder(result.pack, sourceFormat: 'tei');
  return result;
}

/// Converts ALTO/PAGE [ManuscriptPage]s into a CrispFolio pack with native
/// overlapping physical-layout `CorpusGraph` nodes (`folio`/`page`, `region`,
/// `line`, `doubt`, `note`) and bounding-box/baseline features.
ImportResult importPagesWithGraph(
  List<ManuscriptPage> pages,
  PackInfo info, {
  double doubtThreshold = 0.7,
}) {
  final result = importManuscriptPages(pages, info, doubtThreshold: doubtThreshold);
  attachGraphFromPackBuilder(result.pack, sourceFormat: 'page');
  return result;
}

/// Materializes passages, hierarchical sections, physical `page`/`line`/`region`
/// spans, speaker turns, and stand-off `annotations` already on [pack] into
/// native binary `graph.*` sections.
void attachGraphFromPackBuilder(PackBuilder pack, {String sourceFormat = 'folio'}) {
  final n = pack.tokenCount;
  if (n == 0) return;
  final gb = CorpusGraphBuilder(
    slotCount: n,
    slotType: 'word',
    config: {
      'sourceFormat': sourceFormat,
      'sectionTypes': 'section,passage',
      'sectionFeatures': 'ref,ref',
    },
  );

  // 1. Logical passages and dotted top-level sections.
  final places = pack.places;
  final sections = <String, (int, int)>{};
  for (final MapEntry(key: ref, value: (s, e)) in places.entries) {
    if (e <= s) continue;
    final pNode = gb.addContiguousNode('passage', s, e);
    gb.setNodeFeature('ref', pNode, ref, description: 'Passage reference');
    final dot = ref.indexOf('.');
    if (dot > 0) {
      final top = ref.substring(0, dot);
      final prev = sections[top];
      sections[top] = prev == null
          ? (s, e)
          : (s < prev.$1 ? s : prev.$1, e > prev.$2 ? e : prev.$2);
    }
  }
  for (final MapEntry(key: sec, value: (s, e)) in sections.entries) {
    if (e > s) {
      final sNode = gb.addContiguousNode('section', s, e);
      gb.setNodeFeature('ref', sNode, sec, description: 'Logical section');
    }
  }

  // 2. Physical page spans inferred from consecutive `page` milestone annotations.
  final pageMarks = [
    for (final a in pack.annotations)
      if (a.type == 'page') a,
  ]..sort((a, b) => a.start.compareTo(b.start));
  for (var i = 0; i < pageMarks.length; i++) {
    final cur = pageMarks[i];
    final start = cur.start.clamp(0, n - 1);
    final end = (i + 1 < pageMarks.length ? pageMarks[i + 1].start : n).clamp(start + 1, n);
    final node = gb.addContiguousNode('page', start, end);
    for (final e in cur.data.entries) {
      if (e.value.isNotEmpty) gb.setNodeFeature(e.key, node, e.value);
    }
  }

  // 3. Layout regions (grouped from consecutive `line` annotations with the same region) & lines/annotations.
  final lineAnns = [
    for (final a in pack.annotations)
      if (a.type == 'line' && a.end > a.start) a,
  ]..sort((a, b) => a.start.compareTo(b.start));
  var rStart = -1, rEnd = -1;
  String? rType;
  void flushRegion() {
    if (rType != null && rEnd > rStart) {
      final rNode = gb.addContiguousNode('region', rStart, rEnd);
      gb.setNodeFeature('region_type', rNode, rType!, description: 'Physical layout region type');
    }
    rType = null;
  }

  for (final l in lineAnns) {
    final rt = l.data['region'] ?? 'MainZone';
    if (rt == rType && l.start <= rEnd + 1) {
      if (l.end > rEnd) rEnd = l.end;
    } else {
      flushRegion();
      rType = rt;
      rStart = l.start;
      rEnd = l.end;
    }
  }
  flushRegion();

  for (final a in pack.annotations) {
    if (a.type == 'page') continue;
    final s = a.start.clamp(0, n);
    final e = (a.end <= a.start ? a.start + 1 : a.end).clamp(0, n);
    if (e <= s) continue;
    final nodeType = a.type == 'word' ? 'ann_word' : a.type;
    final node = gb.addContiguousNode(nodeType, s, e);
    for (final entry in a.data.entries) {
      if (entry.value.isNotEmpty) gb.setNodeFeature(entry.key, node, entry.value);
    }
  }

  // 4. Contiguous speaker turns if a `speaker` token layer exists.
  final builtTemp = Pack.open(pack.build());
  final speakers = builtTemp.layer('speaker');
  if (speakers != null) {
    var tStart = -1;
    String? curSpk;
    for (var t = 0; t <= n; t++) {
      final v = t < n ? speakers.value(t) : '';
      if (v != curSpk) {
        if (curSpk != null && curSpk.isNotEmpty && t > tStart) {
          final node = gb.addContiguousNode('speaker_turn', tStart, t);
          gb.setNodeFeature('speaker', node, curSpk, description: 'Attributed speaker');
        }
        curSpk = v;
        tStart = t;
      }
    }
  }

  gb.writeTo(pack);
}

/// Imports a Text-Fabric external feature module (`mod=` parity: one or more
/// `.tf` `@node`/`@edge` files, optionally with its own `otype.tf` + `oslots.tf`
/// defining additional node types) as a stand-off [GraphOverlay] (`.folio-layer`)
/// anchored to [basePack] without mutating [basePack] or mixing licences.
({Uint8List bytes, GraphOverlay overlay, List<String> warnings}) importTextFabricOverlay(
  Map<String, String> files, {
  required Pack basePack,
  required PackInfo overlayInfo,
  String? baseSha256,
}) {
  final warnings = <String>[];
  final baseGraph = CorpusGraph.of(basePack);
  final slotCount = baseGraph.slotCount;
  final parsed = <String, TfFile>{};
  Map<int, List<(int start, int end)>>? oslotsRanges;
  for (final e in files.entries) {
    final name = _featureBaseName(e.key);
    if (name.isEmpty) continue;
    if (name == 'oslots') {
      oslotsRanges = _parseOslotsRanges(e.value);
      continue;
    }
    parsed[name] = parseTfFile(name, e.value);
  }

  final builder = GraphOverlayBuilder(
    info: overlayInfo,
    baseId: basePack.info.id,
    tokenCount: slotCount,
    baseSha256: baseSha256,
    slotType: baseGraph.slotType,
    config: parsed['otext']?.metadata ?? const {},
  );
  final gb = builder.graph;
  final tfToBuilder = <int, int>{for (var s = 0; s < slotCount; s++) s + 1: s};

  // Optional module-defined non-slot node types (`otype.tf` + `oslots.tf`).
  final otype = parsed['otype'];
  if (otype != null) {
    if (otype.kind != TfFileKind.node) {
      throw const FormatException('Text-Fabric corpus requires otype.tf (@node)');
    }
    if (oslotsRanges == null) {
      throw const FormatException('Text-Fabric corpus requires oslots.tf (@edge)');
    }
    final nonSlotIds = [
      for (final e in otype.nodeValues.entries)
        if (e.key > slotCount) e.key,
    ]..sort();
    for (final tfNode in nonSlotIds) {
      final type = otype.nodeValues[tfNode]!;
      final ranges = oslotsRanges[tfNode];
      if (ranges == null || ranges.isEmpty) {
        warnings.add('Skipped overlay TF node $tfNode ($type) with empty oslots');
        continue;
      }
      if (ranges.length == 1) {
        final (ra, rb) = ranges.first;
        final start = ra < 1 ? 0 : ra - 1;
        final end = rb > slotCount ? slotCount : rb;
        if (end <= start) {
          warnings.add('Skipped overlay TF node $tfNode ($type) out of slot range');
          continue;
        }
        tfToBuilder[tfNode] = gb.addContiguousNode(type, start, end);
      } else {
        final rawSlots = <int>[];
        for (final (ra, rb) in ranges) {
          final start = ra < 1 ? 0 : ra - 1;
          final end = rb > slotCount ? slotCount : rb;
          for (var s = start; s < end; s++) {
            rawSlots.add(s);
          }
        }
        if (rawSlots.isEmpty) {
          warnings.add('Skipped overlay TF node $tfNode ($type) out of slot range');
          continue;
        }
        tfToBuilder[tfNode] = gb.addNode(type, rawSlots);
      }
    }
  }

  for (final MapEntry(key: name, value: file) in parsed.entries) {
    if (name == 'otype' || name == 'oslots' || name == 'otext') continue;
    if (file.kind == TfFileKind.node) {
      var skipped = 0;
      for (final e in file.nodeValues.entries) {
        final bId = tfToBuilder[e.key];
        if (bId == null) {
          skipped++;
          continue;
        }
        if (file.isInt) {
          final iv = int.tryParse(e.value);
          if (iv != null) {
            gb.setIntNodeFeature(name, bId, iv, description: file.description);
            continue;
          }
        }
        gb.setNodeFeature(name, bId, e.value, description: file.description);
      }
      if (skipped > 0) {
        warnings.add('Feature "$name": skipped $skipped node(s) outside overlay node domain');
      }
    } else if (file.kind == TfFileKind.edge) {
      var skipped = 0;
      for (final e in file.edgeValues.entries) {
        final from = tfToBuilder[e.key];
        if (from == null) {
          skipped += e.value.length;
          continue;
        }
        for (final target in e.value) {
          final to = tfToBuilder[target.to];
          if (to == null) {
            skipped++;
            continue;
          }
          gb.addEdge(name, from, to, value: target.value, description: file.description);
        }
      }
      if (skipped > 0) {
        warnings.add('Edge "$name": skipped $skipped edge(s) outside overlay node domain');
      }
    }
  }

  final bytes = builder.build();
  return (bytes: bytes, overlay: GraphOverlay.open(bytes), warnings: warnings);
}
