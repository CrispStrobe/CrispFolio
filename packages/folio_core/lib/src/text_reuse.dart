import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'pack.dart';
import 'parallels.dart';
import 'similar.dart';
import 'structure.dart';

/// Operating mode of the configurable text-reuse pipeline (TRACER / Passim / Tesserae).
enum ReuseMode {
  /// Winnowing shingle seeding + banded affine-gap Smith-Waterman alignment (Passim / Text-PAIR).
  verbatim,

  /// Rare-word IDF + proximity allusion matching (Tesserae / ParallelFinder).
  allusion,

  /// Dense embedding cosine similarity for paraphrases and cross-lingual reuse.
  paraphrase,

  /// Fuses verbatim/fuzzy local alignment with lemma/rare-word allusions.
  hybrid,

  /// Runs verbatim/fuzzy alignment, rare-word allusions, and dense paraphrase matching.
  all,
}

/// Token or character normalization / feature level for text-reuse indexing.
enum ReuseFeature { auto, surface, spelling, lemma, domain, char }

/// Per-position edit operation in a local sequence alignment (DH-33).
enum AlignmentKind { match, fuzzy, substitute, deleteSource, insertTarget }

/// One aligned token pair or gap produced by [smithWatermanTokens].
typedef AlignmentOp = ({AlignmentKind kind, String source, String target});

/// Scholarly triage verdict for a candidate reuse match (DH-33).
enum ReuseVerdict { confirmed, paraphrase, sharedSource, allusion, falsePositive }

/// Persistent triage decision for one reuse candidate, serializable to JSONL.
class ReuseTriageRecord {
  const ReuseTriageRecord({
    required this.sourceId,
    required this.sourceStart,
    required this.sourceEnd,
    required this.targetId,
    required this.targetStart,
    required this.targetEnd,
    required this.verdict,
    this.commonSource,
    this.note,
  });

  final String sourceId;
  final int sourceStart, sourceEnd;
  final String targetId;
  final int targetStart, targetEnd;
  final ReuseVerdict verdict;
  final String? commonSource;
  final String? note;

  String get key => '$sourceId:$sourceStart-$sourceEnd->$targetId:$targetStart-$targetEnd';

  Map<String, Object?> toJson() => {
    'source_id': sourceId,
    'source_start': sourceStart,
    'source_end': sourceEnd,
    'target_id': targetId,
    'target_start': targetStart,
    'target_end': targetEnd,
    'verdict': verdict.name,
    'common_source': ?commonSource,
    'note': ?note,
  };

  factory ReuseTriageRecord.fromJson(Map<String, Object?> j) => ReuseTriageRecord(
    sourceId: (j['source_id'] as String?) ?? '',
    sourceStart: (j['source_start'] as int?) ?? 0,
    sourceEnd: (j['source_end'] as int?) ?? 0,
    targetId: (j['target_id'] as String?) ?? '',
    targetStart: (j['target_start'] as int?) ?? 0,
    targetEnd: (j['target_end'] as int?) ?? 0,
    verdict: ReuseVerdict.values.firstWhere(
      (v) => v.name == j['verdict'],
      orElse: () => ReuseVerdict.confirmed,
    ),
    commonSource: j['common_source'] as String?,
    note: j['note'] as String?,
  );

  String toJsonLine() => jsonEncode(toJson());

  static List<ReuseTriageRecord> parseJsonl(String text) {
    final out = <ReuseTriageRecord>[];
    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      final decoded = jsonDecode(line);
      if (decoded is Map<String, Object?>) {
        out.add(ReuseTriageRecord.fromJson(decoded));
      }
    }
    return out;
  }
}

/// Persists a scholarly [ReuseVerdict] triage decision as a standoff annotation
/// on [builder] (`reuse_triage`, separate from `fontes` so rejected or
/// shared-source candidates do not pollute the critical apparatus).
void addReuseTriageAnnotation(
  PackBuilder builder,
  ReuseMatch match,
  ReuseVerdict verdict, {
  String? commonSource,
  String? note,
}) {
  final data = <String, String>{
    'source': match.sourceId,
    'source_ref': match.sourceRef,
    'source_start': '${match.sourceStart}',
    'source_end': '${match.sourceEnd}',
    'tier': match.tier,
    'verdict': verdict.name,
    'score': match.score.toStringAsFixed(3),
    if (commonSource != null && commonSource.trim().isNotEmpty)
      'common_source': commonSource.trim()
    else if (match.commonSource != null && match.commonSource!.trim().isNotEmpty)
      'common_source': match.commonSource!.trim(),
    if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
  };
  builder.annotations.add(Annotation('reuse_triage', match.targetStart, match.targetEnd, data));
}

