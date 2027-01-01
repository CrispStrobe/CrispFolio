import 'dart:math' as math;

import 'pack.dart';

/// Annotation type used for preserved TEI structural spans inside a [Pack].
const teiStructureType = 'tei';

/// Semantic TEI elements preserved as structural spans during import.
const teiStructuralTags = {
  'cit',
  'quote',
  'q',
  'bibl',
  'ref',
  'persName',
  'placeName',
  'foreign',
  'term',
  'title',
  'rs',
  'date',
  'said',
};

/// Attributes preserved on TEI structural spans (using XML local names, so
/// `xml:lang` is stored as `lang` and `xml:id` as `id`).
const teiStructuralAttributes = {
  'type',
  'subtype',
  'corresp',
  'target',
  'ref',
  'key',
  'source',
  'who',
  'lang',
  'id',
  'ana',
  'when',
  'notBefore',
  'notAfter',
  'n',
  'role',
};

/// Keys in an [Annotation.data] map that describe placement rather than XML attributes.
const _metaKeys = {'tag', 'from', 'to', 'at'};

/// A preserved TEI structural span over tokens `[start, end)` in a [Pack].
class StructureSpan {
  StructureSpan._(this.annotation)
    : tag = annotation.data['tag'] ?? '',
      start = annotation.start,
      end = annotation.end;

  final Annotation annotation;

  /// Original TEI local element name (e.g. `cit`, `quote`, `persName`, `bibl`).
  final String tag;

  /// Start token index (inclusive) and end token index (exclusive; equals [start]
  /// for point elements such as empty `<ref target="..."/>`).
  final int start, end;

  /// Preserved XML attributes on this element.
  late final Map<String, String> attributes = Map.unmodifiable({
    for (final e in annotation.data.entries)
      if (!_metaKeys.contains(e.key)) e.key: e.value,
  });

  String? operator [](String attribute) => attributes[attribute];

  int get tokenCount => end > start ? end - start : 0;

  bool get isPoint => end <= start;

  bool containsToken(int token) => start < end && token >= start && token < end;

  bool containsSpan(int from, int to) => start < end && from >= start && to <= end && from < to;

  /// Whether [other] lies within this element's token range (excluding identity).
  bool containsStructure(StructureSpan other) {
    if (identical(this, other)) return false;
    if (start > other.start || end < other.end) return false;
    if (start == other.start && end == other.end) {
      // Nested identical ranges: child was recorded after or inside parent.
      return false;
    }
    return true;
  }

  /// Passage index where this span begins (or 0 if the pack has no passages).
  int passageIn(Pack pack) {
    if (pack.passageCount == 0) return 0;
    if (pack.tokenCount == 0) return 0;
    final at = start < pack.tokenCount ? start : pack.tokenCount - 1;
    return pack.passageOf(at);
  }

  /// Surface text of tokens `[start, end)` in [pack].
  String textIn(Pack pack) {
    if (start >= end || start >= pack.tokenCount) return '';
    final text = pack.layer('text');
    final after = pack.layer('after');
    if (text == null || after == null) return '';
    final stop = end <= pack.tokenCount ? end : pack.tokenCount;
    final out = StringBuffer();
    var passage = pack.passageOf(start);
    var passageEnd = pack.end(passage);
    for (var t = start; t < stop; t++) {
      if (t >= passageEnd) {
        passage = pack.passageOf(t);
        passageEnd = pack.end(passage);
        out.write(' ');
        out.write(pack.lead(passage));
      }
      out.write(text.value(t));
      if (t + 1 < stop) out.write(after.value(t));
    }
    return out.toString().replaceAll(_spaces, ' ').trim();
  }

  static final _spaces = RegExp(r'\s+');
}

/// One step in a [StructureSelector], e.g. `cit[type=biblical]`.
class StructureStep {
  StructureStep(this.tag, this.predicates);

