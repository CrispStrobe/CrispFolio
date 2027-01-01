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

// ---------------------------------------------------------------------------
// BaseX / eXist-db Structured TEI Extraction & Entity Co-Occurrence (DH-49)
// ---------------------------------------------------------------------------

/// One extracted structured TEI element record with its attributes, nested
/// child elements (e.g. `<quote>` + `<bibl>` inside `<cit>`), and optional
/// enclosing `<said @who>` speaker (`DH-49`).
class TeiExtractRow {
  const TeiExtractRow({
    required this.packId,
    required this.ref,
    required this.tag,
    required this.start,
    required this.end,
    required this.text,
    required this.attributes,
    this.children = const {},
    this.childAttributes = const {},
    this.speaker,
  });

  final String packId;
  final String ref;
  final String tag;
  final int start;
  final int end;
  final String text;
  final Map<String, String> attributes;
  final Map<String, String> children;
  final Map<String, Map<String, String>> childAttributes;
  final String? speaker;

  Map<String, Object?> toJson() => {
    'pack': packId,
    'ref': ref,
    'tag': tag,
    'start': start,
    'end': end,
    'text': text,
    if (attributes.isNotEmpty) 'attributes': attributes,
    if (children.isNotEmpty) 'children': children,
    if (childAttributes.isNotEmpty) 'child_attributes': childAttributes,
    if (speaker != null && speaker!.isNotEmpty) 'speaker': speaker,
  };
}

/// Tabular result of [extractTeiElements] with RFC-4180 CSV, TSV, Markdown,
/// and JSON serialization (`DH-49`).
class TeiExtractionResult {
  const TeiExtractionResult({
    required this.selector,
    required this.childTags,
    required this.rows,
    required this.totalMatched,
  });

  final String selector;
  final List<String> childTags;
  final List<TeiExtractRow> rows;
  final int totalMatched;

  List<String> get _attrColumns {
    final keys = <String>{};
    for (final r in rows) {
      keys.addAll(r.attributes.keys);
    }
    return keys.toList()..sort();
  }

  String toCsv() => _delimited(',');
  String toTsv() => _delimited('\t');

  String _delimited(String sep) {
    String cell(String s) {
      final guarded =
          s.isNotEmpty &&
              (s.startsWith('=') || s.startsWith('+') || s.startsWith('-') || s.startsWith('@'))
          ? "'$s"
          : s;
      if (sep == '\t') {
        return guarded.replaceAll('\t', ' ').replaceAll('\n', ' ').replaceAll('\r', ' ');
      }
      if (guarded.contains(',') ||
          guarded.contains('"') ||
          guarded.contains('\n') ||
          guarded.contains('\r')) {
        return '"${guarded.replaceAll('"', '""')}"';
      }
      return guarded;
    }

    final attrs = _attrColumns;
    final header = [
      'pack',
      'ref',
      'tag',
      'speaker',
      'text',
      for (final a in attrs) '@$a',
      for (final c in childTags) ...[c, '$c/@target'],
    ];
    final out = StringBuffer()..writeln(header.map(cell).join(sep));
    for (final r in rows) {
      final cells = [
        r.packId,
        r.ref,
        r.tag,
        r.speaker ?? '',
        r.text,
        for (final a in attrs) r.attributes[a] ?? '',
        for (final c in childTags) ...[
          r.children[c] ?? '',
          r.childAttributes[c]?['corresp'] ??
              r.childAttributes[c]?['target'] ??
              r.childAttributes[c]?['ref'] ??
              r.childAttributes[c]?['source'] ??
              '',
        ],
      ];
      out.writeln(cells.map(cell).join(sep));
    }
    return out.toString();
  }

  String toMarkdown() {
    String esc(String s) => s.replaceAll('|', r'\|').replaceAll('\n', ' ').trim();
    final b = StringBuffer()
      ..writeln(
        '| Pack | Ref | Tag | Speaker | Text |${childTags.isEmpty ? '' : ' ${childTags.join(' | ')} |'}',
      )
      ..writeln(
        '|---|---|---|---|---|${childTags.isEmpty ? '' : childTags.map((_) => '---|').join()}',
      );
    for (final r in rows) {
      b.write(
        '| `${esc(r.packId)}` | ${esc(r.ref)} | `<${esc(r.tag)}>` | ${esc(r.speaker ?? '')} | '
        '${esc(r.text)} |',
      );
      if (childTags.isNotEmpty) {
        for (final c in childTags) {
          final target =
              r.childAttributes[c]?['corresp'] ??
              r.childAttributes[c]?['target'] ??
              r.childAttributes[c]?['ref'] ??
              '';
          final val = r.children[c] ?? '';
          final combined = target.isEmpty ? val : (val.isEmpty ? target : '$val ($target)');
          b.write(' ${esc(combined)} |');
        }
      }
      b.writeln();
    }
    return b.toString();
  }