/// Reproducible, JSON-serializable recipe for the text-reuse pipeline (TRACER / Passim style).
class ReuseRecipe {
  const ReuseRecipe({
    this.mode = ReuseMode.hybrid,
    this.feature = ReuseFeature.auto,
    this.shingleSize = 3,
    this.charShingleSize = 5,
    this.winnowWindow = 2,
    this.minAlignedTokens = 4,
    this.minIdentity = 0.55,
    this.ocrTolerance = 1,
    this.gapExtend = -1,
    this.bandWidth = 48,
    this.maxShingleFreq = 120,
    this.maxResults = 100,
    this.unattributedOnly = false,
    this.minCosine = 0.72,
    this.commonSourceIds = const [],
  });

  final ReuseMode mode;
  final ReuseFeature feature;
  final int shingleSize;
  final int charShingleSize;
  final int winnowWindow;
  final int minAlignedTokens;
  final double minIdentity;
  final int ocrTolerance;
  final int gapExtend;
  final int bandWidth;
  final int maxShingleFreq;
  final int maxResults;
  final bool unattributedOnly;
  final double minCosine;
  final List<String> commonSourceIds;

  Map<String, Object?> toJson() => {
    'mode': mode.name,
    'feature': feature.name,
    'shingle_size': shingleSize,
    'char_shingle_size': charShingleSize,
    'winnow_window': winnowWindow,
    'min_aligned_tokens': minAlignedTokens,
    'min_identity': minIdentity,
    'ocr_tolerance': ocrTolerance,
    'gap_extend': gapExtend,
    'band_width': bandWidth,
    'max_shingle_freq': maxShingleFreq,
    'max_results': maxResults,
    'unattributed_only': unattributedOnly,
    'min_cosine': minCosine,
    if (commonSourceIds.isNotEmpty) 'common_source_ids': commonSourceIds,
  };

  factory ReuseRecipe.fromJson(Map<String, Object?> j) => ReuseRecipe(
    mode: ReuseMode.values.firstWhere((m) => m.name == j['mode'], orElse: () => ReuseMode.hybrid),
    feature: ReuseFeature.values.firstWhere(
      (f) => f.name == j['feature'],
      orElse: () => ReuseFeature.auto,
    ),
    shingleSize: (j['shingle_size'] as int?) ?? 3,
    charShingleSize: (j['char_shingle_size'] as int?) ?? 5,
    winnowWindow: (j['winnow_window'] as int?) ?? 2,
    minAlignedTokens: (j['min_aligned_tokens'] as int?) ?? 4,
    minIdentity: (j['min_identity'] as num?)?.toDouble() ?? 0.55,
    ocrTolerance: (j['ocr_tolerance'] as int?) ?? 1,
    gapExtend: (j['gap_extend'] as int?) ?? -1,
    bandWidth: (j['band_width'] as int?) ?? 48,
    maxShingleFreq: (j['max_shingle_freq'] as int?) ?? 120,
    maxResults: (j['max_results'] as int?) ?? 100,
    unattributedOnly: (j['unattributed_only'] as bool?) ?? false,
    minCosine: (j['min_cosine'] as num?)?.toDouble() ?? 0.72,
    commonSourceIds: [
      for (final id in (j['common_source_ids'] as List?) ?? const [])
        if (id is String && id.trim().isNotEmpty) id.trim(),
    ],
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
    this.alignment = const [],
    this.significance = 0.0,
    this.isAttributed = false,
    this.commonSource,
  });

  final String sourceId, targetId;
  final int sourceStart, sourceEnd, targetStart, targetEnd;
  final String sourceRef, targetRef;
  final String sourceText, targetText;
  final double score;

  /// Share of aligned tokens that match (verbatim or under spelling/OCR tolerance), in `[0, 1]`.
  final double identity;

  /// `verbatim`, `fuzzy`, `allusion`, or `paraphrase`.
  final String tier;
  final int alignedTokens;

  /// Token-level alignment operations (`match`, `fuzzy`, `substitute`, `deleteSource`, `insertTarget`).
  final List<AlignmentOp> alignment;

  /// IDF-weighted passage distinctiveness score (higher = rarer shared vocabulary).
  final double significance;

  /// Whether the target span is already explicitly marked in TEI (`<quote>`/`<cit>`/`<q>`)
  /// or persisted in the target pack's `fontes` apparatus.
  final bool isAttributed;

  /// Optional shared canonical source explanation (e.g. `"vulgata GEN.1.1"`).
  final String? commonSource;

  /// Scores can tie, especially for exact quotations. Apply the same ordering
  /// when truncating one target or the full result across several targets.
  static int byScore(ReuseMatch a, ReuseMatch b) {
    var order = b.score.compareTo(a.score);
    if (order == 0) order = a.targetId.compareTo(b.targetId);
    if (order == 0) order = a.targetStart.compareTo(b.targetStart);
    if (order == 0) order = a.targetEnd.compareTo(b.targetEnd);
    if (order == 0) order = a.sourceId.compareTo(b.sourceId);
    if (order == 0) order = a.sourceStart.compareTo(b.sourceStart);
    if (order == 0) order = a.sourceEnd.compareTo(b.sourceEnd);
    if (order == 0) order = a.tier.compareTo(b.tier);
    return order;
  }

  ReuseMatch copyWith({
    double? score,
    double? significance,
    bool? isAttributed,
    String? commonSource,
    List<AlignmentOp>? alignment,
  }) => ReuseMatch(
    sourceId: sourceId,
    targetId: targetId,
    sourceStart: sourceStart,
    sourceEnd: sourceEnd,
    targetStart: targetStart,
    targetEnd: targetEnd,
    sourceRef: sourceRef,
    targetRef: targetRef,
    sourceText: sourceText,
    targetText: targetText,
    score: score ?? this.score,
    identity: identity,
    tier: tier,
    alignedTokens: alignedTokens,
    alignment: alignment ?? this.alignment,
    significance: significance ?? this.significance,
    isAttributed: isAttributed ?? this.isAttributed,
    commonSource: commonSource ?? this.commonSource,
  );
}

