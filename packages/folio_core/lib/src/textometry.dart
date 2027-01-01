import 'dart:math' as math;

import 'corpus_graph.dart';
import 'fold.dart';
import 'pack.dart';
import 'query.dart';
import 'structure.dart';

/// Association metric for ranking collocates and Word Sketch partners.
enum AssociationMetric { logDice, mi, mi3, tScore, logLikelihood }

/// Parses a `CorpusGraph` node selector such as `clause`, `clause[typ=WayX]`,
/// or `phrase[function=Subj & det=det]`, returning matching slot indices.
Set<int> _graphSelectorSlots(Pack pack, String selector) {
  final raw = selector.trim();
  if (raw.isEmpty) return const {};
  final bracket = raw.indexOf('[');
  final nodeType = (bracket < 0 ? raw : raw.substring(0, bracket)).trim();
  if (nodeType.isEmpty) return const {};
  final preds = <({String key, String value, bool negated})>[];
  if (bracket >= 0) {
    final close = raw.lastIndexOf(']');
    final inside =
        (close > bracket ? raw.substring(bracket + 1, close) : raw.substring(bracket + 1)).trim();
    if (inside.isNotEmpty) {
      for (final clause in inside.split(RegExp(r'\s*[&,]\s*'))) {
        final c = clause.trim();
        if (c.isEmpty) continue;
        final neq = c.indexOf('!=');
        final eq = c.indexOf('=');
        if (neq > 0) {
          preds.add((
            key: c.substring(0, neq).trim(),
            value: _stripQuotes(c.substring(neq + 2).trim()),
            negated: true,
          ));
        } else if (eq > 0) {
          preds.add((
            key: c.substring(0, eq).trim(),
            value: _stripQuotes(c.substring(eq + 1).trim()),
            negated: false,
          ));
        } else {
          preds.add((key: c, value: '*', negated: false));
        }
      }
    }
  }
  final graph = CorpusGraph.of(pack);
  if (!graph.nodeTypes.contains(nodeType)) return const {};
  Iterable<int> candidates;
  if (preds.length == 1 && !preds.first.negated && !preds.first.value.contains('*')) {
    candidates = graph.nodesWithFeature(preds.first.key, preds.first.value, type: nodeType);
  } else {
    candidates = graph.nodesOfType(nodeType);
  }
  final out = <int>{};
  for (final node in candidates) {
    var ok = true;
    for (final p in preds) {
      final actual = graph.featureValue(p.key, node);
      final matches = actual != null && _wildcardMatch(actual, p.value);
      if (p.negated ? matches : !matches) {
        ok = false;
        break;
      }
    }
    if (!ok) continue;
    for (final s in graph.slotsOf(node)) {
      if (s >= 0 && s < pack.tokenCount) out.add(s);
    }
  }
  return out;
}

String _stripQuotes(String s) {
  if (s.length >= 2 &&
      ((s.startsWith('"') && s.endsWith('"')) || (s.startsWith("'") && s.endsWith("'")))) {
    return s.substring(1, s.length - 1);
  }
  return s;
}

bool _wildcardMatch(String value, String pattern) {
  if (pattern == '*') return value.isNotEmpty;
  if (!pattern.contains('*')) return value == pattern;
  final escaped = RegExp.escape(pattern).replaceAll(r'\*', '.*');
  return RegExp('^$escaped\$').hasMatch(value);
}

/// One slice of a [Subcorpus]: a [pack] optionally restricted to a part,
/// a TEI structural selector (e.g. `quote` or `cit[type=biblical]`),
/// a `CorpusGraph` node selector (e.g. `clause` or `clause[typ=WayX]`),
/// or their negations.
class SubcorpusSlice {
  const SubcorpusSlice(
    this.pack, {
    this.part,
    this.structureSelector,
    this.excludeStructure = false,
    this.graphSelector,
    this.excludeGraph = false,
  });

  final Pack pack;
  final String? part;
  final String? structureSelector;
  final bool excludeStructure;
  final String? graphSelector;
  final bool excludeGraph;

  /// Resolves the ordered token indices belonging to this slice.
  List<int> tokens() {
    var result = <int>[];
    if (part == null || part!.isEmpty) {
      for (var t = 0; t < pack.tokenCount; t++) {
        result.add(t);
      }
    } else {
      for (var p = 0; p < pack.passageCount; p++) {
        if (pack.partOf(p) == part || pack.refs[p] == part) {
          for (var t = pack.start(p); t < pack.end(p); t++) {
            result.add(t);
          }
        }
      }
    }
    if (structureSelector != null && structureSelector!.trim().isNotEmpty) {
      final sel = StructureSelector.parse(structureSelector!);
      final spans = StructureIndex.of(pack).match(sel);
      if (spans.isEmpty) {
        if (!excludeStructure) return const [];
      } else {
        final mask = List<bool>.filled(pack.tokenCount, false);
        for (final s in spans) {
          final stop = s.end <= pack.tokenCount ? s.end : pack.tokenCount;
          for (var t = s.start; t < stop; t++) {
            mask[t] = true;
          }
        }
        result = [
          for (final t in result)
            if (mask[t] != excludeStructure) t,
        ];
      }
    }
    if (graphSelector != null && graphSelector!.trim().isNotEmpty) {
      final slots = _graphSelectorSlots(pack, graphSelector!);
      if (slots.isEmpty) {
        if (!excludeGraph) return const [];
      } else {
        result = [
          for (final t in result)
            if (slots.contains(t) != excludeGraph) t,
        ];
      }
    }
    return result;
  }
}

/// A named virtual subcorpus spanning one or more packs, parts, TEI tags,
/// or `CorpusGraph` nodes.
class Subcorpus {
  const Subcorpus(this.name, this.slices);

  final String name;
  final List<SubcorpusSlice> slices;

  factory Subcorpus.ofPacks(String name, List<Pack> packs, {String? structure, String? graphNode}) {
    final trimmed = structure?.trim() ?? '';
    final neg = trimmed.startsWith('-');
    final sel = trimmed.isEmpty ? null : (neg ? trimmed.substring(1) : trimmed);
    final trimmedGraph = graphNode?.trim() ?? '';
    final negGraph = trimmedGraph.startsWith('-');
    final graphSel = trimmedGraph.isEmpty
        ? null
        : (negGraph ? trimmedGraph.substring(1) : trimmedGraph);
    return Subcorpus(name, [
      for (final p in packs)
        SubcorpusSlice(
          p,
          structureSelector: sel,
          excludeStructure: neg,
          graphSelector: graphSel,
          excludeGraph: negGraph,
        ),
    ]);
  }
}

/// Lexical richness summary for a text or subcorpus.
typedef LexicalRichness = ({
  int tokens,
  int types,
  int hapax,
  double ttr,
  double mattr,
  int mattrWindow,
});