  Map<String, Object?> toJson() => {
    'selector': selector,
    'child_tags': childTags,
    'total_matched': totalMatched,
    'returned': rows.length,
    'rows': [for (final r in rows) r.toJson()],
  };
}

/// Extracts structured TEI element records matching [selector] across [packs],
/// capturing nested [childTags] (e.g. `quote`, `bibl`, `ref` inside `<cit>`),
/// enclosing `<said @who>` speakers, and optional regex filtering on
/// [whereAttr] or element text (`DH-49`, BaseX / eXist-db parity).
TeiExtractionResult extractTeiElements(
  List<Pack> packs,
  String selector, {
  List<String> childTags = const ['quote', 'bibl', 'ref'],
  String? whereAttr,
  String? wherePattern,
  int limit = 200,
}) {
  final parsed = StructureSelector.parse(selector);
  final pattern = (wherePattern != null && wherePattern.trim().isNotEmpty)
      ? RegExp(wherePattern.trim(), caseSensitive: false)
      : null;
  final attrFilter = whereAttr?.trim();
  final cleanChildren = [
    for (final c in childTags)
      if (c.trim().isNotEmpty) c.trim(),
  ];

  final rows = <TeiExtractRow>[];
  var total = 0;

  for (final pack in packs) {
    final struct = StructureIndex.of(pack);
    final saidSpans = struct.byTag('said');
    for (final span in struct.match(parsed)) {
      final text = span.textIn(pack);
      final children = <String, String>{};
      final childAttrs = <String, Map<String, String>>{};
      for (final tag in cleanChildren) {
        for (final other in struct.byTag(tag)) {
          if (identical(other, span)) continue;
          if (other.start >= span.start && other.end <= span.end) {
            final t = other.textIn(pack);
            if (t.isNotEmpty) {
              children[other.tag] = children.containsKey(other.tag)
                  ? '${children[other.tag]}; $t'
                  : t;
            }
            if (other.attributes.isNotEmpty) {
              childAttrs.putIfAbsent(other.tag, () => Map<String, String>.from(other.attributes));
            }
          }
        }
      }

      if (pattern != null) {
        String candidate;
        if (attrFilter == null || attrFilter.isEmpty) {
          candidate = text;
        } else if (attrFilter.contains('/@')) {
          final parts = attrFilter.split('/@');
          candidate = childAttrs[parts[0]]?[parts[1]] ?? '';
        } else {
          final key = attrFilter.startsWith('@') ? attrFilter.substring(1) : attrFilter;
          candidate = span[key] ?? '';
        }
        if (!pattern.hasMatch(candidate)) continue;
      }

      total++;
      if (rows.length >= limit) continue;

      String? speaker;
      for (final s in saidSpans) {
        if (s.start <= span.start && s.end >= span.end && (s['who'] ?? '').isNotEmpty) {
          speaker = s['who'];
          break;
        }
      }
      final pIdx = span.passageIn(pack);
      final ref = pIdx < pack.passageCount ? pack.refs[pIdx] : '';

      rows.add(
        TeiExtractRow(
          packId: pack.info.id,
          ref: ref,
          tag: span.tag,
          start: span.start,
          end: span.end,
          text: text,
          attributes: span.attributes,
          children: children,
          childAttributes: childAttrs,
          speaker: speaker,
        ),
      );
    }
  }

  return TeiExtractionResult(
    selector: selector,
    childTags: cleanChildren,
    rows: rows,
    totalMatched: total,
  );
}

/// One entity node in a [TeiCooccurrenceGraph] (`DH-49`).
typedef TeiCooccurrenceNode = ({String id, int mentions, int degree, int weightedDegree});

