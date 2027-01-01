import 'dart:math' as math;

import 'pack.dart';
import 'parallels.dart';
import 'similar.dart';

/// Operating mode of the configurable text-reuse pipeline (TRACER / Passim / Tesserae).
enum ReuseMode {
  /// Winnowing shingle seeding + banded Smith-Waterman local alignment (Passim / text-matcher).
  verbatim,

  /// Rare-word IDF + proximity allusion matching (Tesserae / ParallelFinder).
  allusion,

  /// Fuses verbatim/fuzzy local alignment with lemma/rare-word allusions.
  hybrid,
}

/// Token normalization / feature level for text-reuse indexing.
enum ReuseFeature { auto, surface, spelling, lemma, domain }

/// Reproducible, JSON-serializable recipe for the text-reuse pipeline (TRACER style).
class ReuseRecipe {
  const ReuseRecipe({
    this.mode = ReuseMode.hybrid,
    this.feature = ReuseFeature.auto,
    this.shingleSize = 3,
    this.winnowWindow = 2,
    this.minAlignedTokens = 4,
    this.minIdentity = 0.55,
    this.ocrTolerance = 1,
    this.maxShingleFreq = 120,
    this.maxResults = 100,
  });

  final ReuseMode mode;
  final ReuseFeature feature;
  final int shingleSize;
  final int winnowWindow;
  final int minAlignedTokens;
  final double minIdentity;
  final int ocrTolerance;
  final int maxShingleFreq;
  final int maxResults;

  Map<String, Object?> toJson() => {
    'mode': mode.name,
    'feature': feature.name,
    'shingle_size': shingleSize,
    'winnow_window': winnowWindow,
    'min_aligned_tokens': minAlignedTokens,
    'min_identity': minIdentity,
    'ocr_tolerance': ocrTolerance,
    'max_shingle_freq': maxShingleFreq,
    'max_results': maxResults,
  };

  factory ReuseRecipe.fromJson(Map<String, Object?> j) => ReuseRecipe(
    mode: ReuseMode.values.firstWhere((m) => m.name == j['mode'], orElse: () => ReuseMode.hybrid),
    feature: ReuseFeature.values.firstWhere(
      (f) => f.name == j['feature'],
      orElse: () => ReuseFeature.auto,
    ),
    shingleSize: (j['shingle_size'] as int?) ?? 3,
    winnowWindow: (j['winnow_window'] as int?) ?? 2,
    minAlignedTokens: (j['min_aligned_tokens'] as int?) ?? 4,
    minIdentity: (j['min_identity'] as num?)?.toDouble() ?? 0.55,
    ocrTolerance: (j['ocr_tolerance'] as int?) ?? 1,
    maxShingleFreq: (j['max_shingle_freq'] as int?) ?? 120,
    maxResults: (j['max_results'] as int?) ?? 100,
  );
}

/// One aligned reused passage between two texts.
class ReuseMatch {
  const ReuseMatch({
    required this.sourceId,
    required this.targetId,
    required this.sourceStart,
    required this.sourceEnd,
    required this.targetStart,
    required this.targetEnd,
    required this.sourceRef,
    required this.targetRef,
    required this.sourceText,
    required this.targetText,
    required this.score,
    required this.identity,
    required this.tier,
    required this.alignedTokens,
  });

  final String sourceId, targetId;
  final int sourceStart, sourceEnd, targetStart, targetEnd;
  final String sourceRef, targetRef;
  final String sourceText, targetText;
  final double score;

  /// Share of aligned tokens that match (verbatim or under spelling/OCR tolerance), in `[0, 1]`.
  final double identity;

  /// `verbatim`, `fuzzy`, or `allusion`.
  final String tier;
  final int alignedTokens;
}

/// A Passim-style reuse cluster grouping every passage across the corpus that
/// shares the same reused stretch.
class ReuseCluster {
  const ReuseCluster({required this.id, required this.members, required this.edges});

  final int id;
  final List<({String packId, int start, int end, String ref, String text})> members;
  final List<ReuseMatch> edges;
}

/// Banded Smith-Waterman local sequence alignment result over token arrays.
typedef LocalAlignment = ({
  int aStart,
  int aEnd,
  int bStart,
  int bEnd,
  int score,
  int matched,
  int alignedLength,
});