/// A Passim-style reuse cluster grouping every passage across the corpus that
/// shares the same reused stretch.
class ReuseCluster {
  const ReuseCluster({
    required this.id,
    required this.members,
    required this.edges,
    this.commonSource,
  });

  final int id;
  final List<({String packId, int start, int end, String ref, String text})> members;
  final List<ReuseMatch> edges;

  /// Optional common-source anchor shared by members of this cluster.
  final String? commonSource;
}

/// Banded Gotoh affine-gap Smith-Waterman local sequence alignment result over token arrays.
typedef LocalAlignment = ({
  int aStart,
  int aEnd,
  int bStart,
  int bEnd,
  int score,
  int matched,
  int alignedLength,
  List<AlignmentOp> ops,
});

/// Returns sorted half-open token ranges `[start, end)` in [pack] that are already
/// explicitly marked as quotations or citations via TEI `<quote>`/`<cit>`/`<q>`
/// spans or persisted `fontes` apparatus annotations (DH-33).
List<({int start, int end})> explicitCitationRanges(Pack pack) {
  final ranges = <({int start, int end})>[];
  final struct = StructureIndex.of(pack);
  for (final tag in const ['quote', 'cit', 'q']) {
    for (final s in struct.byTag(tag)) {
      if (s.end > s.start) ranges.add((start: s.start, end: s.end));
    }
  }
  for (final a in pack.annotations) {
    if (a.type == 'fontes' && a.end > a.start) {
      ranges.add((start: a.start, end: a.end));
    }
  }
  if (ranges.length <= 1) return ranges;
  ranges.sort((x, y) => x.start != y.start ? x.start.compareTo(y.start) : x.end.compareTo(y.end));
  final merged = <({int start, int end})>[ranges.first];
  for (var i = 1; i < ranges.length; i++) {
    final prev = merged.last, cur = ranges[i];
    if (cur.start <= prev.end) {
      merged[merged.length - 1] = (start: prev.start, end: math.max(prev.end, cur.end));
    } else {
      merged.add(cur);
    }
  }
  return merged;
}

/// Returns whether at least half of `[start, end)` overlaps any range in [ranges].
bool isSpanAttributed(int start, int end, List<({int start, int end})> ranges) {
  if (ranges.isEmpty || end <= start) return false;
  var covered = 0;
  for (final r in ranges) {
    if (r.end <= start) continue;
    if (r.start >= end) break;
    covered += math.min(end, r.end) - math.max(start, r.start);
  }
  return covered * 2 >= (end - start);
}