  /// Tag name (`*` matches any tag).
  final String tag;

  /// Attribute constraints; a null value tests attribute presence only.
  final List<({String name, String? pattern})> predicates;

  bool matches(StructureSpan span) {
    if (tag != '*' && span.tag.toLowerCase() != tag.toLowerCase()) return false;
    for (final p in predicates) {
      final value = span[p.name];
      if (value == null || value.isEmpty) return false;
      if (p.pattern case final pattern?) {
        if (!_matchesWildcard(value, pattern)) return false;
      }
    }
    return true;
  }

  static bool _matchesWildcard(String value, String pattern) {
    if (!pattern.contains('*') && !pattern.contains('?')) {
      return value.toLowerCase() == pattern.toLowerCase();
    }
    final regex = RegExp(
      '^${pattern.splitMapJoin(_wildcard, onMatch: (m) => m[0] == '*' ? '.*' : '.', onNonMatch: RegExp.escape)}\$',
      unicode: true,
      caseSensitive: false,
    );
    return regex.hasMatch(value);
  }

  static final _wildcard = RegExp('[*?]');
}

/// Parsed structural selector such as `quote`, `cit[type=biblical]`, `persName[ref]`,
/// or `cit/bibl[corresp=*jhn*]`.
class StructureSelector {
  StructureSelector(this.steps) {
    if (steps.isEmpty) throw const FormatException('Empty structural selector');
  }

  final List<StructureStep> steps;

  static final _stepPattern = RegExp(r'^(\*|[A-Za-z_][A-Za-z0-9_:-]*)((?:\[[^\]]+\])*)$');
  static final _predPattern = RegExp(r'\[([^\]]+)\]');

  static StructureSelector parse(String source) {
    final trimmed = source.trim();
    if (trimmed.isEmpty) throw FormatException('Empty structural selector', source);
    final rawSteps = trimmed.split('/');
    final steps = <StructureStep>[];
    for (final raw in rawSteps) {
      final s = raw.trim();
      final m = _stepPattern.firstMatch(s);
      if (m == null) {
        throw FormatException('Invalid structural selector step "$s"', source);
      }
      final tag = m[1]!;
      final predText = m[2]!;
      final predicates = <({String name, String? pattern})>[];
      for (final pm in _predPattern.allMatches(predText)) {
        final body = pm[1]!.trim();
        if (body.isEmpty) throw FormatException('Empty attribute predicate', source);
        for (final part in body.split(',')) {
          final clause = part.trim();
          if (clause.isEmpty) continue;
          final eq = clause.indexOf('=');
          if (eq < 0) {
            final name = clause.startsWith('@') ? clause.substring(1) : clause;
            if (name.isEmpty) throw FormatException('Missing attribute name', source);
            predicates.add((name: name, pattern: null));
          } else {
            var name = clause.substring(0, eq).trim();
            if (name.startsWith('@')) name = name.substring(1);
            var val = clause.substring(eq + 1).trim();
            if (val.length >= 2 &&
                ((val.startsWith('"') && val.endsWith('"')) ||
                    (val.startsWith("'") && val.endsWith("'")))) {
              val = val.substring(1, val.length - 1);
            }
            if (name.isEmpty || val.isEmpty) {
              throw FormatException('Invalid attribute predicate "$clause"', source);
            }
            predicates.add((name: name, pattern: val));
          }
        }
      }
      steps.add(StructureStep(tag, predicates));
    }
    return StructureSelector(steps);
  }
}

/// Lazily indexed view of TEI structural annotations inside a [Pack].
class StructureIndex {
  StructureIndex._(this.pack) {
    final list = <StructureSpan>[];
    final byTag = <String, List<StructureSpan>>{};
    for (final a in pack.annotations) {
      if (a.type != teiStructureType) continue;
      final span = StructureSpan._(a);
      if (span.tag.isEmpty) continue;
      list.add(span);
      (byTag[span.tag.toLowerCase()] ??= []).add(span);
    }
    all = List.unmodifiable(list);
    _byTag = {for (final e in byTag.entries) e.key: List.unmodifiable(e.value)};
    _order = {for (var i = 0; i < all.length; i++) all[i]: i};
  }

