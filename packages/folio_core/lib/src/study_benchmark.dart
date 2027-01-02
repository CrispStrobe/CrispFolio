import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'conllu.dart';
import 'licence.dart';
import 'methods_appendix.dart';
import 'pack.dart';
import 'query.dart';
import 'reuse_eval.dart';
import 'sidecar_index.dart';
import 'structure.dart';
import 'text_reuse.dart';
import 'textometry.dart';

// ---------------------------------------------------------------------------
// STUDY-01: Reproducible Corpus Benchmark Suite (Pure Dart, zero dart:io)
// ---------------------------------------------------------------------------

double _round4(double v) => v.isFinite ? (v * 10000).roundToDouble() / 10000 : 0.0;

String _csvCell(String s) {
  final safe = s.isNotEmpty && const {'=', '+', '-', '@', '\t', '\r'}.contains(s[0]) ? "'$s" : s;
  if (safe.contains(',') || safe.contains('"') || safe.contains('\n') || safe.contains('\r')) {
    return '"${safe.replaceAll('"', '""')}"';
  }
  return safe;
}

/// Strictly separates synthetic formula/regression fixtures from real held-out
/// empirical accuracy evaluations (`STUDY-01`).
enum BenchmarkEvidenceKind {
  /// Small deterministic rights-cleared fixtures verifying engine/formula parity
  /// and regression invariants — NOT empirical accuracy claims on unseen corpora.
  syntheticRegression,

  /// Independently split held-out historical or annotated evaluation corpora.
  realEvaluation,
}

/// 95% Wilson score confidence interval for binomial proportions (`z = 1.95996`).
class WilsonInterval {
  const WilsonInterval({
    required this.point,
    required this.low,
    required this.high,
    required this.successes,
    required this.total,
  });

  final double point;
  final double low;
  final double high;
  final int successes;
  final int total;

  static WilsonInterval compute(int successes, int total) {
    if (total <= 0) {
      return const WilsonInterval(point: 0.0, low: 0.0, high: 0.0, successes: 0, total: 0);
    }
    const z = 1.959963984540054;
    const z2 = z * z;
    final n = total.toDouble();
    final p = (successes.clamp(0, total)) / n;
    final denom = 1.0 + z2 / n;
    final center = (p + z2 / (2.0 * n)) / denom;
    final margin = (z * math.sqrt((p * (1.0 - p) + z2 / (4.0 * n)) / n)) / denom;
    return WilsonInterval(
      point: p,
      low: (center - margin).clamp(0.0, 1.0),
      high: (center + margin).clamp(0.0, 1.0),
      successes: successes,
      total: total,
    );
  }

  Map<String, Object?> toJson() => {
    'point': _round4(point),
    'ci95_low': _round4(low),
    'ci95_high': _round4(high),
    'successes': successes,
    'total': total,
  };
}

/// Frozen provenance record for a reproducible benchmark run (`STUDY-01`).
class BenchmarkProvenance {
  const BenchmarkProvenance({
    required this.suiteId,
    required this.version,
    required this.evidenceKind,
    required this.corpusRevisions,
    required this.modelRevisions,
    required this.licences,
    required this.preprocessing,
    required this.seed,
    required this.thresholds,
    required this.exclusions,
    required this.denominators,
  });

  final String suiteId;
  final String version;
  final BenchmarkEvidenceKind evidenceKind;
  final Map<String, String> corpusRevisions;
  final Map<String, String> modelRevisions;
  final Map<String, String> licences;
  final List<String> preprocessing;
  final int seed;
  final Map<String, Object?> thresholds;
  final List<String> exclusions;
  final Map<String, int> denominators;

  String get disclosure => evidenceKind == BenchmarkEvidenceKind.syntheticRegression
      ? 'Synthetic regression fixture: verifies engine and formula parity against '
            'independently specified reference expectations; NOT an empirical accuracy '
            'claim on unseen historical corpora.'
      : 'Held-out empirical evaluation: inspect split-hygiene audit, exclusions, '
            'and per-stratum denominators before generalizing.';

  Map<String, Object?> toJson() => {
    'suite_id': suiteId,
    'version': version,
    'evidence_kind': evidenceKind.name,
    'disclosure': disclosure,
    'corpus_revisions': corpusRevisions,
    'model_revisions': modelRevisions,
    'licences': licences,
    'preprocessing': preprocessing,
    'seed': seed,
    'thresholds': thresholds,
    'exclusions': exclusions,
    'denominators': denominators,
  };
}

/// Runtime and hardware context recorded alongside performance timings.
class BenchmarkEnvironment {
  const BenchmarkEnvironment({
    this.surface = 'core',
    this.platform = 'pure-dart',
    this.cpuCount = 1,
    this.notes = '',
  });

  final String surface;
  final String platform;
  final int cpuCount;
  final String notes;

  Map<String, Object?> toJson() => {
    'surface': surface,
    'platform': platform,
    'cpu_count': cpuCount,
    if (notes.isNotEmpty) 'notes': notes,
  };
}

// ---------------------------------------------------------------------------
// Split Hygiene, Near-Duplicate Leakage & Stratification Audit
// ---------------------------------------------------------------------------

/// Metadata for one evaluation item used to verify split hygiene and compute
/// stratified denominators across language, period, genre, and OCR quality.
class BenchmarkSplitRecord {
  const BenchmarkSplitRecord({
    required this.id,
    required this.split,
    required this.workId,
    required this.author,
    required this.editionId,
    required this.language,
    required this.period,
    required this.genre,
    required this.ocrQuality,
    required this.sampleText,
    this.excludedReason,
    this.packId = '',
    this.passageRef = '',
  });

  final String packId;
  final String passageRef;
  final String id;

  /// Split name: `'dev'`, `'held_out'`, `'test'`, etc.
  final String split;
  final String workId;
  final String author;
  final String editionId;
  final String language;
  final String period;
  final String genre;
  final String ocrQuality;
  final String sampleText;
  final String? excludedReason;

  Map<String, Object?> toJson() => {
    'id': id,
    if (packId.isNotEmpty) 'pack_id': packId,
    if (passageRef.isNotEmpty) 'passage_ref': passageRef,
    'split': split,
    'work_id': workId,
    'author': author,
    'edition_id': editionId,
    'language': language,
    'period': period,
    'genre': genre,
    'ocr_quality': ocrQuality,
    if (excludedReason != null && excludedReason!.isNotEmpty) 'excluded_reason': excludedReason,
  };
}

/// One detected leakage conflict between development and held-out splits.
class SplitLeakageItem {
  const SplitLeakageItem({
    required this.kind,
    required this.devId,
    required this.evalId,
    required this.detail,
    this.similarity,
  });

  /// `'work'`, `'author'`, `'edition'`, or `'near_duplicate'`.
  final String kind;
  final String devId;
  final String evalId;
  final String detail;
  final double? similarity;

  Map<String, Object?> toJson() => {
    'kind': kind,
    'dev_id': devId,
    'eval_id': evalId,
    'detail': detail,
    if (similarity != null) 'similarity': _round4(similarity!),
  };
}

/// Result of auditing benchmark splits for leakage, near-duplicates, exclusions,
/// and stratified denominators (`STUDY-01`).
class SplitHygieneAudit {
  const SplitHygieneAudit({
    required this.totalRecords,
    required this.includedRecords,
    required this.excludedRecords,
    required this.exclusions,
    required this.leakages,
    required this.byLanguage,
    required this.byPeriod,
    required this.byGenre,
    required this.byOcrQuality,
    required this.nearDuplicateThreshold,
  });

  final int totalRecords;
  final int includedRecords;
  final int excludedRecords;
  final List<String> exclusions;
  final List<SplitLeakageItem> leakages;
  final Map<String, int> byLanguage;
  final Map<String, int> byPeriod;
  final Map<String, int> byGenre;
  final Map<String, int> byOcrQuality;
  final double nearDuplicateThreshold;

  bool get clean => leakages.isEmpty;

  Map<String, Object?> toJson() => {
    'clean': clean,
    'total_records': totalRecords,
    'included_records': includedRecords,
    'excluded_records': excludedRecords,
    'exclusions': exclusions,
    'near_duplicate_threshold': nearDuplicateThreshold,
    'leakage_count': leakages.length,
    'leakages': [for (final l in leakages) l.toJson()],
    'denominators': {
      'by_language': byLanguage,
      'by_period': byPeriod,
      'by_genre': byGenre,
      'by_ocr_quality': byOcrQuality,
    },
  };
}

Set<String> _char5Grams(String text) {
  final norm = text.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
  if (norm.length < 5) return norm.isEmpty ? const {} : {norm};
  final out = <String>{};
  for (var i = 0; i <= norm.length - 5; i++) {
    out.add(norm.substring(i, i + 5));
  }
  return out;
}

double _jaccard5(Set<String> a, Set<String> b) {
  if (a.isEmpty || b.isEmpty) return 0.0;
  var inter = 0;
  for (final g in a) {
    if (b.contains(g)) inter++;
  }
  final union = a.length + b.length - inter;
  return union > 0 ? inter / union : 0.0;
}

/// Audits [records] for dev-vs-held-out work, author, edition, and near-duplicate
/// leakage, while publishing explicit exclusions and stratified denominators.
SplitHygieneAudit auditBenchmarkSplits(
  List<BenchmarkSplitRecord> records, {
  double nearDuplicateThreshold = 0.70,
}) {
  final included = <BenchmarkSplitRecord>[];
  final exclusions = <String>[];
  for (final r in records) {
    if (r.excludedReason != null && r.excludedReason!.trim().isNotEmpty) {
      exclusions.add('${r.id}: ${r.excludedReason!.trim()}');
    } else {
      included.add(r);
    }
  }

  final byLang = <String, int>{};
  final byPeriod = <String, int>{};
  final byGenre = <String, int>{};
  final byOcr = <String, int>{};
  for (final r in included) {
    byLang[r.language] = (byLang[r.language] ?? 0) + 1;
    byPeriod[r.period] = (byPeriod[r.period] ?? 0) + 1;
    byGenre[r.genre] = (byGenre[r.genre] ?? 0) + 1;
    byOcr[r.ocrQuality] = (byOcr[r.ocrQuality] ?? 0) + 1;
  }

  bool development(BenchmarkSplitRecord r) =>
      const {'dev', 'train'}.contains(r.split.toLowerCase());
  final dev = included.where(development).toList();
  final eval = included.where((r) => !development(r)).toList();
  final devGrams = {for (final d in dev) d.id: _char5Grams(d.sampleText)};
  final evalGrams = {for (final e in eval) e.id: _char5Grams(e.sampleText)};

  final leakages = <SplitLeakageItem>[];
  for (final d in dev) {
    for (final e in eval) {
      if (d.workId.isNotEmpty && d.workId == e.workId) {
        leakages.add(
          SplitLeakageItem(
            kind: 'work',
            devId: d.id,
            evalId: e.id,
            detail: 'Shared work_id "${d.workId}" across dev and ${e.split}',
          ),
        );
      }
      if (d.author.isNotEmpty && d.author.toLowerCase() == e.author.toLowerCase()) {
        leakages.add(
          SplitLeakageItem(
            kind: 'author',
            devId: d.id,
            evalId: e.id,
            detail: 'Shared author "${d.author}" across dev and ${e.split}',
          ),
        );
      }
      if (d.editionId.isNotEmpty && d.editionId == e.editionId) {
        leakages.add(
          SplitLeakageItem(
            kind: 'edition',
            devId: d.id,
            evalId: e.id,
            detail: 'Shared edition_id "${d.editionId}" across dev and ${e.split}',
          ),
        );
      }
      final sim = _jaccard5(devGrams[d.id]!, evalGrams[e.id]!);
      if (sim >= nearDuplicateThreshold) {
        leakages.add(
          SplitLeakageItem(
            kind: 'near_duplicate',
            devId: d.id,
            evalId: e.id,
            detail:
                'Character 5-gram Jaccard ${(sim * 100).toStringAsFixed(1)}% >= '
                '${(nearDuplicateThreshold * 100).toStringAsFixed(0)}%',
            similarity: sim,
          ),
        );
      }
    }
  }

  return SplitHygieneAudit(
    totalRecords: records.length,
    includedRecords: included.length,
    excludedRecords: exclusions.length,
    exclusions: exclusions,
    leakages: leakages,
    byLanguage: byLang,
    byPeriod: byPeriod,
    byGenre: byGenre,
    byOcrQuality: byOcr,
    nearDuplicateThreshold: nearDuplicateThreshold,
  );
}

// ---------------------------------------------------------------------------
// Stratified Reuse Evaluation: Span Overlap IoU, Recall@K & Hard Negatives
// ---------------------------------------------------------------------------

/// A gold-standard reuse pair (or hard-negative control) annotated with stratum,
/// optional token spans for overlap IoU, and corpus metadata (`STUDY-01`).
class StratifiedReuseGoldPair {
  const StratifiedReuseGoldPair({
    required this.sourceId,
    required this.sourceRef,
    required this.targetId,
    required this.targetRef,
    required this.stratum,
    this.isHardNegative = false,
    this.negativeKind = '',
    this.sourceStart,
    this.sourceEnd,
    this.targetStart,
    this.targetEnd,
    this.label = '',
    this.caseId = '',
  });

  final String caseId;
  final String sourceId;
  final String sourceRef;
  final String targetId;
  final String targetRef;

  /// Stratum label: `verbatim`, `ocr`, `insertion`, `allusion`, `paraphrase`,
  /// `translation`, or `hard_negative`.
  final String stratum;
  final bool isHardNegative;

  /// When [isHardNegative] is true: `shared_source`, `boilerplate`, or `topical`.
  final String negativeKind;
  final int? sourceStart;
  final int? sourceEnd;
  final int? targetStart;
  final int? targetEnd;
  final String label;

  ReuseGoldPair toBaseGoldPair() => ReuseGoldPair(
    sourceId: sourceId,
    sourceRef: sourceRef,
    targetId: targetId,
    targetRef: targetRef,
    label: label.isNotEmpty ? label : stratum,
  );

  Map<String, Object?> toJson() => {
    if (caseId.isNotEmpty) 'case_id': caseId,
    'source_id': sourceId,
    'source_ref': sourceRef,
    'target_id': targetId,
    'target_ref': targetRef,
    'stratum': stratum,
    'is_hard_negative': isHardNegative,
    if (negativeKind.isNotEmpty) 'negative_kind': negativeKind,
    if (sourceStart != null) 'source_start': sourceStart,
    if (sourceEnd != null) 'source_end': sourceEnd,
    if (targetStart != null) 'target_start': targetStart,
    if (targetEnd != null) 'target_end': targetEnd,
    if (label.isNotEmpty) 'label': label,
  };
}

/// Metrics for one reuse stratum (e.g. `verbatim`, `ocr`, `allusion`).
class ReuseStratumMetrics {
  const ReuseStratumMetrics({
    required this.stratum,
    required this.goldCount,
    required this.matchedCount,
    required this.recall,
    required this.recallCi,
    required this.recallAtK,
    required this.meanSpanIou,
    required this.spanOverlapScored,
    required this.mrr,
  });

  final String stratum;
  final int goldCount;
  final int matchedCount;
  final double recall;
  final WilsonInterval recallCi;
  final Map<int, double> recallAtK;
  final double? meanSpanIou;
  final int spanOverlapScored;
  final double mrr;

  Map<String, Object?> toJson() => {
    'stratum': stratum,
    'gold_count': goldCount,
    'matched_count': matchedCount,
    'recall': _round4(recall),
    'recall_ci95': recallCi.toJson(),
    'recall_at_k': {for (final e in recallAtK.entries) 'at_${e.key}': _round4(e.value)},
    'mean_span_iou': meanSpanIou == null ? null : _round4(meanSpanIou!),
    'span_overlap_scored': spanOverlapScored,
    'mrr': _round4(mrr),
  };
}

/// False-positive summary over hard-negative controls (`shared_source`,
/// `boilerplate`, `topical`).
class HardNegativeMetrics {
  const HardNegativeMetrics({
    required this.totalNegatives,
    required this.triggeredCount,
    required this.falsePositiveRate,
    required this.byKind,
  });

  final int totalNegatives;
  final int triggeredCount;
  final double falsePositiveRate;
  final Map<String, ({int total, int triggered, double rate})> byKind;

  Map<String, Object?> toJson() => {
    'total_negatives': totalNegatives,
    'triggered_count': triggeredCount,
    'false_positive_rate': _round4(falsePositiveRate),
    'by_kind': {
      for (final e in byKind.entries)
        e.key: {
          'total': e.value.total,
          'triggered': e.value.triggered,
          'false_positive_rate': _round4(e.value.rate),
        },
    },
  };
}