/// Runs Smith-Waterman local alignment on two normalized token slices [a] and [b],
/// optionally allowing up to [ocrErrors] character edits for fuzzy/OCR matches.
LocalAlignment? smithWatermanTokens(
  List<String> a,
  List<String> b, {
  int matchScore = 2,
  int fuzzyScore = 1,
  int mismatchPenalty = -2,
  int gapPenalty = -2,
  int ocrErrors = 1,
}) {
  final m = a.length, n = b.length;
  if (m == 0 || n == 0) return null;

  final dp = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0));
  final trace = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0)); // 1=diag, 2=up, 3=left

  var bestScore = 0, bestI = 0, bestJ = 0;

  for (var i = 1; i <= m; i++) {
    final ai = a[i - 1];
    for (var j = 1; j <= n; j++) {
      final bj = b[j - 1];
      int sub;
      if (ai.isNotEmpty && ai == bj) {
        sub = matchScore;
      } else if (ocrErrors > 0 && ai.length >= 4 && bj.length >= 4 && within(ai, bj, ocrErrors)) {
        sub = fuzzyScore;
      } else {
        sub = mismatchPenalty;
      }
      final diag = dp[i - 1][j - 1] + sub;
      final up = dp[i - 1][j] + gapPenalty;
      final left = dp[i][j - 1] + gapPenalty;
      var val = 0, dir = 0;
      if (diag > val) {
        val = diag;
        dir = 1;
      }
      if (up > val) {
        val = up;
        dir = 2;
      }
      if (left > val) {
        val = left;
        dir = 3;
      }
      dp[i][j] = val;
      trace[i][j] = dir;
      if (val > bestScore) {
        bestScore = val;
        bestI = i;
        bestJ = j;
      }
    }
  }

  if (bestScore <= 0) return null;

  var i = bestI, j = bestJ;
  var matched = 0, aligned = 0;
  while (i > 0 && j > 0 && dp[i][j] > 0) {
    final dir = trace[i][j];
    if (dir == 1) {
      aligned++;
      final ai = a[i - 1], bj = b[j - 1];
      if (ai.isNotEmpty &&
          (ai == bj ||
              (ocrErrors > 0 && ai.length >= 4 && bj.length >= 4 && within(ai, bj, ocrErrors)))) {
        matched++;
      }
      i--;
      j--;
    } else if (dir == 2) {
      aligned++;
      i--;
    } else if (dir == 3) {
      aligned++;
      j--;
    } else {
      break;
    }
  }

  return (
    aStart: i,
    aEnd: bestI,
    bStart: j,
    bEnd: bestJ,
    score: bestScore,
    matched: matched,
    alignedLength: aligned,
  );
}

/// Winnowing shingle inverted index for corpus-wide text-reuse detection (Passim style).
class ReuseIndex {
  ReuseIndex._(this.packs, this.recipe, this._tokens, this._postings);

  final List<Pack> packs;
  final ReuseRecipe recipe;
  final List<List<String>> _tokens;
  final Map<int, List<({int packIdx, int pos})>> _postings;

  /// Builds a winnowing shingle index over [packs] using [recipe].
  factory ReuseIndex.build(List<Pack> packs, {ReuseRecipe recipe = const ReuseRecipe()}) {
    final tokens = [for (final p in packs) _extractTokens(p, recipe.feature)];
    final rawPostings = <int, List<({int packIdx, int pos})>>{};
    for (var pIdx = 0; pIdx < packs.length; pIdx++) {
      final fp = _winnowShingles(tokens[pIdx], recipe.shingleSize, recipe.winnowWindow);
      for (final (:hash, :pos) in fp) {
        (rawPostings[hash] ??= []).add((packIdx: pIdx, pos: pos));
      }
    }
    rawPostings.removeWhere((_, list) => list.length > recipe.maxShingleFreq);
    return ReuseIndex._(packs, recipe, tokens, rawPostings);
  }

  int get indexedShingles => _postings.length;