/// Computes token count, type count, hapax legomena, TTR, and length-independent
/// Moving-Average Type-Token Ratio (MATTR) over [subcorpus].
LexicalRichness lexicalRichness(Subcorpus subcorpus, {bool? lemmas, int mattrWindow = 50}) {
  final sequence = <String>[];
  final counts = <String, int>{};
  for (final slice in subcorpus.slices) {
    final pack = slice.pack;
    final useLemmas = lemmas ?? pack.layerNames.contains('lemma~');
    final layer = useLemmas
        ? (pack.layer('lemma~') ?? pack.layer('form')!)
        : (pack.layer('word') ?? pack.layer('form')!);
    for (final t in slice.tokens()) {
      final key = layer.value(t);
      if (key.isEmpty) continue;
      sequence.add(key);
      counts.update(key, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  final total = sequence.length;
  final types = counts.length;
  var hapax = 0;
  for (final c in counts.values) {
    if (c == 1) hapax++;
  }
  final ttr = total == 0 ? 0.0 : types / total;

  // Moving-Average Type-Token Ratio (Covington & McFall 2010).
  final w = math.min(math.max(1, mattrWindow), math.max(1, total));
  double mattr;
  if (total == 0) {
    mattr = 0.0;
  } else if (total <= w) {
    mattr = ttr;
  } else {
    final windowCounts = <String, int>{};
    for (var i = 0; i < w; i++) {
      windowCounts.update(sequence[i], (n) => n + 1, ifAbsent: () => 1);
    }
    var sumTtr = windowCounts.length / w;
    final windows = total - w + 1;
    for (var i = w; i < total; i++) {
      final leaving = sequence[i - w];
      final n = windowCounts[leaving]! - 1;
      if (n == 0) {
        windowCounts.remove(leaving);
      } else {
        windowCounts[leaving] = n;
      }
      windowCounts.update(sequence[i], (n) => n + 1, ifAbsent: () => 1);
      sumTtr += windowCounts.length / w;
    }
    mattr = sumTtr / windows;
  }

  return (tokens: total, types: types, hapax: hapax, ttr: ttr, mattr: mattr, mattrWindow: w);
}

/// Dispersion metrics for a query/term across corpus parts.
typedef DispersionResult = ({
  int totalMatches,
  int totalWords,
  int partsCount,
  int partsWithHits,
  double juillandD,
  double griesDP,
  List<({String part, int matches, int words, double per10k})> parts,
});

/// Computes Juilland's D (1 = perfectly even, 0 = concentrated in one part) and
/// Gries's Deviation of Proportions DP (0 = perfectly even, ~1 = concentrated)
/// for [hits] across the structural parts of [pack].
DispersionResult computeDispersion(Pack pack, List<Hit> hits) {
  final partOrder = <String>[];
  final wordsByPart = <String, int>{};
  final hitsByPart = <String, int>{};
  for (var p = 0; p < pack.passageCount; p++) {
    final part = pack.partOf(p);
    if (!wordsByPart.containsKey(part)) partOrder.add(part);
    wordsByPart.update(
      part,
      (n) => n + (pack.end(p) - pack.start(p)),
      ifAbsent: () => pack.end(p) - pack.start(p),
    );
  }
  for (final h in hits) {
    final part = pack.partOf(h.passage);
    hitsByPart.update(part, (n) => n + h.spans.length, ifAbsent: () => h.spans.length);
  }
  final totalWords = wordsByPart.values.fold(0, (a, b) => a + b);
  final totalHits = hitsByPart.values.fold(0, (a, b) => a + b);
  final n = partOrder.length;
  var partsWithHits = 0;
  final rates = <double>[];
  var dpSum = 0.0;
  final rows = <({String part, int matches, int words, double per10k})>[];

  for (final part in partOrder) {
    final w = wordsByPart[part] ?? 0;
    final m = hitsByPart[part] ?? 0;
    if (m > 0) partsWithHits++;
    final rate = w == 0 ? 0.0 : m * 10000.0 / w;
    rates.add(rate);
    if (totalHits > 0 && totalWords > 0) {
      final observed = m / totalHits;
      final expected = w / totalWords;
      dpSum += (observed - expected).abs();
    }
    rows.add((part: part, matches: m, words: w, per10k: rate));
  }

  double juillandD = 0.0;
  if (n > 1 && totalHits > 0) {
    final mean = rates.fold(0.0, (a, b) => a + b) / n;
    if (mean > 0) {
      final variance = rates.fold(0.0, (s, r) => s + (r - mean) * (r - mean)) / n;
      final cv = math.sqrt(variance) / mean;
      juillandD = (1.0 - cv / math.sqrt(n - 1)).clamp(0.0, 1.0);
    }
  } else if (n == 1 && totalHits > 0) {
    juillandD = 1.0;
  }

  final griesDP = (0.5 * dpSum).clamp(0.0, 1.0);
  return (
    totalMatches: totalHits,
    totalWords: totalWords,
    partsCount: n,
    partsWithHits: partsWithHits,
    juillandD: juillandD,
    griesDP: griesDP,
    parts: rows,
  );
}

/// One collocate scored with multiple corpus-linguistics association measures.
typedef CollocationScore = ({
  String word,
  int cooccurrence,
  int corpusFreq,
  double logDice,
  double mi,
  double mi3,
  double tScore,
  double logLikelihood,
});

/// Computes standard corpus association statistics for a pair `(f_xy, f_x, f_y, N)`.
({double logDice, double mi, double mi3, double tScore, double logLikelihood}) associationScores({
  required int fxy,
  required int fx,
  required int fy,
  required int totalTokens,
}) {
  if (fxy <= 0 || fx <= 0 || fy <= 0 || totalTokens <= 0) {
    return (logDice: 0, mi: 0, mi3: 0, tScore: 0, logLikelihood: 0);
  }
  final n = totalTokens.toDouble();
  final o11 = fxy.toDouble();
  final e11 = (fx * fy) / n;
  final log2 = math.ln2;

  final logDice = 14.0 + math.log((2.0 * o11) / (fx + fy)) / log2;
  final mi = e11 > 0 ? math.log(o11 / e11) / log2 : 0.0;
  final mi3 = e11 > 0 ? math.log((o11 * o11 * o11) / (fx * fy) * n) / log2 : 0.0;
  final tScore = (o11 - e11) / math.sqrt(o11);

  // Dunning 2x2 contingency log-likelihood G^2.
  final o12 = math.max(0.0, fx - o11);
  final o21 = math.max(0.0, fy - o11);
  final o22 = math.max(0.0, n - fx - fy + o11);
  final r1 = o11 + o12, r2 = o21 + o22;
  final c1 = o11 + o21, c2 = o12 + o22;
  double term(double o, double e) => o > 0 && e > 0 ? o * math.log(o / e) : 0.0;
  final g2 =
      2.0 *
      (term(o11, r1 * c1 / n) +
          term(o12, r1 * c2 / n) +
          term(o21, r2 * c1 / n) +
          term(o22, r2 * c2 / n));

  return (logDice: logDice, mi: mi, mi3: mi3, tScore: tScore, logLikelihood: g2);
}

/// Computes multi-metric collocations around [query] across all [packs].
List<CollocationScore> collocationsFor(
  List<Pack> packs,
  Query query, {
  int window = 5,
  AssociationMetric sortBy = AssociationMetric.logDice,
  int minFreq = 2,
  int limit = 40,
  bool? lemmas,
}) {
  final wholeCounts = <String, int>{};
  final shownForm = <String, String>{};
  final coocCounts = <String, int>{};
  var totalTokens = 0;
  var nodeFreq = 0;

  for (final pack in packs) {
    final useLemmas = lemmas ?? pack.layerNames.contains('lemma~');
    final keys = useLemmas
        ? (pack.layer('lemma~') ?? pack.layer('form')!)
        : (pack.layer('word') ?? pack.layer('form')!);
    final shown = pack.layer(useLemmas && pack.hasLayer('lemma') ? 'lemma' : 'text')!;
    for (var t = 0; t < pack.tokenCount; t++) {
      final k = keys.value(t);
      if (k.isEmpty) continue;
      totalTokens++;
      wholeCounts.update(k, (n) => n + 1, ifAbsent: () => 1);
      shownForm.putIfAbsent(k, () => shown.value(t));
    }

    final hits = query.run(pack);
    for (final h in hits) {
      final pStart = pack.start(h.passage);
      final pEnd = pack.end(h.passage);
      for (final s in h.spans) {
        nodeFreq++;
        final left = math.max(pStart, s.start - window);
        final right = math.min(pEnd, s.end + window);
        final seenInWindow = <String>{};
        for (var t = left; t < right; t++) {
          if (t >= s.start && t < s.end) continue;
          final k = keys.value(t);
          if (k.isEmpty) continue;
          if (seenInWindow.add(k)) {
            coocCounts.update(k, (n) => n + 1, ifAbsent: () => 1);
          }
        }
      }
    }
  }

  final out = <CollocationScore>[];
  coocCounts.forEach((key, fxy) {
    if (fxy < minFreq) return;
    final fy = wholeCounts[key] ?? fxy;
    final scores = associationScores(fxy: fxy, fx: nodeFreq, fy: fy, totalTokens: totalTokens);
    out.add((
      word: shownForm[key] ?? key,
      cooccurrence: fxy,
      corpusFreq: fy,
      logDice: scores.logDice,
      mi: scores.mi,
      mi3: scores.mi3,
      tScore: scores.tScore,
      logLikelihood: scores.logLikelihood,
    ));
  });

  double rankKey(CollocationScore c) => switch (sortBy) {
    AssociationMetric.logDice => c.logDice,
    AssociationMetric.mi => c.mi,
    AssociationMetric.mi3 => c.mi3,
    AssociationMetric.tScore => c.tScore,
    AssociationMetric.logLikelihood => c.logLikelihood,
  };

  out.sort((a, b) {
    final cmp = rankKey(b).compareTo(rankKey(a));
    return cmp != 0 ? cmp : b.cooccurrence.compareTo(a.cooccurrence);
  });
  return out.take(limit).toList();
}

/// One partner word inside a grammatical relation column of a [WordSketchResult].
typedef WordSketchPartner = ({
  String word,
  int count,
  double logDice,
  String? sampleRef,
  String? sampleText,
});

/// Dependency-grouped Word Sketch (Sketch Engine style) for a target lemma/word.
class WordSketchResult {
  const WordSketchResult({
    required this.target,
    required this.totalOccurrences,
    required this.hasSyntax,
    required this.relations,
  });

  final String target;
  final int totalOccurrences;
  final bool hasSyntax;
  final Map<String, List<WordSketchPartner>> relations;
}

/// Builds a Sketch Engine-style Word Sketch for [word] across [packs].
///
/// Uses Universal Dependencies `head` + `deprel` (or `syntax`) layers when present
/// to group collocates by grammatical relation (`nsubj`, `obj`, `amod`, `obl`,
/// `nsubj_of`, `obj_of`, etc.) ranked by LogDice. Falls back to immediate left/right
/// positional context (`preceded_by`, `followed_by`) when syntax layers are absent.
WordSketchResult wordSketch(List<Pack> packs, String word, {int limitPerRelation = 15}) {
  final targetLower = word.trim();
  if (targetLower.isEmpty) {
    return WordSketchResult(
      target: word,
      totalOccurrences: 0,
      hasSyntax: false,
      relations: const {},
    );
  }

  var hasSyntax = false;
  var totalTarget = 0;
  final relCounts = <String, Map<String, int>>{};
  final relTotals = <String, int>{};
  final partnerTotals = <String, int>{};
  final shown = <String, String>{};
  final samples = <String, ({String ref, String text})>{};

  void addPair(String rel, String partnerKey, String partnerShown, Pack pack, int passage) {
    relTotals.update(rel, (n) => n + 1, ifAbsent: () => 1);
    final byPartner = relCounts.putIfAbsent(rel, () => {});
    byPartner.update(partnerKey, (n) => n + 1, ifAbsent: () => 1);
    partnerTotals.update(partnerKey, (n) => n + 1, ifAbsent: () => 1);
    shown.putIfAbsent(partnerKey, () => partnerShown);
    samples.putIfAbsent(
      '$rel\u0000$partnerKey',
      () => (ref: pack.refs[passage], text: pack.passageText(passage)),
    );
  }

  for (final pack in packs) {
    final lang = pack.info.language;
    final foldedTarget = fold(targetLower, lang);
    final useLemmas = pack.hasLayer('lemma~') || pack.hasLayer('lemma');
    final keys = useLemmas
        ? (pack.layer('lemma~') ?? pack.layer('lemma')!)
        : (pack.layer('form') ?? pack.layer('text')!);
    final display = pack.layer(useLemmas && pack.hasLayer('lemma') ? 'lemma' : 'text')!;
    final headLayer = pack.layer('head');
    final deprelLayer = pack.layer('relation') ?? pack.layer('deprel') ?? pack.layer('role');
    final packHasSyntax = headLayer != null && deprelLayer != null;
    if (packHasSyntax) hasSyntax = true;

    String normAt(int t) {
      final v = keys.value(t);
      return keys.name.endsWith('~') || keys.name == 'form' ? v : fold(v, lang);
    }

    for (var p = 0; p < pack.passageCount; p++) {
      final pStart = pack.start(p), pEnd = pack.end(p);
      // Canonical CrispFolio `head` layer uses 0-based absolute token indices (empty for root).
      int? resolveHead(int t) {
        final raw = headLayer!.value(t).trim();
        if (raw.isEmpty) return null;
        final parsed = int.tryParse(raw);
        if (parsed == null || parsed < 0 || parsed >= pack.tokenCount || parsed == t) return null;
        return parsed;
      }

      for (var t = pStart; t < pEnd; t++) {
        final isTarget = normAt(t) == foldedTarget;
        if (isTarget) totalTarget++;
        if (!packHasSyntax) {
          if (!isTarget) continue;
          if (t > pStart) {
            final k = normAt(t - 1);
            if (k.isNotEmpty) addPair('preceded_by', k, display.value(t - 1), pack, p);
          }
          if (t + 1 < pEnd) {
            final k = normAt(t + 1);
            if (k.isNotEmpty) addPair('followed_by', k, display.value(t + 1), pack, p);
          }
          continue;
        }

        final dep = deprelLayer.value(t).trim();
        if (dep.isEmpty || dep == 'punct' || dep == 'root') continue;
        final h = resolveHead(t);
        if (h == null) continue;
        if (isTarget) {
          // Target is dependent of `h` via `dep` (e.g. target is `nsubj` of verb `h`).
          final hk = normAt(h);
          if (hk.isNotEmpty) addPair('${dep}_of', hk, display.value(h), pack, p);
        } else if (normAt(h) == foldedTarget) {
          // `t` is dependent of target `h` via `dep` (e.g. `amod` modifying target).
          final tk = normAt(t);
          if (tk.isNotEmpty) addPair(dep, tk, display.value(t), pack, p);
        }
      }
    }
  }

  final relations = <String, List<WordSketchPartner>>{};
  final relKeys = relCounts.keys.toList()..sort();
  for (final rel in relKeys) {
    final fRel = relTotals[rel] ?? 1;
    final partners = <WordSketchPartner>[];
    relCounts[rel]!.forEach((k, fxy) {
      final fy = partnerTotals[k] ?? fxy;
      final logDice = 14.0 + math.log((2.0 * fxy) / (fRel + fy)) / math.ln2;
      final sample = samples['$rel\u0000$k'];
      partners.add((
        word: shown[k] ?? k,
        count: fxy,
        logDice: logDice,
        sampleRef: sample?.ref,
        sampleText: sample?.text,
      ));
    });
    partners.sort((a, b) {
      final c = b.logDice.compareTo(a.logDice);
      return c != 0 ? c : b.count.compareTo(a.count);
    });
    relations[rel] = partners.take(limitPerRelation).toList();
  }

  return WordSketchResult(
    target: word,
    totalOccurrences: totalTarget,
    hasSyntax: hasSyntax,
    relations: relations,
  );
}

/// Result of Correspondence Analysis (TXM / Greenacre lexical factor map).
class CorrespondenceAnalysisResult {
  const CorrespondenceAnalysisResult({
    required this.eigenvalues,
    required this.explainedInertia,
    required this.rowCoords,
    required this.colCoords,
  });

  final List<double> eigenvalues;
  final List<double> explainedInertia;
  final Map<String, List<double>> rowCoords;
  final Map<String, List<double>> colCoords;
}

/// Pure-Dart Correspondence Analysis via Jacobi eigendecomposition of the
/// standardized residual Gram matrix $S^T S$ (or $S S^T$ when rows < cols).
///
/// [table] maps each row label (e.g. text/part/subcorpus) to a map of
/// column label (word/lemma) -> frequency count.
CorrespondenceAnalysisResult correspondenceAnalysis(
  Map<String, Map<String, int>> table, {
  int dims = 2,
  int maxColumns = 100,
}) {
  final rowLabels = [
    for (final e in table.entries)
      if (e.value.values.any((v) => v > 0)) e.key,
  ];
  if (rowLabels.length < 2) {
    return const CorrespondenceAnalysisResult(
      eigenvalues: [],
      explainedInertia: [],
      rowCoords: {},
      colCoords: {},
    );
  }

  // Select top [maxColumns] non-zero columns by total frequency.
  final colTotalsMap = <String, int>{};
  for (final r in rowLabels) {
    table[r]!.forEach((col, n) {
      if (n > 0) colTotalsMap.update(col, (v) => v + n, ifAbsent: () => n);
    });
  }
  final colEntries = colTotalsMap.entries.toList()
    ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key));
  final colLabels = [for (final e in colEntries.take(maxColumns)) e.key];
  if (colLabels.length < 2) {
    return const CorrespondenceAnalysisResult(
      eigenvalues: [],
      explainedInertia: [],
      rowCoords: {},
      colCoords: {},
    );
  }

  final m = rowLabels.length;
  final n = colLabels.length;
  final counts = List.generate(m, (i) {
    final row = table[rowLabels[i]]!;
    return List<double>.generate(n, (j) => (row[colLabels[j]] ?? 0).toDouble());
  });

  var grandTotal = 0.0;
  final rowMass = List<double>.filled(m, 0);
  final colMass = List<double>.filled(n, 0);
  for (var i = 0; i < m; i++) {
    for (var j = 0; j < n; j++) {
      final v = counts[i][j];
      rowMass[i] += v;
      colMass[j] += v;
      grandTotal += v;
    }
  }
  if (grandTotal <= 0) {
    return const CorrespondenceAnalysisResult(
      eigenvalues: [],
      explainedInertia: [],
      rowCoords: {},
      colCoords: {},
    );
  }
  for (var i = 0; i < m; i++) {
    rowMass[i] /= grandTotal;
  }
  for (var j = 0; j < n; j++) {
    colMass[j] /= grandTotal;
  }

  // Standardized residual matrix S[i][j] = (P_ij - r_i c_j) / sqrt(r_i c_j).
  final s = List.generate(m, (i) {
    return List<double>.generate(n, (j) {
      final ri = rowMass[i], cj = colMass[j];
      if (ri <= 0 || cj <= 0) return 0.0;
      final pij = counts[i][j] / grandTotal;
      return (pij - ri * cj) / math.sqrt(ri * cj);
    });
  });

  // Eigendecompose the smaller Gram matrix (m x m if m <= n, else n x n).
  final rowGram = m <= n;
  final d = rowGram ? m : n;
  final gram = List.generate(d, (_) => List<double>.filled(d, 0));
  if (rowGram) {
    for (var a = 0; a < m; a++) {
      for (var b = a; b < m; b++) {
        var dot = 0.0;
        for (var j = 0; j < n; j++) {
          dot += s[a][j] * s[b][j];
        }
        gram[a][b] = gram[b][a] = dot;
      }
    }
  } else {
    for (var a = 0; a < n; a++) {
      for (var b = a; b < n; b++) {
        var dot = 0.0;
        for (var i = 0; i < m; i++) {
          dot += s[i][a] * s[i][b];
        }
        gram[a][b] = gram[b][a] = dot;
      }
    }
  }

  final (:values, :vectors) = _jacobiEigen(gram);
  final order = [for (var i = 0; i < d; i++) i]..sort((a, b) => values[b].compareTo(values[a]));

  final totalInertia = values.fold(0.0, (sum, v) => sum + (v > 1e-12 ? v : 0.0));
  final maxRank = math.min(dims, math.min(m, n) - 1);
  final kept = <int>[];
  for (final idx in order) {
    if (kept.length >= maxRank) break;
    if (values[idx] > 1e-12) kept.add(idx);
  }

  final eigenvalues = [for (final k in kept) values[k]];
  final explainedInertia = [
    for (final ev in eigenvalues) totalInertia > 0 ? (ev / totalInertia) * 100.0 : 0.0,
  ];
  final rowCoords = {for (final r in rowLabels) r: List<double>.filled(kept.length, 0)};
  final colCoords = {for (final c in colLabels) c: List<double>.filled(kept.length, 0)};

  for (var axis = 0; axis < kept.length; axis++) {
    final k = kept[axis];
    final sigma = math.sqrt(values[k]);
    if (rowGram) {
      // u = vectors[*][k]; v = (S^T u) / sigma
      final vVec = List<double>.filled(n, 0);
      for (var j = 0; j < n; j++) {
        var acc = 0.0;
        for (var i = 0; i < m; i++) {
          acc += s[i][j] * vectors[i][k];
        }
        vVec[j] = sigma > 0 ? acc / sigma : 0.0;
      }
      for (var i = 0; i < m; i++) {
        rowCoords[rowLabels[i]]![axis] = rowMass[i] > 0
            ? (sigma * vectors[i][k]) / math.sqrt(rowMass[i])
            : 0.0;
      }
      for (var j = 0; j < n; j++) {
        colCoords[colLabels[j]]![axis] = colMass[j] > 0
            ? (sigma * vVec[j]) / math.sqrt(colMass[j])
            : 0.0;
      }
    } else {
      // v = vectors[*][k]; u = (S v) / sigma
      final uVec = List<double>.filled(m, 0);
      for (var i = 0; i < m; i++) {
        var acc = 0.0;
        for (var j = 0; j < n; j++) {
          acc += s[i][j] * vectors[j][k];
        }
        uVec[i] = sigma > 0 ? acc / sigma : 0.0;
      }
      for (var i = 0; i < m; i++) {
        rowCoords[rowLabels[i]]![axis] = rowMass[i] > 0
            ? (sigma * uVec[i]) / math.sqrt(rowMass[i])
            : 0.0;
      }
      for (var j = 0; j < n; j++) {
        colCoords[colLabels[j]]![axis] = colMass[j] > 0
            ? (sigma * vectors[j][k]) / math.sqrt(colMass[j])
            : 0.0;
      }
    }
  }

  return CorrespondenceAnalysisResult(
    eigenvalues: eigenvalues,
    explainedInertia: explainedInertia,
    rowCoords: rowCoords,
    colCoords: colCoords,
  );
}

/// Classical Jacobi eigenvalue algorithm for small symmetric matrices.
({List<double> values, List<List<double>> vectors}) _jacobiEigen(List<List<double>> input) {
  final n = input.length;
  final a = [
    for (final row in input) [...row],
  ];
  final v = List.generate(n, (i) => List<double>.generate(n, (j) => i == j ? 1.0 : 0.0));
  final maxIter = math.max(100, n * n * 20);

  for (var iter = 0; iter < maxIter; iter++) {
    var p = 0, q = 1;
    var maxOff = 0.0;
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        final val = a[i][j].abs();
        if (val > maxOff) {
          maxOff = val;
          p = i;
          q = j;
        }
      }
    }
    if (maxOff < 1e-11) break;

    final app = a[p][p], aqq = a[q][q], apq = a[p][q];
    final tau = (aqq - app) / (2.0 * apq);
    final t = tau >= 0
        ? 1.0 / (tau + math.sqrt(1.0 + tau * tau))
        : -1.0 / (-tau + math.sqrt(1.0 + tau * tau));
    final c = 1.0 / math.sqrt(1.0 + t * t);
    final s = t * c;

    a[p][p] = app - t * apq;
    a[q][q] = aqq + t * apq;
    a[p][q] = a[q][p] = 0.0;
    for (var k = 0; k < n; k++) {
      if (k == p || k == q) continue;
      final akp = a[k][p], akq = a[k][q];
      a[k][p] = a[p][k] = c * akp - s * akq;
      a[k][q] = a[q][k] = s * akp + c * akq;
    }
    for (var k = 0; k < n; k++) {
      final vkp = v[k][p], vkq = v[k][q];
      v[k][p] = c * vkp - s * vkq;
      v[k][q] = s * vkp + c * vkq;
    }
  }

  return (values: [for (var i = 0; i < n; i++) a[i][i]], vectors: v);
}