/// Extended `STUDY-01` text-reuse evaluation combining DH-53 precision/recall/F1/MRR
/// with token-span IoU, candidate Recall@K, per-stratum breakdown, Wilson 95% CIs,
/// and hard-negative false-positive rates.
class StratifiedReuseReport {
  const StratifiedReuseReport({
    required this.baseReport,
    required this.precisionCi,
    required this.recallCi,
    required this.meanSpanIou,
    required this.spanOverlapScored,
    required this.recallAtK,
    required this.strata,
    required this.hardNegatives,
  });

  final ReuseEvalReport baseReport;
  final WilsonInterval precisionCi;
  final WilsonInterval recallCi;
  final double? meanSpanIou;
  final int spanOverlapScored;
  final Map<int, double> recallAtK;
  final List<ReuseStratumMetrics> strata;
  final HardNegativeMetrics hardNegatives;

  Map<String, Object?> toJson() => {
    ...baseReport.toJson(),
    'precision_ci95': precisionCi.toJson(),
    'recall_ci95': recallCi.toJson(),
    'mean_span_iou': meanSpanIou == null ? null : _round4(meanSpanIou!),
    'span_overlap_scored': spanOverlapScored,
    'recall_at_k': {for (final e in recallAtK.entries) 'at_${e.key}': _round4(e.value)},
    'strata': [for (final s in strata) s.toJson()],
    'hard_negatives': hardNegatives.toJson(),
  };
}

double _spanIou(int aStart, int aEnd, int bStart, int bEnd) {
  final inter = math.max(0, math.min(aEnd, bEnd) - math.max(aStart, bStart));
  final union = math.max(aEnd, bEnd) - math.min(aStart, bStart);
  return union > 0 ? inter / union : 0.0;
}

bool _refMatchesBench(String predRef, String goldRef) {
  final p = predRef.trim().toLowerCase();
  final g = goldRef.trim().toLowerCase();
  if (g.isEmpty) return true;
  if (p == g) return true;
  if (p.startsWith('$g.') || p.startsWith('$g ') || p.startsWith('$g,')) return true;
  if (g.startsWith('$p.') || g.startsWith('$p ') || g.startsWith('$p,')) return true;
  return false;
}

({bool matched, double? iou}) _matchStratified(
  ReuseMatch pred,
  StratifiedReuseGoldPair gold, {
  required bool directed,
}) {
  final forward =
      pred.sourceId == gold.sourceId &&
      pred.targetId == gold.targetId &&
      _refMatchesBench(pred.sourceRef, gold.sourceRef) &&
      _refMatchesBench(pred.targetRef, gold.targetRef);
  final reverse =
      !directed &&
      pred.sourceId == gold.targetId &&
      pred.targetId == gold.sourceId &&
      _refMatchesBench(pred.sourceRef, gold.targetRef) &&
      _refMatchesBench(pred.targetRef, gold.sourceRef);
  if (!forward && !reverse) return (matched: false, iou: 0.0);

  if (gold.sourceStart != null &&
      gold.sourceEnd != null &&
      gold.targetStart != null &&
      gold.targetEnd != null) {
    final sIou = forward
        ? _spanIou(pred.sourceStart, pred.sourceEnd, gold.sourceStart!, gold.sourceEnd!)
        : _spanIou(pred.targetStart, pred.targetEnd, gold.sourceStart!, gold.sourceEnd!);
    final tIou = forward
        ? _spanIou(pred.targetStart, pred.targetEnd, gold.targetStart!, gold.targetEnd!)
        : _spanIou(pred.sourceStart, pred.sourceEnd, gold.targetStart!, gold.targetEnd!);
    return (matched: true, iou: (sIou + tIou) / 2.0);
  }
  return (matched: true, iou: null);
}

/// Evaluates ranked [predicted] reuse matches against stratified positives and
/// hard-negative controls at review depths [reviewDepths] (`STUDY-01`).
StratifiedReuseReport evaluateStratifiedReuse(
  List<ReuseMatch> predicted,
  List<StratifiedReuseGoldPair> cases, {
  bool directed = false,
  List<int> reviewDepths = const [1, 5, 10, 20],
}) {
  final positives = cases.where((c) => !c.isHardNegative).toList();
  final negatives = cases.where((c) => c.isHardNegative).toList();
  final base = evaluateReusePredictions(predicted, [
    for (final p in positives) p.toBaseGoldPair(),
  ], directed: directed);

  final bestRank = <int, int>{};
  final bestIou = <int, double>{};
  for (var rank = 0; rank < predicted.length; rank++) {
    final pred = predicted[rank];
    for (var i = 0; i < positives.length; i++) {
      final res = _matchStratified(pred, positives[i], directed: directed);
      if (!res.matched) continue;
      bestRank.putIfAbsent(i, () => rank + 1);
      if (res.iou case final double iou) {
        bestIou.update(i, (previous) => math.max(previous, iou), ifAbsent: () => iou);
      }
    }
  }

  final meanIou = bestIou.isEmpty
      ? null
      : bestIou.values.fold(0.0, (a, b) => a + b) / bestIou.length;

  final overallRecallAtK = <int, double>{};
  for (final k in reviewDepths) {
    final hits = bestRank.values.where((r) => r <= k).length;
    overallRecallAtK[k] = positives.isEmpty ? 0.0 : hits / positives.length;
  }

  // Per-stratum breakdown.
  final stratumNames = <String>{for (final p in positives) p.stratum}.toList()..sort();
  final strata = <ReuseStratumMetrics>[];
  for (final name in stratumNames) {
    final idxs = [
      for (var i = 0; i < positives.length; i++)
        if (positives[i].stratum == name) i,
    ];
    final matched = idxs.where(bestRank.containsKey).toList();
    final rAtK = <int, double>{
      for (final k in reviewDepths)
        k: idxs.isEmpty ? 0.0 : matched.where((i) => bestRank[i]! <= k).length / idxs.length,
    };
    final scoredIou = [
      for (final i in matched)
        if (bestIou[i] case final double iou) iou,
    ];
    final sIou = scoredIou.isEmpty
        ? null
        : scoredIou.fold(0.0, (s, iou) => s + iou) / scoredIou.length;
    final sMrr = idxs.isEmpty
        ? 0.0
        : matched.fold(0.0, (s, i) => s + (1.0 / bestRank[i]!)) / idxs.length;
    strata.add(
      ReuseStratumMetrics(
        stratum: name,
        goldCount: idxs.length,
        matchedCount: matched.length,
        recall: idxs.isEmpty ? 0.0 : matched.length / idxs.length,
        recallCi: WilsonInterval.compute(matched.length, idxs.length),
        recallAtK: rAtK,
        meanSpanIou: sIou,
        spanOverlapScored: scoredIou.length,
        mrr: sMrr,
      ),
    );
  }

  // Hard-negative false-positive evaluation.
  var negTriggered = 0;
  final negTotalByKind = <String, int>{};
  final negHitByKind = <String, int>{};
  for (final neg in negatives) {
    final kind = neg.negativeKind.isEmpty ? 'unspecified' : neg.negativeKind;
    negTotalByKind[kind] = (negTotalByKind[kind] ?? 0) + 1;
    final hit = predicted.any((p) => _matchStratified(p, neg, directed: directed).matched);
    if (hit) {
      negTriggered++;
      negHitByKind[kind] = (negHitByKind[kind] ?? 0) + 1;
    }
  }
  final byKind = <String, ({int total, int triggered, double rate})>{
    for (final e in negTotalByKind.entries)
      e.key: (
        total: e.value,
        triggered: negHitByKind[e.key] ?? 0,
        rate: e.value > 0 ? (negHitByKind[e.key] ?? 0) / e.value : 0.0,
      ),
  };

  final tpPreds = predicted.length - base.falsePositives;
  return StratifiedReuseReport(
    baseReport: base,
    precisionCi: WilsonInterval.compute(tpPreds, predicted.length),
    recallCi: WilsonInterval.compute(base.truePositives, base.goldCount),
    meanSpanIou: meanIou,
    spanOverlapScored: bestIou.length,
    recallAtK: overallRecallAtK,
    strata: strata,
    hardNegatives: HardNegativeMetrics(
      totalNegatives: negatives.length,
      triggeredCount: negTriggered,
      falsePositiveRate: negatives.isEmpty ? 0.0 : negTriggered / negatives.length,
      byKind: byKind,
    ),
  );
}

// ---------------------------------------------------------------------------
// Expected-vs-Observed Benchmark Assertions, Timings & Report
// ---------------------------------------------------------------------------

enum BenchmarkCaseStatus {
  passed,
  legitimateZero,
  failedComparison,
  invalidInput,
  unsupportedOperation,
}

/// One independently specified expected-vs-observed benchmark assertion.
class BenchmarkAssertion {
  const BenchmarkAssertion({
    required this.caseId,
    required this.category,
    required this.referenceTool,
    required this.metric,
    required this.expected,
    required this.observed,
    required this.passed,
    this.absTolerance = 1e-4,
    this.unit = '',
    this.stratum = '',
    this.note = '',
    this.inputStatus,
  });

  final BenchmarkCaseStatus? inputStatus;
  BenchmarkCaseStatus get status =>
      inputStatus ??
      (!passed
          ? BenchmarkCaseStatus.failedComparison
          : expected == 0 && observed == 0
          ? BenchmarkCaseStatus.legitimateZero
          : BenchmarkCaseStatus.passed);

  String get statusCode => switch (status) {
    BenchmarkCaseStatus.passed => 'passed',
    BenchmarkCaseStatus.legitimateZero => 'legitimate_zero',
    BenchmarkCaseStatus.failedComparison => 'failed_comparison',
    BenchmarkCaseStatus.invalidInput => 'invalid_input',
    BenchmarkCaseStatus.unsupportedOperation => 'unsupported_operation',
  };

  final String caseId;
  final String category;
  final String referenceTool;
  final String metric;
  final double expected;
  final double observed;
  final double absTolerance;
  final bool passed;
  final String unit;
  final String stratum;
  final String note;

  double get delta => observed - expected;

  static BenchmarkAssertion equal(
    String caseId,
    String category,
    String referenceTool,
    String metric,
    num expected,
    num observed, {
    double absTolerance = 1e-4,
    String unit = '',
    String stratum = '',
    String note = '',
    BenchmarkCaseStatus? inputStatus,
  }) {
    final exp = expected.toDouble();
    final obs = observed.toDouble();
    final ok = inputStatus == null && (obs - exp).abs() <= absTolerance;
    return BenchmarkAssertion(
      caseId: caseId,
      category: category,
      referenceTool: referenceTool,
      metric: metric,
      expected: exp,
      observed: obs,
      absTolerance: absTolerance,
      passed: ok,
      inputStatus: inputStatus,
      unit: unit,
      stratum: stratum,
      note: note,
    );
  }

  static BenchmarkAssertion atLeast(
    String caseId,
    String category,
    String referenceTool,
    String metric,
    num minExpected,
    num observed, {
    String unit = '',
    String stratum = '',
    String note = '',
  }) {
    final exp = minExpected.toDouble();
    final obs = observed.toDouble();
    return BenchmarkAssertion(
      caseId: caseId,
      category: category,
      referenceTool: referenceTool,
      metric: metric,
      expected: exp,
      observed: obs,
      absTolerance: 0.0,
      passed: obs >= exp - 1e-9,
      unit: unit,
      stratum: stratum,
      note: note.isEmpty ? 'minimum >= $exp' : note,
    );
  }

  static BenchmarkAssertion atMost(
    String caseId,
    String category,
    String referenceTool,
    String metric,
    num maxExpected,
    num observed, {
    String unit = '',
    String stratum = '',
    String note = '',
  }) {
    final exp = maxExpected.toDouble();
    final obs = observed.toDouble();
    return BenchmarkAssertion(
      caseId: caseId,
      category: category,
      referenceTool: referenceTool,
      metric: metric,
      expected: exp,
      observed: obs,
      absTolerance: 0.0,
      passed: obs <= exp + 1e-9,
      unit: unit,
      stratum: stratum,
      note: note.isEmpty ? 'maximum <= $exp' : note,
    );
  }

  Map<String, Object?> toJson() => {
    'case_id': caseId,
    'category': category,
    'reference_tool': referenceTool,
    'metric': metric,
    'expected': _round4(expected),
    'observed': _round4(observed),
    'delta': _round4(delta),
    'abs_tolerance': absTolerance,
    'passed': passed,
    'status': statusCode,
    if (unit.isNotEmpty) 'unit': unit,
    if (stratum.isNotEmpty) 'stratum': stratum,
    if (note.isNotEmpty) 'note': note,
  };
}

/// Cold/warm indexing and query timing receipt at one corpus scale (`STUDY-01`).
class BenchmarkTimingEntry {
  const BenchmarkTimingEntry({
    required this.scaleLabel,
    required this.packCount,
    required this.tokenCount,
    required this.coldIndexMs,
    required this.warmIndexMs,
    required this.coldQueryMs,
    required this.warmQueryP50Ms,
    required this.warmQueryP95Ms,
    required this.timeToFirstResultMs,
    required this.tokensPerSecond,
    required this.indexBytes,
  });

  final String scaleLabel;
  final int packCount;
  final int tokenCount;
  final double coldIndexMs;
  final double warmIndexMs;
  final double coldQueryMs;
  final double warmQueryP50Ms;
  final double warmQueryP95Ms;
  final double timeToFirstResultMs;
  final double tokensPerSecond;
  final int indexBytes;

  Map<String, Object?> toJson() => {
    'scale': scaleLabel,
    'pack_count': packCount,
    'token_count': tokenCount,
    'cold_index_ms': _round4(coldIndexMs),
    'warm_index_ms': _round4(warmIndexMs),
    'cold_query_ms': _round4(coldQueryMs),
    'warm_query_p50_ms': _round4(warmQueryP50Ms),
    'warm_query_p95_ms': _round4(warmQueryP95Ms),
    'time_to_first_result_ms': _round4(timeToFirstResultMs),
    'tokens_per_second': _round4(tokensPerSecond),
    'index_bytes': indexBytes,
  };
}

/// Per-treebank Universal Dependencies grammar summary emitted by manifest-driven
/// `STUDY-12` evaluations (`folio study-benchmark` and `folio eval-ud --manifest`).
class UdTreebankSummary {
  const UdTreebankSummary({
    required this.treebank,
    required this.language,
    required this.predictedPackId,
    required this.goldPackId,
    required this.alignment,
    required this.report,
  });

  final String treebank;
  final String language;
  final String predictedPackId;
  final String goldPackId;
  final String alignment;
  final UdEvalReport report;

  Map<String, Object?> toJson() => {
    'treebank': treebank,
    'language': language,
    'predicted_pack_id': predictedPackId,
    'gold_pack_id': goldPackId,
    ...report.toJson(),
  };
}

/// Complete reproducible benchmark report shared identically across CLI, MCP,
/// and Reader App (`STUDY-01`).
class StudyBenchmarkReport {
  const StudyBenchmarkReport({
    required this.provenance,
    required this.environment,
    required this.assertions,
    required this.udReport,
    required this.reuseReport,
    required this.splitAudit,
    required this.timings,
    required this.reproducibleCommand,
    this.manifestSchemaVersion,
    this.caseSplits = const {},
    this.referenceOutputs = const {},
    this.udTreebanks = const [],
  });

  final BenchmarkProvenance provenance;
  final BenchmarkEnvironment environment;
  final List<BenchmarkAssertion> assertions;
  final UdEvalReport? udReport;
  final List<UdTreebankSummary> udTreebanks;
  final StratifiedReuseReport? reuseReport;
  final SplitHygieneAudit? splitAudit;
  final List<BenchmarkTimingEntry> timings;
  final String reproducibleCommand;
  final int? manifestSchemaVersion;
  final Map<String, List<String>> caseSplits;
  final Map<String, Map<String, Object?>> referenceOutputs;

  int get totalAssertions => assertions.length;
  int get passedAssertions => assertions.where((a) => a.passed).length;
  int get failedAssertions => assertions.length - passedAssertions;
  bool get allPassed => failedAssertions == 0;
  WilsonInterval get passRateCi => WilsonInterval.compute(passedAssertions, totalAssertions);
  List<BenchmarkAssertion> get failures => [
    for (final a in assertions)
      if (!a.passed) a,
  ];

  /// Machine-readable JSON payload containing only failing assertions plus
  /// provenance and reproducible command (`STUDY-01`).
  String failuresJson() => const JsonEncoder.withIndent('  ').convert({
    'suite_id': provenance.suiteId,
    'version': provenance.version,
    'evidence_kind': provenance.evidenceKind.name,
    'passed': passedAssertions,
    'failed': failedAssertions,
    'total': totalAssertions,
    'reproducible_command': reproducibleCommand,
    if (manifestSchemaVersion != null) 'manifest_schema_version': manifestSchemaVersion,
    if (caseSplits.isNotEmpty) 'case_splits': caseSplits,
    if (referenceOutputs.isNotEmpty) 'reference_outputs': referenceOutputs,
    'failures': [for (final f in failures) f.toJson()],
  });