/// One undirected co-occurrence edge between two TEI entities (`DH-49`).
typedef TeiCooccurrenceEdge = ({String source, String target, int weight, List<String> sampleRefs});

/// Weighted undirected TEI entity/citation co-occurrence network with Gephi
/// GraphML, Graphviz DOT, and CSV exports (`DH-49`).
class TeiCooccurrenceGraph {
  const TeiCooccurrenceGraph({
    required this.tag,
    required this.groupBy,
    required this.unit,
    required this.nodes,
    required this.edges,
  });

  final String tag;
  final String groupBy;
  final String unit;
  final List<TeiCooccurrenceNode> nodes;
  final List<TeiCooccurrenceEdge> edges;

  String toGraphMl() {
    String esc(String s) => s
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
    final out = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln('<graphml xmlns="http://graphml.graphdrawing.org/xmlns">')
      ..writeln('  <key id="mentions" for="node" attr.name="mentions" attr.type="int"/>')
      ..writeln('  <key id="degree" for="node" attr.name="degree" attr.type="int"/>')
      ..writeln('  <key id="weight" for="edge" attr.name="weight" attr.type="int"/>')
      ..writeln('  <graph id="TeiCooccurrence" edgedefault="undirected">');
    for (final n in nodes) {
      out
        ..writeln('    <node id="${esc(n.id)}">')
        ..writeln('      <data key="mentions">${n.mentions}</data>')
        ..writeln('      <data key="degree">${n.degree}</data>')
        ..writeln('    </node>');
    }
    for (var i = 0; i < edges.length; i++) {
      final e = edges[i];
      out
        ..writeln('    <edge id="e$i" source="${esc(e.source)}" target="${esc(e.target)}">')
        ..writeln('      <data key="weight">${e.weight}</data>')
        ..writeln('    </edge>');
    }
    out
      ..writeln('  </graph>')
      ..writeln('</graphml>');
    return out.toString();
  }