/// One partner comparison inside a [SketchDiffResult] grammatical relation.
typedef SketchDiffEntry = ({
  String word,
  int countA,
  int countB,
  double logDiceA,
  double logDiceB,
  double deltaLogDice,
});

/// Side-by-side Sketch Engine-style Sketch Diff comparing two target words
/// (or the same word across two subcorpora) by grammatical relation (DH-17).
class SketchDiffResult {
  const SketchDiffResult({
    required this.wordA,
    required this.wordB,
    required this.occurrencesA,
    required this.occurrencesB,
    required this.hasSyntax,
    required this.relations,
  });

  final String wordA;
  final String wordB;
  final int occurrencesA;
  final int occurrencesB;
  final bool hasSyntax;
  final Map<String, List<SketchDiffEntry>> relations;
}

/// Compares grammatical partners of [wordA] in [packs] against [wordB] in
/// [packsB] (defaulting to [packs]), ranked by `|deltaLogDice|` within each
/// grammatical relation.
SketchDiffResult sketchDiff(
  List<Pack> packs,
  String wordA,
  String wordB, {
  List<Pack>? packsB,
  int limitPerRelation = 15,
}) {
  final a = wordSketch(packs, wordA, limitPerRelation: limitPerRelation * 2);
  final b = wordSketch(packsB ?? packs, wordB, limitPerRelation: limitPerRelation * 2);
  final relNames = <String>{...a.relations.keys, ...b.relations.keys}.toList()..sort();
  final relations = <String, List<SketchDiffEntry>>{};

  for (final rel in relNames) {
    final mapA = {for (final p in a.relations[rel] ?? const <WordSketchPartner>[]) p.word: p};
    final mapB = {for (final p in b.relations[rel] ?? const <WordSketchPartner>[]) p.word: p};
    final words = <String>{...mapA.keys, ...mapB.keys};
    final entries = <SketchDiffEntry>[
      for (final w in words)
        (
          word: w,
          countA: mapA[w]?.count ?? 0,
          countB: mapB[w]?.count ?? 0,
          logDiceA: mapA[w]?.logDice ?? 0.0,
          logDiceB: mapB[w]?.logDice ?? 0.0,
          deltaLogDice: (mapA[w]?.logDice ?? 0.0) - (mapB[w]?.logDice ?? 0.0),
        ),
    ];
    entries.sort((x, y) {
      final d = y.deltaLogDice.abs().compareTo(x.deltaLogDice.abs());
      if (d != 0) return d;
      return (y.countA + y.countB).compareTo(x.countA + x.countB);
    });
    if (entries.isNotEmpty) {
      relations[rel] = entries.take(limitPerRelation).toList();
    }
  }

  return SketchDiffResult(
    wordA: wordA,
    wordB: wordB,
    occurrencesA: a.totalOccurrences,
    occurrencesB: b.totalOccurrences,
    hasSyntax: a.hasSyntax || b.hasSyntax,
    relations: relations,
  );
}

/// One weighted collocation edge in a [CollocationNetwork] (#LancsBox GraphColl style).
typedef CollocationEdge = ({String source, String target, int cooccurrence, double score, int hop});

/// 1-hop or 2-hop weighted collocation network around a seed term (DH-17).
class CollocationNetwork {
  const CollocationNetwork({
    required this.seed,
    required this.metric,
    required this.nodes,
    required this.nodeDepth,
    required this.edges,
  });

  final String seed;
  final AssociationMetric metric;
  final List<String> nodes;
  final Map<String, int> nodeDepth;
  final List<CollocationEdge> edges;

  String toDot() {
    String q(String s) => '"${s.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';
    final buf = StringBuffer()..writeln('graph CollocationNetwork {');
    for (final n in nodes) {
      final d = nodeDepth[n] ?? 1;
      buf.writeln('  ${q(n)} [depth=$d];');
    }
    for (final e in edges) {
      buf.writeln(
        '  ${q(e.source)} -- ${q(e.target)} '
        '[weight=${e.score.toStringAsFixed(3)}, label="${e.score.toStringAsFixed(1)} (${e.cooccurrence})"];',
      );
    }
    buf.writeln('}');
    return buf.toString();
  }

  String toGraphMl() {
    String esc(String s) => s
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
    final buf = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln('<graphml xmlns="http://graphml.graphdrawing.org/xmlns">')
      ..writeln('  <key id="d0" for="node" attr.name="label" attr.type="string"/>')
      ..writeln('  <key id="d1" for="node" attr.name="depth" attr.type="int"/>')
      ..writeln('  <key id="d2" for="edge" attr.name="score" attr.type="double"/>')
      ..writeln('  <key id="d3" for="edge" attr.name="cooccurrence" attr.type="int"/>')
      ..writeln('  <graph id="CollocationNetwork" edgedefault="undirected">');
    final idOf = {for (var i = 0; i < nodes.length; i++) nodes[i]: 'n$i'};
    for (final n in nodes) {
      buf
        ..writeln('    <node id="${idOf[n]}">')
        ..writeln('      <data key="d0">${esc(n)}</data>')
        ..writeln('      <data key="d1">${nodeDepth[n] ?? 1}</data>')
        ..writeln('    </node>');
    }
    for (var i = 0; i < edges.length; i++) {
      final e = edges[i];
      buf
        ..writeln('    <edge id="e$i" source="${idOf[e.source]}" target="${idOf[e.target]}">')
        ..writeln('      <data key="d2">${e.score.toStringAsFixed(4)}</data>')
        ..writeln('      <data key="d3">${e.cooccurrence}</data>')
        ..writeln('    </edge>');
    }
    buf
      ..writeln('  </graph>')
      ..writeln('</graphml>');
    return buf.toString();
  }
}

/// Builds a `#LancsBox` GraphColl-style 1-hop or 2-hop weighted collocation
/// network around [seed] across [packs].
CollocationNetwork collocationNetwork(
  List<Pack> packs,
  String seed, {
  int depth = 2,
  int window = 5,
  int maxNeighbors = 6,
  AssociationMetric metric = AssociationMetric.logDice,
  int minFreq = 1,
}) {
  final root = seed.trim();
  if (root.isEmpty || packs.isEmpty) {
    return CollocationNetwork(
      seed: seed,
      metric: metric,
      nodes: const [],
      nodeDepth: const {},
      edges: const [],
    );
  }
  final useLemmas = packs.any((p) => p.layerNames.contains('lemma~'));
  Query queryFor(String term) {
    final cleaned = term.replaceAll('"', '').trim();
    final expr = useLemmas && !cleaned.contains(':') ? 'lemma:$cleaned' : '"$cleaned"';
    try {
      return Query.parse(expr);
    } catch (_) {
      return Query.parse(cleaned);
    }
  }

  double metricVal(CollocationScore c) => switch (metric) {
    AssociationMetric.logDice => c.logDice,
    AssociationMetric.mi => c.mi,
    AssociationMetric.mi3 => c.mi3,
    AssociationMetric.tScore => c.tScore,
    AssociationMetric.logLikelihood => c.logLikelihood,
  };

  final nodes = <String>[root];
  final nodeDepth = <String, int>{root: 0};
  final edges = <CollocationEdge>[];
  final seenEdges = <String>{};
  final maxDepth = depth.clamp(1, 2);

  var frontier = <String>[root];
  for (var hop = 1; hop <= maxDepth; hop++) {
    final nextFrontier = <String>[];
    final cap = hop == 1 ? maxNeighbors : math.max(3, maxNeighbors ~/ 2);
    for (final src in frontier) {
      final collocates = collocationsFor(
        packs,
        queryFor(src),
        window: window,
        sortBy: metric,
        minFreq: minFreq,
        limit: cap + 2,
      );
      var added = 0;
      for (final c in collocates) {
        if (c.word.toLowerCase() == src.toLowerCase()) continue;
        final pairKey = src.compareTo(c.word) <= 0 ? '$src\u0000${c.word}' : '${c.word}\u0000$src';
        if (!seenEdges.add(pairKey)) continue;
        if (!nodeDepth.containsKey(c.word)) {
          nodeDepth[c.word] = hop;
          nodes.add(c.word);
          nextFrontier.add(c.word);
        }
        edges.add((
          source: src,
          target: c.word,
          cooccurrence: c.cooccurrence,
          score: metricVal(c),
          hop: hop,
        ));
        added++;
        if (added >= cap) break;
      }
    }
    frontier = nextFrontier;
  }

  return CollocationNetwork(
    seed: root,
    metric: metric,
    nodes: nodes,
    nodeDepth: nodeDepth,
    edges: edges,
  );
}

// ---------------------------------------------------------------------------
// Keyness / Specificities (AntConc Keywords + TXM Specificities, DH-21)
// ---------------------------------------------------------------------------

double _round4(double v) => v.isFinite ? double.parse(v.toStringAsFixed(4)) : 0.0;

/// Linguistic feature unit for keyness and Document-Feature Matrix extraction (DH-35/36).
enum FeatureUnit { auto, lemma, word, pos, morph, deprel, bigram, trigram }

/// Extracts an ordered stream of feature strings from [tokens] in [pack]
/// according to [unit].
List<String> extractFeatureStream(Pack pack, List<int> tokens, FeatureUnit unit, {bool? lemmas}) {
  if (tokens.isEmpty) return const [];
  final effective = unit == FeatureUnit.auto
      ? ((lemmas ?? pack.layerNames.contains('lemma~')) ? FeatureUnit.lemma : FeatureUnit.word)
      : unit;

  Layer? primaryLayer() => switch (effective) {
    FeatureUnit.lemma => pack.layer('lemma~') ?? pack.layer('form'),
    FeatureUnit.word || FeatureUnit.auto => pack.layer('word') ?? pack.layer('form'),
    FeatureUnit.pos => pack.layer('pos') ?? pack.layer('upos'),
    FeatureUnit.morph => pack.layer('morph') ?? pack.layer('feats'),
    FeatureUnit.deprel => pack.layer('relation') ?? pack.layer('deprel'),
    FeatureUnit.bigram || FeatureUnit.trigram =>
      (lemmas ?? pack.layerNames.contains('lemma~'))
          ? (pack.layer('lemma~') ?? pack.layer('form'))
          : (pack.layer('word') ?? pack.layer('form')),
  };

  final layer = primaryLayer();
  if (layer == null) return const [];

  if (effective == FeatureUnit.morph) {
    final out = <String>[];
    for (final t in tokens) {
      final raw = layer.value(t).trim();
      if (raw.isEmpty || raw == '_') continue;
      for (final part in raw.split('|')) {
        final p = part.trim();
        if (p.isNotEmpty) out.add(p);
      }
    }
    return out;
  }

  final base = <String>[
    for (final t in tokens)
      if (layer.value(t).trim().isNotEmpty) layer.value(t).trim(),
  ];
  if (effective == FeatureUnit.bigram || effective == FeatureUnit.trigram) {
    final n = effective == FeatureUnit.bigram ? 2 : 3;
    if (base.length < n) return const [];
    return [for (var i = 0; i <= base.length - n; i++) base.sublist(i, i + n).join(' ')];
  }
  return base;
}

/// Ranking criterion for [corpusKeyness].
enum KeynessSort { logLikelihood, logRatio, percentDiff, welchT }

/// One keyword / specificity entry comparing a target subcorpus to a reference,
/// pairing corpus-level significance ($G^2$, BIC) and effect size (Log Ratio, %DIFF)
/// with document-level dispersion (Range %, Gries's $DP$, and Welch's $t$-test) (DH-36).
typedef KeynessItem = ({
  String term,
  int targetCount,
  int referenceCount,
  double targetPer10k,
  double referencePer10k,
  double logLikelihood,
  double logRatio,
  double percentDiff,
  double bic,
  double targetRangePct,
  double referenceRangePct,
  double griesDp,
  double welchT,
  double welchP,
});

/// Full keyness / specificity comparison result between two subcorpora.
class KeynessResult {
  const KeynessResult({
    required this.targetName,
    required this.referenceName,
    required this.targetTokens,
    required this.referenceTokens,
    required this.sortBy,
    required this.items,
    this.unit = FeatureUnit.auto,
    this.targetSegments = 0,
    this.referenceSegments = 0,
  });

  final String targetName;
  final String referenceName;
  final int targetTokens;
  final int referenceTokens;
  final KeynessSort sortBy;
  final List<KeynessItem> items;
  final FeatureUnit unit;
  final int targetSegments;
  final int referenceSegments;

  /// Positive keywords (over-represented in target relative to reference).
  List<KeynessItem> get positive => [
    for (final i in items)
      if (i.logLikelihood > 0) i,
  ];

  /// Negative keywords (under-represented in target relative to reference).
  List<KeynessItem> get negative => [
    for (final i in items)
      if (i.logLikelihood < 0) i,
  ];

  Map<String, Object?> toJson() => {
    'target': targetName,
    'reference': referenceName,
    'target_tokens': targetTokens,
    'reference_tokens': referenceTokens,
    'target_segments': targetSegments,
    'reference_segments': referenceSegments,
    'unit': unit.name,
    'sort': sortBy.name,
    'items': [
      for (final i in items)
        {
          'term': i.term,
          'target_count': i.targetCount,
          'reference_count': i.referenceCount,
          'target_per_10k': _round4(i.targetPer10k),
          'reference_per_10k': _round4(i.referencePer10k),
          'log_likelihood': _round4(i.logLikelihood),
          'log_ratio': _round4(i.logRatio),
          'percent_diff': _round4(i.percentDiff),
          'bic': _round4(i.bic),
          'target_range_pct': _round4(i.targetRangePct),
          'reference_range_pct': _round4(i.referenceRangePct),
          'gries_dp': _round4(i.griesDp),
          'welch_t': _round4(i.welchT),
          'welch_p': _round4(i.welchP),
        },
    ],
  };
}