  /// Scans [target] against all indexed [packs] using [recipe].
  List<ReuseMatch> scan(Pack target, {bool excludeSelf = true}) {
    final results = <ReuseMatch>[];
    if (recipe.mode == ReuseMode.verbatim || recipe.mode == ReuseMode.hybrid) {
      results.addAll(_scanShingles(target, excludeSelf: excludeSelf));
    }
    if (recipe.mode == ReuseMode.allusion || recipe.mode == ReuseMode.hybrid) {
      results.addAll(_scanAllusions(target, excludeSelf: excludeSelf));
    }
    final deduped = _deduplicate(results);
    deduped.sort((a, b) => b.score.compareTo(a.score));
    return deduped.take(recipe.maxResults).toList();
  }

  /// Scans every ordered pair `(packs[i], packs[j])` with `i < j` across the index.
  List<ReuseMatch> scanAll() {
    final all = <ReuseMatch>[];
    for (var i = 0; i < packs.length; i++) {
      final matches = scan(packs[i], excludeSelf: true);
      for (final m in matches) {
        // Keep canonical pair ordering so each undirected reuse appears once.
        if (m.targetId.compareTo(m.sourceId) < 0) all.add(m);
      }
    }
    final deduped = _deduplicate(all);
    deduped.sort((a, b) => b.score.compareTo(a.score));
    return deduped.take(recipe.maxResults).toList();
  }

  List<ReuseMatch> _scanShingles(Pack target, {required bool excludeSelf}) {
    final targetTokens = _extractTokens(target, recipe.feature);
    final fp = _winnowShingles(targetTokens, recipe.shingleSize, recipe.winnowWindow);
    // Group seed hits by candidate source pack and approximate diagonal bucket.
    final buckets = <int, Map<int, List<({int sPos, int tPos})>>>{};
    for (final (:hash, :pos) in fp) {
      final hits = _postings[hash];
      if (hits == null) continue;
      for (final h in hits) {
        if (excludeSelf && packs[h.packIdx].info.id == target.info.id) continue;
        final diagBucket = (h.pos - pos) ~/ 12;
        final byDiag = buckets.putIfAbsent(h.packIdx, () => {});
        (byDiag[diagBucket] ??= []).add((sPos: h.pos, tPos: pos));
      }
    }

    final matches = <ReuseMatch>[];
    final pad = math.max(8, recipe.shingleSize * 3);

    buckets.forEach((pIdx, byDiag) {
      final source = packs[pIdx];
      final sourceTokens = _tokens[pIdx];
      final seenWindows = <String>{};

      for (final seeds in byDiag.values) {
        seeds.sort((a, b) => a.tPos.compareTo(b.tPos));
        // Merge nearby seeds into contiguous seed runs.
        var runStart = 0;
        while (runStart < seeds.length) {
          var runEnd = runStart;
          while (runEnd + 1 < seeds.length &&
              seeds[runEnd + 1].tPos - seeds[runEnd].tPos <= 24 &&
              (seeds[runEnd + 1].sPos - seeds[runEnd].sPos).abs() <= 24) {
            runEnd++;
          }
          var sMin = seeds[runStart].sPos, sMax = sMin + recipe.shingleSize;
          var tMin = seeds[runStart].tPos, tMax = tMin + recipe.shingleSize;
          for (var k = runStart + 1; k <= runEnd; k++) {
            sMin = math.min(sMin, seeds[k].sPos);
            sMax = math.max(sMax, seeds[k].sPos + recipe.shingleSize);
            tMin = math.min(tMin, seeds[k].tPos);
            tMax = math.max(tMax, seeds[k].tPos + recipe.shingleSize);
          }

          final sWinStart = math.max(0, sMin - pad);
          final sWinEnd = math.min(sourceTokens.length, sMax + pad);
          final tWinStart = math.max(0, tMin - pad);
          final tWinEnd = math.min(targetTokens.length, tMax + pad);
          final winKey = '$pIdx:${sWinStart ~/ 8}:${tWinStart ~/ 8}';
          if (seenWindows.add(winKey) &&
              (sWinEnd - sWinStart) <= 300 &&
              (tWinEnd - tWinStart) <= 300) {
            final aligned = smithWatermanTokens(
              sourceTokens.sublist(sWinStart, sWinEnd),
              targetTokens.sublist(tWinStart, tWinEnd),
              ocrErrors: recipe.ocrTolerance,
            );
            if (aligned != null && aligned.matched >= recipe.minAlignedTokens) {
              final identity = aligned.alignedLength == 0
                  ? 0.0
                  : aligned.matched / aligned.alignedLength;
              if (identity >= recipe.minIdentity) {
                final sStart = sWinStart + aligned.aStart;
                final sEnd = sWinStart + aligned.aEnd;
                final tStart = tWinStart + aligned.bStart;
                final tEnd = tWinStart + aligned.bEnd;
                final tier = identity >= 0.9 ? 'verbatim' : 'fuzzy';
                matches.add(
                  ReuseMatch(
                    sourceId: source.info.id,
                    targetId: target.info.id,
                    sourceStart: sStart,
                    sourceEnd: sEnd,
                    targetStart: tStart,
                    targetEnd: tEnd,
                    sourceRef: source.refs[source.passageOf(sStart)],
                    targetRef: target.refs[target.passageOf(tStart)],
                    sourceText: _spanText(source, sStart, sEnd),
                    targetText: _spanText(target, tStart, tEnd),
                    score: aligned.score.toDouble(),
                    identity: identity,
                    tier: tier,
                    alignedTokens: aligned.matched,
                  ),
                );
              }
            }
          }
          runStart = runEnd + 1;
        }
      }
    });
    return matches;
  }