/// Runs diagonal-banded Gotoh affine-gap Smith-Waterman local alignment on two
/// normalized token slices [a] and [b], optionally allowing up to [ocrErrors]
/// character edits for fuzzy/OCR matches and optional per-token [idfWeights].
///
/// Uses $O(m \cdot \text{band})$ memory so long block quotations (1,000+ tokens)
/// align cleanly without quadratic memory blowup (DH-33).
LocalAlignment? smithWatermanTokens(
  List<String> a,
  List<String> b, {
  int matchScore = 2,
  int fuzzyScore = 1,
  int mismatchPenalty = -2,
  int gapPenalty = -2,
  int gapExtend = -1,
  int ocrErrors = 1,
  int bandWidth = 48,
  Map<String, double>? idfWeights,
}) {
  final m = a.length, n = b.length;
  if (m == 0 || n == 0) return null;

  final effGapExtend = gapExtend > 0 ? -gapExtend : gapExtend;
  final effGapOpen = gapPenalty > 0 ? -gapPenalty : gapPenalty;
  // Use full matrix for short slices or when caller disables banding.
  final useBand = bandWidth > 0 && math.max(m, n) > bandWidth * 2;
  final halfBand = useBand ? bandWidth : math.max(m, n);
  final width = useBand ? (halfBand * 2 + 1) : (n + 1);
  final negInf = -1e9;

  int rowOrigin(int i) {
    if (!useBand) return 0;
    final center = (i * n) ~/ m;
    return math.max(0, center - halfBand);
  }

  int colToSlot(int i, int j) => j - rowOrigin(i);

  final rows = m + 1;
  final totalCells = rows * width;
  final h = Float64List(totalCells);
  final e = Float64List(totalCells);
  final f = Float64List(totalCells);
  // Packed Gotoh traceback byte per cell:
  // bits 0..1 -> H source (0=zero, 1=diag, 2=F/up, 3=E/left)
  // bit 2     -> E source (0=open from H, 1=extend from E)
  // bit 3     -> F source (0=open from H, 1=extend from F)
  final trace = Uint8List(totalCells);
  for (var k = 0; k < totalCells; k++) {
    e[k] = negInf;
    f[k] = negInf;
  }

  var bestScore = 0.0;
  var bestI = 0, bestJ = 0;

  double weightOf(String token) {
    if (idfWeights == null || token.isEmpty) return 1.0;
    final w = idfWeights[token];
    if (w == null || w <= 0) return 1.0;
    return w.clamp(0.4, 2.5);
  }

  for (var i = 1; i <= m; i++) {
    final ai = a[i - 1];
    final oCur = rowOrigin(i);
    final oPrev = rowOrigin(i - 1);
    final jStart = math.max(1, oCur);
    final jEnd = math.min(n, oCur + width - 1);
    final baseCur = i * width;
    final basePrev = (i - 1) * width;

    for (var j = jStart; j <= jEnd; j++) {
      final bj = b[j - 1];
      final slot = j - oCur;
      final cell = baseCur + slot;

      double sub;
      if (ai.isNotEmpty && ai == bj) {
        sub = matchScore * weightOf(ai);
      } else if (ocrErrors > 0 && ai.length >= 4 && bj.length >= 4 && within(ai, bj, ocrErrors)) {
        sub = fuzzyScore * math.min(weightOf(ai), weightOf(bj));
      } else {
        sub = mismatchPenalty.toDouble();
      }

      // Diagonal (i-1, j-1)
      final prevDiagSlot = (j - 1) - oPrev;
      final diagPrev = (prevDiagSlot >= 0 && prevDiagSlot < width)
          ? h[basePrev + prevDiagSlot]
          : 0.0;
      final diag = diagPrev + sub;

      // Up / deletion in source (i-1, j) -> F
      final prevUpSlot = j - oPrev;
      double fVal = negInf;
      var fBit = 0;
      if (prevUpSlot >= 0 && prevUpSlot < width) {
        final upCell = basePrev + prevUpSlot;
        final openF = h[upCell] + effGapOpen;
        final extF = f[upCell] + effGapExtend;
        if (extF >= openF) {
          fVal = extF;
          fBit = 1;
        } else {
          fVal = openF;
          fBit = 0;
        }
      }
      f[cell] = fVal;

      // Left / insertion in target (i, j-1) -> E
      final leftSlot = slot - 1;
      double eVal = negInf;
      var eBit = 0;
      if (leftSlot >= 0) {
        final leftCell = baseCur + leftSlot;
        final openE = h[leftCell] + effGapOpen;
        final extE = e[leftCell] + effGapExtend;
        if (extE >= openE) {
          eVal = extE;
          eBit = 1;
        } else {
          eVal = openE;
          eBit = 0;
        }
      }
      e[cell] = eVal;

      var val = 0.0;
      var hDir = 0;
      if (diag > val) {
        val = diag;
        hDir = 1;
      }
      if (fVal > val) {
        val = fVal;
        hDir = 2;
      }
      if (eVal > val) {
        val = eVal;
        hDir = 3;
      }
      h[cell] = val;
      trace[cell] = hDir | (eBit << 2) | (fBit << 3);

      if (val > bestScore) {
        bestScore = val;
        bestI = i;
        bestJ = j;
      }
    }
  }

  if (bestScore <= 0) return null;

  // Gotoh state traceback: state 0 = H, 1 = F (up), 2 = E (left).
  var i = bestI, j = bestJ, state = 0;
  var matched = 0, aligned = 0;
  final revOps = <AlignmentOp>[];

  while (i > 0 && j > 0) {
    final slot = colToSlot(i, j);
    if (slot < 0 || slot >= width) break;
    final cell = i * width + slot;
    final t = trace[cell];
    if (state == 0) {
      if (h[cell] <= 0) break;
      final hDir = t & 3;
      if (hDir == 1) {
        final ai = a[i - 1], bj = b[j - 1];
        aligned++;
        if (ai.isNotEmpty && ai == bj) {
          matched++;
          revOps.add((kind: AlignmentKind.match, source: ai, target: bj));
        } else if (ocrErrors > 0 && ai.length >= 4 && bj.length >= 4 && within(ai, bj, ocrErrors)) {
          matched++;
          revOps.add((kind: AlignmentKind.fuzzy, source: ai, target: bj));
        } else {
          revOps.add((kind: AlignmentKind.substitute, source: ai, target: bj));
        }
        i--;
        j--;
      } else if (hDir == 2) {
        state = 1;
      } else if (hDir == 3) {
        state = 2;
      } else {
        break;
      }
    } else if (state == 1) {
      // Deletion from source (`a[i-1]`, gap in target)
      aligned++;
      revOps.add((kind: AlignmentKind.deleteSource, source: a[i - 1], target: ''));
      final extendF = (t & 8) != 0;
      i--;
      if (!extendF) state = 0;
    } else {
      // Insertion in target (gap in source, `b[j-1]`)
      aligned++;
      revOps.add((kind: AlignmentKind.insertTarget, source: '', target: b[j - 1]));
      final extendE = (t & 4) != 0;
      j--;
      if (!extendE) state = 0;
    }
  }

  return (
    aStart: i,
    aEnd: bestI,
    bStart: j,
    bEnd: bestJ,
    score: bestScore.round(),
    matched: matched,
    alignedLength: aligned,
    ops: revOps.reversed.toList(),
  );
}