/// Computes AntConc / `#LancsBox` / R `quanteda`-style **dispersion-aware Keyness**
/// between [target] and [reference] subcorpora using signed Dunning Log-Likelihood ($G^2$),
/// Hardie's Log Ratio ($\log_2(f_1 / f_2)$), %DIFF, BIC, document/segment range %,
/// Gries's $DP$, and document-level Welch's $t$-test across any [FeatureUnit] (DH-36).
KeynessResult corpusKeyness(
  Subcorpus target,
  Subcorpus reference, {
  bool? lemmas,
  FeatureUnit unit = FeatureUnit.auto,
  int minTargetCount = 1,
  int minTotalCount = 2,
  bool includeNegative = true,
  KeynessSort sortBy = KeynessSort.logLikelihood,
  int limit = 50,
}) {
  // Split a subcorpus into document/part segments so dispersion & Welch's t work
  // both for multi-text subcorpora and single-text comparisons.
  List<List<String>> segmentFeatures(Subcorpus sc) {
    final segs = <List<String>>[];
    if (sc.slices.length >= 2) {
      for (final slice in sc.slices) {
        final feats = extractFeatureStream(slice.pack, slice.tokens(), unit, lemmas: lemmas);
        if (feats.isNotEmpty) segs.add(feats);
      }
      return segs;
    }
    if (sc.slices.isEmpty) return const [];
    final slice = sc.slices.single;
    final feats = extractFeatureStream(slice.pack, slice.tokens(), unit, lemmas: lemmas);
    if (feats.isEmpty) return const [];
    final k = math.min(10, math.max(1, feats.length ~/ 25));
    if (k <= 1) return [feats];
    final step = (feats.length / k).ceil();
    for (var i = 0; i < feats.length; i += step) {
      segs.add(feats.sublist(i, math.min(feats.length, i + step)));
    }
    return segs;
  }

  ({Map<String, int> totals, int totalTokens, List<Map<String, int>> segMaps, List<int> segLens})
  tally(List<List<String>> segs) {
    final totals = <String, int>{};
    final segMaps = <Map<String, int>>[];
    final segLens = <int>[];
    var total = 0;
    for (final s in segs) {
      final m = <String, int>{};
      for (final w in s) {
        m[w] = (m[w] ?? 0) + 1;
        totals[w] = (totals[w] ?? 0) + 1;
        total++;
      }
      segMaps.add(m);
      segLens.add(s.length);
    }
    return (totals: totals, totalTokens: total, segMaps: segMaps, segLens: segLens);
  }

  final tStats = tally(segmentFeatures(target));
  final rStats = tally(segmentFeatures(reference));
  final n1 = tStats.totalTokens;
  final n2 = rStats.totalTokens;
  if (n1 == 0 || n2 == 0) {
    return KeynessResult(
      targetName: target.name,
      referenceName: reference.name,
      targetTokens: n1,
      referenceTokens: n2,
      sortBy: sortBy,
      items: const [],
      unit: unit,
      targetSegments: tStats.segMaps.length,
      referenceSegments: rStats.segMaps.length,
    );
  }

  final totalN = n1 + n2;
  final vocab = <String>{...tStats.totals.keys, if (includeNegative) ...rStats.totals.keys};
  final items = <KeynessItem>[];
  final tSegCount = tStats.segMaps.length;
  final rSegCount = rStats.segMaps.length;

  for (final term in vocab) {
    final a = tStats.totals[term] ?? 0;
    final b = rStats.totals[term] ?? 0;
    if (a + b < minTotalCount) continue;
    if (!includeNegative && a < minTargetCount) continue;
    if (includeNegative && a < minTargetCount && b < minTargetCount) continue;

    final e1 = n1 * (a + b) / totalN;
    final e2 = n2 * (a + b) / totalN;
    final g2Raw =
        2.0 *
        ((a > 0 && e1 > 0 ? a * math.log(a / e1) : 0.0) +
            (b > 0 && e2 > 0 ? b * math.log(b / e2) : 0.0));
    final rel1 = a / n1;
    final rel2 = b / n2;
    final signedG2 = rel1 >= rel2 ? g2Raw : -g2Raw;

    // Hardie (2014) Log Ratio with 0.5 smoothing for zero cells so effect size stays finite.
    final smoothRel1 = (a == 0 ? 0.5 : a.toDouble()) / n1;
    final smoothRel2 = (b == 0 ? 0.5 : b.toDouble()) / n2;
    final logRatio = math.log(smoothRel1 / smoothRel2) / math.ln2;

    // Gabrielatos & Marchi %DIFF with tiny denominator floor for zero reference counts.
    final norm1 = rel1 * 10000.0;
    final norm2 = rel2 * 10000.0;
    final denom = norm2 > 0 ? norm2 : (0.5 / n2) * 10000.0;
    final pctDiff = ((norm1 - norm2) / denom) * 100.0;
    final bic = g2Raw - math.log(totalN);

    // Document/segment range % and Gries's DP across target segments.
    var tPresent = 0;
    var dpSum = 0.0;
    final tPer10kSeries = <double>[];
    for (var i = 0; i < tSegCount; i++) {
      final c = tStats.segMaps[i][term] ?? 0;
      if (c > 0) tPresent++;
      final segN = tStats.segLens[i];
      tPer10kSeries.add(segN > 0 ? (c / segN) * 10000.0 : 0.0);
      if (a > 0 && segN > 0) {
        final obsShare = c / a;
        final expShare = segN / n1;
        dpSum += (obsShare - expShare).abs();
      }
    }
    var rPresent = 0;
    final rPer10kSeries = <double>[];
    for (var i = 0; i < rSegCount; i++) {
      final c = rStats.segMaps[i][term] ?? 0;
      if (c > 0) rPresent++;
      final segN = rStats.segLens[i];
      rPer10kSeries.add(segN > 0 ? (c / segN) * 10000.0 : 0.0);
    }

    final tRange = tSegCount > 0 ? (tPresent / tSegCount) * 100.0 : 0.0;
    final rRange = rSegCount > 0 ? (rPresent / rSegCount) * 100.0 : 0.0;
    final griesDp = a > 0 ? (0.5 * dpSum).clamp(0.0, 1.0) : 1.0;
    final welch = welchTTest(tPer10kSeries, rPer10kSeries);

    items.add((
      term: term,
      targetCount: a,
      referenceCount: b,
      targetPer10k: norm1,
      referencePer10k: norm2,
      logLikelihood: signedG2,
      logRatio: logRatio,
      percentDiff: pctDiff,
      bic: bic,
      targetRangePct: tRange,
      referenceRangePct: rRange,
      griesDp: griesDp,
      welchT: welch.tStat,
      welchP: welch.pValue,
    ));
  }

  items.sort((x, y) {
    final c = switch (sortBy) {
      KeynessSort.logLikelihood => y.logLikelihood.abs().compareTo(x.logLikelihood.abs()),
      KeynessSort.logRatio => y.logRatio.abs().compareTo(x.logRatio.abs()),
      KeynessSort.percentDiff => y.percentDiff.abs().compareTo(x.percentDiff.abs()),
      KeynessSort.welchT => y.welchT.abs().compareTo(x.welchT.abs()),
    };
    return c != 0 ? c : x.term.compareTo(y.term);
  });

  return KeynessResult(
    targetName: target.name,
    referenceName: reference.name,
    targetTokens: n1,
    referenceTokens: n2,
    sortBy: sortBy,
    items: limit > 0 && items.length > limit ? items.sublist(0, limit) : items,
    unit: unit,
    targetSegments: tSegCount,
    referenceSegments: rSegCount,
  );
}

// ---------------------------------------------------------------------------
// Distributional Thesaurus (Sketch Engine Thesaurus parity, DH-21)
// ---------------------------------------------------------------------------

/// One distributionally similar word returned by [distributionalThesaurus].
typedef ThesaurusEntry = ({
  String word,
  double similarity,
  int frequency,
  List<String> sharedFeatures,
});

/// Result of [distributionalThesaurus] for a target lemma or word.
class ThesaurusResult {
  const ThesaurusResult({
    required this.word,
    required this.frequency,
    required this.usedSyntax,
    required this.entries,
  });

  final String word;
  final int frequency;
  final bool usedSyntax;
  final List<ThesaurusEntry> entries;

  Map<String, Object?> toJson() => {
    'word': word,
    'frequency': frequency,
    'used_syntax': usedSyntax,
    'entries': [
      for (final e in entries)
        {
          'word': e.word,
          'similarity': _round4(e.similarity),
          'frequency': e.frequency,
          'shared_features': e.sharedFeatures,
        },
    ],
  };
}

/// Builds a Sketch Engine–style **Distributional Thesaurus** for [targetWord]
/// across [packs].
///
/// Each vocabulary item is represented by a weighted vector of contextual
/// features (`relation:partner` when UD `head`/`relation` layers are present,
/// or positional `L:partner` / `R:partner` collocates within ±[window] tokens
/// otherwise). Candidates are ranked by cosine similarity against [targetWord]'s
/// feature profile, surfacing near-synonyms and paradigmatic equivalents.
ThesaurusResult distributionalThesaurus(
  List<Pack> packs,
  String targetWord, {
  int window = 3,
  int minFreq = 1,
  int limit = 20,
}) {
  final targetKey = targetWord.trim();
  if (targetKey.isEmpty || packs.isEmpty) {
    return ThesaurusResult(word: targetWord, frequency: 0, usedSyntax: false, entries: const []);
  }

  final lang = packs.first.info.language;
  final foldedTarget = fold(targetKey, lang);
  final profiles = <String, Map<String, double>>{};
  final freqs = <String, int>{};
  final displayFor = <String, String>{};
  var usedSyntax = false;

  void addFeature(String itemKey, String feature) {
    final map = profiles[itemKey] ??= {};
    map[feature] = (map[feature] ?? 0.0) + 1.0;
  }

  for (final pack in packs) {
    final useLemmas = pack.hasLayer('lemma~') || pack.hasLayer('lemma');
    final keyLayer = useLemmas
        ? (pack.layer('lemma~') ?? pack.layer('lemma')!)
        : (pack.layer('word') ?? pack.layer('form')!);
    final dispLayer = useLemmas
        ? (pack.layer('lemma') ?? keyLayer)
        : (pack.layer('text') ?? keyLayer);
    final headLayer = pack.layer('head');
    final relLayer = pack.layer('relation') ?? pack.layer('deprel');
    final hasSyntax = headLayer != null && relLayer != null;
    if (hasSyntax) usedSyntax = true;

    for (var p = 0; p < pack.passageCount; p++) {
      final pStart = pack.start(p), pEnd = pack.end(p);
      for (var t = pStart; t < pEnd; t++) {
        final rawKey = keyLayer.value(t).trim();
        if (rawKey.isEmpty) continue;
        final key = fold(rawKey, pack.info.language);
        if (key.isEmpty) continue;
        freqs[key] = (freqs[key] ?? 0) + 1;
        displayFor.putIfAbsent(key, () => dispLayer.value(t).trim());

        if (hasSyntax) {
          final h = int.tryParse(headLayer.value(t).trim());
          final rel = relLayer.value(t).trim();
          if (h != null && h >= pStart && h < pEnd && h != t && rel.isNotEmpty && rel != 'punct') {
            final hRaw = keyLayer.value(h).trim();
            final hKey = fold(hRaw, pack.info.language);
            if (hKey.isNotEmpty) {
              addFeature(key, '${rel}_of:$hKey');
              addFeature(hKey, '$rel:$key');
            }
          }
        } else {
          final lo = math.max(pStart, t - window);
          final hi = math.min(pEnd - 1, t + window);
          for (var j = lo; j <= hi; j++) {
            if (j == t) continue;
            final nRaw = keyLayer.value(j).trim();
            final nKey = fold(nRaw, pack.info.language);
            if (nKey.isEmpty || nKey == key) continue;
            final dir = j < t ? 'L' : 'R';
            addFeature(key, '$dir:$nKey');
          }
        }
      }
    }
  }

  final targetProfile = profiles[foldedTarget];
  final targetFreq = freqs[foldedTarget] ?? 0;
  if (targetProfile == null || targetProfile.isEmpty) {
    return ThesaurusResult(
      word: targetWord,
      frequency: targetFreq,
      usedSyntax: usedSyntax,
      entries: const [],
    );
  }

  // Weight features with log(1 + count) to dampen high-frequency dominance.
  Map<String, double> weighted(Map<String, double> raw) => {
    for (final e in raw.entries) e.key: math.log(1.0 + e.value),
  };

  final wTarget = weighted(targetProfile);
  var targetNorm = 0.0;
  for (final v in wTarget.values) {
    targetNorm += v * v;
  }
  targetNorm = math.sqrt(targetNorm);
  if (targetNorm == 0) {
    return ThesaurusResult(
      word: targetWord,
      frequency: targetFreq,
      usedSyntax: usedSyntax,
      entries: const [],
    );
  }

  final entries = <ThesaurusEntry>[];
  profiles.forEach((candKey, candProfile) {
    if (candKey == foldedTarget) return;
    final f = freqs[candKey] ?? 0;
    if (f < minFreq || candProfile.isEmpty) return;

    final wCand = weighted(candProfile);
    var dot = 0.0;
    var candNorm = 0.0;
    final shared = <(String, double)>[];
    for (final e in wCand.entries) {
      candNorm += e.value * e.value;
      final tv = wTarget[e.key];
      if (tv != null) {
        final contrib = tv * e.value;
        dot += contrib;
        shared.add((e.key, contrib));
      }
    }
    if (dot <= 0 || candNorm <= 0) return;
    final sim = dot / (targetNorm * math.sqrt(candNorm));
    shared.sort((a, b) => b.$2.compareTo(a.$2));
    entries.add((
      word: displayFor[candKey] ?? candKey,
      similarity: sim,
      frequency: f,
      sharedFeatures: [for (final s in shared.take(5)) s.$1],
    ));
  });

  entries.sort((a, b) {
    final c = b.similarity.compareTo(a.similarity);
    return c != 0 ? c : b.frequency.compareTo(a.frequency);
  });

  return ThesaurusResult(
    word: displayFor[foldedTarget] ?? targetWord,
    frequency: targetFreq,
    usedSyntax: usedSyntax,
    entries: limit > 0 && entries.length > limit ? entries.sublist(0, limit) : entries,
  );
}

// ---------------------------------------------------------------------------
// Word Trends / Lexical Trajectories (Voyant Tools Trends parity, DH-21)
// ---------------------------------------------------------------------------

/// Relative-frequency trajectory for one query term across corpus segments.
class WordTrendSeries {
  const WordTrendSeries({
    required this.query,
    required this.counts,
    required this.relativePer10k,
    required this.totalCount,
  });

  final String query;
  final List<int> counts;
  final List<double> relativePer10k;
  final int totalCount;

  Map<String, Object?> toJson() => {
    'query': query,
    'total': totalCount,
    'counts': counts,
    'relative_per_10k': [for (final r in relativePer10k) _round4(r)],
  };
}

/// Multi-series Voyant-style word-frequency trend table across sequential
/// segments (or named work parts / packs).
class WordTrendsResult {
  const WordTrendsResult({
    required this.segmentLabels,
    required this.segmentTokens,
    required this.series,
  });

  final List<String> segmentLabels;
  final List<int> segmentTokens;
  final List<WordTrendSeries> series;

  Map<String, Object?> toJson() => {
    'segments': [
      for (var i = 0; i < segmentLabels.length; i++)
        {'label': segmentLabels[i], 'tokens': segmentTokens[i]},
    ],
    'series': [for (final s in series) s.toJson()],
  };
}