  static final _cache = Expando<StructureIndex>();

  /// Returns the cached [StructureIndex] for [pack].
  static StructureIndex of(Pack pack) => _cache[pack] ??= StructureIndex._(pack);

  final Pack pack;

  /// All TEI structural spans in annotation order.
  late final List<StructureSpan> all;
  late final Map<String, List<StructureSpan>> _byTag;
  late final Map<StructureSpan, int> _order;

  bool get isEmpty => all.isEmpty;
  bool get isNotEmpty => all.isNotEmpty;

  /// Distinct TEI tag names present in this pack, sorted alphabetically.
  List<String> get tags => ({for (final s in all) s.tag}.toList()..sort());

  /// All spans with tag [tag] (case-insensitive).
  List<StructureSpan> byTag(String tag) =>
      tag == '*' ? all : (_byTag[tag.toLowerCase()] ?? const []);

  /// Whether [child] is nested inside [parent], accounting for identical token
  /// spans where an outer wrapper element was recorded around an inner element.
  bool isDescendant(StructureSpan parent, StructureSpan child) {
    if (identical(parent, child)) return false;
    if (parent.start > child.start || parent.end < child.end) return false;
    if (parent.start == child.start && parent.end == child.end) {
      // In post-order (inner closes before outer) or pre-order (outer opens before
      // inner): compare tag hierarchy / recording order. In `tei.dart`, inner inline
      // `_mark` is recorded before its closing outer `_mark`, so outer has a higher
      // index when spans match identically.
      final pIdx = _order[parent] ?? -1, cIdx = _order[child] ?? -1;
      return cIdx < pIdx;
    }
    return true;
  }

  /// All spans nested inside [parent], optionally filtered by [selector].
  List<StructureSpan> descendantsOf(StructureSpan parent, {StructureSelector? selector}) {
    final candidates = selector != null ? match(selector) : all;
    return [
      for (final c in candidates)
        if (isDescendant(parent, c)) c,
    ];
  }

  /// All spans matching [selector].
  List<StructureSpan> match(StructureSelector selector) {
    final first = selector.steps.first;
    var current = [
      for (final s in byTag(first.tag))
        if (first.matches(s)) s,
    ];
    for (var i = 1; i < selector.steps.length && current.isNotEmpty; i++) {
      final step = selector.steps[i];
      final candidates = [
        for (final s in byTag(step.tag))
          if (step.matches(s)) s,
      ];
      final next = <StructureSpan>[];
      final seen = <StructureSpan>{};
      for (final parent in current) {
        for (final child in candidates) {
          if (isDescendant(parent, child) && seen.add(child)) {
            next.add(child);
          }
        }
      }
      current = next;
    }
    return current;
  }

  /// Spans overlapping [passage].
  List<StructureSpan> inPassage(int passage) {
    if (all.isEmpty || passage < 0 || passage >= pack.passageCount) return const [];
    final pStart = pack.start(passage), pEnd = pack.end(passage);
    return [
      for (final s in all)
        if (s.isPoint ? (s.start >= pStart && s.start < pEnd) : (s.start < pEnd && s.end > pStart))
          s,
    ];
  }

  /// Whether [token] falls inside at least one span matching [selector].
  bool tokenIn(int token, StructureSelector selector) {
    for (final s in match(selector)) {
      if (s.containsToken(token)) return true;
    }
    return false;
  }

  /// Whether the entire token range `[start, end)` falls inside at least one
  /// span matching [selector].
  bool spanIn(int start, int end, StructureSelector selector) {
    for (final s in match(selector)) {
      if (s.containsSpan(start, end)) return true;
    }
    return false;
  }
}