  List<ReuseMatch> _scanAllusions(Pack target, {required bool excludeSelf}) {
    final mode = switch (recipe.feature) {
      ReuseFeature.surface => ParallelMode.exact,
      ReuseFeature.spelling => ParallelMode.spelling,
      ReuseFeature.lemma => ParallelMode.lemma,
      ReuseFeature.auto || ReuseFeature.domain => ParallelMode.auto,
    };
    final out = <ReuseMatch>[];
    for (final source in packs) {
      if (excludeSelf && source.info.id == target.info.id) continue;
      final finder = ParallelFinder(target, source, mode: mode);
      for (final _ in finder.run()) {}
      for (final p in finder.found.take(recipe.maxResults)) {
        final len = math.max(p.end - p.start, p.otherEnd - p.otherStart);
        final identity = len == 0 ? 0.0 : (p.shared.length / len).clamp(0.0, 1.0);
        out.add(
          ReuseMatch(
            sourceId: source.info.id,
            targetId: target.info.id,
            sourceStart: p.otherStart,
            sourceEnd: p.otherEnd,
            targetStart: p.start,
            targetEnd: p.end,
            sourceRef: source.refs[source.passageOf(p.otherStart)],
            targetRef: target.refs[target.passageOf(p.start)],
            sourceText: _spanText(source, p.otherStart, p.otherEnd),
            targetText: _spanText(target, p.start, p.end),
            score: p.score,
            identity: identity,
            tier: 'allusion',
            alignedTokens: p.shared.length,
          ),
        );
      }
    }
    return out;
  }

  static List<String> _extractTokens(Pack pack, ReuseFeature feature) {
    final lang = pack.info.language;
    final hasLemma = pack.layerNames.contains('lemma~');
    final hasDomain = pack.layerNames.contains('domain~');
    final layer = switch (feature) {
      ReuseFeature.surface => pack.layer('text')!,
      ReuseFeature.spelling => pack.layer('word') ?? pack.layer('form')!,
      ReuseFeature.lemma => pack.layer('lemma~') ?? pack.layer('form')!,
      ReuseFeature.domain =>
        hasDomain
            ? pack.layer('domain~')!
            : (hasLemma ? pack.layer('lemma~')! : pack.layer('form')!),
      ReuseFeature.auto =>
        hasLemma ? pack.layer('lemma~')! : (pack.layer('word') ?? pack.layer('form')!),
    };
    final useSpelling =
        feature == ReuseFeature.spelling || (feature == ReuseFeature.auto && !hasLemma);
    final cache = <int, String>{};
    return [
      for (var t = 0; t < pack.tokenCount; t++)
        cache.putIfAbsent(layer.id(t), () {
          final v = layer.value(t);
          if (v.isEmpty) return '';
          return useSpelling ? spellingKey(v, lang) : v;
        }),
    ];
  }