/// Winnowing shingle inverted index for corpus-wide text-reuse detection (Passim / Text-PAIR style).
class ReuseIndex {
  ReuseIndex._(this.packs, this.recipe, this._tokens, this._idf, this._postings, this._attributed);

  final List<Pack> packs;
  final ReuseRecipe recipe;
  final List<List<String>> _tokens;
  final Map<String, double> _idf;
  final Map<int, List<({int packIdx, int pos})>> _postings;
  final Map<String, List<({int start, int end})>> _attributed;

  /// Builds a winnowing shingle index (token or character $k$-gram) over [packs] using [recipe].
  factory ReuseIndex.build(List<Pack> packs, {ReuseRecipe recipe = const ReuseRecipe()}) {
    final tokens = [for (final p in packs) _extractTokens(p, recipe.feature)];
    final idf = _computeIdf(tokens);
    final rawPostings = <int, List<({int packIdx, int pos})>>{};
    for (var pIdx = 0; pIdx < packs.length; pIdx++) {
      final fp = recipe.feature == ReuseFeature.char
          ? _winnowCharShingles(tokens[pIdx], recipe.charShingleSize, recipe.winnowWindow)
          : _winnowShingles(tokens[pIdx], recipe.shingleSize, recipe.winnowWindow);
      for (final (:hash, :pos) in fp) {
        (rawPostings[hash] ??= []).add((packIdx: pIdx, pos: pos));
      }
    }
    rawPostings.removeWhere((_, list) => list.length > recipe.maxShingleFreq);
    final attributed = {for (final p in packs) p.info.id: explicitCitationRanges(p)};
    return ReuseIndex._(packs, recipe, tokens, idf, rawPostings, attributed);
  }

  int get indexedShingles => _postings.length;

  /// Scans [target] against all indexed [packs] using [recipe]. Applies [accept]
  /// before removing overlaps and taking the requested number of matches.
  List<ReuseMatch> scan(Pack target, {bool excludeSelf = true, bool Function(ReuseMatch)? accept}) {
    final results = <ReuseMatch>[];
    final runVerbatim =
        recipe.mode == ReuseMode.verbatim ||
        recipe.mode == ReuseMode.hybrid ||
        recipe.mode == ReuseMode.all;
    final runAllusion =
        recipe.mode == ReuseMode.allusion ||
        recipe.mode == ReuseMode.hybrid ||
        recipe.mode == ReuseMode.all;
    if (runVerbatim) {
      results.addAll(_scanShingles(target, excludeSelf: excludeSelf));
    }
    if (runAllusion) {
      results.addAll(_scanAllusions(target, excludeSelf: excludeSelf, deferLimit: accept != null));
    }
    if (accept != null) results.retainWhere(accept);
    var deduped = _deduplicate(results);
    if (recipe.unattributedOnly) {
      deduped = [
        for (final m in deduped)
          if (!m.isAttributed) m,
      ];
    }
    if (recipe.commonSourceIds.isNotEmpty) {
      deduped = annotateCommonSources(deduped, recipe.commonSourceIds.toSet());
    }
    deduped.sort(ReuseMatch.byScore);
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
    var deduped = _deduplicate(all);
    if (recipe.unattributedOnly) {
      deduped = [
        for (final m in deduped)
          if (!m.isAttributed) m,
      ];
    }
    if (recipe.commonSourceIds.isNotEmpty) {
      deduped = annotateCommonSources(deduped, recipe.commonSourceIds.toSet());
    }
    deduped.sort(ReuseMatch.byScore);
    return deduped.take(recipe.maxResults).toList();
  }