/// One sample occurrence of a grouped structural span.
typedef StructureSample = ({String ref, String text});

/// One aggregated bucket from [aggregateStructure].
typedef StructureBucket = ({String key, int count, int tokens, List<StructureSample> samples});

/// Result of aggregating TEI structural spans in a [Pack].
class StructureAggregateResult {
  const StructureAggregateResult({
    required this.selector,
    required this.groupBy,
    required this.totalMatches,
    required this.distinctGroups,
    required this.unmatchedGroup,
    required this.buckets,
  });

  final String selector;
  final String groupBy;
  final int totalMatches;
  final int distinctGroups;
  final int unmatchedGroup;
  final List<StructureBucket> buckets;
}

/// Aggregates TEI structural spans matching [tag] (a [StructureSelector], default `*`)
/// grouped by [groupBy].
///
/// Supported [groupBy] expressions:
/// * `tag` — element name (default when [groupBy] is omitted)
/// * `text` — normalized surface text inside the span
/// * `part` — top-level section/book name of the passage
/// * `ref` — passage reference
/// * `@attr` — attribute value on the matched span (e.g. `@corresp`, `@ref`, `@type`)
/// * `child/@attr` — attribute value on a nested child span (e.g. `bibl/@corresp`)
/// * `child/text` — surface text of a nested child span (e.g. `bibl/text`)
StructureAggregateResult aggregateStructure(
  Pack pack, {
  String tag = '*',
  String? groupBy,
  int limit = 50,
  int sampleLimit = 3,
}) {
  final index = StructureIndex.of(pack);
  final selector = StructureSelector.parse(tag);
  final matched = index.match(selector);
  final effectiveGroup = (groupBy == null || groupBy.trim().isEmpty) ? 'tag' : groupBy.trim();

  // Parse groupBy expression.
  StructureSelector? childSelector;
  String? attrName;
  String mode; // 'tag' | 'text' | 'part' | 'ref' | 'attr'
  final slash = effectiveGroup.lastIndexOf('/');
  if (slash >= 0) {
    final prefix = effectiveGroup.substring(0, slash).trim();
    final leaf = effectiveGroup.substring(slash + 1).trim();
    if (prefix.isEmpty || leaf.isEmpty) {
      throw FormatException('Invalid group-by expression "$effectiveGroup"');
    }
    childSelector = StructureSelector.parse(prefix);
    if (leaf.startsWith('@')) {
      attrName = leaf.substring(1);
      if (attrName.isEmpty) throw FormatException('Missing attribute name in "$effectiveGroup"');
      mode = 'attr';
    } else if (leaf == 'text' || leaf == 'tag') {
      mode = leaf;
    } else {
      throw FormatException('Unsupported group-by leaf "$leaf" in "$effectiveGroup"');
    }
  } else if (effectiveGroup.startsWith('@')) {
    attrName = effectiveGroup.substring(1);
    if (attrName.isEmpty) throw FormatException('Missing attribute name in "$effectiveGroup"');
    mode = 'attr';
  } else if (const {'tag', 'text', 'part', 'ref'}.contains(effectiveGroup)) {
    mode = effectiveGroup;
  } else {
    throw FormatException(
      'Unsupported group-by "$effectiveGroup". Use tag, text, part, ref, @attr, or child/@attr.',
    );
  }

  String? extractValue(StructureSpan span) => switch (mode) {
    'tag' => span.tag,
    'text' => span.textIn(pack),
    'part' => pack.passageCount == 0 ? '' : pack.partOf(span.passageIn(pack)),
    'ref' => pack.passageCount == 0 ? '' : pack.refs[span.passageIn(pack)],
    'attr' => span[attrName!]?.trim(),
    _ => null,
  };

  final counts = <String, int>{};
  final tokenTotals = <String, int>{};
  final samples = <String, List<StructureSample>>{};
  var unmatchedGroup = 0;

  void record(String key, StructureSpan span) {
    counts.update(key, (n) => n + 1, ifAbsent: () => 1);
    tokenTotals.update(key, (n) => n + span.tokenCount, ifAbsent: () => span.tokenCount);
    final list = samples.putIfAbsent(key, () => []);
    if (list.length < sampleLimit) {
      final ref = pack.passageCount == 0 ? '' : pack.refs[span.passageIn(pack)];
      final snippet = span.textIn(pack);
      list.add((ref: ref, text: snippet.length > 120 ? '${snippet.substring(0, 120)}…' : snippet));
    }
  }

  for (final span in matched) {
    if (childSelector == null) {
      final value = extractValue(span);
      if (value == null || value.isEmpty) {
        unmatchedGroup++;
      } else {
        record(value, span);
      }
    } else {
      final children = index.descendantsOf(span, selector: childSelector);
      var any = false;
      for (final child in children) {
        final value = extractValue(child);
        if (value != null && value.isNotEmpty) {
          record(value, span);
          any = true;
        }
      }
      if (!any) unmatchedGroup++;
    }
  }

  final entries = counts.entries.toList()
    ..sort((a, b) {
      final byCount = b.value.compareTo(a.value);
      return byCount != 0 ? byCount : a.key.compareTo(b.key);
    });

  final buckets = [
    for (final e in entries.take(limit))
      (
        key: e.key,
        count: e.value,
        tokens: tokenTotals[e.key] ?? 0,
        samples: List<StructureSample>.unmodifiable(samples[e.key] ?? const []),
      ),
  ];

  return StructureAggregateResult(
    selector: tag,
    groupBy: effectiveGroup,
    totalMatches: matched.length,
    distinctGroups: counts.length,
    unmatchedGroup: unmatchedGroup,
    buckets: buckets,
  );
}