  /// Schleimer–Wilkerson–Aiken winnowing over token n-gram FNV-1a hashes.
  static List<({int hash, int pos})> _winnowShingles(List<String> tokens, int k, int w) {
    if (tokens.length < k || k <= 0) return const [];
    final hashes = <int>[];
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
      hashes.add(empty ? -1 : h);
    }

    final win = math.max(1, w);
    if (win == 1 || hashes.length <= win) {
      return [
        for (var i = 0; i < hashes.length; i++)
          if (hashes[i] >= 0) (hash: hashes[i], pos: i),
      ];
    }

    final out = <({int hash, int pos})>[];
    var lastPicked = -1;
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
      if (minIdx >= 0 && minIdx != lastPicked) {
        out.add((hash: minHash, pos: minIdx));
        lastPicked = minIdx;
      }
    }
    return out;
  }

  static List<ReuseMatch> _deduplicate(List<ReuseMatch> raw) {
    final sorted = [...raw]..sort((a, b) => b.score.compareTo(a.score));
    final kept = <ReuseMatch>[];
    for (final m in sorted) {
      final overlaps = kept.any(
        (k) =>
            k.sourceId == m.sourceId &&
            k.targetId == m.targetId &&
            k.sourceStart < m.sourceEnd &&
            m.sourceStart < k.sourceEnd &&
            k.targetStart < m.targetEnd &&
            m.targetStart < k.targetEnd,
      );
      if (!overlaps) kept.add(m);
    }
    return kept;
  }

  static String _spanText(Pack pack, int start, int end) {
    final text = pack.layer('text')!, after = pack.layer('after')!;
    final stop = math.min(end, pack.tokenCount);
    final out = StringBuffer();
    for (var t = start; t < stop; t++) {
      out.write(text.value(t));
      if (t + 1 < stop) out.write(after.value(t).isEmpty ? ' ' : after.value(t));
    }
    return out.toString().replaceAll(_ws, ' ').trim();
  }

  static final _ws = RegExp(r'\s+');
}

/// Groups pairwise [matches] into connected reuse clusters (Passim-style
/// transmission chains where overlapping spans across 2+ works share a source).
List<ReuseCluster> clusterReuses(List<ReuseMatch> matches) {
  if (matches.isEmpty) return const [];

  final nodes = <({String packId, int start, int end, String ref, String text})>[];
  final parent = <int>[];

  int find(int x) {
    while (parent[x] != x) {
      parent[x] = parent[parent[x]];
      x = parent[x];
    }
    return x;
  }

  void union(int a, int b) {
    final ra = find(a), rb = find(b);
    if (ra != rb) parent[rb] = ra;
  }

  int intern(String packId, int start, int end, String ref, String text) {
    for (var i = 0; i < nodes.length; i++) {
      final n = nodes[i];
      if (n.packId == packId && n.start < end && start < n.end) {
        final overlap = math.min(n.end, end) - math.max(n.start, start);
        final minLen = math.min(n.end - n.start, end - start);
        if (minLen > 0 && overlap * 2 >= minLen) return i;
      }
    }
    final idx = nodes.length;
    nodes.add((packId: packId, start: start, end: end, ref: ref, text: text));
    parent.add(idx);
    return idx;
  }

  final edgeNodes = <(int, ReuseMatch)>[];
  for (final m in matches) {
    final a = intern(m.sourceId, m.sourceStart, m.sourceEnd, m.sourceRef, m.sourceText);
    final b = intern(m.targetId, m.targetStart, m.targetEnd, m.targetRef, m.targetText);
    union(a, b);
    edgeNodes.add((a, m));
  }

  final memberGroups = <int, List<int>>{};
  for (var i = 0; i < nodes.length; i++) {
    memberGroups.putIfAbsent(find(i), () => []).add(i);
  }
  final edgeGroups = <int, List<ReuseMatch>>{};
  for (final (nodeIdx, m) in edgeNodes) {
    edgeGroups.putIfAbsent(find(nodeIdx), () => []).add(m);
  }

  final roots = memberGroups.keys.toList()
    ..sort((a, b) => memberGroups[b]!.length.compareTo(memberGroups[a]!.length));

  return [
    for (final (idx, root) in roots.indexed)
      ReuseCluster(
        id: idx + 1,
        members: [for (final ni in memberGroups[root]!) nodes[ni]],
        edges: edgeGroups[root] ?? const [],
      ),
  ];
}