  List<ReuseMatch> _scanShingles(Pack target, {required bool excludeSelf}) {
    final targetTokens = _extractTokens(target, recipe.feature);
    final targetAttributed = _attributed[target.info.id] ?? explicitCitationRanges(target);
    final fp = recipe.feature == ReuseFeature.char
        ? _winnowCharShingles(targetTokens, recipe.charShingleSize, recipe.winnowWindow)
        : _winnowShingles(targetTokens, recipe.shingleSize, recipe.winnowWindow);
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
    const maxWindowTokens = 4000;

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
          final sWinEnd = math.min(
            sourceTokens.length,
            math.min(sMax + pad, sWinStart + maxWindowTokens),
          );
          final tWinStart = math.max(0, tMin - pad);
          final tWinEnd = math.min(
            targetTokens.length,
            math.min(tMax + pad, tWinStart + maxWindowTokens),
          );
          final winKey = '$pIdx:${sWinStart ~/ 8}:${tWinStart ~/ 8}';
          if (seenWindows.add(winKey) && sWinEnd > sWinStart && tWinEnd > tWinStart) {
            final aligned = smithWatermanTokens(
              sourceTokens.sublist(sWinStart, sWinEnd),
              targetTokens.sublist(tWinStart, tWinEnd),
              ocrErrors: recipe.ocrTolerance,
              gapExtend: recipe.gapExtend,
              bandWidth: recipe.bandWidth,
              idfWeights: _idf,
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
                final sig = _passageSignificance(aligned.ops, _idf);
                final attributed = isSpanAttributed(tStart, tEnd, targetAttributed);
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
                    alignment: aligned.ops,
                    significance: sig,
                    isAttributed: attributed,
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

  List<ReuseMatch> _scanAllusions(
    Pack target, {
    required bool excludeSelf,
    required bool deferLimit,
  }) {
    final mode = switch (recipe.feature) {
      ReuseFeature.surface => ParallelMode.exact,
      ReuseFeature.spelling || ReuseFeature.char => ParallelMode.spelling,
      ReuseFeature.lemma => ParallelMode.lemma,
      ReuseFeature.auto || ReuseFeature.domain => ParallelMode.auto,
    };
    final targetAttributed = _attributed[target.info.id] ?? explicitCitationRanges(target);
    final out = <ReuseMatch>[];
    for (final source in packs) {
      if (excludeSelf && source.info.id == target.info.id) continue;
      final finder = ParallelFinder(target, source, mode: mode);
      for (final _ in finder.run()) {}
      final hits = deferLimit ? finder.found : finder.found.take(recipe.maxResults);
      for (final p in hits) {
        final len = math.max(p.end - p.start, p.otherEnd - p.otherStart);
        final identity = len == 0 ? 0.0 : (p.shared.length / len).clamp(0.0, 1.0);
        final attributed = isSpanAttributed(p.start, p.end, targetAttributed);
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
            significance: p.score,
            isAttributed: attributed,
          ),
        );
      }
    }
    return out;
  }

  static Map<String, double> _computeIdf(List<List<String>> corpusTokens) {
    final tf = <String, int>{};
    var total = 0;
    for (final doc in corpusTokens) {
      for (final tok in doc) {
        if (tok.isEmpty) continue;
        tf.update(tok, (v) => v + 1, ifAbsent: () => 1);
        total++;
      }
    }
    if (total == 0) return const {};
    // Normalized log-IDF centered around ~1.0 so rare tokens upweight and boilerplate downweights.
    final denom = math.log(total + 1.0);
    return {
      for (final e in tf.entries)
        e.key: denom <= 0 ? 1.0 : (math.log((total + 1.0) / (e.value + 1.0)) / denom) * 2.0,
    };
  }

  static double _passageSignificance(List<AlignmentOp> ops, Map<String, double> idf) {
    if (ops.isEmpty) return 0.0;
    var sum = 0.0;
    var matched = 0;
    for (final op in ops) {
      if (op.kind == AlignmentKind.match || op.kind == AlignmentKind.fuzzy) {
        matched++;
        final w = idf[op.source] ?? idf[op.target] ?? 1.0;
        sum += op.kind == AlignmentKind.match ? w : w * 0.65;
      }
    }
    if (matched == 0) return 0.0;
    return sum / math.sqrt(ops.length);
  }

  static List<String> _extractTokens(Pack pack, ReuseFeature feature) {
    final lang = pack.info.language;
    final hasLemma = pack.layerNames.contains('lemma~');
    final hasDomain = pack.layerNames.contains('domain~');
    final layer = switch (feature) {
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
        feature == ReuseFeature.spelling ||
        feature == ReuseFeature.char ||
        (feature == ReuseFeature.auto && !hasLemma);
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

  // Split the FNV multiplier 0x01000193 to keep each intermediate exact
  // when compiled to JavaScript. Native and web must select the same seeds.
  static int _hashStep(int h) => ((h << 24) + h * 0x193) & 0x7fffffff;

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
          h = _hashStep(h ^ s.codeUnitAt(c));
        }
        h = _hashStep(h ^ 0x1f);
      }
      hashes.add(empty ? -1 : h);
    }