// ---------------------------------------------------------------------------
// 2D TEI Structural Cross-Tabulation, Chi-Square & Residuals (DH-34)
// ---------------------------------------------------------------------------

/// 2D contingency table crossing two TEI structural axes (e.g. `bibl/@corresp`
/// × `part` or `@who` × `@type`), with Pearson $\chi^2$, Cramér's $V$, and
/// standardized Pearson residuals (`BaseX` / `TXM` parity, `DH-34`).
class StructureCrossTab {
  const StructureCrossTab({
    required this.selector,
    required this.rowBy,
    required this.colBy,
    required this.rows,
    required this.cols,
    required this.counts,
    required this.rowTotals,
    required this.colTotals,
    required this.grandTotal,
    required this.chiSquare,
    required this.degreesOfFreedom,
    required this.cramersV,
    required this.residuals,
  });

  final String selector;
  final String rowBy;
  final String colBy;
  final List<String> rows;
  final List<String> cols;
  final List<List<int>> counts;
  final List<int> rowTotals;
  final List<int> colTotals;
  final int grandTotal;
  final double chiSquare;
  final int degreesOfFreedom;
  final double cramersV;

  /// Standardized Pearson residuals `(O - E) / sqrt(E)` for every cell.
  final List<List<double>> residuals;

  /// Returns a contingency map compatible with `correspondenceAnalysis(...)`.
  Map<String, Map<String, int>> toContingencyMap() => {
    for (var r = 0; r < rows.length; r++)
      rows[r]: {for (var c = 0; c < cols.length; c++) cols[c]: counts[r][c]},
  };

  String toCsv() {
    String q(String s) => '"${s.replaceAll('"', '""')}"';
    final out = StringBuffer()
      ..writeln([q('$rowBy \\ $colBy'), ...cols.map(q), '"total"'].join(','));
    for (var r = 0; r < rows.length; r++) {
      out.writeln([q(rows[r]), ...counts[r].map((n) => '$n'), '${rowTotals[r]}'].join(','));
    }
    out.writeln(['"total"', ...colTotals.map((n) => '$n'), '$grandTotal'].join(','));
    return out.toString();
  }