/// Exports [matches] as RFC-4180 CSV suitable for spreadsheet or Gephi/R import (DH-18).
String exportReuseCsv(List<ReuseMatch> matches) {
  String cell(String s) {
    if (s.contains(',') || s.contains('"') || s.contains('\n') || s.contains('\r')) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }

  final out = StringBuffer()
    ..writeln(
      'source_id,source_ref,target_id,target_ref,tier,score,identity,aligned_tokens,source_text,target_text',
    );
  for (final m in matches) {
    out.writeln(
      [
        cell(m.sourceId),
        cell(m.sourceRef),
        cell(m.targetId),
        cell(m.targetRef),
        cell(m.tier),
        m.score.toStringAsFixed(3),
        m.identity.toStringAsFixed(3),
        '${m.alignedTokens}',
        cell(m.sourceText),
        cell(m.targetText),
      ].join(','),
    );
  }
  return out.toString();
}

/// Finds unnamed conceptual parallels / paraphrases between passages of [source]
/// and [target] given per-passage embedding vectors ([sourceVectors], [targetVectors])
/// using cosine similarity, returning `tier: 'paraphrase'` [ReuseMatch] items
/// compatible with [clusterReuses] and `addFontiumAnnotation` (DH-18).
List<ReuseMatch> semanticParaphraseMatches(
  Pack source,
  Pack target,
  List<List<double>> sourceVectors,
  List<List<double>> targetVectors, {
  double minCosine = 0.72,
  int limit = 50,
}) {
  final nSrc = math.min(source.passageCount, sourceVectors.length);
  final nTgt = math.min(target.passageCount, targetVectors.length);
  if (nSrc == 0 || nTgt == 0) return const [];

  double norm(List<double> v) {
    var s = 0.0;
    for (final x in v) {
      s += x * x;
    }
    return math.sqrt(s);
  }

  final srcNorms = [for (var i = 0; i < nSrc; i++) norm(sourceVectors[i])];
  final tgtNorms = [for (var j = 0; j < nTgt; j++) norm(targetVectors[j])];
  final out = <ReuseMatch>[];

  for (var i = 0; i < nSrc; i++) {
    final na = srcNorms[i];
    if (na == 0) continue;
    final va = sourceVectors[i];
    for (var j = 0; j < nTgt; j++) {
      final nb = tgtNorms[j];
      if (nb == 0) continue;
      final vb = targetVectors[j];
      final dims = math.min(va.length, vb.length);
      if (dims == 0) continue;
      var dot = 0.0;
      for (var d = 0; d < dims; d++) {
        dot += va[d] * vb[d];
      }
      final cos = dot / (na * nb);
      if (cos < minCosine) continue;
      final sStart = source.start(i), sEnd = source.end(i);
      final tStart = target.start(j), tEnd = target.end(j);
      out.add(
        ReuseMatch(
          sourceId: source.info.id,
          targetId: target.info.id,
          sourceStart: sStart,
          sourceEnd: sEnd,
          targetStart: tStart,
          targetEnd: tEnd,
          sourceRef: source.refs[i],
          targetRef: target.refs[j],
          sourceText: source.passageText(i),
          targetText: target.passageText(j),
          score: cos * 10.0,
          identity: cos.clamp(0.0, 1.0),
          tier: 'paraphrase',
          alignedTokens: math.min(sEnd - sStart, tEnd - tStart),
        ),
      );
    }
  }

  out.sort((a, b) => b.score.compareTo(a.score));
  return out.take(limit).toList();
}

// ---------------------------------------------------------------------------
// Token-Level Reuse Alignment Diff Inspector (DH-36)
// ---------------------------------------------------------------------------

/// Alignment relationship between one source token and target token in a reuse match.
enum ReuseAlignmentKind { exact, normalized, substitution, insertion, deletion }