  /// Formula-safe RFC-4180 CSV of all expected-vs-observed assertions.
  String toCsv() {
    final out = StringBuffer(
      'case_id,category,reference_tool,metric,expected,observed,delta,tolerance,passed,stratum,note,status\n',
    );
    for (final a in assertions) {
      out.writeln(
        [
          a.caseId,
          a.category,
          a.referenceTool,
          a.metric,
          _round4(a.expected).toString(),
          _round4(a.observed).toString(),
          _round4(a.delta).toString(),
          a.absTolerance.toString(),
          a.passed.toString(),
          a.stratum,
          a.note,
          a.statusCode,
        ].map(_csvCell).join(','),
      );
    }
    return out.toString();
  }

  /// Publication-grade Markdown summary including evidence disclosure, expected
  /// vs. observed table, stratified reuse Recall@K, split hygiene, and timings.
  String toMarkdown() {
    final b = StringBuffer()
      ..writeln('# Study Benchmark Report — ${provenance.suiteId} (${provenance.version})')
      ..writeln()
      ..writeln(
        '> **Evidence class (`${provenance.evidenceKind.name}`):** ${provenance.disclosure}',
      )
      ..writeln()
      ..writeln(
        '- **Result:** **$passedAssertions / $totalAssertions** checks passed '
        '(95% Wilson CI: ${(passRateCi.low * 100).toStringAsFixed(1)}%–'
        '${(passRateCi.high * 100).toStringAsFixed(1)}%) · **$failedAssertions failed**',
      )
      ..writeln(
        '- **Environment:** `${environment.surface}` on `${environment.platform}` '
        '(${environment.cpuCount} CPU)',
      )
      ..writeln('- **Seed:** `${provenance.seed}` · **Command:** `$reproducibleCommand`')
      ..writeln()
      ..writeln('## Expected vs. Observed Parity')
      ..writeln()
      ..writeln('| Case | Reference | Metric | Expected | Observed | Delta | Status |')
      ..writeln('|---|---|---|---:|---:|---:|---|');
    for (final a in assertions) {
      b.writeln(
        '| `${a.caseId}` | ${a.referenceTool} | `${a.metric}` | '
        '${_round4(a.expected)} | ${_round4(a.observed)} | ${_round4(a.delta)} | '
        '${a.status == BenchmarkCaseStatus.passed ? 'PASS' : a.statusCode} |',
      );
    }
    if (udTreebanks.isNotEmpty) {
      String pctOrNa(double v, int scored) =>
          scored == 0 ? 'unavailable' : '${(v * 100.0).toStringAsFixed(2)}%';
      String optPct(double? v) => v == null ? 'unavailable' : '${(v * 100.0).toStringAsFixed(2)}%';
      b
        ..writeln()
        ..writeln('## Grammar Evaluation by Treebank')
        ..writeln()
        ..writeln(
          '| Treebank | Lang | Alignment | Aligned / Gold Tok | Sent F1 | UPOS | Lemma | Morph F1 | UAS | LAS |',
        )
        ..writeln('|---|---|---|---:|---:|---:|---:|---:|---:|---:|');
      for (final u in udTreebanks) {
        final r = u.report;
        final sentDen = r.goldSentences + r.predictedSentences;
        final sentF1 = sentDen == 0 ? null : (2.0 * r.alignedSentences / sentDen);
        b.writeln(
          '| `${u.treebank}` | `${u.language}` | `${u.alignment}` | '
          '${r.evaluatedTokens}/${r.goldTokens} | ${optPct(sentF1)} | '
          '${pctOrNa(r.uposAccuracy, r.uposScored)} | '
          '${pctOrNa(r.lemmaAccuracy, r.lemmaScored)} | '
          '${optPct(r.morphF1)} | '
          '${pctOrNa(r.uas, r.syntaxScored)} | '
          '${pctOrNa(r.las, r.lasScored)} |',
        );
      }
    }
    if (reuseReport != null) {
      final rr = reuseReport!;
      b
        ..writeln()
        ..writeln('## Stratified Text Reuse & Hard Negatives')
        ..writeln()
        ..writeln(
          '- **Overall:** Precision=${(rr.baseReport.precision * 100).toStringAsFixed(1)}% '
          '(${(rr.precisionCi.low * 100).toStringAsFixed(1)}–${(rr.precisionCi.high * 100).toStringAsFixed(1)}%), '
          'Recall=${(rr.baseReport.recall * 100).toStringAsFixed(1)}% '
          '(${(rr.recallCi.low * 100).toStringAsFixed(1)}–${(rr.recallCi.high * 100).toStringAsFixed(1)}%), '
          'F1=${(rr.baseReport.f1 * 100).toStringAsFixed(1)}%, '
          'MRR=${rr.baseReport.mrr.toStringAsFixed(3)}, '
          'Mean Span IoU=${rr.meanSpanIou?.toStringAsFixed(3) ?? 'unavailable'} '
          '(${rr.spanOverlapScored} scored spans)',
        )
        ..writeln(
          '- **Hard-negative FP rate:** ${rr.hardNegatives.triggeredCount}/'
          '${rr.hardNegatives.totalNegatives} '
          '(${(rr.hardNegatives.falsePositiveRate * 100).toStringAsFixed(1)}%)',
        )
        ..writeln()
        ..writeln('| Stratum | Gold | Matched | Recall | R@5 | R@10 | Span IoU | MRR |')
        ..writeln('|---|---:|---:|---:|---:|---:|---:|---:|');
      for (final s in rr.strata) {
        b.writeln(
          '| `${s.stratum}` | ${s.goldCount} | ${s.matchedCount} | '
          '${(s.recall * 100).toStringAsFixed(1)}% | '
          '${((s.recallAtK[5] ?? s.recall) * 100).toStringAsFixed(1)}% | '
          '${((s.recallAtK[10] ?? s.recall) * 100).toStringAsFixed(1)}% | '
          '${s.meanSpanIou?.toStringAsFixed(3) ?? 'unavailable'} (${s.spanOverlapScored}) | ${s.mrr.toStringAsFixed(3)} |',
        );
      }
    }
    if (splitAudit != null) {
      final sa = splitAudit!;
      b
        ..writeln()
        ..writeln('## Split Hygiene, Exclusions & Denominators')
        ..writeln()
        ..writeln(
          '- **Included / Total:** ${sa.includedRecords} / ${sa.totalRecords} '
          '(${sa.excludedRecords} excluded) · **Leakage items:** ${sa.leakages.length}',
        );
      if (sa.exclusions.isNotEmpty) {
        b.writeln('- **Exclusions:** ${sa.exclusions.join('; ')}');
      }
    }
    if (timings.isNotEmpty) {
      b
        ..writeln()
        ..writeln('## Cold vs. Warm Performance & Scaling Receipts')
        ..writeln()
        ..writeln(
          '| Scale | Packs | Tokens | Cold Index (ms) | Warm Index (ms) | Cold Query (ms) | '
          'Warm p50 (ms) | Warm p95 (ms) | Throughput (tok/s) | Index Bytes |',
        )
        ..writeln('|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|');
      for (final t in timings) {
        b.writeln(
          '| `${t.scaleLabel}` | ${t.packCount} | ${t.tokenCount} | '
          '${t.coldIndexMs.toStringAsFixed(2)} | ${t.warmIndexMs.toStringAsFixed(2)} | '
          '${t.coldQueryMs.toStringAsFixed(2)} | ${t.warmQueryP50Ms.toStringAsFixed(2)} | '
          '${t.warmQueryP95Ms.toStringAsFixed(2)} | ${t.tokensPerSecond.toStringAsFixed(0)} | '
          '${t.indexBytes} |',
        );
      }
    }
    return b.toString();
  }

  Map<String, Object?> toJson() => {
    'provenance': provenance.toJson(),
    if (manifestSchemaVersion != null) 'manifest_schema_version': manifestSchemaVersion,
    if (caseSplits.isNotEmpty) 'case_splits': caseSplits,
    if (referenceOutputs.isNotEmpty) 'reference_outputs': referenceOutputs,
    'environment': environment.toJson(),
    'summary': {
      'all_passed': allPassed,
      'passed': passedAssertions,
      'failed': failedAssertions,
      'total': totalAssertions,
      'pass_rate_ci95': passRateCi.toJson(),
    },
    'reproducible_command': reproducibleCommand,
    'assertions': [for (final a in assertions) a.toJson()],
    'failures': [for (final f in failures) f.toJson()],
    if (udReport != null) 'ud_eval': udReport!.toJson(),
    if (udTreebanks.isNotEmpty) 'ud_treebanks': [for (final u in udTreebanks) u.toJson()],
    if (reuseReport != null) 'stratified_reuse': reuseReport!.toJson(),
    if (splitAudit != null) 'split_hygiene': splitAudit!.toJson(),
    'timings': [for (final t in timings) t.toJson()],
  };
}

// ---------------------------------------------------------------------------
// Custom Versioned Benchmark Manifest Parser (docs/benchmarks/*.json)
// ---------------------------------------------------------------------------

/// One exact passage reference and pack-global half-open `[start, end)` token
/// span expected for a [ManifestQueryCheck] (`STUDY-12`).
class ManifestQuerySpan {
  const ManifestQuerySpan({required this.ref, required this.start, required this.end});

  final String ref;
  final int start;
  final int end;

  String get label => '$ref [$start,$end)';

  Map<String, Object?> toJson() => {'ref': ref, 'start': start, 'end': end};

  @override
  bool operator ==(Object other) =>
      other is ManifestQuerySpan && other.ref == ref && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(ref, start, end);

  @override
  String toString() => label;
}

/// One declarative query-count and optional exact-span check inside a
/// [StudyBenchmarkManifest].
class ManifestQueryCheck {
  const ManifestQueryCheck({
    required this.caseId,
    required this.packId,
    required this.query,
    required this.expectedHits,
    this.expectedSpans = const [],
    this.referenceTool = 'CQP / AntConc',
    this.stratum = '',
    this.note = '',
  });

  final String caseId;
  final String packId;
  final String query;
  final int expectedHits;
  final List<ManifestQuerySpan> expectedSpans;
  final String referenceTool;
  final String stratum;
  final String note;
}

/// One declarative corpus-statistics parity check (`frequency`, `collocation`,
/// `keyness`, or `dfm_cell`) inside a [StudyBenchmarkManifest] (`STUDY-12`).
class ManifestStatCheck {
  const ManifestStatCheck({
    required this.caseId,
    required this.kind,
    required this.metric,
    required this.expected,
    this.absTolerance = 1e-6,
    this.packIds = const [],
    this.targetPackIds = const [],
    this.referencePackIds = const [],
    this.packId = '',
    this.term = '',
    this.query = '',
    this.unit = 'word',
    this.window = 5,
    this.weighting = 'raw',
    this.referenceTool = 'R / quanteda',
    this.stratum = '',
    this.note = '',
  });

  final String caseId;
  final String kind;
  final String metric;
  final double expected;
  final double absTolerance;
  final List<String> packIds;
  final List<String> targetPackIds;
  final List<String> referencePackIds;
  final String packId;
  final String term;
  final String query;
  final String unit;
  final int window;
  final String weighting;
  final String referenceTool;
  final String stratum;
  final String note;

  Set<String> get involvedPackIds => {
    for (final id in packIds)
      if (id.isNotEmpty) id,
    for (final id in targetPackIds)
      if (id.isNotEmpty) id,
    for (final id in referencePackIds)
      if (id.isNotEmpty) id,
    if (packId.isNotEmpty) packId,
  };
}

/// One declarative Universal Dependencies grammar evaluation check inside a
/// [StudyBenchmarkManifest] (`STUDY-12`).
class ManifestUdCheck {
  const ManifestUdCheck({
    required this.caseId,
    required this.treebank,
    required this.language,
    required this.predictedPackId,
    required this.goldPackId,
    required this.metric,
    required this.expected,
    this.alignment = 'pretokenized',
    this.absTolerance = 1e-4,
    this.referenceTool = 'CoNLL-2018 ud_eval',
    this.stratum = '',
    this.note = '',
  });

  final String caseId;
  final String treebank;
  final String language;
  final String predictedPackId;
  final String goldPackId;
  final String metric;
  final double expected;
  final String alignment;
  final double absTolerance;
  final String referenceTool;
  final String stratum;
  final String note;

  Set<String> get involvedPackIds => {
    if (predictedPackId.isNotEmpty) predictedPackId,
    if (goldPackId.isNotEmpty) goldPackId,
  };
}

/// Versioned declarative JSON benchmark manifest (`STUDY-01` / `STUDY-12`).
class StudyBenchmarkManifest {
  const StudyBenchmarkManifest({
    required this.suiteId,
    required this.version,
    required this.evidenceKind,
    required this.seed,
    required this.licences,
    required this.exclusions,
    required this.queryChecks,
    required this.reuseCases,
    required this.splitRecords,
    this.statChecks = const [],
    this.udChecks = const [],
    this.schemaVersion = 1,
    this.packDigests = const {},
    this.modelDigests = const {},
    this.preprocessing = const [],
    this.caseSplits = const {},
    this.referenceOutputs = const {},
    this.thresholds = const {},
  });

  final int schemaVersion;
  final Map<String, String> packDigests;
  final Map<String, String> modelDigests;
  final List<String> preprocessing;
  final Map<String, List<String>> caseSplits;
  final Map<String, Map<String, Object?>> referenceOutputs;
  final Map<String, Object?> thresholds;
  final String suiteId;
  final String version;
  final BenchmarkEvidenceKind evidenceKind;
  final int seed;
  final Map<String, String> licences;
  final List<String> exclusions;
  final List<ManifestQueryCheck> queryChecks;
  final List<StratifiedReuseGoldPair> reuseCases;
  final List<BenchmarkSplitRecord> splitRecords;
  final List<ManifestStatCheck> statChecks;
  final List<ManifestUdCheck> udChecks;

  Set<String> get requiredPackIds => {
    for (final q in queryChecks) q.packId,
    for (final r in reuseCases) ...[r.sourceId, r.targetId],
    for (final s in statChecks) ...s.involvedPackIds,
    for (final u in udChecks) ...u.involvedPackIds,
    if (schemaVersion == 2)
      for (final r in splitRecords) r.packId,
  };
}

/// Parses a versioned `STUDY-01` / `STUDY-12` JSON benchmark manifest.
StudyBenchmarkManifest parseStudyBenchmarkManifest(String rawJson) {
  try {
    return _parseStudyBenchmarkManifest(rawJson);
  } on TypeError {
    throw const FormatException('Invalid benchmark manifest field type');
  }
}