  String toMarkdown() {
    final out = StringBuffer()
      ..writeln('| $rowBy \\ $colBy | ${cols.join(' | ')} | Total |')
      ..writeln('|---|${cols.map((_) => '---:').join('|')}|---:|');
    for (var r = 0; r < rows.length; r++) {
      out.writeln('| ${rows[r]} | ${counts[r].join(' | ')} | ${rowTotals[r]} |');
    }
    out.writeln('| **Total** | ${colTotals.join(' | ')} | **$grandTotal** |');
    return out.toString();
  }

  Map<String, Object?> toJson() => {
    'selector': selector,
    'row_by': rowBy,
    'col_by': colBy,
    'rows': rows,
    'cols': cols,
    'counts': counts,
    'row_totals': rowTotals,
    'col_totals': colTotals,
    'grand_total': grandTotal,
    'chi_square': double.parse(chiSquare.toStringAsFixed(4)),
    'df': degreesOfFreedom,
    'cramers_v': double.parse(cramersV.toStringAsFixed(4)),
    'residuals': [
      for (final row in residuals) [for (final v in row) double.parse(v.toStringAsFixed(3))],
    ],
  };
}

({StructureSelector? child, String? attr, String mode}) _parseGroupExpr(String expr) {
  final effective = expr.trim().isEmpty ? 'tag' : expr.trim();
  final slash = effective.lastIndexOf('/');
  if (slash >= 0) {
    final prefix = effective.substring(0, slash).trim();
    final leaf = effective.substring(slash + 1).trim();
    if (prefix.isEmpty || leaf.isEmpty) {
      throw FormatException('Invalid group-by expression "$effective"');
    }
    final child = StructureSelector.parse(prefix);
    if (leaf.startsWith('@')) {
      final attr = leaf.substring(1);
      if (attr.isEmpty) throw FormatException('Missing attribute name in "$effective"');
      return (child: child, attr: attr, mode: 'attr');
    }
    if (leaf == 'text' || leaf == 'tag') {
      return (child: child, attr: null, mode: leaf);
    }
    throw FormatException('Unsupported group-by leaf "$leaf" in "$effective"');
  }
  if (effective.startsWith('@')) {
    final attr = effective.substring(1);
    if (attr.isEmpty) throw FormatException('Missing attribute name in "$effective"');
    return (child: null, attr: attr, mode: 'attr');
  }
  if (const {'tag', 'text', 'part', 'ref', 'pack'}.contains(effective)) {
    return (child: null, attr: null, mode: effective);
  }
  throw FormatException(
    'Unsupported group-by "$effective". Use tag, text, part, ref, pack, @attr, or child/@attr.',
  );
}

List<String> _extractGroupKeys(
  Pack pack,
  StructureIndex index,
  StructureSpan span,
  ({StructureSelector? child, String? attr, String mode}) parsed,
) {
  String? single(StructureSpan target) {
    switch (parsed.mode) {
      case 'tag':
        return target.tag;
      case 'text':
        return target.textIn(pack);
      case 'part':
        final p = target.passageIn(pack);
        return p < pack.passageCount ? pack.partOf(p) : '';
      case 'ref':
        final p = target.passageIn(pack);
        return p < pack.passageCount ? pack.refs[p] : '';
      case 'pack':
        return pack.info.id;
      case 'attr':
        return target[parsed.attr!]?.trim();
    }
    return null;
  }

  if (parsed.child == null) {
    final v = single(span);
    return (v == null || v.isEmpty) ? const [] : [v];
  }
  final out = <String>[];
  for (final c in index.descendantsOf(span, selector: parsed.child!)) {
    final v = single(c);
    if (v != null && v.isNotEmpty) out.add(v);
  }
  return out;
}