/// Computes Voyant-style relative-frequency trajectories for each query in
/// [queries] across [packs], partitioned either into [segments] equal-sized
/// sequential bins (`byPart == false`) or by structural parts / packs
/// (`byPart == true`).
WordTrendsResult wordTrends(
  List<Pack> packs,
  List<String> queries, {
  int segments = 10,
  bool byPart = false,
}) {
  final cleanedQueries = [
    for (final q in queries)
      if (q.trim().isNotEmpty) q.trim(),
  ];
  if (packs.isEmpty || cleanedQueries.isEmpty) {
    return const WordTrendsResult(segmentLabels: [], segmentTokens: [], series: []);
  }

  // Build ordered list of (label, List<(Pack, int token)>).
  final binLabels = <String>[];
  final binCounts = <int>[];
  final tokenToBin = <Pack, List<int>>{};

  if (byPart) {
    final partIndex = <String, int>{};
    for (final pack in packs) {
      final map = List<int>.filled(pack.tokenCount, -1);
      final singlePack = packs.length == 1;
      for (var p = 0; p < pack.passageCount; p++) {
        final rawPart = pack.partOf(p);
        final label = singlePack
            ? (rawPart.isNotEmpty ? rawPart : pack.refs[p])
            : (rawPart.isNotEmpty ? '${pack.info.id}:$rawPart' : pack.info.title);
        final b = partIndex.putIfAbsent(label, () {
          binLabels.add(label);
          binCounts.add(0);
          return binLabels.length - 1;
        });
        for (var t = pack.start(p); t < pack.end(p); t++) {
          map[t] = b;
          binCounts[b]++;
        }
      }
      tokenToBin[pack] = map;
    }
  } else {
    var totalTokens = 0;
    for (final p in packs) {
      totalTokens += p.tokenCount;
    }
    if (totalTokens == 0) {
      return const WordTrendsResult(segmentLabels: [], segmentTokens: [], series: []);
    }
    final k = segments.clamp(1, math.min(50, totalTokens));
    for (var i = 0; i < k; i++) {
      binLabels.add('S${i + 1}');
      binCounts.add(0);
    }
    var globalPos = 0;
    for (final pack in packs) {
      final map = List<int>.filled(pack.tokenCount, 0);
      for (var t = 0; t < pack.tokenCount; t++) {
        final b = ((globalPos * k) ~/ totalTokens).clamp(0, k - 1).toInt();
        map[t] = b;
        binCounts[b]++;
        globalPos++;
      }
      tokenToBin[pack] = map;
    }
  }

  final binCount = binLabels.length;
  final outSeries = <WordTrendSeries>[];

  for (final rawQ in cleanedQueries) {
    final counts = List<int>.filled(binCount, 0);
    var total = 0;
    for (final pack in packs) {
      final map = tokenToBin[pack]!;
      final qText = !rawQ.contains(':') && !rawQ.contains('[') && pack.layerNames.contains('lemma~')
          ? 'lemma:$rawQ'
          : rawQ;
      Query parsed;
      try {
        parsed = Query.parse(qText);
      } catch (_) {
        parsed = Query.parse(rawQ);
      }
      for (final hit in parsed.run(pack)) {
        for (final span in hit.spans) {
          if (span.start >= 0 && span.start < map.length) {
            final b = map[span.start];
            if (b >= 0 && b < binCount) {
              counts[b]++;
              total++;
            }
          }
        }
      }
    }
    final rel = [
      for (var i = 0; i < binCount; i++)
        binCounts[i] == 0 ? 0.0 : (counts[i] / binCounts[i]) * 10000.0,
    ];
    outSeries.add(
      WordTrendSeries(query: rawQ, counts: counts, relativePer10k: rel, totalCount: total),
    );
  }

  return WordTrendsResult(segmentLabels: binLabels, segmentTokens: binCounts, series: outSeries);
}

// ---------------------------------------------------------------------------
// N-Grams, Lexical Bundles & Skip-Grams (AntConc / #LancsBox / TXM, DH-25)
// ---------------------------------------------------------------------------

/// One recurring contiguous n-gram or skip-gram lexical bundle.
typedef NgramEntry = ({
  String ngram,
  List<String> tokens,
  int count,
  int range,
  double per10k,
  double pmi,
});

/// N-gram / skip-gram extraction result with CSV and JSON export.
class NgramResult {
  const NgramResult({
    required this.n,
    required this.maxSkip,
    required this.totalTokens,
    required this.rangeUnits,
    required this.entries,
  });

  final int n;
  final int maxSkip;
  final int totalTokens;
  final int rangeUnits;
  final List<NgramEntry> entries;

  Map<String, Object?> toJson() => {
    'n': n,
    'max_skip': maxSkip,
    'total_tokens': totalTokens,
    'range_units': rangeUnits,
    'entries': [
      for (final e in entries)
        {
          'ngram': e.ngram,
          'tokens': e.tokens,
          'count': e.count,
          'range': e.range,
          'per_10k': _round4(e.per10k),
          'pmi': _round4(e.pmi),
        },
    ],
  };

  String toCsv() {
    String q(String s) => '"${s.replaceAll('"', '""')}"';
    final out = StringBuffer('ngram,count,range,per_10k,pmi\n');
    for (final e in entries) {
      out.writeln('${q(e.ngram)},${e.count},${e.range},${_round4(e.per10k)},${_round4(e.pmi)}');
    }
    return out.toString();
  }
}

/// Extracts contiguous [n]-grams (`maxSkip == 0`) or [maxSkip]-skip [n]-grams
/// across [packs], reporting corpus frequency, dispersion range across texts or
/// work parts, normalized rate per 10,000 tokens, and joint PMI cohesion.
NgramResult corpusNgrams(
  List<Pack> packs, {
  int n = 3,
  int maxSkip = 0,
  String? contains,
  String? startsWith,
  String? structure,
  String? graphNode,
  int minFreq = 2,
  int minRange = 1,
  bool? lemmas,
  int limit = 50,
}) {
  final size = n.clamp(2, 6);
  final skip = maxSkip.clamp(0, 3);
  if (packs.isEmpty) {
    return NgramResult(n: size, maxSkip: skip, totalTokens: 0, rangeUnits: 0, entries: const []);
  }

  final lang = packs.first.info.language;
  final filterContains = (contains?.trim().isEmpty ?? true) ? null : fold(contains!.trim(), lang);
  final filterStarts = (startsWith?.trim().isEmpty ?? true) ? null : fold(startsWith!.trim(), lang);
  final subcorpus =
      ((structure?.trim().isNotEmpty ?? false) || (graphNode?.trim().isNotEmpty ?? false))
      ? Subcorpus.ofPacks('ngrams', packs, structure: structure, graphNode: graphNode)
      : null;

  final unigrams = <String, int>{};
  final counts = <String, int>{};
  final displayFor = <String, List<String>>{};
  final rangeMap = <String, Set<String>>{};
  final units = <String>{};
  var totalTokens = 0;

  void emitCombos(
    List<String> keys,
    List<String> displays,
    int startIdx,
    int remainingSkip,
    List<int> chosen,
    String unitId,
  ) {
    if (chosen.length == size) {
      final chosenKeys = [for (final i in chosen) keys[i]];
      if (filterStarts != null && chosenKeys.first != filterStarts) return;
      if (filterContains != null && !chosenKeys.contains(filterContains)) return;
      final gramKey = chosenKeys.join('\u0000');
      counts[gramKey] = (counts[gramKey] ?? 0) + 1;
      displayFor.putIfAbsent(gramKey, () => [for (final i in chosen) displays[i]]);
      (rangeMap[gramKey] ??= <String>{}).add(unitId);
      return;
    }
    final need = size - chosen.length;
    final maxNext = math.min(keys.length - need, startIdx + remainingSkip);
    for (var next = startIdx; next <= maxNext; next++) {
      chosen.add(next);
      emitCombos(keys, displays, next + 1, remainingSkip - (next - startIdx), chosen, unitId);
      chosen.removeLast();
    }
  }

  final singlePack = packs.length == 1;
  for (var pi = 0; pi < packs.length; pi++) {
    final pack = packs[pi];
    final allowed = subcorpus?.slices[pi].tokens().toSet();
    final useLemmas = lemmas ?? pack.layerNames.contains('lemma~');
    final keyLayer = useLemmas
        ? (pack.layer('lemma~') ?? pack.layer('form')!)
        : (pack.layer('word') ?? pack.layer('form')!);
    final dispLayer = useLemmas
        ? (pack.layer('lemma') ?? keyLayer)
        : (pack.layer('text') ?? keyLayer);

    for (var p = 0; p < pack.passageCount; p++) {
      final rawPart = pack.partOf(p);
      final unitId = singlePack ? (rawPart.isNotEmpty ? rawPart : pack.refs[p]) : pack.info.id;
      units.add(unitId);

      final pKeys = <String>[];
      final pDisps = <String>[];
      for (var t = pack.start(p); t < pack.end(p); t++) {
        if (allowed != null && !allowed.contains(t)) continue;
        final raw = keyLayer.value(t).trim();
        if (raw.isEmpty) continue;
        final k = fold(raw, pack.info.language);
        if (k.isEmpty) continue;
        pKeys.add(k);
        final d = dispLayer.value(t).trim();
        pDisps.add(d.isEmpty ? k : d);
        unigrams[k] = (unigrams[k] ?? 0) + 1;
        totalTokens++;
      }

      if (pKeys.length < size) continue;
      final chosen = <int>[];
      for (var i = 0; i <= pKeys.length - size; i++) {
        chosen
          ..clear()
          ..add(i);
        emitCombos(pKeys, pDisps, i + 1, skip, chosen, unitId);
      }
    }
  }

  if (totalTokens == 0) {
    return NgramResult(
      n: size,
      maxSkip: skip,
      totalTokens: 0,
      rangeUnits: units.length,
      entries: const [],
    );
  }

  final entries = <NgramEntry>[];
  counts.forEach((gramKey, c) {
    if (c < minFreq) return;
    final rng = rangeMap[gramKey]?.length ?? 0;
    if (rng < minRange) return;
    final parts = gramKey.split('\u0000');
    final pJoint = c / totalTokens;
    var prod = 1.0;
    for (final w in parts) {
      prod *= (unigrams[w] ?? 1) / totalTokens;
    }
    final pmi = prod > 0 ? math.log(pJoint / prod) / math.ln2 : 0.0;
    final disp = displayFor[gramKey] ?? parts;
    entries.add((
      ngram: disp.join(' '),
      tokens: disp,
      count: c,
      range: rng,
      per10k: (c / totalTokens) * 10000.0,
      pmi: pmi,
    ));
  });

  entries.sort((a, b) {
    final c = b.count.compareTo(a.count);
    if (c != 0) return c;
    final r = b.range.compareTo(a.range);
    if (r != 0) return r;
    return b.pmi.compareTo(a.pmi);
  });

  return NgramResult(
    n: size,
    maxSkip: skip,
    totalTokens: totalTokens,
    rangeUnits: units.length,
    entries: limit > 0 && entries.length > limit ? entries.sublist(0, limit) : entries,
  );
}

// ---------------------------------------------------------------------------
// Stylometry & Authorship Attribution (Burrows's & Cosine Delta, DH-26)
// ---------------------------------------------------------------------------

/// Distance metric for Burrows's Delta stylometric attribution.
enum DeltaMetric {
  /// Würzburg Cosine Delta ($1 - \cos(z_a, z_b)$, Evert et al. 2017).
  cosine,

  /// Classic Burrows's Delta (mean Manhattan distance over z-scored MFW).
  classic,

  /// Argamon Quadratic Delta (root mean square Euclidean distance over z-scores).
  quadratic,
}

/// One ranked stylistic neighbor for a sample in [StylometryResult].
typedef StylometryNeighbor = ({String sample, double distance});

/// Full Burrows's Delta stylometric distance matrix and Neighbor-Joining dendrogram.
class StylometryResult {
  const StylometryResult({
    required this.metric,
    required this.mfw,
    required this.features,
    required this.samples,
    required this.distances,
    required this.newick,
  });

  final DeltaMetric metric;
  final int mfw;
  final List<String> features;
  final List<String> samples;
  final List<List<double>> distances;
  final String newick;

  /// Ranks all other samples by increasing stylometric Delta distance from [sample].
  List<StylometryNeighbor> nearestFor(String sample) {
    final idx = samples.indexOf(sample);
    if (idx < 0) return const [];
    final out = <StylometryNeighbor>[
      for (var j = 0; j < samples.length; j++)
        if (j != idx) (sample: samples[j], distance: distances[idx][j]),
    ]..sort((a, b) => a.distance.compareTo(b.distance));
    return out;
  }

  Map<String, Object?> toJson() => {
    'metric': metric.name,
    'mfw': mfw,
    'feature_count': features.length,
    'top_features': features.take(25).toList(),
    'samples': samples,
    'distances': [
      for (final row in distances) [for (final d in row) _round4(d)],
    ],
    'newick': newick,
  };

  String toCsv() {
    String q(String s) => '"${s.replaceAll('"', '""')}"';
    final out = StringBuffer('sample,${samples.map(q).join(',')}\n');
    for (var i = 0; i < samples.length; i++) {
      final row = [for (final d in distances[i]) _round4(d).toString()].join(',');
      out.writeln('${q(samples[i])},$row');
    }
    return out.toString();
  }
}