/// One aligned token pair inside a [ReuseMatch] diff view (`DH-36`).
typedef AlignedReuseToken = ({String sourceToken, String targetToken, ReuseAlignmentKind kind});

/// Performs global token-level Needleman-Wunsch alignment over the matched spans
/// of [match] in [source] and [target], classifying each position as `exact`,
/// `normalized` (same folded/spelling key), `substitution`, `insertion`, or
/// `deletion` (`DH-36`).
List<AlignedReuseToken> alignReuseMatch(ReuseMatch match, Pack source, Pack target) {
  List<String> sliceTokens(Pack p, int start, int end) {
    final text = p.layer('text')!;
    final a = start.clamp(0, p.tokenCount);
    final b = end.clamp(a, p.tokenCount);
    return [for (var t = a; t < b; t++) text.value(t).trim()].where((s) => s.isNotEmpty).toList();
  }

  final src = sliceTokens(source, match.sourceStart, match.sourceEnd);
  final tgt = sliceTokens(target, match.targetStart, match.targetEnd);
  final m = src.length;
  final n = tgt.length;
  if (m == 0 && n == 0) return const [];

  final srcKeys = [for (final s in src) spellingKey(s, source.info.language)];
  final tgtKeys = [for (final t in tgt) spellingKey(t, target.info.language)];

  // Guard quadratic DP for very long spans.
  if (m * n > 40000) {
    final maxLen = math.max(m, n);
    return [
      for (var i = 0; i < maxLen; i++)
        () {
          final s = i < m ? src[i] : '';
          final t = i < n ? tgt[i] : '';
          final kind = s.isEmpty
              ? ReuseAlignmentKind.insertion
              : t.isEmpty
              ? ReuseAlignmentKind.deletion
              : s == t
              ? ReuseAlignmentKind.exact
              : srcKeys[i] == tgtKeys[i]
              ? ReuseAlignmentKind.normalized
              : ReuseAlignmentKind.substitution;
          return (sourceToken: s, targetToken: t, kind: kind);
        }(),
    ];
  }

  const gap = -2;
  final dp = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0));
  for (var i = 1; i <= m; i++) {
    dp[i][0] = i * gap;
  }
  for (var j = 1; j <= n; j++) {
    dp[0][j] = j * gap;
  }
  for (var i = 1; i <= m; i++) {
    for (var j = 1; j <= n; j++) {
      final sub = src[i - 1] == tgt[j - 1]
          ? 3
          : (srcKeys[i - 1].isNotEmpty && srcKeys[i - 1] == tgtKeys[j - 1])
          ? 2
          : -1;
      final diag = dp[i - 1][j - 1] + sub;
      final del = dp[i - 1][j] + gap;
      final ins = dp[i][j - 1] + gap;
      dp[i][j] = math.max(diag, math.max(del, ins));
    }
  }

  final out = <AlignedReuseToken>[];
  var i = m, j = n;
  while (i > 0 || j > 0) {
    if (i > 0 && j > 0) {
      final sub = src[i - 1] == tgt[j - 1]
          ? 3
          : (srcKeys[i - 1].isNotEmpty && srcKeys[i - 1] == tgtKeys[j - 1])
          ? 2
          : -1;
      if (dp[i][j] == dp[i - 1][j - 1] + sub) {
        final kind = src[i - 1] == tgt[j - 1]
            ? ReuseAlignmentKind.exact
            : (srcKeys[i - 1].isNotEmpty && srcKeys[i - 1] == tgtKeys[j - 1])
            ? ReuseAlignmentKind.normalized
            : ReuseAlignmentKind.substitution;
        out.add((sourceToken: src[i - 1], targetToken: tgt[j - 1], kind: kind));
        i--;
        j--;
        continue;
      }
    }
    if (i > 0 && dp[i][j] == dp[i - 1][j] + gap) {
      out.add((sourceToken: src[i - 1], targetToken: '', kind: ReuseAlignmentKind.deletion));
      i--;
    } else {
      out.add((sourceToken: '', targetToken: tgt[j - 1], kind: ReuseAlignmentKind.insertion));
      j--;
    }
  }
  return out.reversed.toList();
}