StudyBenchmarkManifest _parseStudyBenchmarkManifest(String rawJson) {
  final decoded = jsonDecode(rawJson);
  if (decoded is! Map) throw const FormatException('Expected JSON object for benchmark manifest');
  final m = decoded.cast<String, Object?>();
  final schemaVersion = m['schema_version'] ?? 1;
  if (schemaVersion != 1 && schemaVersion != 2) {
    throw const FormatException('Unsupported benchmark manifest schema_version');
  }
  final suiteId = (m['suite_id'] as String?)?.trim() ?? 'custom-benchmark';
  final version = (m['version'] as String?)?.trim() ?? '1.0.0';
  final kindRaw = (m['evidence_kind'] as String?)?.trim() ?? 'syntheticRegression';
  if (!const {'syntheticRegression', 'realEvaluation', 'real_evaluation'}.contains(kindRaw)) {
    throw FormatException('Unsupported benchmark evidence_kind "$kindRaw"');
  }
  final kind = kindRaw == 'realEvaluation' || kindRaw == 'real_evaluation'
      ? BenchmarkEvidenceKind.realEvaluation
      : BenchmarkEvidenceKind.syntheticRegression;
  final seed = (m['seed'] as num?)?.toInt() ?? 42;
  final licences = <String, String>{
    for (final e in ((m['licences'] as Map?) ?? const {}).entries)
      e.key.toString(): e.value.toString(),
  };
  final exclusions = [for (final x in ((m['exclusions'] as List?) ?? const [])) x.toString()];

  final queryChecks = <ManifestQueryCheck>[];
  for (final item in ((m['query_checks'] as List?) ?? const [])) {
    if (item is! Map) throw const FormatException('Query checks must be objects');
    final qm = item.cast<String, Object?>();
    if (schemaVersion == 2 && (qm['expected_hits'] is! int || (qm['expected_hits'] as int) < 0)) {
      throw const FormatException('V2 query expected_hits must be a nonnegative integer');
    }
    final caseId = (qm['case_id'] as String?)?.trim() ?? 'q_${queryChecks.length + 1}';
    final expectedHits = (qm['expected_hits'] as num?)?.toInt() ?? 0;
    final expectedSpans = <ManifestQuerySpan>[];
    if (qm['expected_spans'] != null) {
      final rawSpans = qm['expected_spans'];
      if (rawSpans is! List) {
        throw FormatException('Query "$caseId" expected_spans must be a JSON array');
      }
      for (final rawSpan in rawSpans) {
        if (rawSpan is! Map) {
          throw FormatException('Query "$caseId" expected_spans items must be objects');
        }
        final sp = rawSpan.cast<String, Object?>();
        final ref = (sp['ref'] as String?)?.trim() ?? '';
        final start = sp['start'];
        final end = sp['end'];
        if (ref.isEmpty || start is! int || end is! int || start < 0 || end <= start) {
          throw FormatException(
            'Query "$caseId" expected_spans items require nonempty ref and 0 <= start < end',
          );
        }
        expectedSpans.add(ManifestQuerySpan(ref: ref, start: start, end: end));
      }
      if (expectedSpans.length != expectedHits) {
        throw FormatException('Query "$caseId" expected_spans length must match expected_hits');
      }
    }
    queryChecks.add(
      ManifestQueryCheck(
        caseId: caseId,
        packId: (qm['pack_id'] as String?)?.trim() ?? '',
        query: (qm['query'] as String?)?.trim() ?? '',
        expectedHits: expectedHits,
        expectedSpans: expectedSpans,
        referenceTool: (qm['reference_tool'] as String?)?.trim() ?? 'CQP / AntConc',
        stratum: (qm['stratum'] as String?)?.trim() ?? '',
        note: (qm['note'] as String?)?.trim() ?? '',
      ),
    );
  }

  final reuseCases = <StratifiedReuseGoldPair>[];
  for (final item in ((m['reuse_cases'] as List?) ?? const [])) {
    if (item is! Map) throw const FormatException('Reuse cases must be objects');
    final rm = item.cast<String, Object?>();
    if (schemaVersion == 2 && rm['is_hard_negative'] is! bool) {
      throw const FormatException('V2 reuse cases must explicitly declare is_hard_negative');
    }
    reuseCases.add(
      StratifiedReuseGoldPair(
        caseId: (rm['case_id'] as String?)?.trim() ?? '',
        sourceId: (rm['source_id'] as String?)?.trim() ?? '',
        sourceRef: (rm['source_ref'] as String?)?.trim() ?? '',
        targetId: (rm['target_id'] as String?)?.trim() ?? '',
        targetRef: (rm['target_ref'] as String?)?.trim() ?? '',
        stratum: (rm['stratum'] as String?)?.trim() ?? 'verbatim',
        isHardNegative: rm['is_hard_negative'] == true,
        negativeKind: (rm['negative_kind'] as String?)?.trim() ?? '',
        sourceStart: (rm['source_start'] as num?)?.toInt(),
        sourceEnd: (rm['source_end'] as num?)?.toInt(),
        targetStart: (rm['target_start'] as num?)?.toInt(),
        targetEnd: (rm['target_end'] as num?)?.toInt(),
        label: (rm['label'] as String?)?.trim() ?? '',
      ),
    );
  }

  final statChecks = <ManifestStatCheck>[];
  for (final item in ((m['stat_checks'] as List?) ?? const [])) {
    if (item is! Map) throw const FormatException('Stat checks must be objects');
    final sm = item.cast<String, Object?>();
    final caseId = (sm['case_id'] as String?)?.trim() ?? 'stat_${statChecks.length + 1}';
    final exp = sm['expected'];
    if (exp is! num || !exp.isFinite) {
      throw FormatException('Stat check "$caseId" requires a finite numeric expected value');
    }
    final tolRaw = sm['abs_tolerance'];
    final absTol = tolRaw == null ? 1e-6 : (tolRaw as num).toDouble();
    if (!absTol.isFinite || absTol < 0) {
      throw FormatException('Stat check "$caseId" abs_tolerance must be nonnegative');
    }
    statChecks.add(
      ManifestStatCheck(
        caseId: caseId,
        kind: (sm['kind'] as String?)?.trim() ?? '',
        metric: (sm['metric'] as String?)?.trim() ?? '',
        expected: exp.toDouble(),
        absTolerance: absTol,
        packIds: _manifestStrings(sm['pack_ids'], 'stat_checks.$caseId.pack_ids'),
        targetPackIds: _manifestStrings(
          sm['target_pack_ids'],
          'stat_checks.$caseId.target_pack_ids',
        ),
        referencePackIds: _manifestStrings(
          sm['reference_pack_ids'],
          'stat_checks.$caseId.reference_pack_ids',
        ),
        packId: (sm['pack_id'] as String?)?.trim() ?? '',
        term: (sm['term'] as String?)?.trim() ?? '',
        query: (sm['query'] as String?)?.trim() ?? '',
        unit: (sm['unit'] as String?)?.trim() ?? 'word',
        window: (sm['window'] as num?)?.toInt() ?? 5,
        weighting: (sm['weighting'] as String?)?.trim() ?? 'raw',
        referenceTool: (sm['reference_tool'] as String?)?.trim() ?? 'R / quanteda',
        stratum: (sm['stratum'] as String?)?.trim() ?? '',
        note: (sm['note'] as String?)?.trim() ?? '',
      ),
    );
  }

  final udChecks = <ManifestUdCheck>[];
  for (final item in ((m['ud_checks'] as List?) ?? const [])) {
    if (item is! Map) throw const FormatException('UD checks must be objects');
    final um = item.cast<String, Object?>();
    final caseId = (um['case_id'] as String?)?.trim() ?? 'ud_${udChecks.length + 1}';
    final exp = um['expected'];
    if (exp is! num || !exp.isFinite) {
      throw FormatException('UD check "$caseId" requires a finite numeric expected value');
    }
    final tolRaw = um['abs_tolerance'];
    final absTol = tolRaw == null ? 1e-4 : (tolRaw as num).toDouble();
    if (!absTol.isFinite || absTol < 0) {
      throw FormatException('UD check "$caseId" abs_tolerance must be nonnegative');
    }
    udChecks.add(
      ManifestUdCheck(
        caseId: caseId,
        treebank: (um['treebank'] as String?)?.trim() ?? '',
        language: (um['language'] as String?)?.trim() ?? 'und',
        predictedPackId: (um['predicted_pack_id'] as String?)?.trim() ?? '',
        goldPackId: (um['gold_pack_id'] as String?)?.trim() ?? '',
        metric: (um['metric'] as String?)?.trim() ?? '',
        expected: exp.toDouble(),
        alignment: (um['alignment'] as String?)?.trim() ?? 'pretokenized',
        absTolerance: absTol,
        referenceTool: (um['reference_tool'] as String?)?.trim() ?? 'CoNLL-2018 ud_eval',
        stratum: (um['stratum'] as String?)?.trim() ?? '',
        note: (um['note'] as String?)?.trim() ?? '',
      ),
    );
  }

  final splitRecords = <BenchmarkSplitRecord>[];
  for (final item in ((m['split_records'] as List?) ?? const [])) {
    if (item is! Map) throw const FormatException('Split records must be objects');
    final sm = item.cast<String, Object?>();
    splitRecords.add(
      BenchmarkSplitRecord(
        id: (sm['id'] as String?)?.trim() ?? 'r_${splitRecords.length + 1}',
        packId: (sm['pack_id'] as String?)?.trim() ?? '',
        passageRef: (sm['passage_ref'] as String?)?.trim() ?? '',
        split: (sm['split'] as String?)?.trim() ?? 'held_out',
        workId: (sm['work_id'] as String?)?.trim() ?? '',
        author: (sm['author'] as String?)?.trim() ?? '',
        editionId: (sm['edition_id'] as String?)?.trim() ?? '',
        language: (sm['language'] as String?)?.trim() ?? 'und',
        period: (sm['period'] as String?)?.trim() ?? 'unknown',
        genre: (sm['genre'] as String?)?.trim() ?? 'unknown',
        ocrQuality: (sm['ocr_quality'] as String?)?.trim() ?? 'proofread',
        sampleText: (sm['sample_text'] as String?) ?? '',
        excludedReason: (sm['excluded_reason'] as String?),
      ),
    );
  }

  return StudyBenchmarkManifest(
    schemaVersion: schemaVersion as int,
    packDigests: _manifestStringMap(m['pack_sha256'], 'pack_sha256'),
    modelDigests: _manifestStringMap(m['model_sha256'], 'model_sha256'),
    preprocessing: _manifestStrings(m['preprocessing'], 'preprocessing'),
    caseSplits: {
      for (final e in _manifestMap(m['case_splits'], 'case_splits').entries)
        e.key: _manifestStrings(e.value, 'case_splits.${e.key}'),
    },
    referenceOutputs: {
      for (final e in _manifestMap(m['reference_outputs'], 'reference_outputs').entries)
        e.key: _manifestMap(e.value, 'reference_outputs.${e.key}'),
    },
    thresholds: _manifestMap(m['thresholds'], 'thresholds'),
    suiteId: suiteId,
    version: version,
    evidenceKind: kind,
    seed: seed,
    licences: licences,
    exclusions: exclusions,
    queryChecks: queryChecks,
    reuseCases: reuseCases,
    statChecks: statChecks,
    udChecks: udChecks,
    splitRecords: splitRecords,
  );
}

Map<String, Object?> _manifestMap(Object? value, String field) {
  if (value == null) return const {};
  if (value is! Map<String, Object?>) throw FormatException('$field must be an object');
  return value;
}

Map<String, String> _manifestStringMap(Object? value, String field) => {
  for (final e in _manifestMap(value, field).entries)
    e.key: e.value is String
        ? e.value as String
        : throw FormatException('$field values must be strings'),
};

List<String> _manifestStrings(Object? value, String field) {
  if (value == null) return const [];
  if (value is! List<Object?> || value.any((e) => e is! String)) {
    throw FormatException('$field must be an array of strings');
  }
  return value.cast<String>();
}

/// Validate the entire evidence boundary before executing any scored v2 case.
/// Installed pack checksums bind the corpus and metadata; actual passage text
/// (not an unrelated manifest sample) feeds leakage detection.
SplitHygieneAudit _validateManifestV2(StudyBenchmarkManifest manifest, Map<String, Pack> packs) {
  Never invalid(String why) => throw FormatException('Invalid benchmark evidence: $why');
  bool heldOut(BenchmarkSplitRecord r) => const {'test', 'held_out'}.contains(r.split);
  final sha = RegExp(r'^[a-f0-9]{64}$');
  final real = manifest.evidenceKind == BenchmarkEvidenceKind.realEvaluation;
  final required = manifest.requiredPackIds;
  if (manifest.packDigests.keys.toSet().difference(required).isNotEmpty ||
      required.difference(manifest.packDigests.keys.toSet()).isNotEmpty) {
    invalid('pack_sha256 must pin every and only required pack ID');
  }
  for (final id in required) {
    final pack = packs[id];
    if (pack == null) invalid('missing pack "$id"');
    final digest = manifest.packDigests[id]!;
    if (!sha.hasMatch(digest) || digest != sha256Hex(pack.bytes)) {
      invalid('pack digest mismatch for "$id"');
    }
    if (manifest.licences[id] != pack.info.licence.id) {
      invalid('licence mismatch for "$id"');
    }
  }
  if (manifest.modelDigests.values.any((d) => !sha.hasMatch(d))) {
    invalid('model_sha256 must contain full lowercase SHA-256 digests');
  }
  if (manifest.preprocessing.isEmpty || manifest.preprocessing.any((p) => p.trim().isEmpty)) {
    invalid('record preprocessing (including any reference-tool preprocessing)');
  }
  if (manifest.thresholds['reuse_min_tokens'] != 3 ||
      manifest.thresholds['near_duplicate_jaccard'] != 0.70 ||
      manifest.thresholds.length != 2) {
    invalid(
      'v2 requires the supported thresholds reuse_min_tokens=3 and near_duplicate_jaccard=0.70',
    );
  }

  final byId = <String, BenchmarkSplitRecord>{};
  final byPack = <String, List<BenchmarkSplitRecord>>{};
  final refs = <(String, String)>{};
  final titleToWork = <String, String>{};
  for (final record in manifest.splitRecords) {
    if (record.id.isEmpty ||
        byId.containsKey(record.id) ||
        !const {'train', 'dev', 'test', 'held_out'}.contains(record.split)) {
      invalid('duplicate, empty, or invalid split record "${record.id}"');
    }
    if (!refs.add((record.packId, record.passageRef))) {
      invalid('duplicate passage record ${record.packId}:${record.passageRef}');
    }
    final pack = packs[record.packId];
    if (pack == null) invalid('missing split pack "${record.packId}"');
    int? passage;
    for (var i = 0; i < pack.passageCount; i++) {
      if (pack.refs[i] == record.passageRef) {
        passage = i;
        break;
      }
    }
    if (passage == null) invalid('missing passage ${record.packId}:${record.passageRef}');
    final text = pack.passageText(passage);
    if (record.sampleText != text || record.language != pack.info.language) {
      invalid('split text or language mismatch for "${record.id}"');
    }
    if (record.workId.trim().isEmpty ||
        record.author.trim().isEmpty ||
        record.editionId.trim().isEmpty) {
      invalid('missing work/author/edition identity for "${record.id}"');
    }
    if (real && (pack.info.author == null || pack.info.edition == null)) {
      invalid('real evaluation requires author and edition metadata in "${record.packId}"');
    }
    if ((pack.info.author != null && record.author != pack.info.author) ||
        (pack.info.edition != null && record.editionId != pack.info.edition)) {
      invalid('author or edition metadata mismatch for "${record.id}"');
    }
    final title = pack.info.title.trim().toLowerCase();
    final work = titleToWork.putIfAbsent(title, () => record.workId);
    if (work != record.workId) invalid('inconsistent work identity for "$title"');
    byId[record.id] = record;
    byPack.putIfAbsent(record.packId, () => []).add(record);
  }
  for (final id in required) {
    if ((byPack[id]?.length ?? 0) != packs[id]!.passageCount) {
      invalid('split records must cover every passage in "$id"');
    }
    final records = byPack[id]!;
    if (records.map((r) => r.workId).toSet().length != 1 ||
        records.map((r) => r.split).toSet().length != 1) {
      invalid('whole works must stay in one split: "$id"');
    }
  }

  void checkCase(
    String id,
    Iterable<BenchmarkSplitRecord> expected,
    num expectedValue, {
    double absTolerance = 0.0,
  }) {
    final ids = manifest.caseSplits[id];
    final wanted = expected.map((r) => r.id).toSet();
    if (ids == null ||
        ids.toSet().length != ids.length ||
        ids.length != wanted.length ||
        !ids.toSet().containsAll(wanted) ||
        wanted.isEmpty) {
      invalid('wrong or missing case_splits for "$id"');
    }
    for (final record in expected) {
      if ((real && !heldOut(record)) || (record.excludedReason?.trim().isNotEmpty ?? false)) {
        invalid('case "$id" uses a non-held-out or excluded record');
      }
    }
    final output = manifest.referenceOutputs[id];
    final outExp = output?['expected'];
    final expectedMatches =
        outExp is num &&
        outExp.isFinite &&
        (outExp.toDouble() - expectedValue.toDouble()).abs() <= math.max(absTolerance, 1e-9);
    if (output == null ||
        !expectedMatches ||
        output['tool'] is! String ||
        (output['tool'] as String).trim().isEmpty ||
        output['version'] is! String ||
        (output['version'] as String).trim().isEmpty ||
        output['receipt'] is! String ||
        (output['receipt'] as String).trim().isEmpty) {
      invalid('missing or inconsistent pinned reference output for "$id"');
    }
  }

  for (final q in manifest.queryChecks) {
    if (q.query.isEmpty || q.expectedHits < 0) invalid('invalid query "${q.caseId}"');
    final pack = packs[q.packId]!;
    Query.parse(q.query).checkLayers(pack);
    if (q.expectedSpans.isNotEmpty) {
      final packRefs = {for (var i = 0; i < pack.passageCount; i++) pack.refs[i]};
      for (final sp in q.expectedSpans) {
        if (!packRefs.contains(sp.ref) || sp.end > pack.tokenCount) {
          invalid('expected_spans out of bounds in "${q.caseId}" (${sp.label})');
        }
      }
    }
    checkCase(q.caseId, byPack[q.packId] ?? const [], q.expectedHits);
  }
  for (final c in manifest.reuseCases) {
    if (c.caseId.isEmpty || c.sourceRef.isEmpty || c.targetRef.isEmpty) {
      invalid('v2 reuse cases require an explicit case_id and both passage references');
    }
    final source = byPack[c.sourceId]!.where((r) => r.passageRef == c.sourceRef).toList();
    final target = byPack[c.targetId]!.where((r) => r.passageRef == c.targetRef).toList();
    if (source.length != 1 || target.length != 1) {
      invalid('missing reuse passage for "${c.caseId}"');
    }
    checkCase(c.caseId, [...source, ...target], c.isHardNegative ? 0 : 1);
  }
  for (final s in manifest.statChecks) {
    if (s.caseId.isEmpty || s.kind.isEmpty || s.metric.isEmpty || s.involvedPackIds.isEmpty) {
      invalid('invalid stat check "${s.caseId}"');
    }
    if (s.kind == 'collocation') {
      if (s.query.isEmpty || s.window < 1) {
        invalid('collocation check "${s.caseId}" requires query and window >= 1');
      }
      final q = Query.parse(s.query);
      for (final id in s.involvedPackIds) {
        q.checkLayers(packs[id]!);
      }
    }
    checkCase(
      s.caseId,
      [for (final pid in s.involvedPackIds) ...?byPack[pid]],
      s.expected,
      absTolerance: s.absTolerance,
    );
  }
  for (final u in manifest.udChecks) {
    if (u.caseId.isEmpty ||
        u.treebank.isEmpty ||
        u.predictedPackId.isEmpty ||
        u.goldPackId.isEmpty ||
        !const {'pretokenized', 'raw_text'}.contains(u.alignment)) {
      invalid('invalid UD check "${u.caseId}"');
    }
    checkCase(
      u.caseId,
      [...?byPack[u.predictedPackId], ...?byPack[u.goldPackId]],
      u.expected,
      absTolerance: u.absTolerance,
    );
  }
  final count =
      manifest.queryChecks.length +
      manifest.reuseCases.length +
      manifest.statChecks.length +
      manifest.udChecks.length;
  if (manifest.caseSplits.length != count || manifest.referenceOutputs.length != count) {
    invalid('case_splits and reference_outputs must cover exactly the scored cases');
  }
  final audit = auditBenchmarkSplits(manifest.splitRecords);
  if (real &&
      (!audit.clean ||
          !manifest.splitRecords.any(heldOut) ||
          !manifest.splitRecords.any((r) => !heldOut(r) && r.excludedReason == null))) {
    invalid('held-out split audit failed or development/held-out records are missing');
  }
  return audit;
}