    return _winnowHashes(hashes, w);
  }

  /// Character $k$-gram winnowing (Passim / Text-PAIR style) resilient to OCR
  /// word splits, hyphenation, clitics, and spelling noise (DH-33).
  static List<({int hash, int pos})> _winnowCharShingles(List<String> tokens, int k, int w) {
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
        h = _hashStep(h ^ cu);
      }
      hashes[i] = nonSpace >= 3 ? h : -1;
    }
    final raw = _winnowHashes(hashes, math.max(2, w));
    final out = <({int hash, int pos})>[];
    int? lastHash, lastTok;
    for (final item in raw) {
      final tokPos = charToTok[item.pos];
      if (item.hash == lastHash && tokPos == lastTok) continue;
      out.add((hash: item.hash, pos: tokPos));
      lastHash = item.hash;
      lastTok = tokPos;
    }
    return out;
  }

  static List<({int hash, int pos})> _winnowHashes(List<int> hashes, int w) {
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
    final sorted = [...raw]..sort(ReuseMatch.byScore);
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

/// Annotates pairwise [matches] between non-anchor works with `commonSource`
/// whenever both sides overlap a match against any canonical anchor pack in
/// [commonSourceIds] (e.g. `vulgata`, `sblgnt`, `quran`) (DH-33).
List<ReuseMatch> annotateCommonSources(List<ReuseMatch> matches, Set<String> commonSourceIds) {
  if (matches.isEmpty || commonSourceIds.isEmpty) return matches;

  // Map (packId, start, end) -> list of anchor citations hitting that span.
  final anchorHits = <String, List<({int start, int end, String anchorLabel})>>{};
  for (final m in matches) {
    if (commonSourceIds.contains(m.sourceId) && !commonSourceIds.contains(m.targetId)) {
      (anchorHits[m.targetId] ??= []).add((
        start: m.targetStart,
        end: m.targetEnd,
        anchorLabel: '${m.sourceId} ${m.sourceRef}',
      ));
    } else if (commonSourceIds.contains(m.targetId) && !commonSourceIds.contains(m.sourceId)) {
      (anchorHits[m.sourceId] ??= []).add((
        start: m.sourceStart,
        end: m.sourceEnd,
        anchorLabel: '${m.targetId} ${m.targetRef}',
      ));
    }
  }
  if (anchorHits.isEmpty) return matches;

  String? findAnchor(String packId, int start, int end) {
    final hits = anchorHits[packId];
    if (hits == null) return null;
    for (final h in hits) {
      if (h.start < end && start < h.end) {
        final overlap = math.min(h.end, end) - math.max(h.start, start);
        final minLen = math.min(h.end - h.start, end - start);
        if (minLen > 0 && overlap * 3 >= minLen) return h.anchorLabel;
      }
    }
    return null;
  }

  return [
    for (final m in matches)
      if (commonSourceIds.contains(m.sourceId) || commonSourceIds.contains(m.targetId))
        m
      else
        () {
          final a = findAnchor(m.sourceId, m.sourceStart, m.sourceEnd);
          final b = findAnchor(m.targetId, m.targetStart, m.targetEnd);
          final shared = a ?? b;
          return shared == null ? m : m.copyWith(commonSource: shared);
        }(),
  ];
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
      () {
        final edges = edgeGroups[root] ?? const <ReuseMatch>[];
        String? common;
        for (final e in edges) {
          if (e.commonSource != null) {
            common = e.commonSource;
            break;
          }
        }
        return ReuseCluster(
          id: idx + 1,
          members: [for (final ni in memberGroups[root]!) nodes[ni]],
          edges: edges,
          commonSource: common,
        );
      }(),
  ];
}