/// Computes Burrows's Delta (Classic Manhattan, Würzburg Cosine, or Quadratic)
/// over the top [mfw] corpus-wide Most Frequent Words z-scored across [samples].
StylometryResult burrowsDelta(
  Map<String, List<String>> samples, {
  int mfw = 100,
  DeltaMetric metric = DeltaMetric.cosine,
}) {
  final names = [
    for (final e in samples.entries)
      if (e.value.isNotEmpty) e.key,
  ];
  final nSamples = names.length;
  if (nSamples < 2) {
    return StylometryResult(
      metric: metric,
      mfw: mfw,
      features: const [],
      samples: names,
      distances: [for (var i = 0; i < nSamples; i++) List<double>.filled(nSamples, 0.0)],
      newick: nSamples == 1 ? '(${_njLabel(names.first)});' : '',
    );
  }

  // 1. Relative frequencies per sample + global frequency ranking.
  final globalCounts = <String, int>{};
  final perSampleCounts = <Map<String, int>>[];
  final perSampleTotals = <int>[];
  for (final name in names) {
    final toks = samples[name]!;
    final counts = <String, int>{};
    for (final t in toks) {
      counts[t] = (counts[t] ?? 0) + 1;
      globalCounts[t] = (globalCounts[t] ?? 0) + 1;
    }
    perSampleCounts.add(counts);
    perSampleTotals.add(toks.length);
  }

  final rankedVocab = globalCounts.entries.toList()
    ..sort((a, b) {
      final c = b.value.compareTo(a.value);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
  final features = [for (final e in rankedVocab.take(mfw.clamp(5, 500))) e.key];
  final fCount = features.length;
  if (fCount == 0) {
    return StylometryResult(
      metric: metric,
      mfw: mfw,
      features: const [],
      samples: names,
      distances: [for (var i = 0; i < nSamples; i++) List<double>.filled(nSamples, 0.0)],
      newick: '',
    );
  }

  // 2. Relative frequency matrix [sample][feature] and column-wise z-scores.
  final rel = [
    for (var i = 0; i < nSamples; i++)
      [
        for (var j = 0; j < fCount; j++)
          (perSampleCounts[i][features[j]] ?? 0) / perSampleTotals[i],
      ],
  ];

  final z = [for (var i = 0; i < nSamples; i++) List<double>.filled(fCount, 0.0)];
  for (var j = 0; j < fCount; j++) {
    var mean = 0.0;
    for (var i = 0; i < nSamples; i++) {
      mean += rel[i][j];
    }
    mean /= nSamples;
    var variance = 0.0;
    for (var i = 0; i < nSamples; i++) {
      final d = rel[i][j] - mean;
      variance += d * d;
    }
    final sd = math.sqrt(variance / nSamples);
    if (sd > 1e-12) {
      for (var i = 0; i < nSamples; i++) {
        z[i][j] = (rel[i][j] - mean) / sd;
      }
    }
  }

  // 3. Pairwise Delta distance matrix.
  final dist = [for (var i = 0; i < nSamples; i++) List<double>.filled(nSamples, 0.0)];
  for (var i = 0; i < nSamples; i++) {
    for (var k = i + 1; k < nSamples; k++) {
      double d;
      switch (metric) {
        case DeltaMetric.classic:
          var sum = 0.0;
          for (var j = 0; j < fCount; j++) {
            sum += (z[i][j] - z[k][j]).abs();
          }
          d = sum / fCount;
        case DeltaMetric.quadratic:
          var sumSq = 0.0;
          for (var j = 0; j < fCount; j++) {
            final diff = z[i][j] - z[k][j];
            sumSq += diff * diff;
          }
          d = math.sqrt(sumSq / fCount);
        case DeltaMetric.cosine:
          var dot = 0.0, na = 0.0, nb = 0.0;
          for (var j = 0; j < fCount; j++) {
            dot += z[i][j] * z[k][j];
            na += z[i][j] * z[i][j];
            nb += z[k][j] * z[k][j];
          }
          final denom = math.sqrt(na) * math.sqrt(nb);
          d = denom > 1e-12 ? (1.0 - (dot / denom)).clamp(0.0, 2.0) : 1.0;
      }
      dist[i][k] = d;
      dist[k][i] = d;
    }
  }

  return StylometryResult(
    metric: metric,
    mfw: mfw,
    features: features,
    samples: names,
    distances: dist,
    newick: _styloNeighborJoiningNewick(names, dist),
  );
}

/// Runs [burrowsDelta] directly over [packs] (or over parts of a single pack
/// when [byPart] is true, useful for detecting composite authorship or
/// interpolations).
StylometryResult burrowsDeltaPacks(
  List<Pack> packs, {
  int mfw = 100,
  DeltaMetric metric = DeltaMetric.cosine,
  bool byPart = false,
  bool? lemmas,
}) {
  final samples = <String, List<String>>{};
  for (final pack in packs) {
    final useLemmas =
        lemmas ?? false; // Stylometry defaults to surface/folded words (function words).
    final layer = useLemmas
        ? (pack.layer('lemma~') ?? pack.layer('form')!)
        : (pack.layer('word') ?? pack.layer('form')!);
    if (byPart) {
      for (var p = 0; p < pack.passageCount; p++) {
        final rawPart = pack.partOf(p);
        final key = packs.length == 1
            ? (rawPart.isNotEmpty ? rawPart : pack.refs[p])
            : (rawPart.isNotEmpty ? '${pack.info.id}:$rawPart' : pack.info.id);
        final list = samples[key] ??= <String>[];
        for (var t = pack.start(p); t < pack.end(p); t++) {
          final w = layer.value(t).trim();
          if (w.isNotEmpty) list.add(w);
        }
      }
    } else {
      final list = samples[pack.info.id] ??= <String>[];
      for (var t = 0; t < pack.tokenCount; t++) {
        final w = layer.value(t).trim();
        if (w.isNotEmpty) list.add(w);
      }
    }
  }
  return burrowsDelta(samples, mfw: mfw, metric: metric);
}

String _njLabel(String s) => s.replaceAll(RegExp(r'[\s,:;()\[\]]+'), '_');

String _styloNeighborJoiningNewick(List<String> taxa, List<List<double>> dist) {
  final n = taxa.length;
  if (n == 0) return '';
  if (n == 1) return '${_njLabel(taxa.first)};';
  if (n == 2) {
    final h = (dist[0][1] / 2.0).toStringAsFixed(4);
    return '(${_njLabel(taxa[0])}:$h,${_njLabel(taxa[1])}:$h);';
  }
  final active = [for (var i = 0; i < n; i++) i];
  final labels = {for (var i = 0; i < n; i++) i: _njLabel(taxa[i])};
  final d = <int, Map<int, double>>{
    for (var i = 0; i < n; i++) i: {for (var j = 0; j < n; j++) j: dist[i][j]},
  };
  var nextId = n;

  while (active.length > 2) {
    final m = active.length;
    final r = <int, double>{};
    for (final i in active) {
      var sum = 0.0;
      for (final j in active) {
        if (i != j) sum += d[i]![j]!;
      }
      r[i] = sum;
    }
    var bestI = active[0], bestJ = active[1];
    var bestQ = double.infinity;
    for (var a = 0; a < m; a++) {
      for (var b = a + 1; b < m; b++) {
        final i = active[a], j = active[b];
        final q = (m - 2) * d[i]![j]! - r[i]! - r[j]!;
        if (q < bestQ) {
          bestQ = q;
          bestI = i;
          bestJ = j;
        }
      }
    }
    final dij = d[bestI]![bestJ]!;
    final bi = math.max(0.0, 0.5 * dij + (r[bestI]! - r[bestJ]!) / (2 * (m - 2)));
    final bj = math.max(0.0, dij - bi);
    final u = nextId++;
    labels[u] =
        '(${labels[bestI]}:${bi.toStringAsFixed(4)},${labels[bestJ]}:${bj.toStringAsFixed(4)})';
    d[u] = {};
    for (final k in active) {
      if (k == bestI || k == bestJ) continue;
      final duk = math.max(0.0, 0.5 * (d[bestI]![k]! + d[bestJ]![k]! - dij));
      d[u]![k] = duk;
      d[k]![u] = duk;
    }
    active
      ..remove(bestI)
      ..remove(bestJ)
      ..add(u);
  }
  final a = active[0], b = active[1];
  final half = math.max(0.0, d[a]![b]! / 2.0).toStringAsFixed(4);
  return '(${labels[a]}:$half,${labels[b]}:$half);';
}

// ---------------------------------------------------------------------------
// Sortable KWIC Concordance & AntConc/Voyant Dispersion Barcode Plot (DH-29)
// ---------------------------------------------------------------------------

/// Sorting axis for Key-Word-in-Context concordance lines (`AntConc` / `TXM` /
/// `#LancsBox` parity).
enum KwicSortKey { document, node, left1, left2, left3, right1, right2, right3 }

/// One Key-Word-in-Context concordance line.
class KwicLine {
  const KwicLine({
    required this.packId,
    required this.ref,
    required this.passage,
    required this.start,
    required this.end,
    required this.relativePosition,
    required this.leftTokens,
    required this.nodeTokens,
    required this.rightTokens,
    required this.leftSortKeys,
    required this.nodeSortKey,
    required this.rightSortKeys,
  });

  final String packId;
  final String ref;
  final int passage;
  final int start;
  final int end;

  /// Normalized `0.0..1.0` position inside the pack for barcode dispersion plots.
  final double relativePosition;

  /// Context tokens to the left of the node (in reading order).
  final List<String> leftTokens;

  /// Matched node tokens.
  final List<String> nodeTokens;

  /// Context tokens to the right of the node (in reading order).
  final List<String> rightTokens;

  /// Folded sort keys for left context (`[0]` = L1, `[1]` = L2, `[2]` = L3).
  final List<String> leftSortKeys;

  /// Folded sort key for the node span.
  final String nodeSortKey;

  /// Folded sort keys for right context (`[0]` = R1, `[1]` = R2, `[2]` = R3).
  final List<String> rightSortKeys;

  String get leftText => leftTokens.join(' ');
  String get nodeText => nodeTokens.join(' ');
  String get rightText => rightTokens.join(' ');

  Map<String, Object?> toJson() => {
    'pack_id': packId,
    'ref': ref,
    'passage': passage,
    'start': start,
    'end': end,
    'position': _round4(relativePosition),
    'left': leftText,
    'node': nodeText,
    'right': rightText,
  };
}

/// One pack's dispersion barcode strip for a KWIC concordance query.
class DispersionPlotRow {
  const DispersionPlotRow({
    required this.packId,
    required this.title,
    required this.tokenCount,
    required this.hitCount,
    required this.positions,
    required this.juillandD,
    required this.griesDp,
  });

  final String packId;
  final String title;
  final int tokenCount;
  final int hitCount;

  /// Sorted normalized `0.0..1.0` positions of every matched span in the pack.
  final List<double> positions;
  final double juillandD;
  final double griesDp;

  /// Renders an AntConc-style compact ASCII barcode of width [width].
  String asciiBarcode({int width = 32}) {
    final w = width.clamp(8, 120);
    if (positions.isEmpty) return '[${'.' * w}]';
    final bins = List<int>.filled(w, 0);
    for (final p in positions) {
      final idx = (p.clamp(0.0, 0.999999) * w).floor();
      bins[idx]++;
    }
    final buf = StringBuffer('[');
    for (final c in bins) {
      if (c == 0) {
        buf.write('.');
      } else if (c == 1) {
        buf.write('|');
      } else if (c <= 3) {
        buf.write(':');
      } else {
        buf.write('#');
      }
    }
    buf.write(']');
    return buf.toString();
  }

  Map<String, Object?> toJson() => {
    'pack_id': packId,
    'title': title,
    'tokens': tokenCount,
    'hits': hitCount,
    'juilland_d': _round4(juillandD),
    'gries_dp': _round4(griesDp),
    'barcode': asciiBarcode(),
    'positions': [for (final p in positions) _round4(p)],
  };
}

/// Complete sortable KWIC concordance + dispersion barcode plot result (`DH-29`).
class KwicConcordanceResult {
  const KwicConcordanceResult({
    required this.sortBy,
    required this.window,
    required this.totalHits,
    required this.lines,
    required this.dispersion,
  });

  final KwicSortKey sortBy;
  final int window;
  final int totalHits;
  final List<KwicLine> lines;
  final List<DispersionPlotRow> dispersion;

  /// Returns a re-sorted copy of this concordance without re-running the query.
  KwicConcordanceResult sortedBy(KwicSortKey key) {
    final sorted = List<KwicLine>.from(lines);
    _sortKwicLines(sorted, key);
    return KwicConcordanceResult(
      sortBy: key,
      window: window,
      totalHits: totalHits,
      lines: sorted,
      dispersion: dispersion,
    );
  }

  String toCsv() => _delimited(',');
  String toTsv() => _delimited('\t');

  String _delimited(String sep) {
    String cell(String s) => sep == ','
        ? '"${s.replaceAll('"', '""')}"'
        : s.replaceAll('\t', ' ').replaceAll('\n', ' ').replaceAll('\r', ' ');
    final out = StringBuffer(['pack_id', 'ref', 'position', 'left', 'node', 'right'].join(sep))
      ..writeln();
    for (final l in lines) {
      out.writeln(
        [
          cell(l.packId),
          cell(l.ref),
          _round4(l.relativePosition).toString(),
          cell(l.leftText),
          cell(l.nodeText),
          cell(l.rightText),
        ].join(sep),
      );
    }
    return out.toString();
  }

  Map<String, Object?> toJson() => {
    'sort': sortBy.name,
    'window': window,
    'total_hits': totalHits,
    'lines': [for (final l in lines) l.toJson()],
    'dispersion': [for (final d in dispersion) d.toJson()],
  };
}

void _sortKwicLines(List<KwicLine> lines, KwicSortKey key) {
  String at(List<String> keys, int index) => index < keys.length ? keys[index] : '';
  int docCmp(KwicLine a, KwicLine b) {
    final p = a.packId.compareTo(b.packId);
    if (p != 0) return p;
    final s = a.start.compareTo(b.start);
    return s != 0 ? s : a.end.compareTo(b.end);
  }

  lines.sort((a, b) {
    int c;
    switch (key) {
      case KwicSortKey.document:
        return docCmp(a, b);
      case KwicSortKey.node:
        c = a.nodeSortKey.compareTo(b.nodeSortKey);
        if (c == 0) c = at(a.rightSortKeys, 0).compareTo(at(b.rightSortKeys, 0));
      case KwicSortKey.left1:
        c = at(a.leftSortKeys, 0).compareTo(at(b.leftSortKeys, 0));
        if (c == 0) c = at(a.leftSortKeys, 1).compareTo(at(b.leftSortKeys, 1));
      case KwicSortKey.left2:
        c = at(a.leftSortKeys, 1).compareTo(at(b.leftSortKeys, 1));
        if (c == 0) c = at(a.leftSortKeys, 0).compareTo(at(b.leftSortKeys, 0));
      case KwicSortKey.left3:
        c = at(a.leftSortKeys, 2).compareTo(at(b.leftSortKeys, 2));
        if (c == 0) c = at(a.leftSortKeys, 1).compareTo(at(b.leftSortKeys, 1));
      case KwicSortKey.right1:
        c = at(a.rightSortKeys, 0).compareTo(at(b.rightSortKeys, 0));
        if (c == 0) c = at(a.rightSortKeys, 1).compareTo(at(b.rightSortKeys, 1));
      case KwicSortKey.right2:
        c = at(a.rightSortKeys, 1).compareTo(at(b.rightSortKeys, 1));
        if (c == 0) c = at(a.rightSortKeys, 0).compareTo(at(b.rightSortKeys, 0));
      case KwicSortKey.right3:
        c = at(a.rightSortKeys, 2).compareTo(at(b.rightSortKeys, 2));
        if (c == 0) c = at(a.rightSortKeys, 1).compareTo(at(b.rightSortKeys, 1));
    }
    return c != 0 ? c : docCmp(a, b);
  });
}

/// Builds a sortable KWIC concordance and dispersion barcode directly from
/// precomputed [hits] on a single [pack] (used by GUI search views).
KwicConcordanceResult kwicFromHits(
  Pack pack,
  List<Hit> hits, {
  int window = 5,
  KwicSortKey sortBy = KwicSortKey.right1,
  int limit = 200,
  Set<int>? allowedTokens,
}) {
  final w = window.clamp(1, 20);
  final textLayer = pack.layer('text')!;
  final keyLayer = pack.layer('word') ?? pack.layer('form') ?? textLayer;
  final totalTokens = pack.tokenCount;
  final positions = <double>[];
  final lines = <KwicLine>[];
  final filteredHits = <Hit>[];

  for (final hit in hits) {
    final pStart = pack.start(hit.passage);
    final pEnd = pack.end(hit.passage);
    final keptSpans = <Span>[];
    for (final span in hit.spans) {
      if (allowedTokens != null) {
        var inside = false;
        for (var t = span.start; t < span.end; t++) {
          if (allowedTokens.contains(t)) {
            inside = true;
            break;
          }
        }
        if (!inside) continue;
      }
      keptSpans.add(span);
      final rel = totalTokens <= 1 ? 0.0 : (span.start / (totalTokens - 1)).clamp(0.0, 1.0);
      positions.add(rel);

      final lStart = math.max(pStart, span.start - w);
      final rEnd = math.min(pEnd, span.end + w);
      final leftTokens = <String>[
        for (var t = lStart; t < span.start; t++)
          if (textLayer.value(t).trim().isNotEmpty) textLayer.value(t).trim(),
      ];
      final nodeTokens = <String>[
        for (var t = span.start; t < span.end; t++)
          if (textLayer.value(t).trim().isNotEmpty) textLayer.value(t).trim(),
      ];
      final rightTokens = <String>[
        for (var t = span.end; t < rEnd; t++)
          if (textLayer.value(t).trim().isNotEmpty) textLayer.value(t).trim(),
      ];

      final leftKeys = <String>[];
      for (var t = span.start - 1; t >= lStart && leftKeys.length < 3; t--) {
        final k = fold(keyLayer.value(t).trim(), pack.info.language);
        if (k.isNotEmpty) leftKeys.add(k);
      }
      final rightKeys = <String>[];
      for (var t = span.end; t < rEnd && rightKeys.length < 3; t++) {
        final k = fold(keyLayer.value(t).trim(), pack.info.language);
        if (k.isNotEmpty) rightKeys.add(k);
      }
      final nodeKey = [
        for (var t = span.start; t < span.end; t++)
          fold(keyLayer.value(t).trim(), pack.info.language),
      ].where((s) => s.isNotEmpty).join(' ');

      lines.add(
        KwicLine(
          packId: pack.info.id,
          ref: pack.refs[hit.passage],
          passage: hit.passage,
          start: span.start,
          end: span.end,
          relativePosition: rel,
          leftTokens: leftTokens,
          nodeTokens: nodeTokens,
          rightTokens: rightTokens,
          leftSortKeys: leftKeys,
          nodeSortKey: nodeKey,
          rightSortKeys: rightKeys,
        ),
      );
    }
    if (keptSpans.isNotEmpty) {
      filteredHits.add((passage: hit.passage, spans: keptSpans));
    }
  }

  positions.sort();
  final disp = computeDispersion(pack, filteredHits);
  _sortKwicLines(lines, sortBy);
  final capped = limit > 0 && lines.length > limit ? lines.sublist(0, limit) : lines;
  return KwicConcordanceResult(
    sortBy: sortBy,
    window: w,
    totalHits: positions.length,
    lines: capped,
    dispersion: [
      DispersionPlotRow(
        packId: pack.info.id,
        title: pack.info.title,
        tokenCount: totalTokens,
        hitCount: positions.length,
        positions: positions,
        juillandD: disp.juillandD,
        griesDp: disp.griesDP,
      ),
    ],
  );
}

/// Runs [query] (including CQL sequences and TEI structural selectors) across
/// [packs] and returns a sortable KWIC concordance plus per-pack dispersion
/// barcode rows (`DH-29`), optionally restricted by TEI [structure] or
/// `CorpusGraph` [graphNode] (`DH-32`).
KwicConcordanceResult kwicConcordance(
  List<Pack> packs,
  Query query, {
  int window = 5,
  KwicSortKey sortBy = KwicSortKey.right1,
  int limit = 200,
  String? structure,
  String? graphNode,
}) {
  final w = window.clamp(1, 20);
  if (packs.isEmpty) {
    return KwicConcordanceResult(
      sortBy: sortBy,
      window: w,
      totalHits: 0,
      lines: const [],
      dispersion: const [],
    );
  }
  final subcorpus =
      ((structure?.trim().isNotEmpty ?? false) || (graphNode?.trim().isNotEmpty ?? false))
      ? Subcorpus.ofPacks('kwic', packs, structure: structure, graphNode: graphNode)
      : null;

  final allLines = <KwicLine>[];
  final allDisp = <DispersionPlotRow>[];
  var total = 0;

  for (var i = 0; i < packs.length; i++) {
    final pack = packs[i];
    final allowed = subcorpus?.slices[i].tokens().toSet();
    final hits = query.run(pack);
    final res = kwicFromHits(
      pack,
      hits,
      window: w,
      sortBy: KwicSortKey.document,
      limit: 0,
      allowedTokens: allowed,
    );
    total += res.totalHits;
    allLines.addAll(res.lines);
    allDisp.addAll(res.dispersion);
  }

  _sortKwicLines(allLines, sortBy);
  final capped = limit > 0 && allLines.length > limit ? allLines.sublist(0, limit) : allLines;
  return KwicConcordanceResult(
    sortBy: sortBy,
    window: w,
    totalHits: total,
    lines: capped,
    dispersion: allDisp,
  );
}

// ---------------------------------------------------------------------------
// Vocabulary Growth Curves (Heaps's Law & Zipf) (DH-31)
// ---------------------------------------------------------------------------

/// One sample point along a cumulative Vocabulary Growth Curve (VGC).
typedef VocabGrowthPoint = ({int tokens, int types, int hapax});

/// Vocabulary growth curve (`V(N)` types & `V1(N)` hapax legomena) with fitted
/// Heaps's Law (`V(N) = K * N^β`) and Zipf rank-frequency exponent (`α`) (`DH-31`).
class VocabGrowthResult {
  const VocabGrowthResult({
    required this.totalTokens,
    required this.totalTypes,
    required this.totalHapax,
    required this.heapsK,
    required this.heapsBeta,
    required this.zipfAlpha,
    required this.points,
  });

  final int totalTokens;
  final int totalTypes;
  final int totalHapax;
  final double heapsK;
  final double heapsBeta;
  final double zipfAlpha;
  final List<VocabGrowthPoint> points;

  String toCsv() {
    final out = StringBuffer('tokens,types,hapax\n');
    for (final p in points) {
      out.writeln('${p.tokens},${p.types},${p.hapax}');
    }
    return out.toString();
  }

  Map<String, Object?> toJson() => {
    'total_tokens': totalTokens,
    'total_types': totalTypes,
    'total_hapax': totalHapax,
    'heaps_k': _round4(heapsK),
    'heaps_beta': _round4(heapsBeta),
    'zipf_alpha': _round4(zipfAlpha),
    'points': [
      for (final p in points) {'tokens': p.tokens, 'types': p.types, 'hapax': p.hapax},
    ],
  };
}

/// Computes a cumulative Vocabulary Growth Curve across [subcorpus], sampling
/// up to [steps] evenly spaced token milestones and fitting Heaps's Law
/// (`V(N) = K * N^β`) and Zipf's rank-frequency slope (`α`) via log-log OLS.
VocabGrowthResult vocabularyGrowth(Subcorpus subcorpus, {int steps = 20, bool? lemmas}) {
  final tokens = <String>[];
  for (final slice in subcorpus.slices) {
    final pack = slice.pack;
    final useLemmas = lemmas ?? pack.layerNames.contains('lemma~');
    final layer = useLemmas
        ? (pack.layer('lemma~') ?? pack.layer('form')!)
        : (pack.layer('word') ?? pack.layer('form')!);
    for (final t in slice.tokens()) {
      final key = layer.value(t).trim();
      if (key.isEmpty) continue;
      tokens.add(key);
    }
  }
  final n = tokens.length;
  if (n == 0) {
    return const VocabGrowthResult(
      totalTokens: 0,
      totalTypes: 0,
      totalHapax: 0,
      heapsK: 0,
      heapsBeta: 0,
      zipfAlpha: 0,
      points: [],
    );
  }

  final bucketCount = steps.clamp(2, 100);
  final checkpoints = <int>{};
  for (var i = 1; i <= bucketCount; i++) {
    final cp = ((i * n) / bucketCount).round().clamp(1, n);
    checkpoints.add(cp);
  }
  checkpoints.add(n);
  final sortedCps = checkpoints.toList()..sort();

  final freq = <String, int>{};
  var hapax = 0;
  var nextCpIdx = 0;
  final points = <VocabGrowthPoint>[];

  for (var i = 0; i < n; i++) {
    final w = tokens[i];
    final prev = freq[w] ?? 0;
    freq[w] = prev + 1;
    if (prev == 0) {
      hapax++;
    } else if (prev == 1) {
      hapax--;
    }
    if (nextCpIdx < sortedCps.length && i + 1 == sortedCps[nextCpIdx]) {
      points.add((tokens: i + 1, types: freq.length, hapax: hapax));
      nextCpIdx++;
    }
  }

  // Fit Heaps's law: log(V) = log(K) + beta * log(N).
  var heapsK = 0.0, heapsBeta = 0.0;
  if (points.length >= 2) {
    final xs = [for (final p in points) math.log(p.tokens)];
    final ys = [for (final p in points) math.log(math.max(1, p.types))];
    final fit = _olsLogFit(xs, ys);
    heapsBeta = fit.slope.clamp(0.0, 1.5);
    heapsK = math.exp(fit.intercept);
  } else if (points.length == 1) {
    heapsK = points.first.types.toDouble();
    heapsBeta = 0.0;
  }

  // Fit Zipf's law: log(freq) = c - alpha * log(rank).
  final sortedFreqs = freq.values.toList()..sort((a, b) => b.compareTo(a));
  var zipfAlpha = 0.0;
  if (sortedFreqs.length >= 2) {
    final xs = [for (var r = 1; r <= sortedFreqs.length; r++) math.log(r)];
    final ys = [for (final c in sortedFreqs) math.log(c)];
    final fit = _olsLogFit(xs, ys);
    zipfAlpha = math.max(0.0, -fit.slope);
  }

  return VocabGrowthResult(
    totalTokens: n,
    totalTypes: freq.length,
    totalHapax: hapax,
    heapsK: heapsK,
    heapsBeta: heapsBeta,
    zipfAlpha: zipfAlpha,
    points: points,
  );
}

({double slope, double intercept}) _olsLogFit(List<double> xs, List<double> ys) {
  final m = xs.length;
  var meanX = 0.0, meanY = 0.0;
  for (var i = 0; i < m; i++) {
    meanX += xs[i];
    meanY += ys[i];
  }
  meanX /= m;
  meanY /= m;
  var num = 0.0, den = 0.0;
  for (var i = 0; i < m; i++) {
    final dx = xs[i] - meanX;
    num += dx * (ys[i] - meanY);
    den += dx * dx;
  }
  if (den <= 1e-12) return (slope: 0.0, intercept: meanY);
  final slope = num / den;
  return (slope: slope, intercept: meanY - slope * meanX);
}

// ---------------------------------------------------------------------------
// Statistical Hypothesis Tests (DH-36)
// ---------------------------------------------------------------------------

/// Result of a two-sample Welch's unequal-variance $t$-test.
typedef WelchTResult = ({double tStat, double df, double pValue, double meanA, double meanB});

/// Two-sided normal CDF complement $\mathrm{erfc}(|z|/\sqrt{2})$ via Abramowitz & Stegun 7.1.26.
double _twoSidedNormalP(double z) {
  final x = z.abs() / math.sqrt2;
  if (!x.isFinite) return 0.0;
  if (x == 0.0) return 1.0;
  final t = 1.0 / (1.0 + 0.3275911 * x);
  final poly =
      t *
      (0.254829592 + t * (-0.284496736 + t * (1.421413741 + t * (-1.453152027 + t * 1.061405429))));
  final erfc = poly * math.exp(-x * x);
  return erfc.clamp(0.0, 1.0);
}

/// Computes Welch's two-sample unequal-variance $t$-test across segment/document
/// frequency vectors [a] and [b] (DH-36).
WelchTResult welchTTest(List<double> a, List<double> b) {
  if (a.isEmpty || b.isEmpty) {
    return (tStat: 0.0, df: 0.0, pValue: 1.0, meanA: 0.0, meanB: 0.0);
  }
  double mean(List<double> xs) => xs.fold(0.0, (s, v) => s + v) / xs.length;
  double variance(List<double> xs, double m) {
    if (xs.length < 2) return 0.0;
    var sum = 0.0;
    for (final v in xs) {
      final d = v - m;
      sum += d * d;
    }
    return sum / (xs.length - 1);
  }

  final ma = mean(a), mb = mean(b);
  if (a.length < 2 || b.length < 2) {
    return (tStat: 0.0, df: 0.0, pValue: 1.0, meanA: ma, meanB: mb);
  }
  final va = variance(a, ma), vb = variance(b, mb);
  final sa = va / a.length, sb = vb / b.length;
  final se2 = sa + sb;
  if (se2 <= 1e-18) {
    if ((ma - mb).abs() <= 1e-12) {
      return (
        tStat: 0.0,
        df: (a.length + b.length - 2).toDouble(),
        pValue: 1.0,
        meanA: ma,
        meanB: mb,
      );
    }
    return (
      tStat: ma > mb ? 100.0 : -100.0,
      df: (a.length + b.length - 2).toDouble(),
      pValue: 0.0,
      meanA: ma,
      meanB: mb,
    );
  }
  final tStat = (ma - mb) / math.sqrt(se2);
  final dfNum = se2 * se2;
  final dfDen = (sa * sa) / (a.length - 1) + (sb * sb) / (b.length - 1);
  final df = dfDen > 0 ? dfNum / dfDen : (a.length + b.length - 2).toDouble();
  // Hill / Wallace z-transform of Student's t to standard normal for two-sided p-value.
  final t2 = tStat * tStat;
  final zApprox = df > 1.0
      ? math.sqrt(df * math.log(1.0 + t2 / df)) * (1.0 - 1.0 / (4.0 * df))
      : tStat.abs();
  final pVal = _twoSidedNormalP(zApprox);
  return (tStat: tStat, df: df, pValue: pVal, meanA: ma, meanB: mb);
}

/// 2×2 contingency test summary ($\chi^2$, asymptotic $p$, Cramér's $V$, odds ratio,
/// and exact two-sided Fisher's exact $p$-value) (DH-36).
typedef ContingencyStats = ({
  double chiSquare,
  double pValue,
  double cramersV,
  double oddsRatio,
  double fisherPValue,
});

double _logFactorial(int n) {
  if (n <= 1) return 0.0;
  var sum = 0.0;
  for (var i = 2; i <= n; i++) {
    sum += math.log(i);
  }
  return sum;
}

/// Evaluates a 2×2 contingency table `[[a, b], [c, d]]` with Pearson's $\chi^2$,
/// Cramér's $V$, Haldane–Anscombe smoothed odds ratio, and two-sided Fisher's
/// exact test (DH-36).
ContingencyStats contingency2x2(int a, int b, int c, int d) {
  final n = a + b + c + d;
  if (n <= 0) {
    return (chiSquare: 0.0, pValue: 1.0, cramersV: 0.0, oddsRatio: 1.0, fisherPValue: 1.0);
  }
  final r1 = a + b, r2 = c + d, c1 = a + c, c2 = b + d;
  final denom = r1 * r2 * c1 * c2;
  final det = (a * d - b * c).toDouble();
  final chi2 = denom > 0 ? (n * det * det) / denom : 0.0;
  final chiP = _twoSidedNormalP(math.sqrt(math.max(0.0, chi2)));
  final cramersV = math.sqrt(math.max(0.0, chi2 / n));
  final oddsRatio = ((a + 0.5) * (d + 0.5)) / ((b + 0.5) * (c + 0.5));

  // Two-sided Fisher's exact test via hypergeometric probabilities.
  double fisherP = chiP;
  if (n <= 50000) {
    final logDenom =
        _logFactorial(r1) +
        _logFactorial(r2) +
        _logFactorial(c1) +
        _logFactorial(c2) -
        _logFactorial(n);
    double hypProb(int x) {
      final y = r1 - x;
      final z = c1 - x;
      final w = r2 - z;
      return math.exp(
        logDenom - _logFactorial(x) - _logFactorial(y) - _logFactorial(z) - _logFactorial(w),
      );
    }

    final lo = math.max(0, r1 - c2);
    final hi = math.min(r1, c1);
    final pObs = hypProb(a);
    var sum = 0.0;
    for (var x = lo; x <= hi; x++) {
      final px = hypProb(x);
      if (px <= pObs + 1e-12) sum += px;
    }
    fisherP = sum.clamp(0.0, 1.0);
  }

  return (
    chiSquare: chi2,
    pValue: chiP,
    cramersV: cramersV,
    oddsRatio: oddsRatio,
    fisherPValue: fisherP,
  );
}

/// Result of a non-parametric Mann–Kendall & Spearman diachronic trend test (DH-36).
typedef TrendTestResult = ({
  double tau,
  int sStat,
  double zScore,
  double pValue,
  double spearmanRho,
});

/// Runs the non-parametric **Mann–Kendall trend test** (with tie-adjusted variance)
/// and **Spearman's rank correlation $\rho$** on an ordered frequency trajectory
/// [series] (e.g. from [wordTrends]) (DH-36).
TrendTestResult mannKendallTrend(List<double> series) {
  final n = series.length;
  if (n < 3) {
    return (tau: 0.0, sStat: 0, zScore: 0.0, pValue: 1.0, spearmanRho: 0.0);
  }
  var s = 0;
  for (var i = 0; i < n - 1; i++) {
    for (var j = i + 1; j < n; j++) {
      final d = series[j] - series[i];
      if (d > 1e-12) {
        s++;
      } else if (d < -1e-12) {
        s--;
      }
    }
  }
  final pairs = n * (n - 1) / 2.0;
  final tau = pairs > 0 ? s / pairs : 0.0;

  // Tie groups for variance correction.
  final sorted = [...series]..sort();
  var tieTerm = 0.0;
  var i = 0;
  while (i < n) {
    var j = i + 1;
    while (j < n && (sorted[j] - sorted[i]).abs() <= 1e-12) {
      j++;
    }
    final t = j - i;
    if (t > 1) tieTerm += t * (t - 1) * (2 * t + 5);
    i = j;
  }
  final varS = (n * (n - 1) * (2 * n + 5) - tieTerm) / 18.0;
  double z = 0.0;
  if (varS > 0) {
    if (s > 0) {
      z = (s - 1.0) / math.sqrt(varS);
    } else if (s < 0) {
      z = (s + 1.0) / math.sqrt(varS);
    }
  }
  final pVal = _twoSidedNormalP(z);

  // Spearman's rank correlation with ordinal time index 1..n.
  final indexed = [for (var k = 0; k < n; k++) (idx: k, val: series[k])]
    ..sort((a, b) => a.val.compareTo(b.val));
  final ranks = List<double>.filled(n, 0.0);
  var r = 0;
  while (r < n) {
    var end = r + 1;
    while (end < n && (indexed[end].val - indexed[r].val).abs() <= 1e-12) {
      end++;
    }
    final avgRank = (r + end - 1) / 2.0 + 1.0;
    for (var k = r; k < end; k++) {
      ranks[indexed[k].idx] = avgRank;
    }
    r = end;
  }
  final meanT = (n + 1) / 2.0;
  var meanR = 0.0;
  for (final rk in ranks) {
    meanR += rk;
  }
  meanR /= n;
  var cov = 0.0, varT = 0.0, varR = 0.0;
  for (var k = 0; k < n; k++) {
    final dt = (k + 1) - meanT;
    final dr = ranks[k] - meanR;
    cov += dt * dr;
    varT += dt * dt;
    varR += dr * dr;
  }
  final rho = (varT > 0 && varR > 0) ? cov / math.sqrt(varT * varR) : 0.0;

  return (tau: tau, sStat: s, zScore: z, pValue: pVal, spearmanRho: rho);
}

// ---------------------------------------------------------------------------
// Document-Feature Matrix (DFM) & R / Python Handoff (DH-35)
// ---------------------------------------------------------------------------

/// Cell weighting scheme for [DocumentFeatureMatrix] exports.
enum DfmWeighting { raw, per10k, tfidf }

/// Document-level metadata (`docvars`) row for a [DocumentFeatureMatrix].
class DocumentMeta {
  const DocumentMeta({
    required this.id,
    required this.packId,
    required this.title,
    required this.language,
    required this.licence,
    required this.tokens,
    required this.passages,
    this.part = '',
  });

  final String id;
  final String packId;
  final String title;
  final String language;
  final String licence;
  final int tokens;
  final int passages;
  final String part;

  Map<String, Object?> toJson() => {
    'doc_id': id,
    'pack_id': packId,
    'title': title,
    'language': language,
    'licence': licence,
    'tokens': tokens,
    'passages': passages,
    if (part.isNotEmpty) 'part': part,
  };
}

/// Sparse Document-Feature Matrix (`docs × features`) with `docvars` metadata
/// and direct exporters for CSV, Matrix Market (`.mtx`), tidy TSV, R (`quanteda`
/// / `stylo`), and Python (`pandas` / `scikit-learn`) (DH-35).
class DocumentFeatureMatrix {
  const DocumentFeatureMatrix({
    required this.documents,
    required this.features,
    required this.rows,
    required this.docFreq,
    required this.unit,
    required this.weighting,
  });

  final List<DocumentMeta> documents;
  final List<String> features;

  /// Sparse rows: for each document index, maps feature index -> raw count.
  final List<Map<int, int>> rows;

  /// Number of documents containing each feature index.
  final List<int> docFreq;
  final FeatureUnit unit;
  final DfmWeighting weighting;

  int get nonZeroCount => rows.fold(0, (s, r) => s + r.length);

  double valueAt(int docIdx, int featIdx) {
    final c = rows[docIdx][featIdx] ?? 0;
    if (c == 0) return 0.0;
    final n = documents[docIdx].tokens;
    return switch (weighting) {
      DfmWeighting.raw => c.toDouble(),
      DfmWeighting.per10k => n > 0 ? (c / n) * 10000.0 : 0.0,
      DfmWeighting.tfidf =>
        n > 0
            ? (c / n) * (1.0 + math.log((documents.length + 1.0) / (docFreq[featIdx] + 1.0)))
            : 0.0,
    };
  }

  static String _csvCell(String s) {
    if (s.contains(',') || s.contains('"') || s.contains('\n') || s.contains('\r')) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }

  /// Dense RFC-4180 CSV (`doc_id,tokens,<feature_1>,<feature_2>,...`).
  String toCsv() {
    final out = StringBuffer()
      ..writeln(['doc_id', 'tokens', for (final f in features) _csvCell(f)].join(','));
    for (var i = 0; i < documents.length; i++) {
      final doc = documents[i];
      final cells = <String>[
        _csvCell(doc.id),
        '${doc.tokens}',
        for (var j = 0; j < features.length; j++)
          weighting == DfmWeighting.raw ? '${rows[i][j] ?? 0}' : valueAt(i, j).toStringAsFixed(4),
      ];
      out.writeln(cells.join(','));
    }
    return out.toString();
  }

  /// Document metadata (`docvars`) CSV for joining in R `quanteda` or Python `pandas`.
  String toDocvarsCsv() {
    final out = StringBuffer()
      ..writeln('doc_id,pack_id,title,language,licence,tokens,passages,part');
    for (final d in documents) {
      out.writeln(
        [
          _csvCell(d.id),
          _csvCell(d.packId),
          _csvCell(d.title),
          _csvCell(d.language),
          _csvCell(d.licence),
          '${d.tokens}',
          '${d.passages}',
          _csvCell(d.part),
        ].join(','),
      );
    }
    return out.toString();
  }

  /// Standard sparse Matrix Market (`.mtx`) coordinate format (1-based indices)
  /// readable by R `Matrix::readMM` and Python `scipy.io.mmread`.
  String toMatrixMarket() {
    final isInt = weighting == DfmWeighting.raw;
    final out = StringBuffer()
      ..writeln('%%MatrixMarket matrix coordinate ${isInt ? 'integer' : 'real'} general')
      ..writeln(
        '% CrispFolio Document-Feature Matrix (unit=${unit.name}, weighting=${weighting.name})',
      )
      ..writeln('${documents.length} ${features.length} $nonZeroCount');
    for (var i = 0; i < rows.length; i++) {
      final sortedCols = rows[i].keys.toList()..sort();
      for (final j in sortedCols) {
        final v = isInt ? '${rows[i][j]}' : valueAt(i, j).toStringAsFixed(6);
        out.writeln('${i + 1} ${j + 1} $v');
      }
    }
    return out.toString();
  }

  /// Tidy long-format TSV (`doc_id\tfeature\tcount\tper_10k\ttfidf`) for R `tidytext` / `dplyr`.
  String toTidyTsv() {
    final out = StringBuffer()..writeln('doc_id\tfeature\tcount\tper_10k\ttfidf');
    for (var i = 0; i < documents.length; i++) {
      final doc = documents[i];
      final n = doc.tokens;
      final sortedCols = rows[i].keys.toList()..sort();
      for (final j in sortedCols) {
        final c = rows[i][j]!;
        final per10k = n > 0 ? (c / n) * 10000.0 : 0.0;
        final tfidf = n > 0
            ? (c / n) * (1.0 + math.log((documents.length + 1.0) / (docFreq[j] + 1.0)))
            : 0.0;
        final feat = features[j].replaceAll('\t', ' ').replaceAll('\n', ' ');
        out.writeln(
          '${doc.id}\t$feat\t$c\t${per10k.toStringAsFixed(4)}\t${tfidf.toStringAsFixed(6)}',
        );
      }
    }
    return out.toString();
  }

  /// Ready-to-run R (`quanteda` + `stylo` + `ca`) starter script for this DFM.
  String toRScript({String csvFile = 'dfm.csv', String docvarsFile = 'docvars.csv'}) =>
      '''
# Generated by CrispFolio (unit=${unit.name}, weighting=${weighting.name}, ${documents.length} docs x ${features.length} features)
library(quanteda)
library(quanteda.textstats)

raw <- read.csv("$csvFile", check.names = FALSE, stringsAsFactors = FALSE)
docvars_df <- read.csv("$docvarsFile", stringsAsFactors = FALSE)
mat <- as.matrix(raw[, -(1:2), drop = FALSE])
rownames(mat) <- raw\$doc_id

dfmat <- as.dfm(mat)
docvars(dfmat) <- docvars_df

# Summary & lexical diversity
print(summary(dfmat))
print(textstat_lexdiv(dfmat, measure = c("TTR", "MATTR")))

# Hierarchical clustering (Cosine distance)
dist_mat <- as.dist(1 - as.matrix(textstat_simil(dfmat, method = "cosine")))
plot(hclust(dist_mat, method = "ward.D2"), main = "CrispFolio Corpus Clustering")
''';

  /// Ready-to-run Python (`pandas` + `scikit-learn`) starter script for this DFM.
  String toPythonScript({String csvFile = 'dfm.csv', String docvarsFile = 'docvars.csv'}) =>
      '''
# Generated by CrispFolio (unit=${unit.name}, weighting=${weighting.name}, ${documents.length} docs x ${features.length} features)
import pandas as pd
from sklearn.decomposition import TruncatedSVD
from sklearn.metrics.pairwise import cosine_distances

dfm = pd.read_csv("$csvFile").set_index("doc_id")
docvars = pd.read_csv("$docvarsFile").set_index("doc_id")
X = dfm.drop(columns=["tokens"])

print(f"Loaded DFM: {X.shape[0]} documents x {X.shape[1]} features")
print(docvars[["title", "language", "tokens"]])

if X.shape[0] >= 2 and X.shape[1] >= 2:
    svd = TruncatedSVD(n_components=min(2, X.shape[0] - 1, X.shape[1] - 1))
    coords = pd.DataFrame(svd.fit_transform(X), index=X.index, columns=[f"PC{i+1}" for i in range(svd.n_components)])
    print("\\nSVD coordinates:")
    print(coords)
    print("\\nCosine distance matrix:")
    print(pd.DataFrame(cosine_distances(X), index=X.index, columns=X.index).round(4))
''';

  Map<String, Object?> toJson() => {
    'unit': unit.name,
    'weighting': weighting.name,
    'document_count': documents.length,
    'feature_count': features.length,
    'non_zero': nonZeroCount,
    'documents': [for (final d in documents) d.toJson()],
    'features': features,
  };
}

/// Builds a [DocumentFeatureMatrix] across [packs] (optionally split [byPart],
/// sliced by TEI [structure] or `CorpusGraph` [graphNode], and/or augmented with
/// [customQueries] CQL hit-count columns) (DH-35).
DocumentFeatureMatrix buildDocumentFeatureMatrix(
  List<Pack> packs, {
  FeatureUnit unit = FeatureUnit.auto,
  DfmWeighting weighting = DfmWeighting.raw,
  bool byPart = false,
  int minFreq = 1,
  int minDocs = 1,
  int maxFeatures = 500,
  String? structure,
  String? graphNode,
  List<String> customQueries = const [],
}) {
  final trimmedStruct = structure?.trim() ?? '';
  final negStruct = trimmedStruct.startsWith('-');
  final structSel = trimmedStruct.isEmpty
      ? null
      : (negStruct ? trimmedStruct.substring(1) : trimmedStruct);
  final trimmedGraph = graphNode?.trim() ?? '';
  final negGraph = trimmedGraph.startsWith('-');
  final graphSel = trimmedGraph.isEmpty
      ? null
      : (negGraph ? trimmedGraph.substring(1) : trimmedGraph);

  final docs = <DocumentMeta>[];
  final rawDocCounts = <Map<String, int>>[];
  final totalFreq = <String, int>{};
  final docFreqMap = <String, int>{};

  final parsedQueries = <({String label, Query query})>[
    for (final q in customQueries)
      if (q.trim().isNotEmpty) (label: 'Q:${q.trim()}', query: Query.parse(q.trim())),
  ];

  void addSlice(Pack pack, String docId, String partName, SubcorpusSlice slice, int passageCount) {
    final toks = slice.tokens();
    final counts = <String, int>{};
    if (parsedQueries.isEmpty) {
      for (final f in extractFeatureStream(pack, toks, unit)) {
        counts[f] = (counts[f] ?? 0) + 1;
      }
    } else {
      final tokSet = toks.toSet();
      for (final pq in parsedQueries) {
        try {
          pq.query.checkLayers(pack);
          var hitCount = 0;
          for (final h in pq.query.run(pack)) {
            for (final s in h.spans) {
              if (tokSet.contains(s.start)) hitCount++;
            }
          }
          if (hitCount > 0) counts[pq.label] = hitCount;
        } on FormatException {
          // Pack lacks a layer named by this custom query; count remains 0.
        }
      }
    }
    docs.add(
      DocumentMeta(
        id: docId,
        packId: pack.info.id,
        title: pack.info.title,
        language: pack.info.language,
        licence: pack.info.licence.id,
        tokens: toks.length,
        passages: passageCount,
        part: partName,
      ),
    );
    rawDocCounts.add(counts);
    counts.forEach((feat, c) {
      totalFreq[feat] = (totalFreq[feat] ?? 0) + c;
      docFreqMap[feat] = (docFreqMap[feat] ?? 0) + 1;
    });
  }

  for (final pack in packs) {
    if (!byPart) {
      addSlice(
        pack,
        pack.info.id,
        '',
        SubcorpusSlice(
          pack,
          structureSelector: structSel,
          excludeStructure: negStruct,
          graphSelector: graphSel,
          excludeGraph: negGraph,
        ),
        pack.passageCount,
      );
      continue;
    }
    final partPassages = <String, int>{};
    final partOrder = <String>[];
    for (var p = 0; p < pack.passageCount; p++) {
      final part = pack.partOf(p).isNotEmpty ? pack.partOf(p) : pack.refs[p];
      if (!partPassages.containsKey(part)) partOrder.add(part);
      partPassages[part] = (partPassages[part] ?? 0) + 1;
    }
    for (final part in partOrder) {
      final id = packs.length == 1 ? part : '${pack.info.id}:$part';
      addSlice(
        pack,
        id,
        part,
        SubcorpusSlice(
          pack,
          part: part,
          structureSelector: structSel,
          excludeStructure: negStruct,
          graphSelector: graphSel,
          excludeGraph: negGraph,
        ),
        partPassages[part] ?? 0,
      );
    }
  }

  final kept =
      <String>[
        for (final e in totalFreq.entries)
          if (e.value >= minFreq && (docFreqMap[e.key] ?? 0) >= minDocs) e.key,
      ]..sort((a, b) {
        final c = (totalFreq[b] ?? 0).compareTo(totalFreq[a] ?? 0);
        return c != 0 ? c : a.compareTo(b);
      });
  final features = maxFeatures > 0 && kept.length > maxFeatures
      ? kept.sublist(0, maxFeatures)
      : kept;
  final featIndex = {for (var j = 0; j < features.length; j++) features[j]: j};
  final docFreq = [for (final f in features) docFreqMap[f] ?? 0];
  final rows = <Map<int, int>>[
    for (final m in rawDocCounts)
      {
        for (final e in m.entries)
          if (featIndex.containsKey(e.key)) featIndex[e.key]!: e.value,
      },
  ];

  return DocumentFeatureMatrix(
    documents: docs,
    features: features,
    rows: rows,
    docFreq: docFreq,
    unit: unit,
    weighting: weighting,
  );
}