FeatureUnit? _parseStatFeatureUnit(String raw) => switch (raw.trim().toLowerCase()) {
  'word' => FeatureUnit.word,
  'lemma' => FeatureUnit.lemma,
  _ => null,
};

DfmWeighting? _parseStatDfmWeighting(String raw) => switch (raw.trim().toLowerCase()) {
  'raw' => DfmWeighting.raw,
  'per10k' => DfmWeighting.per10k,
  'tfidf' => DfmWeighting.tfidf,
  _ => null,
};

BenchmarkAssertion _evaluateStatCheck(ManifestStatCheck s, Map<String, Pack> packsById) {
  final missing = s.involvedPackIds.where((id) => !packsById.containsKey(id)).toList()..sort();
  if (missing.isNotEmpty) {
    return BenchmarkAssertion(
      caseId: s.caseId,
      category: 'corpus_statistics',
      referenceTool: s.referenceTool,
      metric: s.metric,
      expected: s.expected,
      observed: -1.0,
      absTolerance: s.absTolerance,
      passed: false,
      inputStatus: BenchmarkCaseStatus.invalidInput,
      stratum: s.stratum,
      note: 'Missing required pack(s): ${missing.join(', ')}',
    );
  }

  final featureUnit = _parseStatFeatureUnit(s.unit);
  if (featureUnit == null) {
    return BenchmarkAssertion(
      caseId: s.caseId,
      category: 'corpus_statistics',
      referenceTool: s.referenceTool,
      metric: s.metric,
      expected: s.expected,
      observed: -1.0,
      absTolerance: s.absTolerance,
      passed: false,
      inputStatus: BenchmarkCaseStatus.unsupportedOperation,
      stratum: s.stratum,
      note: 'Unsupported feature unit "${s.unit}"',
    );
  }

  BenchmarkAssertion unsupported(String why) => BenchmarkAssertion(
    caseId: s.caseId,
    category: 'corpus_statistics',
    referenceTool: s.referenceTool,
    metric: s.metric,
    expected: s.expected,
    observed: -1.0,
    absTolerance: s.absTolerance,
    passed: false,
    inputStatus: BenchmarkCaseStatus.unsupportedOperation,
    stratum: s.stratum,
    note: why,
  );

  String joinNote(String detail) => [s.note, detail].where((part) => part.isNotEmpty).join(' — ');

  switch (s.kind.trim().toLowerCase()) {
    case 'frequency':
      final ids = s.packIds.isNotEmpty ? s.packIds : [if (s.packId.isNotEmpty) s.packId];
      if (ids.isEmpty) {
        return BenchmarkAssertion(
          caseId: s.caseId,
          category: 'corpus_statistics',
          referenceTool: s.referenceTool,
          metric: s.metric,
          expected: s.expected,
          observed: -1.0,
          absTolerance: s.absTolerance,
          passed: false,
          inputStatus: BenchmarkCaseStatus.invalidInput,
          stratum: s.stratum,
          note: 'Frequency check requires pack_ids or pack_id',
        );
      }
      final counts = <String, int>{};
      var total = 0;
      for (final id in ids) {
        final pack = packsById[id]!;
        final stream = extractFeatureStream(pack, [
          for (var i = 0; i < pack.tokenCount; i++) i,
        ], featureUnit);
        total += stream.length;
        for (final token in stream) {
          counts[token] = (counts[token] ?? 0) + 1;
        }
      }
      final termCount = counts[s.term] ?? 0;
      final double? observed = switch (s.metric) {
        'total_tokens' => total.toDouble(),
        'term_count' => termCount.toDouble(),
        'relative_per_10k' => total == 0 ? 0.0 : termCount * 10000.0 / total,
        'type_count' => counts.length.toDouble(),
        _ => null,
      };
      if (observed == null) {
        return unsupported('Unsupported frequency metric "${s.metric}"');
      }
      return BenchmarkAssertion.equal(
        s.caseId,
        'corpus_statistics',
        s.referenceTool,
        s.metric,
        s.expected,
        observed,
        absTolerance: s.absTolerance,
        stratum: s.stratum,
        note: joinNote(
          'unit=${s.unit}, term="${s.term}", count=$termCount, N=$total, types=${counts.length}',
        ),
      );

    case 'collocation':
      final ids = s.packIds.isNotEmpty ? s.packIds : [if (s.packId.isNotEmpty) s.packId];
      if (ids.isEmpty || s.query.isEmpty || s.window < 1) {
        return BenchmarkAssertion(
          caseId: s.caseId,
          category: 'collocations',
          referenceTool: s.referenceTool,
          metric: s.metric,
          expected: s.expected,
          observed: -1.0,
          absTolerance: s.absTolerance,
          passed: false,
          inputStatus: BenchmarkCaseStatus.invalidInput,
          stratum: s.stratum,
          note: 'Collocation check requires packs, query, and window >= 1',
        );
      }
      final Query parsed;
      final packs = [for (final id in ids) packsById[id]!];
      try {
        parsed = Query.parse(s.query);
        for (final pack in packs) {
          parsed.checkLayers(pack);
        }
      } on UnsupportedError catch (e) {
        return unsupported('Unsupported collocation query: ${e.message}');
      } on FormatException catch (e) {
        return BenchmarkAssertion(
          caseId: s.caseId,
          category: 'collocations',
          referenceTool: s.referenceTool,
          metric: s.metric,
          expected: s.expected,
          observed: -1.0,
          absTolerance: s.absTolerance,
          passed: false,
          inputStatus: BenchmarkCaseStatus.invalidInput,
          stratum: s.stratum,
          note: 'Invalid collocation query: ${e.message}',
        );
      }
      var nodeFreq = 0;
      for (final pack in packs) {
        for (final hit in parsed.run(pack)) {
          nodeFreq += hit.spans.length;
        }
      }
      final useLemmas = featureUnit == FeatureUnit.lemma;
      final collocs = collocationsFor(
        packs,
        parsed,
        window: s.window,
        lemmas: useLemmas,
        minFreq: 1,
        limit: 1000000,
      );
      final targetLower = s.term.toLowerCase();
      final match = collocs
          .where((c) => c.word == s.term || c.word.toLowerCase() == targetLower)
          .firstOrNull;
      if (s.metric == 'node_freq') {
        return BenchmarkAssertion.equal(
          s.caseId,
          'collocations',
          s.referenceTool,
          s.metric,
          s.expected,
          nodeFreq,
          absTolerance: s.absTolerance,
          stratum: s.stratum,
          note: joinNote('query="${s.query}", window=±${s.window}, node_freq=$nodeFreq'),
        );
      }
      if (match == null) {
        if (s.metric == 'cooccurrence' || s.metric == 'collocate_freq') {
          return BenchmarkAssertion.equal(
            s.caseId,
            'collocations',
            s.referenceTool,
            s.metric,
            s.expected,
            0,
            absTolerance: s.absTolerance,
            stratum: s.stratum,
            note: joinNote('collocate "${s.term}" absent in window ±${s.window} (fx=$nodeFreq)'),
          );
        }
        if (const {'log_dice', 'mi', 'mi3', 't_score', 'log_likelihood'}.contains(s.metric)) {
          return BenchmarkAssertion(
            caseId: s.caseId,
            category: 'collocations',
            referenceTool: s.referenceTool,
            metric: s.metric,
            expected: s.expected,
            observed: 0.0,
            absTolerance: s.absTolerance,
            passed: false,
            stratum: s.stratum,
            note: joinNote('collocate "${s.term}" absent in window ±${s.window} (fx=$nodeFreq)'),
          );
        }
        return unsupported('Unsupported collocation metric "${s.metric}"');
      }
      final double? observed = switch (s.metric) {
        'cooccurrence' => match.cooccurrence.toDouble(),
        'collocate_freq' => match.corpusFreq.toDouble(),
        'log_dice' => match.logDice,
        'mi' => match.mi,
        'mi3' => match.mi3,
        't_score' => match.tScore,
        'log_likelihood' => match.logLikelihood,
        _ => null,
      };
      if (observed == null) {
        return unsupported('Unsupported collocation metric "${s.metric}"');
      }
      return BenchmarkAssertion.equal(
        s.caseId,
        'collocations',
        s.referenceTool,
        s.metric,
        s.expected,
        observed,
        absTolerance: s.absTolerance,
        stratum: s.stratum,
        note: joinNote(
          'collocate="${match.word}", fx=$nodeFreq, fy=${match.corpusFreq}, '
          'fxy=${match.cooccurrence}, logDice=${match.logDice.toStringAsFixed(6)}',
        ),
      );

    case 'keyness':
      if (s.targetPackIds.isEmpty || s.referencePackIds.isEmpty) {
        return BenchmarkAssertion(
          caseId: s.caseId,
          category: 'keyness',
          referenceTool: s.referenceTool,
          metric: s.metric,
          expected: s.expected,
          observed: -1.0,
          absTolerance: s.absTolerance,
          passed: false,
          inputStatus: BenchmarkCaseStatus.invalidInput,
          stratum: s.stratum,
          note: 'Keyness check requires target_pack_ids and reference_pack_ids',
        );
      }
      final targetPacks = [for (final id in s.targetPackIds) packsById[id]!];
      final refPacks = [for (final id in s.referencePackIds) packsById[id]!];
      final keyness = corpusKeyness(
        Subcorpus.ofPacks('target', targetPacks),
        Subcorpus.ofPacks('reference', refPacks),
        unit: featureUnit,
        minTargetCount: 1,
        minTotalCount: 1,
        includeNegative: true,
        limit: 1000000,
      );
      if (s.metric == 'target_tokens' ||
          s.metric == 'reference_tokens' ||
          s.metric == 'row_count') {
        final observed = switch (s.metric) {
          'target_tokens' => keyness.targetTokens,
          'reference_tokens' => keyness.referenceTokens,
          _ => keyness.items.length,
        };
        return BenchmarkAssertion.equal(
          s.caseId,
          'keyness',
          s.referenceTool,
          s.metric,
          s.expected,
          observed,
          absTolerance: s.absTolerance,
          stratum: s.stratum,
          note: joinNote(
            'target_tokens=${keyness.targetTokens}, reference_tokens=${keyness.referenceTokens}, '
            'rows=${keyness.items.length}',
          ),
        );
      }
      final row = keyness.items.where((k) => k.term == s.term).firstOrNull;
      if (row == null) {
        if (const {
          'target_count',
          'reference_count',
          'signed_g2',
          'log_ratio',
          'pct_diff',
          'bic',
        }.contains(s.metric)) {
          return BenchmarkAssertion(
            caseId: s.caseId,
            category: 'keyness',
            referenceTool: s.referenceTool,
            metric: s.metric,
            expected: s.expected,
            observed: 0.0,
            absTolerance: s.absTolerance,
            passed: false,
            stratum: s.stratum,
            note: joinNote(
              'Term "${s.term}" absent from keyness result (${keyness.items.length} rows)',
            ),
          );
        }
        return unsupported('Unsupported keyness metric "${s.metric}"');
      }
      final double? observed = switch (s.metric) {
        'target_count' => row.targetCount.toDouble(),
        'reference_count' => row.referenceCount.toDouble(),
        'signed_g2' => row.logLikelihood,
        'log_ratio' => row.logRatio,
        'pct_diff' => row.percentDiff,
        'bic' => row.bic,
        _ => null,
      };
      if (observed == null) {
        return unsupported('Unsupported keyness metric "${s.metric}"');
      }
      return BenchmarkAssertion.equal(
        s.caseId,
        'keyness',
        s.referenceTool,
        s.metric,
        s.expected,
        observed,
        absTolerance: s.absTolerance,
        stratum: s.stratum,
        note: joinNote(
          'term="${row.term}", target=${row.targetCount}/${keyness.targetTokens}, '
          'reference=${row.referenceCount}/${keyness.referenceTokens}, '
          'signed_g2=${row.logLikelihood.toStringAsFixed(8)}, '
          'log_ratio=${row.logRatio.toStringAsFixed(8)} (expected=${s.expected.toStringAsFixed(8)})',
        ),
      );

    case 'dfm_cell':
      final ids = s.packIds.isNotEmpty ? s.packIds : [if (s.packId.isNotEmpty) s.packId];
      if (ids.isEmpty) {
        return BenchmarkAssertion(
          caseId: s.caseId,
          category: 'dfm',
          referenceTool: s.referenceTool,
          metric: s.metric,
          expected: s.expected,
          observed: -1.0,
          absTolerance: s.absTolerance,
          passed: false,
          inputStatus: BenchmarkCaseStatus.invalidInput,
          stratum: s.stratum,
          note: 'DFM check requires pack_ids or pack_id',
        );
      }
      final dfmWeighting = _parseStatDfmWeighting(s.weighting);
      if (dfmWeighting == null) {
        return unsupported('Unsupported DFM weighting "${s.weighting}"');
      }
      final packs = [for (final id in ids) packsById[id]!];
      final dfm = buildDocumentFeatureMatrix(
        packs,
        unit: featureUnit,
        weighting: dfmWeighting,
        minFreq: 1,
        minDocs: 1,
        maxFeatures: 1000000,
      );
      final targetDocId = s.packId.isNotEmpty ? s.packId : ids.first;
      final docIndex = dfm.documents.indexWhere((d) => d.packId == targetDocId);
      if (docIndex < 0) {
        return BenchmarkAssertion(
          caseId: s.caseId,
          category: 'dfm',
          referenceTool: s.referenceTool,
          metric: s.metric,
          expected: s.expected,
          observed: -1.0,
          absTolerance: s.absTolerance,
          passed: false,
          inputStatus: BenchmarkCaseStatus.invalidInput,
          stratum: s.stratum,
          note: 'Target document "$targetDocId" not in DFM pack_ids',
        );
      }
      final featIndex = dfm.features.indexOf(s.term);
      final cellVal = featIndex >= 0 ? dfm.valueAt(docIndex, featIndex) : 0.0;
      final double? observed = switch (s.metric) {
        'cell_value' => cellVal,
        'doc_tokens' => dfm.documents[docIndex].tokens.toDouble(),
        'feature_count' => dfm.features.length.toDouble(),
        'non_zero' => dfm.nonZeroCount.toDouble(),
        _ => null,
      };
      if (observed == null) {
        return unsupported('Unsupported DFM metric "${s.metric}"');
      }
      return BenchmarkAssertion.equal(
        s.caseId,
        'dfm',
        s.referenceTool,
        s.metric,
        s.expected,
        observed,
        absTolerance: s.absTolerance,
        stratum: s.stratum,
        note: joinNote(
          'doc="$targetDocId", term="${s.term}", weighting=${s.weighting}, '
          'value=${observed.toStringAsFixed(6)}',
        ),
      );

    default:
      return unsupported('Unsupported stat_check kind "${s.kind}"');
  }
}