/// Cross-tabulates TEI structural spans matching [tag] across [packs] by
/// [rowBy] and [colBy], computing Pearson $\chi^2$, degrees of freedom,
/// Cramér's $V$, and standardized Pearson residuals (`DH-34`).
StructureCrossTab crossTabulateStructure(
  List<Pack> packs, {
  String tag = '*',
  required String rowBy,
  required String colBy,
  int maxRows = 30,
  int maxCols = 20,
}) {
  final selector = StructureSelector.parse(tag);
  final rowExpr = _parseGroupExpr(rowBy);
  final colExpr = _parseGroupExpr(colBy);

  final cellMap = <String, Map<String, int>>{};
  final rowFreq = <String, int>{};
  final colFreq = <String, int>{};

  for (final pack in packs) {
    final index = StructureIndex.of(pack);
    for (final span in index.match(selector)) {
      final rKeys = _extractGroupKeys(pack, index, span, rowExpr);
      final cKeys = _extractGroupKeys(pack, index, span, colExpr);
      for (final rk in rKeys) {
        for (final ck in cKeys) {
          final row = cellMap.putIfAbsent(rk, () => {});
          row[ck] = (row[ck] ?? 0) + 1;
          rowFreq[rk] = (rowFreq[rk] ?? 0) + 1;
          colFreq[ck] = (colFreq[ck] ?? 0) + 1;
        }
      }
    }
  }

  final rows = rowFreq.keys.toList()
    ..sort((a, b) {
      final c = rowFreq[b]!.compareTo(rowFreq[a]!);
      return c != 0 ? c : a.compareTo(b);
    });
  final cols = colFreq.keys.toList()
    ..sort((a, b) {
      final c = colFreq[b]!.compareTo(colFreq[a]!);
      return c != 0 ? c : a.compareTo(b);
    });
  final keptRows = rows.take(maxRows.clamp(1, 200)).toList();
  final keptCols = cols.take(maxCols.clamp(1, 100)).toList();

  final counts = [
    for (final rk in keptRows) [for (final ck in keptCols) cellMap[rk]?[ck] ?? 0],
  ];
  final rowTotals = [for (final row in counts) row.fold<int>(0, (s, n) => s + n)];
  final colTotals = [
    for (var c = 0; c < keptCols.length; c++)
      [for (var r = 0; r < keptRows.length; r++) counts[r][c]].fold<int>(0, (s, n) => s + n),
  ];
  final grandTotal = rowTotals.fold<int>(0, (s, n) => s + n);

  var chiSq = 0.0;
  final residuals = List.generate(
    keptRows.length,
    (_) => List<double>.filled(keptCols.length, 0.0),
  );
  if (grandTotal > 0) {
    for (var r = 0; r < keptRows.length; r++) {
      for (var c = 0; c < keptCols.length; c++) {
        final expected = (rowTotals[r] * colTotals[c]) / grandTotal;
        if (expected > 0) {
          final diff = counts[r][c] - expected;
          chiSq += (diff * diff) / expected;
          residuals[r][c] = diff / math.sqrt(expected);
        }
      }
    }
  }
  final df = math.max(0, (keptRows.length - 1) * (keptCols.length - 1));
  final minDim = math.min(keptRows.length - 1, keptCols.length - 1);
  final cramersV = (grandTotal > 0 && minDim > 0)
      ? math.sqrt((chiSq / (grandTotal * minDim)).clamp(0.0, 1.0))
      : 0.0;

  return StructureCrossTab(
    selector: tag,
    rowBy: rowBy.trim(),
    colBy: colBy.trim(),
    rows: keptRows,
    cols: keptCols,
    counts: counts,
    rowTotals: rowTotals,
    colTotals: colTotals,
    grandTotal: grandTotal,
    chiSquare: chiSq,
    degreesOfFreedom: df,
    cramersV: cramersV,
    residuals: residuals,
  );
}
