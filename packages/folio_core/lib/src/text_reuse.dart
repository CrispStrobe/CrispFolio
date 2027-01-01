import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'lexical_profile.dart';
import 'pack.dart';
import 'parallels.dart';
import 'reuse_eval.dart';
import 'similar.dart';
import 'structure.dart';

/// Operating mode of the configurable text-reuse pipeline (TRACER / Passim / Tesserae).
enum ReuseMode {
  /// Winnowing shingle seeding + banded affine-gap Smith-Waterman alignment (Passim / Text-PAIR).
  verbatim,

  /// Rare-word IDF + proximity allusion matching (Tesserae / ParallelFinder).
  allusion,

  /// Tesserae v5 distance-penalized inverse-frequency, phonetic, and concept-bridge allusions.
  tesserae,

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
    this.directed = false,
    int tesseraeStopwordCount = 10,
    List<String> tesseraeExcludeTerms = const [],
    double? tesseraeMaxSourceDfRatio,
    this.tesseraeAnchorProfile,
  }) : // Preserve the public constructor names for old recipes.
       // ignore: prefer_initializing_formals
       _tesseraeStopwordCount = tesseraeStopwordCount,
       // ignore: prefer_initializing_formals
       _tesseraeExcludeTerms = tesseraeExcludeTerms,
       // ignore: prefer_initializing_formals
       _tesseraeMaxSourceDfRatio = tesseraeMaxSourceDfRatio;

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
  final bool directed;
  final int _tesseraeStopwordCount;
  final List<String> _tesseraeExcludeTerms;
  final double? _tesseraeMaxSourceDfRatio;
  final TesseraeAnchorProfile? tesseraeAnchorProfile;

  int get tesseraeStopwordCount => tesseraeAnchorProfile?.stopwordCount ?? _tesseraeStopwordCount;
  List<String> get tesseraeExcludeTerms =>
      tesseraeAnchorProfile?.excludeTerms ?? _tesseraeExcludeTerms;
  double? get tesseraeMaxSourceDfRatio => tesseraeAnchorProfile == null
      ? _tesseraeMaxSourceDfRatio
      : tesseraeAnchorProfile!.maxSourceDfRatio;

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
    if (directed) 'directed': true,
    if (tesseraeAnchorProfile != null) 'tesserae_anchor_profile': tesseraeAnchorProfile!.toJson(),
    if (tesseraeStopwordCount != 10) 'tesserae_stopword_count': tesseraeStopwordCount,
    if (tesseraeExcludeTerms.isNotEmpty) 'tesserae_exclude_terms': tesseraeExcludeTerms,
    if (tesseraeMaxSourceDfRatio != null) 'tesserae_max_source_df_ratio': tesseraeMaxSourceDfRatio,
  };

  factory ReuseRecipe.fromJson(Map<String, Object?> j) {
    TesseraeAnchorProfile? profile;
    if (j.containsKey('tesserae_anchor_profile')) {
      final raw = j['tesserae_anchor_profile'];
      if (raw is! Map<String, Object?>) {
        throw const FormatException('Expected an object for Tesserae anchor profile');
      }
      profile = TesseraeAnchorProfile.fromJson(raw);
      if (j['mode'] != 'tesserae' ||
          (j.containsKey('tesserae_stopword_count') &&
              j['tesserae_stopword_count'] != profile.stopwordCount) ||
          (j.containsKey('tesserae_exclude_terms') &&
              jsonEncode(j['tesserae_exclude_terms']) != jsonEncode(profile.excludeTerms)) ||
          (j.containsKey('tesserae_max_source_df_ratio') &&
              j['tesserae_max_source_df_ratio'] != profile.maxSourceDfRatio)) {
        throw const FormatException('Tesserae anchor profile conflicts with reuse recipe');
      }
    }
    return ReuseRecipe(
      tesseraeAnchorProfile: profile,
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
      directed: j['directed'] == true,
      tesseraeStopwordCount: (j['tesserae_stopword_count'] as int?) ?? 10,
      tesseraeExcludeTerms: ((j['tesserae_exclude_terms'] as List?) ?? const []).cast<String>(),
      tesseraeMaxSourceDfRatio: (j['tesserae_max_source_df_ratio'] as num?)?.toDouble(),
      commonSourceIds: [
        for (final id in (j['common_source_ids'] as List?) ?? const [])
          if (id is String && id.trim().isNotEmpty) id.trim(),
      ],
    );
  }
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
    this.density = 1.0,
  });

  final int id;
  final List<({String packId, int start, int end, String ref, String text})> members;
  final List<ReuseMatch> edges;

  /// Optional common-source anchor shared by members of this cluster.
  final String? commonSource;

  /// Internal edge density of this community in `[0, 1]`.
  final double density;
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
    if (recipe.mode != ReuseMode.tesserae &&
        (recipe.tesseraeAnchorProfile != null ||
            recipe.tesseraeStopwordCount != 10 ||
            recipe.tesseraeExcludeTerms.isNotEmpty ||
            recipe.tesseraeMaxSourceDfRatio != null)) {
      throw const FormatException('Tesserae anchor settings require mode=tesserae');
    }
    recipe.tesseraeAnchorProfile?.check(packs.map((p) => p.info.language));
    final tokens = [for (final p in packs) _extractTokens(p, recipe.feature)];
    final idf = _computeTokenRarity(tokens);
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
    recipe.tesseraeAnchorProfile?.check([target.info.language]);
    final results = <ReuseMatch>[];
    final runVerbatim =
        recipe.mode == ReuseMode.verbatim ||
        recipe.mode == ReuseMode.hybrid ||
        recipe.mode == ReuseMode.all;
    final runAllusion =
        recipe.mode == ReuseMode.allusion ||
        recipe.mode == ReuseMode.hybrid ||
        recipe.mode == ReuseMode.all;
    final runTesserae = recipe.mode == ReuseMode.tesserae;
    if (runVerbatim) {
      results.addAll(_scanShingles(target, excludeSelf: excludeSelf));
    }
    if (runAllusion) {
      results.addAll(_scanAllusions(target, excludeSelf: excludeSelf, deferLimit: accept != null));
    }
    if (runTesserae) {
      for (final src in packs) {
        if (excludeSelf && src.info.id == target.info.id) continue;
        final hits = scanTesseraeAllusions(
          src,
          target,
          config: TesseraeConfig(
            maxResults: accept == null ? recipe.maxResults : src.passageCount * target.passageCount,
            stopwordCount: recipe.tesseraeStopwordCount,
            excludeTerms: recipe.tesseraeExcludeTerms,
            maxSourceDfRatio: recipe.tesseraeMaxSourceDfRatio,
          ),
        );
        results.addAll(hits.map((h) => h.match));
      }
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
        if (recipe.directed || m.targetId.compareTo(m.sourceId) < 0) all.add(m);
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

  static Map<String, double> _computeTokenRarity(List<List<String>> corpusTokens) {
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
    // Normalized inverse token-frequency rarity, not document-frequency IDF.
    // Preserve the scoring formula for reproducible legacy rankings.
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

/// Groups pairwise [matches] into overlap-density communities (Passim-style
/// transmission clusters, DH-42).
///
/// Unlike naive single-linkage union-find—which can chain unrelated passages
/// $A{-}B{-}C{-}D$ into a single mega-cluster—each community grows greedily
/// from its highest-weighted seed node, admitting a candidate node only when
/// its link ratio to existing community members is at least
/// [minCommunityDensity] (or when all share the same explicit `commonSource`
/// anchor). Members are ordered chronologically when [packYears] supplies
/// composition/edition dates.
List<ReuseCluster> clusterReuses(
  List<ReuseMatch> matches, {
  double minSpanOverlap = 0.50,
  double minCommunityDensity = 0.35,
  Map<String, int>? packYears,
}) {
  if (matches.isEmpty) return const [];

  final nodes = <({String packId, int start, int end, String ref, String text})>[];

  int intern(String packId, int start, int end, String ref, String text) {
    for (var i = 0; i < nodes.length; i++) {
      final n = nodes[i];
      if (n.packId == packId && n.start < end && start < n.end) {
        final overlap = math.min(n.end, end) - math.max(n.start, start);
        final minLen = math.min(n.end - n.start, end - start);
        if (minLen > 0 && overlap / minLen >= minSpanOverlap) return i;
      }
    }
    final idx = nodes.length;
    nodes.add((packId: packId, start: start, end: end, ref: ref, text: text));
    return idx;
  }

  final adj = <int, Map<int, double>>{};
  final edgeList = <(int, int, ReuseMatch)>[];
  final nodeCommonSource = <int, String>{};
  final nodeWeight = <int, double>{};

  for (final m in matches) {
    final a = intern(m.sourceId, m.sourceStart, m.sourceEnd, m.sourceRef, m.sourceText);
    final b = intern(m.targetId, m.targetStart, m.targetEnd, m.targetRef, m.targetText);
    if (a == b) continue;
    final w = math.max(0.1, m.score);
    adj.putIfAbsent(a, () => {}).update(b, (v) => math.max(v, w), ifAbsent: () => w);
    adj.putIfAbsent(b, () => {}).update(a, (v) => math.max(v, w), ifAbsent: () => w);
    nodeWeight[a] = (nodeWeight[a] ?? 0.0) + w;
    nodeWeight[b] = (nodeWeight[b] ?? 0.0) + w;
    if (m.commonSource != null) {
      nodeCommonSource.putIfAbsent(a, () => m.commonSource!);
      nodeCommonSource.putIfAbsent(b, () => m.commonSource!);
    }
    edgeList.add((a, b, m));
  }

  final nCount = nodes.length;
  final assigned = List<bool>.filled(nCount, false);
  final order = List<int>.generate(nCount, (i) => i)
    ..sort((a, b) {
      final dw = (nodeWeight[b] ?? 0.0).compareTo(nodeWeight[a] ?? 0.0);
      if (dw != 0) return dw;
      return a.compareTo(b);
    });

  final communities = <List<int>>[];
  final minDensity = minCommunityDensity.clamp(0.0, 1.0);

  for (final seed in order) {
    if (assigned[seed]) continue;
    final comm = <int>[seed];
    assigned[seed] = true;
    final seedCommon = nodeCommonSource[seed];

    while (true) {
      var bestNode = -1;
      var bestRatio = -1.0;
      var bestScore = -1.0;

      // Examine unassigned neighbors of current community.
      final candidates = <int>{};
      for (final u in comm) {
        final nbrs = adj[u];
        if (nbrs == null) continue;
        for (final v in nbrs.keys) {
          if (!assigned[v]) candidates.add(v);
        }
      }
      for (final cand in candidates) {
        var links = 0;
        var sumW = 0.0;
        final nbrs = adj[cand] ?? const <int, double>{};
        for (final u in comm) {
          final w = nbrs[u];
          if (w != null) {
            links++;
            sumW += w;
          }
        }
        final ratio = links / comm.length;
        final sameCommon = seedCommon != null && nodeCommonSource[cand] == seedCommon && links >= 1;
        if (ratio + 1e-9 >= minDensity || sameCommon) {
          if (ratio > bestRatio + 1e-9 || ((ratio - bestRatio).abs() <= 1e-9 && sumW > bestScore)) {
            bestNode = cand;
            bestRatio = ratio;
            bestScore = sumW;
          }
        }
      }
      if (bestNode < 0) break;
      assigned[bestNode] = true;
      comm.add(bestNode);
    }

    if (comm.length >= 2) {
      communities.add(comm);
    } else {
      // Singleton leftover from a pruned bridge: attach to best adjacent community
      // only if minCommunityDensity == 0; otherwise keep with its strongest
      // partner as a dedicated 2-member edge cluster if not already covered.
      final nbrs = adj[seed];
      if (nbrs != null && nbrs.isNotEmpty) {
        final bestNbr =
            (nbrs.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
        communities.add([seed, bestNbr]);
      }
    }
  }

  // Deduplicate identical member sets and compute per-community edges & density.
  final seenSigs = <String>{};
  final rawClusters =
      <({List<int> members, List<ReuseMatch> edges, double density, String? common})>[];

  for (final comm in communities) {
    final sortedIds = [...comm]..sort();
    final sig = sortedIds.join(',');
    if (!seenSigs.add(sig)) continue;
    final memberSet = comm.toSet();
    final edges = <ReuseMatch>[];
    final uniquePairs = <String>{};
    String? common;
    for (final (a, b, m) in edgeList) {
      if (memberSet.contains(a) && memberSet.contains(b)) {
        edges.add(m);
        final lo = math.min(a, b), hi = math.max(a, b);
        uniquePairs.add('$lo:$hi');
        common ??= m.commonSource;
      }
    }
    if (edges.isEmpty) continue;
    final maxPairs = comm.length * (comm.length - 1) / 2.0;
    final density = maxPairs <= 0 ? 1.0 : (uniquePairs.length / maxPairs).clamp(0.0, 1.0);

    // Order members chronologically if packYears provided, then by packId/start.
    final ordered = [...comm]
      ..sort((a, b) {
        final na = nodes[a], nb = nodes[b];
        if (packYears != null) {
          final ya = packYears[na.packId];
          final yb = packYears[nb.packId];
          if (ya != null && yb != null && ya != yb) return ya.compareTo(yb);
          if (ya != null && yb == null) return -1;
          if (ya == null && yb != null) return 1;
        }
        final c = na.packId.compareTo(nb.packId);
        return c != 0 ? c : na.start.compareTo(nb.start);
      });

    rawClusters.add((members: ordered, edges: edges, density: density, common: common));
  }

  rawClusters.sort((a, b) {
    final dm = b.members.length.compareTo(a.members.length);
    if (dm != 0) return dm;
    return b.density.compareTo(a.density);
  });

  return [
    for (final (idx, c) in rawClusters.indexed)
      ReuseCluster(
        id: idx + 1,
        members: [for (final ni in c.members) nodes[ni]],
        edges: c.edges,
        commonSource: c.common,
        density: c.density,
      ),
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

// ---------------------------------------------------------------------------
// Passim-Style Multi-Sequence Cluster Consensus Alignment & Guarded AI Triage (DH-42)
// ---------------------------------------------------------------------------

/// Best-effort extraction of an explicit historical year (BCE negative, CE positive)
/// from [PackInfo] metadata (`edition`, `title`, `notes`) for chronological ordering
/// of reuse cluster witnesses. Returns `null` if no explicit date is present.
int? inferPackYear(PackInfo info) {
  final sources = <String>[?info.edition, info.title, ...info.notes];
  final bceRe = RegExp(r'\b(\d{1,4})\s*(?:BCE|BC|v\.\s*Chr\.)\b', caseSensitive: false);
  final ceRe = RegExp(r'\b(?:c\.?\s*)?(\d{3,4})\s*(?:CE|AD|n\.\s*Chr\.)?\b', caseSensitive: false);
  for (final s in sources) {
    final mBce = bceRe.firstMatch(s);
    if (mBce != null) {
      final y = int.tryParse(mBce.group(1)!);
      if (y != null && y > 0 && y <= 3000) return -y;
    }
    final mCe = ceRe.firstMatch(s);
    if (mCe != null) {
      final y = int.tryParse(mCe.group(1)!);
      if (y != null && y >= 100 && y <= 2100) return y;
    }
  }
  return null;
}

/// One aligned witness row inside a Passim-style [ClusterAlignment] (DH-42).
class ClusterWitnessRow {
  const ClusterWitnessRow({
    required this.packId,
    required this.ref,
    required this.tokens,
    required this.matchesConsensus,
    required this.agreementRate,
    this.year,
  });

  final String packId;
  final String ref;
  final int? year;

  /// Token at each alignment column (`''` denotes a gap).
  final List<String> tokens;

  /// Whether each column matches the majority consensus token.
  final List<bool> matchesConsensus;

  /// Share of columns matching consensus in `[0, 1]`.
  final double agreementRate;

  Map<String, Object?> toJson() => {
    'text': packId,
    'ref': ref,
    'year': ?year,
    'agreement': double.parse(agreementRate.toStringAsFixed(3)),
    'tokens': tokens,
  };
}

/// Passim-style multi-sequence consensus alignment across all witnesses in a
/// [ReuseCluster], ordered chronologically where dates are known (DH-42).
class ClusterAlignment {
  const ClusterAlignment({
    required this.clusterId,
    required this.consensusTokens,
    required this.columnAgreement,
    required this.witnesses,
    this.commonSource,
  });

  final int clusterId;
  final String? commonSource;
  final List<String> consensusTokens;
  final List<double> columnAgreement;
  final List<ClusterWitnessRow> witnesses;

  /// Mean per-column witness agreement across the aligned passage in `[0, 1]`.
  double get meanAgreement {
    if (columnAgreement.isEmpty) return 0.0;
    var sum = 0.0;
    for (final v in columnAgreement) {
      sum += v;
    }
    return sum / columnAgreement.length;
  }

  /// Plain consensus reading joining non-empty consensus columns.
  String get consensusText => consensusTokens.where((t) => t.isNotEmpty).join(' ');

  Map<String, Object?> toJson() => {
    'cluster_id': clusterId,
    'common_source': ?commonSource,
    'columns': consensusTokens.length,
    'mean_agreement': double.parse(meanAgreement.toStringAsFixed(3)),
    'consensus_text': consensusText,
    'consensus_tokens': consensusTokens,
    'column_agreement': [for (final v in columnAgreement) double.parse(v.toStringAsFixed(2))],
    'witnesses': [for (final w in witnesses) w.toJson()],
  };

  /// Fixed-width ASCII multi-sequence alignment with consensus row and agreement bar.
  String toAscii() {
    if (witnesses.isEmpty || consensusTokens.isEmpty) return '';
    final nCols = consensusTokens.length;
    final colWidths = List<int>.filled(nCols, 1);
    for (var c = 0; c < nCols; c++) {
      var w = math.max(1, consensusTokens[c].length);
      for (final row in witnesses) {
        w = math.max(w, row.tokens[c].isEmpty ? 1 : row.tokens[c].length);
      }
      colWidths[c] = w;
    }
    final labels = [
      'CONSENSUS',
      for (final row in witnesses)
        '${row.year != null ? '[${row.year}] ' : ''}${row.packId} ${row.ref}',
    ];
    final labelWidth = labels.fold<int>(10, (m, l) => math.max(m, l.length)) + 2;

    String padCell(String tok, int width) => (tok.isEmpty ? '—' : tok).padRight(width);

    final buf = StringBuffer();
    buf.write('CONSENSUS'.padRight(labelWidth));
    for (var c = 0; c < nCols; c++) {
      buf.write(padCell(consensusTokens[c], colWidths[c]));
      if (c + 1 < nCols) buf.write(' ');
    }
    buf.writeln();

    // Agreement indicator bar: '*' unanimous, ':' >= 60%, '.' minority/divergent.
    buf.write(''.padRight(labelWidth));
    for (var c = 0; c < nCols; c++) {
      final a = columnAgreement[c];
      final ch = a >= 0.999 ? '*' : (a >= 0.60 ? ':' : '.');
      buf.write((ch * colWidths[c]).substring(0, colWidths[c]));
      if (c + 1 < nCols) buf.write(' ');
    }
    buf.writeln();

    for (var r = 0; r < witnesses.length; r++) {
      final row = witnesses[r];
      buf.write(labels[r + 1].padRight(labelWidth));
      for (var c = 0; c < nCols; c++) {
        buf.write(padCell(row.tokens[c], colWidths[c]));
        if (c + 1 < nCols) buf.write(' ');
      }
      buf.writeln('  (${(row.agreementRate * 100).round()}%)');
    }
    return buf.toString().trimRight();
  }

  /// Markdown table rendering for scholarly appendices and reports.
  String toMarkdown() {
    if (witnesses.isEmpty || consensusTokens.isEmpty) return '';
    final buf = StringBuffer()
      ..writeln('| Witness | Date | Ref | Agreement | Aligned Reading |')
      ..writeln('|---|---|---|---|---|')
      ..writeln(
        '| **Consensus** | — | — | ${(meanAgreement * 100).round()}% | '
        '${consensusTokens.map((t) => t.isEmpty ? '—' : t).join(' ')} |',
      );
    for (final row in witnesses) {
      final rendered = [
        for (var c = 0; c < row.tokens.length; c++)
          row.tokens[c].isEmpty
              ? '—'
              : row.matchesConsensus[c]
              ? row.tokens[c]
              : '**${row.tokens[c]}**',
      ].join(' ');
      final dateStr = row.year == null
          ? '—'
          : row.year! < 0
          ? '${-row.year!} BCE'
          : '${row.year!} CE';
      buf.writeln(
        '| `${row.packId}` | $dateStr | ${row.ref} | ${(row.agreementRate * 100).round()}% | $rendered |',
      );
    }
    return buf.toString().trimRight();
  }
}

/// Computes a Passim-style progressive star multi-sequence consensus alignment
/// across all witnesses in [cluster], using [packs] for surface tokens and
/// spelling normalization, ordered chronologically via [packYears] or
/// [inferPackYear] (DH-42).
ClusterAlignment alignReuseCluster(
  ReuseCluster cluster,
  Map<String, Pack> packs, {
  Map<String, int>? packYears,
}) {
  if (cluster.members.isEmpty) {
    return ClusterAlignment(
      clusterId: cluster.id,
      commonSource: cluster.commonSource,
      consensusTokens: const [],
      columnAgreement: const [],
      witnesses: const [],
    );
  }

  int? yearOf(String packId) {
    if (packYears != null && packYears.containsKey(packId)) return packYears[packId];
    final p = packs[packId];
    return p == null ? null : inferPackYear(p.info);
  }

  List<String> memberTokens(({String packId, int start, int end, String ref, String text}) m) {
    final pack = packs[m.packId];
    if (pack != null && m.end > m.start) {
      final text = pack.layer('text')!;
      final a = m.start.clamp(0, pack.tokenCount);
      final b = m.end.clamp(a, pack.tokenCount);
      final toks = [
        for (var t = a; t < b; t++) text.value(t).trim(),
      ].where((s) => s.isNotEmpty).toList();
      if (toks.isNotEmpty) return toks;
    }
    return m.text.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
  }

  // Order members chronologically (earliest first), then packId/start.
  final orderedMembers = [...cluster.members]
    ..sort((a, b) {
      final ya = yearOf(a.packId), yb = yearOf(b.packId);
      if (ya != null && yb != null && ya != yb) return ya.compareTo(yb);
      if (ya != null && yb == null) return -1;
      if (ya == null && yb != null) return 1;
      final c = a.packId.compareTo(b.packId);
      return c != 0 ? c : a.start.compareTo(b.start);
    });

  final rawTokenLists = [for (final m in orderedMembers) memberTokens(m)];
  final langs = [for (final m in orderedMembers) packs[m.packId]?.info.language ?? 'und'];

  // Pick pivot witness: commonSource match if present, else highest median-length witness.
  var pivotIdx = 0;
  if (cluster.commonSource != null) {
    final csPrefix = cluster.commonSource!.split(' ').first;
    final csIdx = orderedMembers.indexWhere((m) => m.packId == csPrefix);
    if (csIdx >= 0) pivotIdx = csIdx;
  } else {
    final lengths = [for (var i = 0; i < rawTokenLists.length; i++) (i, rawTokenLists[i].length)]
      ..sort((a, b) => a.$2.compareTo(b.$2));
    pivotIdx = lengths[lengths.length ~/ 2].$1;
  }

  final pivot = rawTokenLists[pivotIdx];
  final pivotLang = langs[pivotIdx];
  final pLen = pivot.length;

  // Align each witness to pivot via Needleman-Wunsch, recording tokens placed at
  // each pivot position p (0..pLen-1) and insertions before slot p (0..pLen).
  final alignedToPivot = <({List<String> onPivot, List<List<String>> insBefore})>[];
  final maxInsBefore = List<int>.filled(pLen + 1, 0);

  for (var wIdx = 0; wIdx < orderedMembers.length; wIdx++) {
    if (wIdx == pivotIdx) {
      alignedToPivot.add((
        onPivot: [...pivot],
        insBefore: List.generate(pLen + 1, (_) => <String>[]),
      ));
      continue;
    }
    final ops = _nwAlignStrings(pivot, rawTokenLists[wIdx], pivotLang, langs[wIdx]);
    final onPivot = List<String>.filled(pLen, '');
    final insBefore = List.generate(pLen + 1, (_) => <String>[]);
    var pCursor = 0;
    for (final op in ops) {
      switch (op.kind) {
        case ReuseAlignmentKind.exact:
        case ReuseAlignmentKind.normalized:
        case ReuseAlignmentKind.substitution:
          if (pCursor < pLen) {
            onPivot[pCursor] = op.targetToken;
            pCursor++;
          }
        case ReuseAlignmentKind.deletion:
          if (pCursor < pLen) {
            onPivot[pCursor] = '';
            pCursor++;
          }
        case ReuseAlignmentKind.insertion:
          final slot = pCursor.clamp(0, pLen);
          insBefore[slot].add(op.targetToken);
      }
    }
    for (var s = 0; s <= pLen; s++) {
      if (insBefore[s].length > maxInsBefore[s]) maxInsBefore[s] = insBefore[s].length;
    }
    alignedToPivot.add((onPivot: onPivot, insBefore: insBefore));
  }

  // Expand into unified MSA matrix (witnesses x columns).
  final totalCols = pLen + maxInsBefore.fold<int>(0, (a, b) => a + b);
  final matrix = List.generate(orderedMembers.length, (_) => List<String>.filled(totalCols, ''));
  for (var wIdx = 0; wIdx < orderedMembers.length; wIdx++) {
    final row = alignedToPivot[wIdx];
    var col = 0;
    for (var p = 0; p <= pLen; p++) {
      final ins = row.insBefore[p];
      final width = maxInsBefore[p];
      for (var k = 0; k < width; k++) {
        matrix[wIdx][col++] = k < ins.length ? ins[k] : '';
      }
      if (p < pLen) {
        matrix[wIdx][col++] = row.onPivot[p];
      }
    }
  }

  // Compute majority consensus per column (using spellingKey folding for voting).
  final consensusTokens = List<String>.filled(totalCols, '');
  final consensusKeys = List<String>.filled(totalCols, '');
  final columnAgreement = List<double>.filled(totalCols, 0.0);

  for (var c = 0; c < totalCols; c++) {
    final keyVotes = <String, int>{};
    final surfaceCounts = <String, Map<String, int>>{};
    for (var w = 0; w < orderedMembers.length; w++) {
      final tok = matrix[w][c];
      final key = tok.isEmpty ? '' : spellingKey(tok, langs[w]);
      keyVotes.update(key, (v) => v + 1, ifAbsent: () => 1);
      if (tok.isNotEmpty) {
        final bySurface = surfaceCounts.putIfAbsent(key, () => {});
        bySurface.update(tok, (v) => v + 1, ifAbsent: () => 1);
      }
    }
    final ranked = keyVotes.entries.toList()
      ..sort((a, b) {
        final d = b.value.compareTo(a.value);
        if (d != 0) return d;
        // Prefer non-gap token on tie.
        if (a.key.isEmpty && b.key.isNotEmpty) return 1;
        if (a.key.isNotEmpty && b.key.isEmpty) return -1;
        return a.key.compareTo(b.key);
      });
    final winKey = ranked.first.key;
    final winVotes = ranked.first.value;
    consensusKeys[c] = winKey;
    columnAgreement[c] = orderedMembers.isEmpty ? 0.0 : winVotes / orderedMembers.length;
    if (winKey.isNotEmpty) {
      final surfaces = surfaceCounts[winKey]!.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      consensusTokens[c] = surfaces.first.key;
    }
  }

  final rows = <ClusterWitnessRow>[];
  for (var w = 0; w < orderedMembers.length; w++) {
    final mem = orderedMembers[w];
    final toks = matrix[w];
    final flags = <bool>[];
    var matchedCols = 0;
    for (var c = 0; c < totalCols; c++) {
      final k = toks[c].isEmpty ? '' : spellingKey(toks[c], langs[w]);
      final ok = k == consensusKeys[c];
      flags.add(ok);
      if (ok) matchedCols++;
    }
    rows.add(
      ClusterWitnessRow(
        packId: mem.packId,
        ref: mem.ref,
        year: yearOf(mem.packId),
        tokens: toks,
        matchesConsensus: flags,
        agreementRate: totalCols == 0 ? 1.0 : matchedCols / totalCols,
      ),
    );
  }

  return ClusterAlignment(
    clusterId: cluster.id,
    commonSource: cluster.commonSource,
    consensusTokens: consensusTokens,
    columnAgreement: columnAgreement,
    witnesses: rows,
  );
}

List<AlignedReuseToken> _nwAlignStrings(
  List<String> src,
  List<String> tgt,
  String srcLang,
  String tgtLang,
) {
  final m = src.length, n = tgt.length;
  if (m == 0 && n == 0) return const [];
  final srcKeys = [for (final s in src) spellingKey(s, srcLang)];
  final tgtKeys = [for (final t in tgt) spellingKey(t, tgtLang)];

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

/// Whether [info] carries licence or provenance restrictions disallowing
/// generative-AI processing (ND licences, SuttaCentral/Bilara `BUD-01`
/// no-AI notices, or explicit `no generative ai` / `no-ai` notes) (DH-42).
bool forbidsReuseAiTriage(PackInfo info) {
  if (info.licence.noDerivatives) return true;
  final hay = '${info.id} ${info.source} ${info.attribution} ${info.notes.join(' ')}'.toLowerCase();
  return hay.contains('suttacentral') ||
      hay.contains('bilara') ||
      hay.contains('no generative ai') ||
      hay.contains('no-ai') ||
      hay.contains('no ai training');
}

/// Licence-screened prompt package for optional AI triage of a paraphrase or
/// cross-lingual [ReuseMatch] (DH-42).
class ReuseVerificationPrompt {
  const ReuseVerificationPrompt({
    required this.allowed,
    required this.systemPrompt,
    required this.userPrompt,
    this.blockedReason,
  });

  final bool allowed;
  final String? blockedReason;
  final String systemPrompt;
  final String userPrompt;

  Map<String, Object?> toJson() => {
    'allowed': allowed,
    'blocked_reason': ?blockedReason,
    if (allowed) ...{'system_prompt': systemPrompt, 'user_prompt': userPrompt},
  };
}

/// Structured, provenance-tagged verdict returned by optional AI verification
/// of a candidate [ReuseMatch] (DH-42). Always stamped `ai-generated / unreviewed`
/// so it stays strictly separate from human-reviewed `fontes` apparatus entries.
class ReuseVerificationResult {
  const ReuseVerificationResult({
    required this.matchKey,
    required this.verdict,
    required this.confidence,
    required this.rationale,
    this.provenance = 'ai-generated / unreviewed',
    this.model,
    this.blockedReason,
  });

  final String matchKey;
  final ReuseVerdict verdict;
  final double confidence;
  final String rationale;
  final String provenance;
  final String? model;
  final String? blockedReason;

  bool get blocked => blockedReason != null;

  Map<String, Object?> toJson() => {
    'match_key': matchKey,
    'verdict': verdict.name,
    'confidence': double.parse(confidence.toStringAsFixed(3)),
    'rationale': rationale,
    'provenance': provenance,
    'model': ?model,
    'blocked_reason': ?blockedReason,
  };
}

/// Builds a licence-screened verification prompt for [match] (DH-42).
///
/// Refuses immediately (with `allowed: false` and empty prompts) if either
/// [sourceInfo] or [targetInfo] triggers [forbidsReuseAiTriage].
ReuseVerificationPrompt buildReuseVerificationPrompt(
  ReuseMatch match, {
  required PackInfo sourceInfo,
  required PackInfo targetInfo,
}) {
  if (forbidsReuseAiTriage(sourceInfo)) {
    return ReuseVerificationPrompt(
      allowed: false,
      blockedReason:
          'Source pack "${sourceInfo.id}" (${sourceInfo.licence.id}) forbids generative-AI processing.',
      systemPrompt: '',
      userPrompt: '',
    );
  }
  if (forbidsReuseAiTriage(targetInfo)) {
    return ReuseVerificationPrompt(
      allowed: false,
      blockedReason:
          'Target pack "${targetInfo.id}" (${targetInfo.licence.id}) forbids generative-AI processing.',
      systemPrompt: '',
      userPrompt: '',
    );
  }
  const system =
      'You are a philological text-reuse assistant. Distinguish direct quotation, '
      'paraphrase/translation, shared third common source, faint allusion, and coincidental '
      'topical overlap (falsePositive). Respond ONLY with compact JSON: '
      '{"verdict":"confirmed|paraphrase|sharedSource|allusion|falsePositive",'
      '"confidence":0.0..1.0,"rationale":"1-2 sentences citing specific lexical/conceptual evidence"}.';
  final user =
      'Candidate reuse (${match.tier}, score ${match.score.toStringAsFixed(2)}, '
      'identity ${(match.identity * 100).round()}%'
      '${match.commonSource != null ? ', common-source candidate: ${match.commonSource}' : ''}):\n'
      'Passage A [${sourceInfo.id} (${sourceInfo.language}) · ${match.sourceRef}]: "${match.sourceText}"\n'
      'Passage B [${targetInfo.id} (${targetInfo.language}) · ${match.targetRef}]: "${match.targetText}"';
  return ReuseVerificationPrompt(allowed: true, systemPrompt: system, userPrompt: user);
}

/// Parses an LLM JSON response into a provenance-tagged [ReuseVerificationResult]
/// (`ai-generated / unreviewed`) (DH-42).
ReuseVerificationResult parseReuseVerificationResponse(
  String raw,
  ReuseMatch match, {
  String? model,
}) {
  final key =
      '${match.sourceId}:${match.sourceStart}-${match.sourceEnd}->'
      '${match.targetId}:${match.targetStart}-${match.targetEnd}';
  final start = raw.indexOf('{');
  final end = raw.lastIndexOf('}');
  if (start >= 0 && end > start) {
    try {
      final decoded = jsonDecode(raw.substring(start, end + 1));
      if (decoded is Map<String, Object?>) {
        final verdictStr = (decoded['verdict'] as String?)?.trim() ?? '';
        final verdict = ReuseVerdict.values.firstWhere(
          (v) => v.name.toLowerCase() == verdictStr.toLowerCase(),
          orElse: () => ReuseVerdict.allusion,
        );
        final conf = ((decoded['confidence'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0);
        final rationale = (decoded['rationale'] as String?)?.trim() ?? '';
        return ReuseVerificationResult(
          matchKey: key,
          verdict: verdict,
          confidence: conf,
          rationale: rationale.isEmpty ? 'No rationale supplied.' : rationale,
          provenance: 'ai-generated / unreviewed',
          model: model,
        );
      }
    } catch (_) {
      // Fall through to safe conservative fallback.
    }
  }
  return ReuseVerificationResult(
    matchKey: key,
    verdict: ReuseVerdict.allusion,
    confidence: 0.0,
    rationale: 'Unparseable AI response; manual scholarly review required.',
    provenance: 'ai-generated / unreviewed',
    model: model,
  );
}