/// Evaluates all [StudyBenchmarkManifest.udChecks] against installed [packsById],
/// deduplicating per-treebank [evaluateUdPacks] runs and returning both per-treebank
/// summaries and expected-vs-observed parity assertions (`STUDY-12`).
({List<UdTreebankSummary> treebanks, List<BenchmarkAssertion> assertions}) evaluateUdManifest(
  StudyBenchmarkManifest manifest,
  Map<String, Pack> packsById, {
  int maxMismatches = 30,
  bool validateV2 = false,
}) {
  final real = manifest.evidenceKind == BenchmarkEvidenceKind.realEvaluation;
  if (real && manifest.schemaVersion != 2) {
    throw const FormatException(
      'Independent evaluation is not yet supported: provenance and split verification are required.',
    );
  }
  // An empirical result may not bypass provenance checks through the standalone
  // UD evaluator, even if a caller opts out of validation for synthetic fixtures.
  if (manifest.schemaVersion == 2 && (validateV2 || real)) {
    _validateManifestV2(manifest, packsById);
  }
  final cache = <(String, String, String), UdTreebankSummary?>{};
  final errors = <(String, String, String), String>{};
  final treebanks = <UdTreebankSummary>[];
  final assertions = <BenchmarkAssertion>[];

  for (final u in manifest.udChecks) {
    final key = (u.predictedPackId, u.goldPackId, u.alignment);
    if (!const {'pretokenized', 'raw_text'}.contains(u.alignment)) {
      assertions.add(
        BenchmarkAssertion(
          caseId: u.caseId,
          category: 'ud_eval',
          referenceTool: u.referenceTool,
          metric: u.metric,
          expected: u.expected,
          observed: -1.0,
          absTolerance: u.absTolerance,
          passed: false,
          inputStatus: BenchmarkCaseStatus.unsupportedOperation,
          stratum: u.stratum.isNotEmpty ? u.stratum : u.language,
          note: 'Unsupported UD alignment mode "${u.alignment}"',
        ),
      );
      continue;
    }
    if (!cache.containsKey(key)) {
      final pred = packsById[u.predictedPackId];
      final gold = packsById[u.goldPackId];
      if (pred == null || gold == null) {
        cache[key] = null;
        errors[key] =
            'Missing required pack(s): '
            '${[if (pred == null) u.predictedPackId, if (gold == null) u.goldPackId].join(', ')}';
      } else {
        try {
          final report = evaluateUdPacks(
            pred,
            gold,
            maxMismatches: maxMismatches,
            rawText: u.alignment == 'raw_text',
          );
          final summary = UdTreebankSummary(
            treebank: u.treebank,
            language: u.language,
            predictedPackId: u.predictedPackId,
            goldPackId: u.goldPackId,
            alignment: u.alignment,
            report: report,
          );
          cache[key] = summary;
          treebanks.add(summary);
        } on FormatException catch (e) {
          cache[key] = null;
          errors[key] = 'Invalid UD evaluation input: ${e.message}';
        }
      }
    }

    final summary = cache[key];
    final stratum = u.stratum.isNotEmpty ? u.stratum : '${u.language}:${u.treebank}';
    if (summary == null) {
      assertions.add(
        BenchmarkAssertion(
          caseId: u.caseId,
          category: 'ud_eval',
          referenceTool: u.referenceTool,
          metric: u.metric,
          expected: u.expected,
          observed: -1.0,
          absTolerance: u.absTolerance,
          passed: false,
          inputStatus: BenchmarkCaseStatus.invalidInput,
          stratum: stratum,
          note: errors[key] ?? 'Unable to evaluate UD pair',
        ),
      );
      continue;
    }

    final r = summary.report;
    final tokDen = r.goldTokens + r.predictedTokens;
    final sentDen = r.goldSentences + r.predictedSentences;
    final ({double? value, bool supported, String detail}) extracted = switch (u.metric) {
      'token_alignment_f1' => (
        value: tokDen == 0 ? null : (2.0 * r.evaluatedTokens / tokDen),
        supported: true,
        detail: '${r.evaluatedTokens}/${r.goldTokens} gold, ${r.predictedTokens} pred tokens',
      ),
      'sentence_alignment_f1' => (
        value: sentDen == 0 ? null : (2.0 * r.alignedSentences / sentDen),
        supported: true,
        detail: '${r.alignedSentences}/${r.goldSentences} gold, ${r.predictedSentences} pred sents',
      ),
      'upos' => (
        value: r.uposScored == 0 ? null : r.uposAccuracy,
        supported: true,
        detail: 'scored=${r.uposScored}',
      ),
      'lemma' => (
        value: r.lemmaScored == 0 ? null : r.lemmaAccuracy,
        supported: true,
        detail: 'scored=${r.lemmaScored}',
      ),
      'feats' => (
        value: r.featsScored == 0 ? null : r.featsAccuracy,
        supported: true,
        detail: 'scored=${r.featsScored}',
      ),
      'morph_f1' => (
        value: r.morphF1,
        supported: true,
        detail:
            '${r.morphCorrectFeatures} correct / ${r.morphGoldFeatures} gold / '
            '${r.morphPredictedFeatures} pred features',
      ),
      'uas' => (
        value: r.syntaxScored == 0 ? null : r.uas,
        supported: true,
        detail: 'scored=${r.syntaxScored}',
      ),
      'las' => (
        value: r.lasScored == 0 ? null : r.las,
        supported: true,
        detail: 'scored=${r.lasScored}',
      ),
      'evaluated_tokens' => (
        value: r.evaluatedTokens.toDouble(),
        supported: true,
        detail: 'gold=${r.goldTokens}, pred=${r.predictedTokens}',
      ),
      'gold_tokens' => (
        value: r.goldTokens.toDouble(),
        supported: true,
        detail: 'aligned=${r.evaluatedTokens}',
      ),
      'morph_gold_features' => (
        value: r.morphGoldFeatures.toDouble(),
        supported: true,
        detail: 'correct=${r.morphCorrectFeatures}',
      ),
      'morph_predicted_features' => (
        value: r.morphPredictedFeatures.toDouble(),
        supported: true,
        detail: 'correct=${r.morphCorrectFeatures}',
      ),
      'morph_correct_features' => (
        value: r.morphCorrectFeatures.toDouble(),
        supported: true,
        detail: 'gold=${r.morphGoldFeatures}, pred=${r.morphPredictedFeatures}',
      ),
      _ => (value: null, supported: false, detail: 'Unsupported UD metric "${u.metric}"'),
    };

    if (!extracted.supported) {
      assertions.add(
        BenchmarkAssertion(
          caseId: u.caseId,
          category: 'ud_eval',
          referenceTool: u.referenceTool,
          metric: u.metric,
          expected: u.expected,
          observed: -1.0,
          absTolerance: u.absTolerance,
          passed: false,
          inputStatus: BenchmarkCaseStatus.unsupportedOperation,
          stratum: stratum,
          note: extracted.detail,
        ),
      );
      continue;
    }
    if (extracted.value == null) {
      assertions.add(
        BenchmarkAssertion(
          caseId: u.caseId,
          category: 'ud_eval',
          referenceTool: u.referenceTool,
          metric: u.metric,
          expected: u.expected,
          observed: -1.0,
          absTolerance: u.absTolerance,
          passed: false,
          inputStatus: BenchmarkCaseStatus.invalidInput,
          stratum: stratum,
          note: 'Metric "${u.metric}" unavailable on ${u.treebank} (${extracted.detail})',
        ),
      );
      continue;
    }
    assertions.add(
      BenchmarkAssertion.equal(
        u.caseId,
        'ud_eval',
        u.referenceTool,
        u.metric,
        u.expected,
        extracted.value!,
        absTolerance: u.absTolerance,
        stratum: stratum,
        note: [
          u.note,
          '${u.treebank} (${u.language}, ${u.alignment}): ${extracted.detail}',
        ].where((p) => p.isNotEmpty).join(' — '),
      ),
    );
  }

  return (treebanks: treebanks, assertions: assertions);
}

// Quote the supplied path for a POSIX shell.
String _quoteManifestPath(String path) =>
    RegExp(r'^[a-zA-Z0-9_./-]+$').hasMatch(path) ? path : "'${path.replaceAll("'", "'\"'\"'")}'";

/// Executes a custom [manifest] against [packsById] using the same shared
/// evaluator as the built-in suite (`STUDY-01` / `STUDY-12`).
StudyBenchmarkReport runManifestStudyBenchmark(
  StudyBenchmarkManifest manifest,
  Map<String, Pack> packsById, {
  BenchmarkEnvironment environment = const BenchmarkEnvironment(),
  String? manifestPath,
}) {
  if (manifest.schemaVersion == 1 &&
      manifest.evidenceKind == BenchmarkEvidenceKind.realEvaluation) {
    throw const FormatException(
      'Independent evaluation is not yet supported: provenance and split verification are required.',
    );
  }
  if (manifest.queryChecks.isEmpty &&
      manifest.reuseCases.isEmpty &&
      manifest.statChecks.isEmpty &&
      manifest.udChecks.isEmpty) {
    throw const FormatException('Benchmark manifest must contain at least one scored case');
  }
  final caseIds = <String>[
    for (final q in manifest.queryChecks) q.caseId,
    for (final (i, c) in manifest.reuseCases.indexed)
      c.caseId.isEmpty ? 'manifest_reuse_${i + 1}' : c.caseId,
    for (final s in manifest.statChecks) s.caseId,
    for (final u in manifest.udChecks) u.caseId,
    if (manifest.splitRecords.isNotEmpty) 'manifest_split_hygiene',
  ];
  if (caseIds.any((id) => id.isEmpty) || caseIds.toSet().length != caseIds.length) {
    throw const FormatException('Benchmark case IDs must be nonempty and unique');
  }
  final verifiedAudit = manifest.schemaVersion == 2
      ? _validateManifestV2(manifest, packsById)
      : null;
  final assertions = <BenchmarkAssertion>[];
  final missingPacks = manifest.requiredPackIds.where((id) => !packsById.containsKey(id)).toList();

  for (final q in manifest.queryChecks) {
    final pack = packsById[q.packId];
    if (pack == null) {
      assertions.add(
        BenchmarkAssertion(
          caseId: q.caseId,
          category: 'corpus_query',
          referenceTool: q.referenceTool,
          metric: 'hit_count',
          expected: q.expectedHits.toDouble(),
          observed: -1.0,
          passed: false,
          inputStatus: BenchmarkCaseStatus.invalidInput,
          stratum: q.stratum,
          note: 'Missing required pack "${q.packId}"',
        ),
      );
      continue;
    }
    final List<Hit> hits;
    try {
      final query = Query.parse(q.query);
      query.checkLayers(pack);
      hits = query.run(pack);
    } on UnsupportedError catch (e) {
      assertions.add(
        BenchmarkAssertion(
          caseId: q.caseId,
          category: 'corpus_query',
          referenceTool: q.referenceTool,
          metric: 'hit_count',
          expected: q.expectedHits.toDouble(),
          observed: -1,
          passed: false,
          inputStatus: BenchmarkCaseStatus.unsupportedOperation,
          stratum: q.stratum,
          note: 'Unsupported query operation: ${e.message}',
        ),
      );
      continue;
    } on FormatException catch (e) {
      assertions.add(
        BenchmarkAssertion(
          caseId: q.caseId,
          category: 'corpus_query',
          referenceTool: q.referenceTool,
          metric: 'hit_count',
          expected: q.expectedHits.toDouble(),
          observed: -1,
          passed: false,
          inputStatus: BenchmarkCaseStatus.invalidInput,
          stratum: q.stratum,
          note: 'Invalid query input: ${e.message}',
        ),
      );
      continue;
    }
    final observedSpans = [
      for (final h in hits)
        for (final span in h.spans)
          ManifestQuerySpan(ref: pack.refs[h.passage], start: span.start, end: span.end),
    ];
    final locations = [for (final s in observedSpans) '${q.packId}:${s.label}'];
    assertions.add(
      BenchmarkAssertion.equal(
        q.caseId,
        'corpus_query',
        q.referenceTool,
        'hit_count',
        q.expectedHits,
        observedSpans.length,
        absTolerance: 0,
        stratum: q.stratum,
        note: [
          q.note,
          'Passages: ${locations.isEmpty ? 'none' : locations.join('; ')}',
        ].where((text) => text.isNotEmpty).join(' — '),
      ),
    );
    if (q.expectedSpans.isNotEmpty) {
      final remaining = List<ManifestQuerySpan>.from(observedSpans);
      var matchedSpans = 0;
      final missingExpected = <ManifestQuerySpan>[];
      for (final exp in q.expectedSpans) {
        final idx = remaining.indexOf(exp);
        if (idx >= 0) {
          remaining.removeAt(idx);
          matchedSpans++;
        } else {
          missingExpected.add(exp);
        }
      }
      final exact =
          missingExpected.isEmpty &&
          remaining.isEmpty &&
          observedSpans.length == q.expectedSpans.length;
      final expectedStr = q.expectedSpans.map((s) => s.label).join('; ');
      final observedStr = observedSpans.isEmpty
          ? 'none'
          : observedSpans.map((s) => s.label).join('; ');
      final mismatchDetail = exact
          ? 'Exact spans verified: $observedStr'
          : 'Span mismatch: expected=[$expectedStr] vs observed=[$observedStr]'
                '${missingExpected.isEmpty ? '' : '; missing=[${missingExpected.map((s) => s.label).join('; ')}]'}'
                '${remaining.isEmpty ? '' : '; unexpected=[${remaining.map((s) => s.label).join('; ')}]'}';
      assertions.add(
        BenchmarkAssertion(
          caseId: '${q.caseId}:spans',
          category: 'corpus_query',
          referenceTool: q.referenceTool,
          metric: 'span_matches',
          expected: q.expectedSpans.length.toDouble(),
          observed: matchedSpans.toDouble(),
          absTolerance: 0,
          passed: exact,
          stratum: q.stratum,
          note: [q.note, mismatchDetail].where((t) => t.isNotEmpty).join(' — '),
        ),
      );
    }
  }

  for (final s in manifest.statChecks) {
    assertions.add(_evaluateStatCheck(s, packsById));
  }

  final udResult = manifest.udChecks.isEmpty
      ? (treebanks: const <UdTreebankSummary>[], assertions: const <BenchmarkAssertion>[])
      : evaluateUdManifest(manifest, packsById);
  assertions.addAll(udResult.assertions);

  StratifiedReuseReport? reuseReport;
  if (manifest.reuseCases.isNotEmpty) {
    final involvedIds = {
      for (final c in manifest.reuseCases) ...[c.sourceId, c.targetId],
    }.toList()..sort();
    final inputsComplete = involvedIds.every(packsById.containsKey);
    final matches = inputsComplete
        ? ReuseIndex.build([
            for (final id in involvedIds) packsById[id]!,
          ], recipe: const ReuseRecipe(mode: ReuseMode.hybrid, minAlignedTokens: 3)).scanAll()
        : <ReuseMatch>[];
    bool hasPassage(Pack pack, String ref) {
      for (var i = 0; i < pack.passageCount; i++) {
        if (pack.refs[i] == ref) return true;
      }
      return false;
    }

    var allCasesValid = inputsComplete;
    for (final (i, c) in manifest.reuseCases.indexed) {
      final source = packsById[c.sourceId];
      final target = packsById[c.targetId];
      final valid =
          inputsComplete &&
          source != null &&
          target != null &&
          hasPassage(source, c.sourceRef) &&
          hasPassage(target, c.targetRef);
      allCasesValid = allCasesValid && valid;
      final matched = matches.any((m) => _matchStratified(m, c, directed: false).matched);
      assertions.add(
        BenchmarkAssertion.equal(
          c.caseId.isEmpty ? 'manifest_reuse_${i + 1}' : c.caseId,
          'text_reuse',
          'Manifest passage judgment',
          'pair_present',
          c.isHardNegative ? 0 : 1,
          valid ? (matched ? 1 : 0) : -1,
          inputStatus: valid ? null : BenchmarkCaseStatus.invalidInput,
          absTolerance: 0,
          stratum: c.stratum,
          note:
              '${c.sourceId}:${c.sourceRef} ↔ ${c.targetId}:${c.targetRef}'
              '${valid ? '' : ' — missing reuse pack or passage'}',
        ),
      );
    }
    if (allCasesValid) {
      reuseReport = evaluateStratifiedReuse(matches, manifest.reuseCases);
    }
  }

  final splitAudit =
      verifiedAudit ??
      (manifest.splitRecords.isEmpty ? null : auditBenchmarkSplits(manifest.splitRecords));
  if (splitAudit != null) {
    assertions.add(
      BenchmarkAssertion.equal(
        'manifest_split_hygiene',
        'split_hygiene',
        'STUDY-01 Split Gate',
        'leakage_count',
        0,
        splitAudit.leakages.length,
        absTolerance: 0,
      ),
    );
  }

  final corpusRevs = {for (final e in packsById.entries) e.key: sha256Hex(e.value.bytes)};

  return StudyBenchmarkReport(
    provenance: BenchmarkProvenance(
      suiteId: manifest.suiteId,
      version: manifest.version,
      evidenceKind: manifest.evidenceKind,
      corpusRevisions: corpusRevs,
      modelRevisions: {'engine': 'crispfolio-pure-dart', ...manifest.modelDigests},
      licences: manifest.licences,
      preprocessing: manifest.schemaVersion == 2
          ? manifest.preprocessing
          : const ['fold(pack.language)', 'UD token alignment'],
      seed: manifest.seed,
      thresholds: const {'reuse_min_tokens': 3, 'near_duplicate_jaccard': 0.70},
      exclusions: [
        ...manifest.exclusions,
        for (final m in missingPacks.toSet()) 'missing pack: $m',
      ],
      denominators: {
        'packs': packsById.length,
        'query_checks': manifest.queryChecks.length,
        'stat_checks': manifest.statChecks.length,
        'ud_checks': manifest.udChecks.length,
        'reuse_cases': manifest.reuseCases.length,
        'split_records': manifest.splitRecords.length,
      },
    ),
    environment: environment,
    assertions: assertions,
    udReport: udResult.treebanks.length == 1 ? udResult.treebanks.single.report : null,
    udTreebanks: udResult.treebanks,
    reuseReport: reuseReport,
    splitAudit: splitAudit,
    timings: const [],
    manifestSchemaVersion: manifest.schemaVersion,
    caseSplits: manifest.caseSplits,
    referenceOutputs: manifest.referenceOutputs,
    reproducibleCommand:
        'folio study-benchmark --manifest=@'
        '${_quoteManifestPath(manifestPath ?? 'manifest.json')} --format=verify',
  );
}