/// Exports [matches] as RFC-4180 CSV suitable for spreadsheet or Gephi/R import (DH-18 / DH-33).
String exportReuseCsv(List<ReuseMatch> matches) {
  String cell(String s) {
    if (s.contains(',') || s.contains('"') || s.contains('\n') || s.contains('\r')) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }

  final out = StringBuffer()
    ..writeln(
      'source_id,source_ref,target_id,target_ref,tier,score,identity,aligned_tokens,source_text,target_text,is_attributed,significance,common_source',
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
        m.isAttributed ? 'yes' : 'no',
        m.significance.toStringAsFixed(3),
        cell(m.commonSource ?? ''),
      ].join(','),
    );
  }
  return out.toString();
}

/// One pre-embedded passage/piece vector for fast cross-lingual semantic reuse (DH-34).
typedef EmbeddedPiece = ({int passage, int start, int end, Float32List vector});

/// Finds unnamed conceptual parallels and cross-lingual paraphrases between
/// pre-normalized [sourcePieces] and [targetPieces] (e.g. from `MeaningIndex`),
/// respecting [unattributedOnly] and [minCosine] (DH-34).
List<ReuseMatch> semanticParaphrasePieceMatches(
  Pack source,
  Pack target,
  List<EmbeddedPiece> sourcePieces,
  List<EmbeddedPiece> targetPieces, {
  double minCosine = 0.72,
  int limit = 50,
  bool unattributedOnly = false,
}) {
  if (sourcePieces.isEmpty || targetPieces.isEmpty || limit <= 0) return const [];
  final targetAttributed = explicitCitationRanges(target);
  final out = <ReuseMatch>[];

  for (final sp in sourcePieces) {
    final va = sp.vector;
    if (va.isEmpty) continue;
    for (final tp in targetPieces) {
      final vb = tp.vector;
      final dims = math.min(va.length, vb.length);
      if (dims == 0) continue;
      var dot = 0.0;
      for (var d = 0; d < dims; d++) {
        dot += va[d] * vb[d];
      }
      if (dot < minCosine) continue;
      final attributed = isSpanAttributed(tp.start, tp.end, targetAttributed);
      if (unattributedOnly && attributed) continue;
      out.add(
        ReuseMatch(
          sourceId: source.info.id,
          targetId: target.info.id,
          sourceStart: sp.start,
          sourceEnd: sp.end,
          targetStart: tp.start,
          targetEnd: tp.end,
          sourceRef: source.refs[sp.passage],
          targetRef: target.refs[tp.passage],
          sourceText: ReuseIndex._spanText(source, sp.start, sp.end),
          targetText: ReuseIndex._spanText(target, tp.start, tp.end),
          score: dot * 10.0,
          identity: dot.clamp(0.0, 1.0),
          tier: 'paraphrase',
          alignedTokens: math.min(sp.end - sp.start, tp.end - tp.start),
          significance: dot * 10.0,
          isAttributed: attributed,
        ),
      );
    }
  }

  out.sort(ReuseMatch.byScore);
  return ReuseIndex._deduplicate(out).take(limit).toList();
}

/// Finds unnamed conceptual parallels / paraphrases between passages of [source]
/// and [target] given per-passage embedding vectors ([sourceVectors], [targetVectors])
/// using cosine similarity, returning `tier: 'paraphrase'` [ReuseMatch] items
/// compatible with [clusterReuses] and `addFontiumAnnotation` (DH-18 / DH-34).
List<ReuseMatch> semanticParaphraseMatches(
  Pack source,
  Pack target,
  List<List<double>> sourceVectors,
  List<List<double>> targetVectors, {
  double minCosine = 0.72,
  int limit = 50,
  bool unattributedOnly = false,
}) {
  final nSrc = math.min(source.passageCount, sourceVectors.length);
  final nTgt = math.min(target.passageCount, targetVectors.length);
  if (nSrc == 0 || nTgt == 0) return const [];

  Float32List unit(List<double> v) {
    var s = 0.0;
    for (final x in v) {
      s += x * x;
    }
    final out = Float32List(v.length);
    if (s <= 0) return out;
    final inv = 1.0 / math.sqrt(s);
    for (var i = 0; i < v.length; i++) {
      out[i] = v[i] * inv;
    }
    return out;
  }

  final srcPieces = [
    for (var i = 0; i < nSrc; i++)
      (passage: i, start: source.start(i), end: source.end(i), vector: unit(sourceVectors[i])),
  ];
  final tgtPieces = [
    for (var j = 0; j < nTgt; j++)
      (passage: j, start: target.start(j), end: target.end(j), vector: unit(targetVectors[j])),
  ];
  return semanticParaphrasePieceMatches(
    source,
    target,
    srcPieces,
    tgtPieces,
    minCosine: minCosine,
    limit: limit,
    unattributedOnly: unattributedOnly,
  );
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
