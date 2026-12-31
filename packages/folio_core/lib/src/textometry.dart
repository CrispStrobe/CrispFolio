import 'dart:math' as math;

import 'fold.dart';
import 'pack.dart';
import 'query.dart';
import 'structure.dart';

/// Association metric for ranking collocates and Word Sketch partners.
enum AssociationMetric { logDice, mi, mi3, tScore, logLikelihood }

/// One slice of a [Subcorpus]: a [pack] optionally restricted to a part,
/// a TEI structural selector (e.g. `quote` or `cit[type=biblical]`), or its
/// negation (`excludeStructure: true`).
class SubcorpusSlice {
  const SubcorpusSlice(
    this.pack, {
    this.part,
    this.structureSelector,
    this.excludeStructure = false,
  });

  final Pack pack;
  final String? part;
  final String? structureSelector;
  final bool excludeStructure;

  /// Resolves the ordered token indices belonging to this slice.
  List<int> tokens() {
    final baseTokens = <int>[];
    if (part == null || part!.isEmpty) {
      for (var t = 0; t < pack.tokenCount; t++) {
        baseTokens.add(t);
      }
    } else {
      for (var p = 0; p < pack.passageCount; p++) {
        if (pack.partOf(p) == part || pack.refs[p] == part) {
          for (var t = pack.start(p); t < pack.end(p); t++) {
            baseTokens.add(t);
          }
        }
      }
    }
    if (structureSelector == null || structureSelector!.trim().isEmpty) {
      return baseTokens;
    }
    final sel = StructureSelector.parse(structureSelector!);
    final spans = StructureIndex.of(pack).match(sel);
    if (spans.isEmpty) return excludeStructure ? baseTokens : const [];
    final mask = List<bool>.filled(pack.tokenCount, false);
    for (final s in spans) {
      final stop = s.end <= pack.tokenCount ? s.end : pack.tokenCount;
      for (var t = s.start; t < stop; t++) {
        mask[t] = true;
      }
    }
    return [
      for (final t in baseTokens)
        if (mask[t] != excludeStructure) t,
    ];
  }
}

/// A named virtual subcorpus spanning one or more packs, parts, or TEI tags.
class Subcorpus {
  const Subcorpus(this.name, this.slices);

  final String name;
  final List<SubcorpusSlice> slices;

  factory Subcorpus.ofPacks(String name, List<Pack> packs, {String? structure}) {
    final trimmed = structure?.trim() ?? '';
    final neg = trimmed.startsWith('-');
    final sel = trimmed.isEmpty ? null : (neg ? trimmed.substring(1) : trimmed);
    return Subcorpus(name, [
      for (final p in packs) SubcorpusSlice(p, structureSelector: sel, excludeStructure: neg),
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