// ---------------------------------------------------------------------------
// Built-in Rights-Cleared Synthetic Regression & Parity Suite (`STUDY-01`)
// ---------------------------------------------------------------------------

Pack _benchPack({
  required String id,
  required String title,
  required String language,
  required List<({String ref, List<({String w, String after, Map<String, String> layers})> toks})>
  passages,
  List<Annotation> annotations = const [],
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'CrispFolio STUDY-01 Synthetic Regression Fixture (CC0-1.0)',
      source: 'builtin:study-01-v1',
    ),
  );
  for (final p in passages) {
    b.passage(p.ref);
    for (final t in p.toks) {
      b.token(t.w, after: t.after, layers: t.layers);
    }
  }
  b.annotations.addAll(annotations);
  return Pack.open(b.build());
}

double _percentile(List<double> sorted, double p) {
  if (sorted.isEmpty) return 0.0;
  final idx = ((sorted.length - 1) * p).round().clamp(0, sorted.length - 1);
  return sorted[idx];
}

BenchmarkTimingEntry _measureScale(List<Pack> basePacks, int multiplier, String label) {
  final scaled = <Pack>[];
  for (var m = 0; m < multiplier; m++) {
    for (final p in basePacks) {
      if (m == 0) {
        scaled.add(p);
      } else {
        final b = PackBuilder.from(
          p,
          info: PackInfo(
            id: '${p.info.id}_x$m',
            title: '${p.info.title} #$m',
            language: p.info.language,
            licence: p.info.licence,
            attribution: p.info.attribution,
            source: p.info.source,
          ),
        );
        scaled.add(Pack.open(b.build()));
      }
    }
  }

  final swColdIdx = Stopwatch()..start();
  final coldBuild = CorpusSidecarIndex.update(scaled);
  swColdIdx.stop();
  final coldIndexMs = swColdIdx.elapsedMicroseconds / 1000.0;
  final bytes = coldBuild.index.toBytes();

  final swWarmIdx = Stopwatch()..start();
  final warmBuild = CorpusSidecarIndex.update(scaled, existing: coldBuild.index);
  swWarmIdx.stop();
  final warmIndexMs = swWarmIdx.elapsedMicroseconds / 1000.0;

  final swColdQ = Stopwatch()..start();
  final firstHits = warmBuild.index.parseAndQuery('pos=VERB & feat.Tense=Past');
  swColdQ.stop();
  final coldQueryMs = swColdQ.elapsedMicroseconds / 1000.0;

  final warmSamples = <double>[];
  for (var i = 0; i < 9; i++) {
    final sw = Stopwatch()..start();
    warmBuild.index.parseAndQuery('pos=VERB & feat.Tense=Past');
    sw.stop();
    warmSamples.add(sw.elapsedMicroseconds / 1000.0);
  }
  warmSamples.sort();

  final totalTok = scaled.fold<int>(0, (s, p) => s + p.tokenCount);
  final tps = coldIndexMs > 0 ? totalTok / (coldIndexMs / 1000.0) : totalTok.toDouble();

  // Touch firstHits to prevent dead-code elimination.
  final ttfr = firstHits.isEmpty ? coldQueryMs : coldQueryMs;

  return BenchmarkTimingEntry(
    scaleLabel: label,
    packCount: scaled.length,
    tokenCount: totalTok,
    coldIndexMs: coldIndexMs,
    warmIndexMs: warmIndexMs,
    coldQueryMs: coldQueryMs,
    warmQueryP50Ms: _percentile(warmSamples, 0.50),
    warmQueryP95Ms: _percentile(warmSamples, 0.95),
    timeToFirstResultMs: ttfr,
    tokensPerSecond: tps,
    indexBytes: bytes.length,
  );
}