  String toDot() {
    String esc(String s) => s.replaceAll(r'\', r'\\').replaceAll('"', r'\"');
    final out = StringBuffer('graph TeiCooccurrence {\n');
    for (final n in nodes) {
      out.writeln('  "${esc(n.id)}" [label="${esc(n.id)} (${n.mentions})"];');
    }
    for (final e in edges) {
      out.writeln(
        '  "${esc(e.source)}" -- "${esc(e.target)}" [weight=${e.weight}, label="${e.weight}"];',
      );
    }
    out.writeln('}');
    return out.toString();
  }

  String toCsv() {
    String q(String s) => '"${s.replaceAll('"', '""')}"';
    final out = StringBuffer('source,target,weight,sample_refs\n');
    for (final e in edges) {
      out.writeln('${q(e.source)},${q(e.target)},${e.weight},${q(e.sampleRefs.join('; '))}');
    }
    return out.toString();
  }

  Map<String, Object?> toJson() => {
    'tag': tag,
    'group_by': groupBy,
    'unit': unit,
    'node_count': nodes.length,
    'edge_count': edges.length,
    'nodes': [
      for (final n in nodes)
        {
          'id': n.id,
          'mentions': n.mentions,
          'degree': n.degree,
          'weighted_degree': n.weightedDegree,
        },
    ],
    'edges': [
      for (final e in edges)
        {'source': e.source, 'target': e.target, 'weight': e.weight, 'sample_refs': e.sampleRefs},
    ],
  };
}

/// Builds an undirected weighted co-occurrence network of TEI elements matching
/// [tag] (e.g. `persName`, `placeName`, `bibl`, `term`) across [packs] (`DH-49`).
///
/// Entities are keyed by [groupBy] (`text`, `@ref`, `@key`, `@corresp`, or
/// `auto` which prefers `@ref`/`@corresp`/`@key` then surface text) and linked
/// whenever they co-occur within the same [unit] (`passage` or a TEI container
/// tag such as `cit` or `said`).
TeiCooccurrenceGraph buildTeiCooccurrenceGraph(
  List<Pack> packs, {
  String tag = 'persName',
  String groupBy = 'auto',
  String unit = 'passage',
  int minWeight = 1,
}) {
  final selector = StructureSelector.parse(tag);
  final keySpec = groupBy.trim();
  final unitSpec = unit.trim();

  final mentions = <String, int>{};
  final edgeWeights = <(String, String), int>{};
  final edgeRefs = <(String, String), List<String>>{};

  String entityKey(Pack pack, StructureSpan span) {
    if (keySpec == 'auto') {
      final attr = span['ref'] ?? span['corresp'] ?? span['key'] ?? span['target'] ?? span['who'];
      if (attr != null && attr.trim().isNotEmpty) {
        final v = attr.trim();
        return v.startsWith('#') ? v.substring(1) : v;
      }
      return span.textIn(pack).trim();
    }
    if (keySpec == 'text') return span.textIn(pack).trim();
    final attrName = keySpec.startsWith('@') ? keySpec.substring(1) : keySpec;
    final v = (span[attrName] ?? '').trim();
    return v.startsWith('#') ? v.substring(1) : v;
  }

  void recordBucket(Set<String> entities, String ref) {
    final sorted = entities.toList()..sort();
    for (var i = 0; i < sorted.length; i++) {
      for (var j = i + 1; j < sorted.length; j++) {
        final key = (sorted[i], sorted[j]);
        edgeWeights[key] = (edgeWeights[key] ?? 0) + 1;
        final refs = edgeRefs.putIfAbsent(key, () => <String>[]);
        if (refs.length < 5 && ref.isNotEmpty && !refs.contains(ref)) refs.add(ref);
      }
    }
  }

  for (final pack in packs) {
    final struct = StructureIndex.of(pack);
    final spans = struct.match(selector);
    if (spans.isEmpty) continue;

    if (unitSpec == 'passage') {
      final byPassage = <int, Set<String>>{};
      for (final s in spans) {
        final k = entityKey(pack, s);
        if (k.isEmpty) continue;
        mentions[k] = (mentions[k] ?? 0) + 1;
        byPassage.putIfAbsent(s.passageIn(pack), () => <String>{}).add(k);
      }
      byPassage.forEach((pIdx, ents) {
        final ref = pIdx < pack.passageCount ? '${pack.info.id} ${pack.refs[pIdx]}' : pack.info.id;
        recordBucket(ents, ref);
      });
    } else {
      final containers = struct.byTag(unitSpec);
      for (final s in spans) {
        final k = entityKey(pack, s);
        if (k.isNotEmpty) mentions[k] = (mentions[k] ?? 0) + 1;
      }
      for (final c in containers) {
        final ents = <String>{};
        for (final s in spans) {
          if (s.start >= c.start && s.end <= c.end) {
            final k = entityKey(pack, s);
            if (k.isNotEmpty) ents.add(k);
          }
        }
        final pIdx = c.passageIn(pack);
        final ref = pIdx < pack.passageCount ? '${pack.info.id} ${pack.refs[pIdx]}' : pack.info.id;
        recordBucket(ents, ref);
      }
    }
  }

  final degree = <String, int>{};
  final weightedDegree = <String, int>{};
  final edges = <TeiCooccurrenceEdge>[];
  edgeWeights.forEach((pair, w) {
    if (w < minWeight) return;
    degree[pair.$1] = (degree[pair.$1] ?? 0) + 1;
    degree[pair.$2] = (degree[pair.$2] ?? 0) + 1;
    weightedDegree[pair.$1] = (weightedDegree[pair.$1] ?? 0) + w;
    weightedDegree[pair.$2] = (weightedDegree[pair.$2] ?? 0) + w;
    edges.add((
      source: pair.$1,
      target: pair.$2,
      weight: w,
      sampleRefs: edgeRefs[pair] ?? const [],
    ));
  });
  edges.sort((a, b) {
    final c = b.weight.compareTo(a.weight);
    return c != 0 ? c : a.source.compareTo(b.source);
  });

  final nodes =
      <TeiCooccurrenceNode>[
        for (final entry in mentions.entries)
          (
            id: entry.key,
            mentions: entry.value,
            degree: degree[entry.key] ?? 0,
            weightedDegree: weightedDegree[entry.key] ?? 0,
          ),
      ]..sort((a, b) {
        final c = b.weightedDegree.compareTo(a.weightedDegree);
        return c != 0 ? c : b.mentions.compareTo(a.mentions);
      });

  return TeiCooccurrenceGraph(
    tag: tag,
    groupBy: keySpec,
    unit: unitSpec,
    nodes: nodes,
    edges: edges,
  );
}