/// Runs the built-in, rights-cleared, deterministic `STUDY-01` reproducible
/// benchmark suite verifying:
/// 1. CQP, sentence boundaries, agreement, dependency edges, missing layers & zero counts (`CQP`/`AntConc`).
/// 2. Collocation windows, dispersion-aware keyness & sparse DFM (`Sketch Engine`/`quanteda`).
/// 3. CoNLL-2018 UD evaluation (`UPOS`, `Lemma`, `UFeats`, `UAS`, `LAS`).
/// 4. Stratified reuse Recall@K, token-span IoU & hard-negative FP rates (`Passim`/`Tesserae`).
/// 5. Indexed `AnnSidecarIndex` (HNSW) vs. exact brute-force cosine parity.
/// 6. Split-hygiene work/author/edition/near-duplicate leakage detection.
/// 7. Cold vs. warm indexing/query timing receipts at `1x` and `4x` corpus scale.
StudyBenchmarkReport runBuiltinStudyBenchmark({
  BenchmarkEnvironment environment = const BenchmarkEnvironment(),
  bool includeTimings = true,
  int seed = 42,
}) {
  final assertions = <BenchmarkAssertion>[];

  // --- Fixture 1: Annotated Latin pack with agreement, UD deps, and TEI <quote> ---
  final latAnnotated = _benchPack(
    id: 'bench.lat.src',
    title: 'Benchmark Latin Source (Synthetic CC0)',
    language: 'la',
    passages: [
      (
        ref: '1.1',
        toks: [
          (
            w: 'In',
            after: ' ',
            layers: {'lemma': 'in', 'pos': 'ADP', 'head': '2', 'relation': 'case'},
          ),
          (
            w: 'principio',
            after: ' ',
            layers: {
              'lemma': 'principium',
              'pos': 'NOUN',
              'morph': 'Case=Abl|Number=Sing',
              'head': '3',
              'relation': 'obl',
            },
          ),
          (
            w: 'creavit',
            after: ' ',
            layers: {
              'lemma': 'creo',
              'pos': 'VERB',
              'morph': 'Tense=Past|Voice=Act',
              'head': '0',
              'relation': 'root',
            },
          ),
          (
            w: 'magnus',
            after: ' ',
            layers: {
              'lemma': 'magnus',
              'pos': 'ADJ',
              'morph': 'Case=Nom|Number=Sing',
              'head': '5',
              'relation': 'amod',
            },
          ),
          (
            w: 'Deus',
            after: ' ',
            layers: {
              'lemma': 'deus',
              'pos': 'NOUN',
              'morph': 'Case=Nom|Number=Sing',
              'head': '3',
              'relation': 'nsubj',
            },
          ),
          (
            w: 'caelum',
            after: '. ',
            layers: {
              'lemma': 'caelum',
              'pos': 'NOUN',
              'morph': 'Case=Acc|Number=Sing',
              'head': '3',
              'relation': 'obj',
            },
          ),
          // Second sentence: Case mismatch (Abl vs Acc) should NOT match a.Case == b.Case,
          // and sentence boundary prevents cross-sentence match.
          (
            w: 'Bono',
            after: ' ',
            layers: {
              'lemma': 'bonus',
              'pos': 'ADJ',
              'morph': 'Case=Abl|Number=Sing',
              'head': '8',
              'relation': 'amod',
            },
          ),
          (
            w: 'verbum',
            after: ' ',
            layers: {
              'lemma': 'verbum',
              'pos': 'NOUN',
              'morph': 'Case=Acc|Number=Sing',
              'head': '9',
              'relation': 'obj',
            },
          ),
          (
            w: 'dixit',
            after: '.',
            layers: {
              'lemma': 'dico',
              'pos': 'VERB',
              'morph': 'Tense=Past|Voice=Act',
              'head': '0',
              'relation': 'root',
            },
          ),
        ],
      ),
      (
        ref: '1.2',
        toks: [
          (
            w: 'Lux',
            after: ' ',
            layers: {
              'lemma': 'lux',
              'pos': 'NOUN',
              'morph': 'Case=Nom|Number=Sing',
              'head': '2',
              'relation': 'nsubj',
            },
          ),
          (
            w: 'fulget',
            after: ' ',
            layers: {
              'lemma': 'fulgeo',
              'pos': 'VERB',
              'morph': 'Tense=Pres|Voice=Act',
              'head': '0',
              'relation': 'root',
            },
          ),
          (
            w: 'in',
            after: ' ',
            layers: {'lemma': 'in', 'pos': 'ADP', 'head': '4', 'relation': 'case'},
          ),
          (
            w: 'tenebris',
            after: ' ',
            layers: {
              'lemma': 'tenebrae',
              'pos': 'NOUN',
              'morph': 'Case=Abl|Number=Plur',
              'head': '2',
              'relation': 'obl',
            },
          ),
          (
            w: 'semper',
            after: ' ',
            layers: {'lemma': 'semper', 'pos': 'ADV', 'head': '2', 'relation': 'advmod'},
          ),
          (
            w: 'et',
            after: ' ',
            layers: {'lemma': 'et', 'pos': 'CCONJ', 'head': '7', 'relation': 'cc'},
          ),
          (
            w: 'sapientia',
            after: ' ',
            layers: {
              'lemma': 'sapientia',
              'pos': 'NOUN',
              'morph': 'Case=Nom|Number=Sing',
              'head': '8',
              'relation': 'nsubj',
            },
          ),
          (
            w: 'manet',
            after: '.',
            layers: {
              'lemma': 'maneo',
              'pos': 'VERB',
              'morph': 'Tense=Pres|Voice=Act',
              'head': '0',
              'relation': 'root',
            },
          ),
        ],
      ),
    ],
    annotations: [
      Annotation(teiStructureType, 0, 6, {'tag': 'quote'}),
    ],
  );

  // --- Fixture 2: Plain (unannotated / missing-layer) Latin pack ---
  final latPlain = _benchPack(
    id: 'bench.lat.plain',
    title: 'Benchmark Latin Plain Reference (No Lemma/POS)',
    language: 'la',
    passages: [
      (
        ref: '2.1',
        toks: [
          for (final w in [
            'Rex',
            'senatus',
            'populus',
            'legem',
            'scripsit',
            'in',
            'urbe',
            'antiqua',
          ])
            (w: w, after: ' ', layers: const <String, String>{}),
        ],
      ),
    ],
  );

  // --- Fixture 3: Target Latin pack (verbatim reuse + boilerplate hard negative) ---
  final latTarget = _benchPack(
    id: 'bench.lat.tgt',
    title: 'Benchmark Latin Target (Verbatim + Hard Negative)',
    language: 'la',
    passages: [
      (
        ref: '3.1',
        toks: [
          // Verbatim reuse of 1.1: "In principio creavit magnus Deus caelum" (tokens 1..7)
          for (final w in [
            'Et',
            'in',
            'principio',
            'creavit',
            'magnus',
            'Deus',
            'caelum',
            'quoque',
          ])
            (w: w, after: ' ', layers: {'lemma': w.toLowerCase(), 'pos': 'NOUN'}),
        ],
      ),
      (
        ref: '3.2',
        toks: [
          // Boilerplate / topical hard negative (shares only generic function words "in", "et")
          for (final w in [
            'Hic',
            'est',
            'liber',
            'in',
            'quo',
            'et',
            'alia',
            'multa',
            'capitula',
            'de',
            'natura',
            'tractantur',
          ])
            (w: w, after: ' ', layers: {'lemma': w.toLowerCase(), 'pos': 'NOUN'}),
        ],
      ),
    ],
  );

  // --- Fixture 4: Provisional-OCR target Latin pack (u/v OCR noise) ---
  final latOcrTarget = _benchPack(
    id: 'bench.lat.ocr',
    title: 'Benchmark Latin OCR Target (u/v Noise)',
    language: 'la',
    passages: [
      (
        ref: '4.1',
        toks: [
          // OCR-noisy copy of 1.2: "Lvx fvlget in tenebris semper et sapientia manet" (tokens 0..8)
          for (final w in ['Lvx', 'fvlget', 'in', 'tenebris', 'semper', 'et', 'sapientia', 'manet'])
            (w: w, after: ' ', layers: {'lemma': w.toLowerCase(), 'pos': 'NOUN'}),
        ],
      ),
    ],
  );

  // -------------------------------------------------------------------------
  // 1. CQP, Sentence Boundaries, Agreement, Missing Layers & Concordance Parity
  // -------------------------------------------------------------------------
  final agreeHits = Query.parse(
    'a:[pos="ADJ"] b:[pos="NOUN"] :: a.Case == b.Case within s',
  ).run(latAnnotated);
  final agreeCount = agreeHits.fold<int>(0, (s, h) => s + h.spans.length);
  assertions.add(
    BenchmarkAssertion.equal(
      'cqp_case_agreement',
      'corpus_query',
      'CQP',
      'agreement_within_s_hits',
      1,
      agreeCount,
      absTolerance: 0,
      stratum: 'la',
      note: 'magnus(Nom)+Deus(Nom) matches; Bono(Abl)+verbum(Acc) rejected',
    ),
  );

  final zeroHits = Query.parse('in:quote lemma:sapientia').run(latAnnotated);
  assertions.add(
    BenchmarkAssertion.equal(
      'cqp_zero_count_scoped',
      'corpus_query',
      'CQP / BaseX',
      'zero_count_hits',
      0,
      zeroHits.length,
      absTolerance: 0,
      stratum: 'la',
      note: 'sapientia occurs outside <quote> so in:quote must return exactly 0',
    ),
  );

  final missingLayerHits = Query.parse('[pos="VERB"]').run(latPlain);
  assertions.add(
    BenchmarkAssertion.equal(
      'cqp_missing_layer_graceful',
      'corpus_query',
      'CQP',
      'missing_layer_hits',
      0,
      missingLayerHits.length,
      absTolerance: 0,
      stratum: 'la',
      note: 'pack lacking POS layer returns 0 rather than crashing',
    ),
  );

  final kwic = kwicConcordance([latAnnotated], Query.parse('lemma:in'), window: 2);
  assertions.add(
    BenchmarkAssertion.equal(
      'kwic_concordance_count',
      'concordance',
      'AntConc / Sketch Engine',
      'kwic_total_hits',
      2,
      kwic.totalHits,
      absTolerance: 0,
      stratum: 'la',
    ),
  );

  // -------------------------------------------------------------------------
  // 2. Collocation Window, Dispersion-Aware Keyness & Sparse DFM Parity
  // -------------------------------------------------------------------------
  final collocs = collocationsFor(
    [latAnnotated],
    Query.parse('lemma:deus'),
    window: 2,
    lemmas: true,
    minFreq: 1,
  );
  final hasMagnus = collocs.any((c) => c.word == 'magnus' && c.cooccurrence == 1);
  assertions.add(
    BenchmarkAssertion.equal(
      'collocation_window_logdice',
      'collocations',
      'Sketch Engine / #LancsBox',
      'collocate_magnus_present',
      1,
      hasMagnus ? 1 : 0,
      absTolerance: 0,
      stratum: 'la',
    ),
  );

  final keyness = corpusKeyness(
    Subcorpus.ofPacks('target', [latAnnotated]),
    Subcorpus.ofPacks('ref', [latPlain]),
    unit: FeatureUnit.word,
    minTargetCount: 1,
    minTotalCount: 1,
  );
  final inRow = keyness.items.where((k) => k.term == 'in').firstOrNull;
  // Independent 2×2 contingency table: target in=2, other=15;
  // reference in=1, other=7. Both cells of each row contribute to G².
  assertions.addAll([
    BenchmarkAssertion.equal(
      'keyness_dunning_g2',
      'keyness',
      'Uncorrected 2×2 likelihood-ratio formula',
      'in_signed_g2',
      -0.0027680409272292372,
      inRow?.logLikelihood ?? 0,
      absTolerance: 1e-8,
      stratum: 'la',
      note: inRow == null ? 'Missing term in' : 'target=2/17, reference=1/8',
    ),
    BenchmarkAssertion.equal(
      'keyness_log_ratio',
      'keyness',
      'Hardie log ratio formula',
      'in_log_ratio',
      -0.08746284125033943,
      inRow?.logRatio ?? 0,
      absTolerance: 1e-8,
      stratum: 'la',
    ),
    for (final (name, expected, observed) in [
      ('target_tokens', 17, keyness.targetTokens),
      ('reference_tokens', 8, keyness.referenceTokens),
      ('target_in_count', 2, inRow?.targetCount ?? -1),
      ('reference_in_count', 1, inRow?.referenceCount ?? -1),
    ])
      BenchmarkAssertion.equal(
        'keyness_$name',
        'keyness',
        'Hand-counted synthetic fixture',
        name,
        expected,
        observed,
        absTolerance: 0,
        stratum: 'la',
      ),
  ]);

  final dfm = buildDocumentFeatureMatrix(
    [latAnnotated, latPlain],
    unit: FeatureUnit.word,
    weighting: DfmWeighting.raw,
    minFreq: 1,
  );
  final inCol = dfm.features.indexOf('in');
  final dfmInCount = inCol >= 0 ? (dfm.rows[0][inCol] ?? 0.0) : 0.0;
  assertions.add(
    BenchmarkAssertion.equal(
      'dfm_sparse_raw_count',
      'dfm',
      'quanteda',
      'dfm_in_raw_count',
      2.0,
      dfmInCount,
      absTolerance: 1e-6,
      stratum: 'la',
    ),
  );

  // -------------------------------------------------------------------------
  // 3. CoNLL-2018 UD Treebank Evaluation Parity (`evaluateConllu`)
  // -------------------------------------------------------------------------
  const goldConllu = '''
# sent_id = bench-1
1\tIn\tin\tADP\t_\t_\t2\tcase\t_\t_
2\tprincipio\tprincipium\tNOUN\t_\tCase=Abl|Number=Sing\t3\tobl\t_\t_
3\tcreavit\tcreo\tVERB\t_\tTense=Past|Voice=Act\t0\troot\t_\t_
4\tDeus\tdeus\tNOUN\t_\tCase=Nom|Number=Sing\t3\tnsubj\t_\t_
5\tcaelum\tcaelum\tNOUN\t_\tCase=Acc|Number=Sing\t3\tobj\t_\t_
''';
  // 1 intentional UPOS + DEPREL error on token 5 (NOUN/obj -> PROPN/obl):
  // Expected: UPOS = 4/5 = 0.80, Lemma = 5/5 = 1.00, UAS = 5/5 = 1.00, LAS = 4/5 = 0.80.
  const predConllu = '''
# sent_id = bench-1
1\tIn\tin\tADP\t_\t_\t2\tcase\t_\t_
2\tprincipio\tprincipium\tNOUN\t_\tCase=Abl|Number=Sing\t3\tobl\t_\t_
3\tcreavit\tcreo\tVERB\t_\tTense=Past|Voice=Act\t0\troot\t_\t_
4\tDeus\tdeus\tNOUN\t_\tCase=Nom|Number=Sing\t3\tnsubj\t_\t_
5\tcaelum\tcaelum\tPROPN\t_\tCase=Acc|Number=Sing\t3\tobl\t_\t_
''';
  final udReport = evaluateConllu(predConllu, goldConllu, language: 'la');
  assertions
    ..add(
      BenchmarkAssertion.equal(
        'ud_eval_upos',
        'ud_eval',
        'CoNLL-2018 / UDPipe',
        'upos_accuracy',
        0.80,
        udReport.uposAccuracy,
        absTolerance: 1e-4,
        stratum: 'la',
      ),
    )
    ..add(
      BenchmarkAssertion.equal(
        'ud_eval_lemma',
        'ud_eval',
        'CoNLL-2018 / Stanza',
        'lemma_accuracy',
        1.00,
        udReport.lemmaAccuracy,
        absTolerance: 1e-4,
        stratum: 'la',
      ),
    )
    ..add(
      BenchmarkAssertion.equal(
        'ud_eval_uas',
        'ud_eval',
        'CoNLL-2018',
        'uas',
        1.00,
        udReport.uas,
        absTolerance: 1e-4,
        stratum: 'la',
      ),
    )
    ..add(
      BenchmarkAssertion.equal(
        'ud_eval_las',
        'ud_eval',
        'CoNLL-2018',
        'las',
        0.80,
        udReport.las,
        absTolerance: 1e-4,
        stratum: 'la',
      ),
    );

  // -------------------------------------------------------------------------
  // 4. Stratified Reuse Recall@K, Span IoU & Hard-Negative FP Rate
  // -------------------------------------------------------------------------
  final reuseIndex = ReuseIndex.build(
    [latAnnotated, latTarget, latOcrTarget],
    recipe: const ReuseRecipe(
      mode: ReuseMode.verbatim,
      minAlignedTokens: 4,
      feature: ReuseFeature.char,
    ),
  );
  final reuseMatches = reuseIndex.scanAll();
  final reuseGold = const [
    StratifiedReuseGoldPair(
      sourceId: 'bench.lat.src',
      sourceRef: '1.1',
      targetId: 'bench.lat.tgt',
      targetRef: '3.1',
      stratum: 'verbatim',
      sourceStart: 0,
      sourceEnd: 6,
      targetStart: 1,
      targetEnd: 7,
      label: 'Verbatim quotation',
    ),
    StratifiedReuseGoldPair(
      sourceId: 'bench.lat.src',
      sourceRef: '1.2',
      targetId: 'bench.lat.ocr',
      targetRef: '4.1',
      stratum: 'ocr',
      sourceStart: 9,
      sourceEnd: 17,
      targetStart: 0,
      targetEnd: 8,
      label: 'OCR u/v noise quotation',
    ),
    StratifiedReuseGoldPair(
      sourceId: 'bench.lat.src',
      sourceRef: '1.1',
      targetId: 'bench.lat.tgt',
      targetRef: '3.2',
      stratum: 'hard_negative',
      isHardNegative: true,
      negativeKind: 'boilerplate',
      label: 'Boilerplate negative control',
    ),
  ];
  final reuseReport = evaluateStratifiedReuse(reuseMatches, reuseGold);
  assertions
    ..add(
      BenchmarkAssertion.equal(
        'reuse_recall_at_5',
        'text_reuse',
        'Passim / TextPAIR',
        'recall_at_5',
        1.0,
        reuseReport.recallAtK[5] ?? 0.0,
        absTolerance: 1e-4,
        stratum: 'verbatim+ocr',
      ),
    )
    ..add(
      BenchmarkAssertion.atLeast(
        'reuse_span_iou',
        'text_reuse',
        'Passim',
        'mean_span_iou',
        0.75,
        reuseReport.meanSpanIou ?? -1,
        stratum: 'verbatim+ocr',
      ),
    )
    ..add(
      BenchmarkAssertion.atMost(
        'reuse_hard_negative_fp',
        'text_reuse',
        'Passim / Tesserae',
        'hard_negative_fp_rate',
        0.0,
        reuseReport.hardNegatives.falsePositiveRate,
        stratum: 'boilerplate',
      ),
    );

  // -------------------------------------------------------------------------
  // 5. Indexed HNSW AnnSidecarIndex vs. Exact Brute-Force Cosine Parity
  // -------------------------------------------------------------------------
  final rng = math.Random(seed);
  const dims = 16;
  Float32List randUnit() {
    final v = Float32List(dims);
    var norm = 0.0;
    for (var i = 0; i < dims; i++) {
      final x = rng.nextDouble() * 2.0 - 1.0;
      v[i] = x;
      norm += x * x;
    }
    final inv = 1.0 / math.sqrt(norm);
    for (var i = 0; i < dims; i++) {
      v[i] *= inv;
    }
    return v;
  }

  final srcVecs = [for (var i = 0; i < 8; i++) randUnit()];
  // Build target vectors as perturbed copies of srcVecs[0..7] so exact nearest
  // neighbors are well-defined and deterministic.
  final tgtVecs = <Float32List>[];
  for (var i = 0; i < 8; i++) {
    final v = Float32List(dims);
    var norm = 0.0;
    for (var d = 0; d < dims; d++) {
      final x = srcVecs[i][d] + (rng.nextDouble() - 0.5) * 0.08;
      v[d] = x;
      norm += x * x;
    }
    final inv = 1.0 / math.sqrt(norm);
    for (var d = 0; d < dims; d++) {
      v[d] *= inv;
    }
    tgtVecs.add(v);
  }

  final annBuilt = AnnSidecarIndex.build({
    'vec.src': (
      sha256: 'src-v1',
      pieces: [
        for (var i = 0; i < srcVecs.length; i++) (passage: i, start: 0, end: 1, vector: srcVecs[i]),
      ],
    ),
    'vec.tgt': (
      sha256: 'tgt-v1',
      pieces: [
        for (var i = 0; i < tgtVecs.length; i++) (passage: i, start: 0, end: 1, vector: tgtVecs[i]),
      ],
    ),
  }, seed: seed);

  var top1Agree = 0;
  for (var i = 0; i < srcVecs.length; i++) {
    // Exact brute-force top-1 across tgtVecs.
    var exactBest = 0;
    var exactSim = -2.0;
    for (var j = 0; j < tgtVecs.length; j++) {
      var dot = 0.0;
      for (var d = 0; d < dims; d++) {
        dot += srcVecs[i][d] * tgtVecs[j][d];
      }
      if (dot > exactSim) {
        exactSim = dot;
        exactBest = j;
      }
    }
    final annHits = annBuilt.index.search(
      srcVecs[i],
      k: 1,
      excludePackId: 'vec.src',
      minCosine: -1.0,
    );
    if (annHits.isNotEmpty && annHits.first.passage == exactBest) {
      top1Agree++;
    }
  }
  final annTop1Rate = top1Agree / srcVecs.length;
  assertions.add(
    BenchmarkAssertion.atLeast(
      'ann_vs_exact_cosine_top1',
      'semantic_retrieval',
      'Exact Cosine',
      'top1_agreement',
      0.875,
      annTop1Rate,
      stratum: 'multilingual_ann',
      note: 'HNSW AnnSidecarIndex vs brute-force cosine across 8 planted neighbors',
    ),
  );

  // -------------------------------------------------------------------------
  // 6. Split-Hygiene Audit (Clean Held-Out Split + Explicit Exclusion)
  // -------------------------------------------------------------------------
  final splitAudit = auditBenchmarkSplits(const [
    BenchmarkSplitRecord(
      id: 'dev_01',
      split: 'dev',
      workId: 'work:dev-chronicle',
      author: 'Anonymous Chronista',
      editionId: 'ed:dev-1',
      language: 'la',
      period: '12c',
      genre: 'chronicle',
      ocrQuality: 'proofread',
      sampleText: 'Anno domini millesimo centesimo rex exercitum duxit trans flumen.',
    ),
    BenchmarkSplitRecord(
      id: 'eval_01',
      split: 'held_out',
      workId: 'work:eval-homily',
      author: 'Magister Albertus',
      editionId: 'ed:eval-1',
      language: 'la',
      period: '13c',
      genre: 'homily',
      ocrQuality: 'proofread',
      sampleText: 'In principio creavit magnus Deus caelum et lucem perpetuam.',
    ),
    BenchmarkSplitRecord(
      id: 'eval_02',
      split: 'held_out',
      workId: 'work:eval-ocr',
      author: 'Frater Nicolaus',
      editionId: 'ed:eval-2',
      language: 'la',
      period: '15c',
      genre: 'treatise',
      ocrQuality: 'provisional_ocr',
      sampleText: 'Lvx fvlget in tenebris semper et sapientia manet apvd homines.',
    ),
    BenchmarkSplitRecord(
      id: 'excl_01',
      split: 'held_out',
      workId: 'work:nd-excluded',
      author: 'Modern Editor',
      editionId: 'ed:excl-1',
      language: 'la',
      period: '20c',
      genre: 'edition',
      ocrQuality: 'proofread',
      sampleText: 'Excluded ND witness.',
      excludedReason: 'No-derivatives licence excluded from benchmark denominator',
    ),
  ]);
  assertions
    ..add(
      BenchmarkAssertion.equal(
        'split_hygiene_zero_leakage',
        'split_hygiene',
        'STUDY-01 Split Gate',
        'leakage_count',
        0,
        splitAudit.leakages.length,
        absTolerance: 0,
      ),
    )
    ..add(
      BenchmarkAssertion.equal(
        'split_hygiene_exclusions_published',
        'split_hygiene',
        'STUDY-01 Split Gate',
        'excluded_records',
        1,
        splitAudit.excludedRecords,
        absTolerance: 0,
      ),
    );

  // -------------------------------------------------------------------------
  // 7. Cold vs. Warm Performance & Scaling Receipts (1x and 4x)
  // -------------------------------------------------------------------------
  final timings = <BenchmarkTimingEntry>[];
  if (includeTimings) {
    final basePacks = [latAnnotated, latPlain, latTarget];
    timings
      ..add(_measureScale(basePacks, 1, '1x (3 packs)'))
      ..add(_measureScale(basePacks, 4, '4x (12 packs)'));
  }

  final provenance = BenchmarkProvenance(
    suiteId: 'crispfolio-study-01-builtin',
    version: '1.0.0',
    evidenceKind: BenchmarkEvidenceKind.syntheticRegression,
    corpusRevisions: {
      'bench.lat.src': sha256Hex(latAnnotated.bytes).substring(0, 12),
      'bench.lat.plain': sha256Hex(latPlain.bytes).substring(0, 12),
      'bench.lat.tgt': sha256Hex(latTarget.bytes).substring(0, 12),
      'bench.lat.ocr': sha256Hex(latOcrTarget.bytes).substring(0, 12),
    },
    modelRevisions: const {
      'cqp_engine': 'thompson-nfa-v1',
      'reuse_engine': 'gotoh-char-kgram-v1',
      'ann_index': 'hnsw-pure-dart-v1',
      'ud_eval': 'conll2018-pure-dart-v1',
    },
    licences: const {
      'bench.lat.src': 'CC0-1.0',
      'bench.lat.plain': 'CC0-1.0',
      'bench.lat.tgt': 'CC0-1.0',
      'bench.lat.ocr': 'CC0-1.0',
    },
    preprocessing: const [
      'Unicode NFC + language-aware fold()',
      'UD 10-column CoNLL-U alignment',
      'Char 5-gram winnowing for OCR-resilient reuse',
      'Unit-normalized 16-d seeded vectors for HNSW parity',
    ],
    seed: seed,
    thresholds: const {
      'reuse_min_tokens': 4,
      'reuse_feature': 'char',
      'near_duplicate_jaccard': 0.70,
      'review_depths': [1, 5, 10, 20],
    },
    exclusions: splitAudit.exclusions,
    denominators: {
      'assertions': assertions.length,
      'ud_tokens': udReport.evaluatedTokens,
      'reuse_positives': reuseReport.baseReport.goldCount,
      'reuse_hard_negatives': reuseReport.hardNegatives.totalNegatives,
      'ann_queries': srcVecs.length,
      'split_included': splitAudit.includedRecords,
      'split_excluded': splitAudit.excludedRecords,
    },
  );

  return StudyBenchmarkReport(
    provenance: provenance,
    environment: environment,
    assertions: assertions,
    udReport: udReport,
    reuseReport: reuseReport,
    splitAudit: splitAudit,
    timings: timings,
    reproducibleCommand: 'folio study-benchmark --suite=builtin --seed=$seed --format=markdown',
  );
}
