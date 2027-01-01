import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'licence.dart';
import 'methods_appendix.dart';
import 'pack.dart';
import 'sidecar_index.dart';
import 'study_benchmark.dart';
import 'text_reuse.dart';

// ---------------------------------------------------------------------------
// STUDY-13: Fixed-Review-Budget Multi-Stratum Reuse Evaluation
// Pure Dart, zero dart:io (shared across CLI, MCP, Flutter & Browser).
//
// Evaluates lexical, exact-cosine semantic, indexed-HNSW semantic, hybrid
// (RRF), and optional pinned external (e.g. Passim) runs on the exact same
// adjudicated cases across Latin quotations, translated pairs, OCR noise,
// paraphrase, boilerplate, topical overlap, and shared sources.
// Attribution always remains a human scholarly decision.
// ---------------------------------------------------------------------------

double _r4(double v) => v.isFinite ? (v * 10000).roundToDouble() / 10000 : 0.0;

String _csvCell(String s) {
  final safe = s.isNotEmpty && const {'=', '+', '-', '@', '\t', '\r'}.contains(s[0]) ? "'$s" : s;
  if (safe.contains(',') || safe.contains('"') || safe.contains('\n') || safe.contains('\r')) {
    return '"${safe.replaceAll('"', '""')}"';
  }
  return safe;
}

/// Adjudicated ground-truth disposition of a candidate target→source pair.
///
/// Shared sources are tracked separately from positive dependence and hard
/// negatives so shared-antecedent passages are never silently miscounted as
/// direct borrowing.
enum ReuseBudgetJudgment {
  /// Independently adjudicated reuse (verbatim, OCR-noisy, paraphrase, or translated parallel).
  positive,

  /// Independently adjudicated non-reuse distractor (boilerplate or topical overlap).
  hardNegative,

  /// Both passages independently draw on a third shared source (excluded from direct borrowing).
  sharedSource,
}

/// One passage in a declarative `STUDY-13` reuse evaluation dataset.
class ReuseBudgetPassage {
  const ReuseBudgetPassage({
    required this.packId,
    required this.ref,
    required this.language,
    required this.text,
    this.role = 'source',
    this.title = '',
    this.author = '',
    this.vector = const [],
  });

  final String packId;
  final String ref;
  final String language;
  final String text;
  final String role; // 'target', 'source', or 'shared_antecedent'
  final String title;
  final String author;
  final List<double> vector;

  String get key => '$packId::$ref';

  factory ReuseBudgetPassage.fromJson(Map<String, Object?> j) {
    final packId = ((j['pack_id'] as String?) ?? '').trim();
    final ref = ((j['ref'] as String?) ?? '').trim();
    final text = ((j['text'] as String?) ?? '').trim();
    if (packId.isEmpty || ref.isEmpty || text.isEmpty) {
      throw const FormatException('Each passage requires non-empty pack_id, ref, and text.');
    }
    final rawVec = j['vector'];
    final vec = <double>[
      if (rawVec is List<Object?>)
        for (final v in rawVec)
          if (v is num) v.toDouble(),
    ];
    return ReuseBudgetPassage(
      packId: packId,
      ref: ref,
      language: ((j['language'] as String?) ?? 'la').trim(),
      text: text,
      role: ((j['role'] as String?) ?? 'source').trim(),
      title: ((j['title'] as String?) ?? packId).trim(),
      author: ((j['author'] as String?) ?? '').trim(),
      vector: vec,
    );
  }

  Map<String, Object?> toJson() => {
    'pack_id': packId,
    'ref': ref,
    'language': language,
    'role': role,
    if (title.isNotEmpty) 'title': title,
    if (author.isNotEmpty) 'author': author,
    'text': text,
    if (vector.isNotEmpty) 'vector': vector,
  };
}

/// One independently adjudicated target→source evaluation case.
class ReuseBudgetCase {
  const ReuseBudgetCase({
    required this.caseId,
    required this.targetPack,
    required this.targetRef,
    required this.sourcePack,
    required this.sourceRef,
    required this.stratum,
    required this.judgment,
    this.targetStart,
    this.targetEnd,
    this.sourceStart,
    this.sourceEnd,
    this.commonSourceId,
    this.adjudicationNote = '',
  });

  final String caseId;
  final String targetPack;
  final String targetRef;
  final String sourcePack;
  final String sourceRef;

  /// Stratum label: `verbatim`, `ocr_noise`, `paraphrase`, `translated_pair`,
  /// `boilerplate`, `topical_overlap`, or `shared_source`.
  final String stratum;
  final ReuseBudgetJudgment judgment;
  final int? targetStart;
  final int? targetEnd;
  final int? sourceStart;
  final int? sourceEnd;
  final String? commonSourceId;
  final String adjudicationNote;

  String get targetKey => '$targetPack::$targetRef';
  String get sourceKey => '$sourcePack::$sourceRef';
  String get pairKey => '$targetKey->$sourceKey';

  bool get hasTokenOffsets =>
      targetStart != null && targetEnd != null && sourceStart != null && sourceEnd != null;

  factory ReuseBudgetCase.fromJson(Map<String, Object?> j) {
    final id = ((j['case_id'] as String?) ?? '').trim();
    final tPack = ((j['target_pack'] as String?) ?? '').trim();
    final tRef = ((j['target_ref'] as String?) ?? '').trim();
    final sPack = ((j['source_pack'] as String?) ?? '').trim();
    final sRef = ((j['source_ref'] as String?) ?? '').trim();
    final stratum = ((j['stratum'] as String?) ?? '').trim();
    final rawJ = ((j['judgment'] as String?) ?? '').trim().toLowerCase();
    if (id.isEmpty ||
        tPack.isEmpty ||
        tRef.isEmpty ||
        sPack.isEmpty ||
        sRef.isEmpty ||
        stratum.isEmpty) {
      throw const FormatException(
        'Each case requires non-empty case_id, target_pack, target_ref, source_pack, source_ref, and stratum.',
      );
    }
    final judgment = switch (rawJ) {
      'positive' => ReuseBudgetJudgment.positive,
      'hard_negative' || 'hardnegative' || 'negative' => ReuseBudgetJudgment.hardNegative,
      'shared_source' || 'sharedsource' => ReuseBudgetJudgment.sharedSource,
      _ => throw FormatException(
        'Invalid judgment "$rawJ" in case "$id": use positive, hard_negative, or shared_source.',
      ),
    };
    return ReuseBudgetCase(
      caseId: id,
      targetPack: tPack,
      targetRef: tRef,
      sourcePack: sPack,
      sourceRef: sRef,
      stratum: stratum,
      judgment: judgment,
      targetStart: (j['target_start'] as num?)?.toInt(),
      targetEnd: (j['target_end'] as num?)?.toInt(),
      sourceStart: (j['source_start'] as num?)?.toInt(),
      sourceEnd: (j['source_end'] as num?)?.toInt(),
      commonSourceId: (j['common_source_id'] as String?)?.trim(),
      adjudicationNote: ((j['adjudication_note'] as String?) ?? '').trim(),
    );
  }

  Map<String, Object?> toJson() => {
    'case_id': caseId,
    'target_pack': targetPack,
    'target_ref': targetRef,
    'source_pack': sourcePack,
    'source_ref': sourceRef,
    'stratum': stratum,
    'judgment': switch (judgment) {
      ReuseBudgetJudgment.positive => 'positive',
      ReuseBudgetJudgment.hardNegative => 'hard_negative',
      ReuseBudgetJudgment.sharedSource => 'shared_source',
    },
    if (targetStart != null) 'target_start': targetStart,
    if (targetEnd != null) 'target_end': targetEnd,
    if (sourceStart != null) 'source_start': sourceStart,
    if (sourceEnd != null) 'source_end': sourceEnd,
    if (commonSourceId != null && commonSourceId!.isNotEmpty) 'common_source_id': commonSourceId,
    if (adjudicationNote.isNotEmpty) 'adjudication_note': adjudicationNote,
  };
}

/// Complete declarative multi-stratum reuse evaluation dataset (`STUDY-13`).
class ReuseBudgetDataset {
  const ReuseBudgetDataset({
    required this.datasetId,
    required this.version,
    required this.evidenceKind,
    required this.licence,
    required this.attribution,
    required this.split,
    required this.vectorModel,
    required this.passages,
    required this.cases,
    this.exclusions = const [],
  });

  final String datasetId;
  final String version;
  final BenchmarkEvidenceKind evidenceKind;
  final String licence;
  final String attribution;
  final String split;
  final String vectorModel;
  final List<ReuseBudgetPassage> passages;
  final List<ReuseBudgetCase> cases;
  final List<String> exclusions;

  factory ReuseBudgetDataset.fromJson(Map<String, Object?> j) {
    final id = ((j['dataset_id'] as String?) ?? '').trim();
    final version = ((j['version'] as String?) ?? '1.0.0').trim();
    if (id.isEmpty) {
      throw const FormatException('Dataset requires non-empty dataset_id.');
    }
    final rawKind = ((j['evidence_kind'] as String?) ?? 'syntheticRegression').trim();
    final kind = rawKind == 'realEvaluation'
        ? BenchmarkEvidenceKind.realEvaluation
        : BenchmarkEvidenceKind.syntheticRegression;
    final rawPassages = j['passages'];
    final rawCases = j['cases'];
    if (rawPassages is! List<Object?> || rawPassages.isEmpty) {
      throw const FormatException('Dataset requires a non-empty passages array.');
    }
    if (rawCases is! List<Object?> || rawCases.isEmpty) {
      throw const FormatException('Dataset requires a non-empty cases array.');
    }
    final passages = [
      for (final p in rawPassages)
        if (p is Map<String, Object?>) ReuseBudgetPassage.fromJson(p),
    ];
    final cases = [
      for (final c in rawCases)
        if (c is Map<String, Object?>) ReuseBudgetCase.fromJson(c),
    ];
    final rawExcl = j['exclusions'];
    final exclusions = <String>[
      if (rawExcl is List<Object?>)
        for (final e in rawExcl)
          if (e is String && e.trim().isNotEmpty) e.trim(),
    ];
    return ReuseBudgetDataset(
      datasetId: id,
      version: version,
      evidenceKind: kind,
      licence: ((j['licence'] as String?) ?? 'CC0-1.0').trim(),
      attribution: ((j['attribution'] as String?) ?? '').trim(),
      split: ((j['split'] as String?) ?? 'held_out').trim(),
      vectorModel: ((j['vector_model'] as String?) ?? 'pinned-unit-vectors-v1').trim(),
      passages: passages,
      cases: cases,
      exclusions: exclusions,
    );
  }

  Map<String, Object?> toJson() => {
    'schema_version': 1,
    'dataset_id': datasetId,
    'version': version,
    'evidence_kind': evidenceKind.name,
    'licence': licence,
    'attribution': attribution,
    'split': split,
    'vector_model': vectorModel,
    'exclusions': exclusions,
    'passages': [for (final p in passages) p.toJson()],
    'cases': [for (final c in cases) c.toJson()],
  };
}

/// One candidate returned by a retrieval channel (internal or external).
class ReuseBudgetCandidate {
  const ReuseBudgetCandidate({
    required this.targetPack,
    required this.targetRef,
    required this.sourcePack,
    required this.sourceRef,
    required this.score,
    this.targetStart,
    this.targetEnd,
    this.sourceStart,
    this.sourceEnd,
  });

  final String targetPack;
  final String targetRef;
  final String sourcePack;
  final String sourceRef;
  final double score;
  final int? targetStart;
  final int? targetEnd;
  final int? sourceStart;
  final int? sourceEnd;

  String get targetKey => '$targetPack::$targetRef';
  String get sourceKey => '$sourcePack::$sourceRef';
  String get pairKey => '$targetKey->$sourceKey';

  factory ReuseBudgetCandidate.fromJson(Map<String, Object?> j) {
    final tPack = ((j['target_pack'] as String?) ?? '').trim();
    final tRef = ((j['target_ref'] as String?) ?? '').trim();
    final sPack = ((j['source_pack'] as String?) ?? '').trim();
    final sRef = ((j['source_ref'] as String?) ?? '').trim();
    final score = (j['score'] as num?)?.toDouble();
    if (tPack.isEmpty || tRef.isEmpty || sPack.isEmpty || sRef.isEmpty || score == null) {
      throw const FormatException(
        'Each external candidate requires target_pack, target_ref, source_pack, source_ref, and numeric score.',
      );
    }
    return ReuseBudgetCandidate(
      targetPack: tPack,
      targetRef: tRef,
      sourcePack: sPack,
      sourceRef: sRef,
      score: score,
      targetStart: (j['target_start'] as num?)?.toInt(),
      targetEnd: (j['target_end'] as num?)?.toInt(),
      sourceStart: (j['source_start'] as num?)?.toInt(),
      sourceEnd: (j['source_end'] as num?)?.toInt(),
    );
  }
}

/// Pinned external reuse run (e.g. Passim / TextPAIR / TRACER) scored on the
/// exact same eligible cases as CrispFolio's lexical, semantic, and hybrid runs.
class ExternalReuseBaseline {
  const ExternalReuseBaseline({
    required this.toolName,
    required this.toolVersion,
    required this.datasetId,
    required this.candidates,
    this.parameters = const {},
    this.rawSha256 = '',
  });

  final String toolName;
  final String toolVersion;
  final String datasetId;
  final List<ReuseBudgetCandidate> candidates;
  final Map<String, Object?> parameters;
  final String rawSha256;

  factory ExternalReuseBaseline.fromJson(Map<String, Object?> j, {String rawSha256 = ''}) {
    final tool = ((j['tool_name'] as String?) ?? '').trim();
    final ver = ((j['tool_version'] as String?) ?? '').trim();
    final ds = ((j['dataset_id'] as String?) ?? '').trim();
    final rawCands = j['candidates'];
    if (tool.isEmpty || ver.isEmpty || rawCands is! List<Object?>) {
      throw const FormatException(
        'External baseline JSON requires tool_name, tool_version, and candidates array.',
      );
    }
    final params = j['parameters'] is Map<String, Object?>
        ? (j['parameters'] as Map<String, Object?>)
        : const <String, Object?>{};
    return ExternalReuseBaseline(
      toolName: tool,
      toolVersion: ver,
      datasetId: ds,
      candidates: [
        for (final c in rawCands)
          if (c is Map<String, Object?>) ReuseBudgetCandidate.fromJson(c),
      ],
      parameters: params,
      rawSha256: rawSha256,
    );
  }

  Map<String, Object?> toJson() => {
    'tool_name': toolName,
    'tool_version': toolVersion,
    'dataset_id': datasetId,
    if (rawSha256.isNotEmpty) 'raw_sha256': rawSha256,
    'parameters': parameters,
    'candidate_count': candidates.length,
  };
}

// ---------------------------------------------------------------------------
// Per-Stratum & Per-Channel Evaluation Receipts
// ---------------------------------------------------------------------------

/// Stratified metrics with 95% Wilson confidence intervals for one stratum.
class ReuseBudgetStratumMetrics {
  const ReuseBudgetStratumMetrics({
    required this.stratum,
    required this.judgmentKind,
    required this.caseCount,
    required this.hitsAt1,
    required this.hitsAt5,
    required this.hitsAt10,
    required this.recallAt1,
    required this.recallAt5,
    required this.recallAt10,
    required this.mrr,
    this.meanSpanIou,
    required this.spanScoredCount,
    required this.triggeredAtBudget,
    required this.falsePositiveRateAtBudget,
  });

  final String stratum;
  final String judgmentKind; // 'positive', 'hard_negative', 'shared_source'
  final int caseCount;
  final int hitsAt1;
  final int hitsAt5;
  final int hitsAt10;
  final WilsonInterval recallAt1;
  final WilsonInterval recallAt5;
  final WilsonInterval recallAt10;
  final double mrr;
  final double? meanSpanIou;
  final int spanScoredCount;
  final int triggeredAtBudget;
  final WilsonInterval falsePositiveRateAtBudget;

  Map<String, Object?> toJson() => {
    'stratum': stratum,
    'judgment_kind': judgmentKind,
    'case_count': caseCount,
    if (judgmentKind == 'positive') ...{
      'hits_at_1': hitsAt1,
      'hits_at_5': hitsAt5,
      'hits_at_10': hitsAt10,
      'recall_at_1': recallAt1.toJson(),
      'recall_at_5': recallAt5.toJson(),
      'recall_at_10': recallAt10.toJson(),
      'mrr': _r4(mrr),
      'mean_span_iou': meanSpanIou == null ? null : _r4(meanSpanIou!),
      'span_scored_count': spanScoredCount,
    } else ...{
      'triggered_at_budget': triggeredAtBudget,
      'false_positive_rate_at_budget': falsePositiveRateAtBudget.toJson(),
    },
  };
}

/// Complete fixed-review-budget evaluation receipt for one retrieval channel.
class ReuseBudgetChannelReport {
  const ReuseBudgetChannelReport({
    required this.channelId,
    required this.label,
    required this.totalCandidates,
    required this.reviewBudget,
    required this.reviewedCount,
    required this.positivesCount,
    required this.hardNegativesCount,
    required this.sharedSourcesCount,
    required this.recallAt1,
    required this.recallAt5,
    required this.recallAt10,
    required this.mrr,
    required this.judgedAtBudget,
    required this.positivesAtBudget,
    required this.hardNegativesAtBudget,
    required this.sharedSourcesAtBudget,
    required this.unjudgedAtBudget,
    required this.judgedPrecisionAtBudget,
    required this.hardNegativeFpRate,
    required this.sharedSourceTriggerRate,
    this.meanSpanIou,
    required this.spanScoredCount,
    required this.strata,
    required this.elapsedMs,
  });

  final String channelId;
  final String label;
  final int totalCandidates;
  final int reviewBudget;
  final int reviewedCount;
  final int positivesCount;
  final int hardNegativesCount;
  final int sharedSourcesCount;
  final WilsonInterval recallAt1;
  final WilsonInterval recallAt5;
  final WilsonInterval recallAt10;
  final double mrr;
  final int judgedAtBudget;
  final int positivesAtBudget;
  final int hardNegativesAtBudget;
  final int sharedSourcesAtBudget;
  final int unjudgedAtBudget;
  final WilsonInterval judgedPrecisionAtBudget;
  final WilsonInterval hardNegativeFpRate;
  final WilsonInterval sharedSourceTriggerRate;
  final double? meanSpanIou;
  final int spanScoredCount;
  final List<ReuseBudgetStratumMetrics> strata;
  final double elapsedMs;

  Map<String, Object?> toJson() => {
    'channel_id': channelId,
    'label': label,
    'total_candidates': totalCandidates,
    'review_budget': reviewBudget,
    'reviewed_count': reviewedCount,
    'denominators': {
      'positives': positivesCount,
      'hard_negatives': hardNegativesCount,
      'shared_sources': sharedSourcesCount,
    },
    'recall_at_1': recallAt1.toJson(),
    'recall_at_5': recallAt5.toJson(),
    'recall_at_10': recallAt10.toJson(),
    'mrr': _r4(mrr),
    'budget_breakdown': {
      'judged_at_budget': judgedAtBudget,
      'positives_at_budget': positivesAtBudget,
      'hard_negatives_at_budget': hardNegativesAtBudget,
      'shared_sources_at_budget': sharedSourcesAtBudget,
      'unjudged_at_budget': unjudgedAtBudget,
      'judged_precision_at_budget': judgedPrecisionAtBudget.toJson(),
      'hard_negative_fp_rate': hardNegativeFpRate.toJson(),
      'shared_source_trigger_rate': sharedSourceTriggerRate.toJson(),
    },
    'mean_span_iou': meanSpanIou == null ? null : _r4(meanSpanIou!),
    'span_scored_count': spanScoredCount,
    'strata': [for (final s in strata) s.toJson()],
    'elapsed_ms': _r4(elapsedMs),
  };
}

/// Direct comparison of indexed HNSW (`AnnSidecarIndex`) vs. exact brute-force
/// cosine retrieval on the exact same passage vectors.
class AnnVsExactVectorComparison {
  const AnnVsExactVectorComparison({
    required this.available,
    required this.queryCount,
    required this.vectorDims,
    required this.top1Agreement,
    required this.top5Overlap,
    required this.top10Overlap,
    required this.maxCosineDelta,
    required this.meanCosineDelta,
    required this.recallAt5Delta,
    required this.recallAt10Delta,
    required this.exactMs,
    required this.hnswMs,
  });

  final bool available;
  final int queryCount;
  final int vectorDims;
  final WilsonInterval top1Agreement;
  final double top5Overlap;
  final double top10Overlap;
  final double maxCosineDelta;
  final double meanCosineDelta;
  final double recallAt5Delta;
  final double recallAt10Delta;
  final double exactMs;
  final double hnswMs;

  Map<String, Object?> toJson() => {
    'available': available,
    'query_count': queryCount,
    'vector_dims': vectorDims,
    'top1_agreement': top1Agreement.toJson(),
    'top5_overlap': _r4(top5Overlap),
    'top10_overlap': _r4(top10Overlap),
    'max_cosine_delta': _r4(maxCosineDelta),
    'mean_cosine_delta': _r4(meanCosineDelta),
    'recall_at_5_delta': _r4(recallAt5Delta),
    'recall_at_10_delta': _r4(recallAt10Delta),
    'exact_ms': _r4(exactMs),
    'hnsw_ms': _r4(hnswMs),
  };
}

/// One competing source surfaced by a retrieval channel for a target passage.
class CompetingSourceHit {
  const CompetingSourceHit({
    required this.rank,
    required this.sourcePack,
    required this.sourceRef,
    required this.score,
    required this.disposition,
  });

  final int rank;
  final String sourcePack;
  final String sourceRef;
  final double score;

  /// `'expected_gold'`, `'hard_negative'`, `'shared_source'`, `'other_positive'`, or `'unjudged'`.
  final String disposition;

  Map<String, Object?> toJson() => {
    'rank': rank,
    'source_pack': sourcePack,
    'source_ref': sourceRef,
    'score': _r4(score),
    'disposition': disposition,
  };
}

/// Per-channel outcome + top competing sources for one case.
class ChannelCaseDiagnostic {
  const ChannelCaseDiagnostic({
    required this.channelId,
    required this.outcome,
    this.goldRank,
    this.goldScore,
    required this.competingSources,
  });

  final String channelId;

  /// `'hit@k'`, `'missed'`, `'clean_reject'`, `'triggered_negative@k'`, or `'triggered_shared_source@k'`.
  final String outcome;
  final int? goldRank;
  final double? goldScore;
  final List<CompetingSourceHit> competingSources;

  Map<String, Object?> toJson() => {
    'channel_id': channelId,
    'outcome': outcome,
    'gold_rank': goldRank,
    'gold_score': goldScore == null ? null : _r4(goldScore!),
    'competing_sources': [for (final c in competingSources) c.toJson()],
  };
}

/// Side-by-side miss & competing-sources diagnostic across every channel.
class ReuseMissDiagnostic {
  const ReuseMissDiagnostic({
    required this.caseId,
    required this.targetPack,
    required this.targetRef,
    required this.expectedSourcePack,
    required this.expectedSourceRef,
    required this.stratum,
    required this.judgment,
    required this.diagnosticTag,
    required this.byChannel,
    this.adjudicationNote = '',
  });

  final String caseId;
  final String targetPack;
  final String targetRef;
  final String expectedSourcePack;
  final String expectedSourceRef;
  final String stratum;
  final ReuseBudgetJudgment judgment;
  final String diagnosticTag;
  final List<ChannelCaseDiagnostic> byChannel;
  final String adjudicationNote;

  Map<String, Object?> toJson() => {
    'case_id': caseId,
    'target_pack': targetPack,
    'target_ref': targetRef,
    'expected_source_pack': expectedSourcePack,
    'expected_source_ref': expectedSourceRef,
    'stratum': stratum,
    'judgment': switch (judgment) {
      ReuseBudgetJudgment.positive => 'positive',
      ReuseBudgetJudgment.hardNegative => 'hard_negative',
      ReuseBudgetJudgment.sharedSource => 'shared_source',
    },
    'diagnostic_tag': diagnosticTag,
    if (adjudicationNote.isNotEmpty) 'adjudication_note': adjudicationNote,
    'by_channel': [for (final c in byChannel) c.toJson()],
  };
}

/// Complete `STUDY-13` multi-channel fixed-review-budget evaluation report.
class ReuseBudgetEvaluationReport {
  const ReuseBudgetEvaluationReport({
    required this.datasetId,
    required this.datasetVersion,
    required this.evidenceKind,
    required this.licence,
    required this.attribution,
    required this.split,
    required this.reviewBudget,
    required this.seed,
    required this.channels,
    required this.annVsExact,
    required this.missesAndCompetitors,
    required this.exclusions,
    this.externalBaseline,
    required this.reproducibleCommand,
  });

  final String datasetId;
  final String datasetVersion;
  final BenchmarkEvidenceKind evidenceKind;
  final String licence;
  final String attribution;
  final String split;
  final int reviewBudget;
  final int seed;
  final List<ReuseBudgetChannelReport> channels;
  final AnnVsExactVectorComparison annVsExact;
  final List<ReuseMissDiagnostic> missesAndCompetitors;
  final List<String> exclusions;
  final ExternalReuseBaseline? externalBaseline;
  final String reproducibleCommand;

  static const String attributionPolicy =
      'Attribution remains a human scholarly decision. Automated lexical, semantic, hybrid, '
      'and external rankings surface review candidates only and never establish literary dependence.';

  Map<String, Object?> toJson() => {
    'report_kind': 'study_13_reuse_budget',
    'dataset_id': datasetId,
    'dataset_version': datasetVersion,
    'evidence_kind': evidenceKind.name,
    'licence': licence,
    'attribution': attribution,
    'split': split,
    'review_budget': reviewBudget,
    'seed': seed,
    'human_review_required': true,
    'automated_attribution_allowed': false,
    'attribution_policy': attributionPolicy,
    'exclusions': exclusions,
    if (externalBaseline != null) 'external_baseline': externalBaseline!.toJson(),
    'channels': [for (final c in channels) c.toJson()],
    'ann_vs_exact_cosine': annVsExact.toJson(),
    'misses_and_competitors': [for (final m in missesAndCompetitors) m.toJson()],
    'reproducible_command': reproducibleCommand,
  };

  String toMarkdown() {
    final b = StringBuffer()
      ..writeln('# Fixed-Review-Budget Reuse Evaluation (`$datasetId` v$datasetVersion)')
      ..writeln()
      ..writeln(
        '- **Evidence:** `${evidenceKind.name}` · **Split:** `$split` · '
        '**Licence:** `$licence` · **Review budget:** top `$reviewBudget`',
      )
      ..writeln('- **Attribution policy:** $attributionPolicy')
      ..writeln()
      ..writeln('## Channel Comparison (Fixed Review Budget = $reviewBudget)')
      ..writeln()
      ..writeln(
        '| Channel | R@1 (95% CI) | R@5 (95% CI) | R@10 (95% CI) | MRR | '
        'Judged P@B (pos/judged) | Unjudged@B | Hard-Neg FP | Shared-Src | Span IoU |',
      )
      ..writeln('|---|---|---|---|---:|---|---:|---|---|---:|');
    String fmtCi(WilsonInterval w) =>
        '${(w.point * 100).toStringAsFixed(1)}% (${(w.low * 100).toStringAsFixed(0)}–${(w.high * 100).toStringAsFixed(0)}%)';
    for (final c in channels) {
      final iou = c.meanSpanIou == null ? 'n/a' : c.meanSpanIou!.toStringAsFixed(3);
      b.writeln(
        '| **${c.label}** | ${fmtCi(c.recallAt1)} | ${fmtCi(c.recallAt5)} | ${fmtCi(c.recallAt10)} '
        '| ${c.mrr.toStringAsFixed(3)} | ${fmtCi(c.judgedPrecisionAtBudget)} '
        '(${c.positivesAtBudget}/${c.judgedAtBudget}) | ${c.unjudgedAtBudget} '
        '| ${fmtCi(c.hardNegativeFpRate)} | ${fmtCi(c.sharedSourceTriggerRate)} | $iou |',
      );
    }
    b
      ..writeln()
      ..writeln('## Per-Stratum Breakdown')
      ..writeln()
      ..writeln(
        '| Channel | Stratum | Kind | N | R@1 | R@5 | R@10 | Hard-Neg/Shared FP@B | Span IoU |',
      )
      ..writeln('|---|---|---|---:|---:|---:|---:|---:|---:|');
    for (final c in channels) {
      for (final s in c.strata) {
        final r1 = s.judgmentKind == 'positive'
            ? '${(s.recallAt1.point * 100).toStringAsFixed(1)}%'
            : '—';
        final r5 = s.judgmentKind == 'positive'
            ? '${(s.recallAt5.point * 100).toStringAsFixed(1)}%'
            : '—';
        final r10 = s.judgmentKind == 'positive'
            ? '${(s.recallAt10.point * 100).toStringAsFixed(1)}%'
            : '—';
        final fp = s.judgmentKind == 'positive'
            ? '—'
            : '${(s.falsePositiveRateAtBudget.point * 100).toStringAsFixed(1)}% (${s.triggeredAtBudget}/${s.caseCount})';
        final iou = s.meanSpanIou == null ? 'n/a' : s.meanSpanIou!.toStringAsFixed(3);
        b.writeln(
          '| ${c.channelId} | `${s.stratum}` | ${s.judgmentKind} | ${s.caseCount} '
          '| $r1 | $r5 | $r10 | $fp | $iou |',
        );
      }
    }
    b
      ..writeln()
      ..writeln('## Indexed HNSW vs. Exact Cosine (Same Vectors)')
      ..writeln()
      ..writeln(
        '- **Available:** ${annVsExact.available} · **Queries:** ${annVsExact.queryCount} · '
        '**Dims:** ${annVsExact.vectorDims}',
      )
      ..writeln(
        '- **Top-1 agreement:** ${(annVsExact.top1Agreement.point * 100).toStringAsFixed(1)}% '
        '(${annVsExact.top1Agreement.successes}/${annVsExact.top1Agreement.total}) · '
        '**Top-5 overlap:** ${(annVsExact.top5Overlap * 100).toStringAsFixed(1)}% · '
        '**Top-10 overlap:** ${(annVsExact.top10Overlap * 100).toStringAsFixed(1)}%',
      )
      ..writeln(
        '- **Max/Mean cosine delta:** ${annVsExact.maxCosineDelta.toStringAsFixed(5)} / '
        '${annVsExact.meanCosineDelta.toStringAsFixed(5)} · '
        '**Recall@5/10 delta:** ${annVsExact.recallAt5Delta.toStringAsFixed(4)} / '
        '${annVsExact.recallAt10Delta.toStringAsFixed(4)}',
      );
    if (missesAndCompetitors.isNotEmpty) {
      b
        ..writeln()
        ..writeln(toMissesMarkdown());
    }
    b
      ..writeln()
      ..writeln('Reproduce: `$reproducibleCommand`');
    return b.toString().trimRight();
  }

  /// Side-by-side misses & competing sources table across all evaluated channels.
  String toMissesMarkdown() {
    final b = StringBuffer()
      ..writeln('## Side-by-Side Misses & Competing Sources')
      ..writeln();
    if (missesAndCompetitors.isEmpty) {
      b.writeln('No misses or hard-negative confusions detected across channels.');
      return b.toString().trimRight();
    }
    b
      ..writeln(
        '| Case | Target | Expected Source | Stratum | Diagnostic | Channel Outcomes & Top Competitors |',
      )
      ..writeln('|---|---|---|---|---|---|');
    for (final m in missesAndCompetitors) {
      final summary = [
        for (final ch in m.byChannel)
          () {
            final top = ch.competingSources
                .take(2)
                .map(
                  (s) =>
                      '${s.sourcePack}:${s.sourceRef}(${s.disposition},${s.score.toStringAsFixed(2)})',
                )
                .join(', ');
            return '**${ch.channelId}**: `${ch.outcome}`${top.isEmpty ? '' : ' [$top]'}';
          }(),
      ].join('; ');
      b.writeln(
        '| `${m.caseId}` | `${m.targetPack}:${m.targetRef}` | `${m.expectedSourcePack}:${m.expectedSourceRef}` '
        '| `${m.stratum}` | `${m.diagnosticTag}` | $summary |',
      );
    }
    return b.toString().trimRight();
  }

  String toCsv() {
    final b = StringBuffer()
      ..writeln(
        'channel_id,stratum,judgment_kind,case_count,recall_at_1,recall_at_5,recall_at_10,'
        'recall_at_5_ci_low,recall_at_5_ci_high,mrr,judged_precision_at_budget,'
        'hard_negative_fp_rate,mean_span_iou,span_scored_count',
      );
    for (final c in channels) {
      b.writeln(
        [
          c.channelId,
          'ALL',
          'summary',
          '${c.positivesCount}',
          '${_r4(c.recallAt1.point)}',
          '${_r4(c.recallAt5.point)}',
          '${_r4(c.recallAt10.point)}',
          '${_r4(c.recallAt5.low)}',
          '${_r4(c.recallAt5.high)}',
          '${_r4(c.mrr)}',
          '${_r4(c.judgedPrecisionAtBudget.point)}',
          '${_r4(c.hardNegativeFpRate.point)}',
          c.meanSpanIou == null ? '' : '${_r4(c.meanSpanIou!)}',
          '${c.spanScoredCount}',
        ].map(_csvCell).join(','),
      );
      for (final s in c.strata) {
        b.writeln(
          [
            c.channelId,
            s.stratum,
            s.judgmentKind,
            '${s.caseCount}',
            s.judgmentKind == 'positive' ? '${_r4(s.recallAt1.point)}' : '',
            s.judgmentKind == 'positive' ? '${_r4(s.recallAt5.point)}' : '',
            s.judgmentKind == 'positive' ? '${_r4(s.recallAt10.point)}' : '',
            s.judgmentKind == 'positive' ? '${_r4(s.recallAt5.low)}' : '',
            s.judgmentKind == 'positive' ? '${_r4(s.recallAt5.high)}' : '',
            s.judgmentKind == 'positive' ? '${_r4(s.mrr)}' : '',
            '',
            s.judgmentKind == 'positive' ? '' : '${_r4(s.falsePositiveRateAtBudget.point)}',
            s.meanSpanIou == null ? '' : '${_r4(s.meanSpanIou!)}',
            '${s.spanScoredCount}',
          ].map(_csvCell).join(','),
        );
      }
    }
    return b.toString();
  }
}

// ---------------------------------------------------------------------------
// Evaluator Engine: Lexical, Exact Cosine, HNSW ANN, Hybrid RRF & External
// ---------------------------------------------------------------------------

List<String> _tokenizeSimple(String text) {
  final out = <String>[];
  for (final m in RegExp(r"[\p{L}\p{N}]+", unicode: true).allMatches(text)) {
    out.add(m.group(0)!);
  }
  return out;
}

List<Pack> _buildPacksFromDataset(ReuseBudgetDataset dataset) {
  final byPack = <String, List<ReuseBudgetPassage>>{};
  for (final p in dataset.passages) {
    (byPack[p.packId] ??= []).add(p);
  }
  final packs = <Pack>[];
  for (final entry in byPack.entries) {
    final first = entry.value.first;
    final b = PackBuilder(
      PackInfo(
        id: entry.key,
        title: first.title.isNotEmpty ? first.title : entry.key,
        author: first.author.isNotEmpty ? first.author : null,
        language: first.language,
        licence: Licence.parse(dataset.licence),
        attribution: dataset.attribution.isNotEmpty ? dataset.attribution : dataset.datasetId,
        source: 'study13:${dataset.datasetId}:${entry.key}',
      ),
    );
    for (final p in entry.value) {
      b.passage(p.ref);
      final toks = _tokenizeSimple(p.text);
      for (var i = 0; i < toks.length; i++) {
        b.token(toks[i], after: i == toks.length - 1 ? '.' : ' ');
      }
    }
    packs.add(Pack.open(b.build()));
  }
  return packs;
}

Float32List _normalizeVec(List<double> v) {
  final out = Float32List(v.length);
  var norm = 0.0;
  for (var i = 0; i < v.length; i++) {
    norm += v[i] * v[i];
  }
  final inv = norm > 0 ? 1.0 / math.sqrt(norm) : 0.0;
  for (var i = 0; i < v.length; i++) {
    out[i] = v[i] * inv;
  }
  return out;
}

double _dot(Float32List a, Float32List b) {
  final n = math.min(a.length, b.length);
  var s = 0.0;
  for (var i = 0; i < n; i++) {
    s += a[i] * b[i];
  }
  return s;
}

double _spanIou1D(int aStart, int aEnd, int bStart, int bEnd) {
  final inter = math.max(0, math.min(aEnd, bEnd) - math.max(aStart, bStart));
  final union = math.max(aEnd, bEnd) - math.min(aStart, bStart);
  if (union <= 0) return 0.0;
  return inter / union;
}

double? _candidateSpanIou(ReuseBudgetCandidate c, ReuseBudgetCase g) {
  if (!g.hasTokenOffsets ||
      c.targetStart == null ||
      c.targetEnd == null ||
      c.sourceStart == null ||
      c.sourceEnd == null) {
    return null;
  }
  final tIou = _spanIou1D(c.targetStart!, c.targetEnd!, g.targetStart!, g.targetEnd!);
  final sIou = _spanIou1D(c.sourceStart!, c.sourceEnd!, g.sourceStart!, g.sourceEnd!);
  return (tIou + sIou) / 2.0;
}

List<ReuseBudgetCandidate> _dedupAndSortCandidates(List<ReuseBudgetCandidate> raw) {
  final best = <String, ReuseBudgetCandidate>{};
  for (final c in raw) {
    if (c.targetPack == c.sourcePack && c.targetRef == c.sourceRef) continue;
    final prev = best[c.pairKey];
    if (prev == null || c.score > prev.score) {
      best[c.pairKey] = c;
    }
  }
  final out = best.values.toList()
    ..sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      return cmp != 0 ? cmp : a.pairKey.compareTo(b.pairKey);
    });
  return out;
}

ReuseBudgetChannelReport _scoreChannel({
  required String channelId,
  required String label,
  required List<ReuseBudgetCandidate> candidates,
  required List<ReuseBudgetCase> cases,
  required Set<String> eligibleTargets,
  required int reviewBudget,
  required double elapsedMs,
}) {
  // Restrict candidates strictly to eligible targets for apples-to-apples comparison.
  final filtered = _dedupAndSortCandidates([
    for (final c in candidates)
      if (eligibleTargets.contains(c.targetKey)) c,
  ]);

  final byTarget = <String, List<ReuseBudgetCandidate>>{};
  for (final c in filtered) {
    (byTarget[c.targetKey] ??= []).add(c);
  }
  for (final list in byTarget.values) {
    list.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      return cmp != 0 ? cmp : a.sourceKey.compareTo(b.sourceKey);
    });
  }

  final caseByPair = <String, ReuseBudgetCase>{for (final c in cases) c.pairKey: c};
  final positives = [
    for (final c in cases)
      if (c.judgment == ReuseBudgetJudgment.positive) c,
  ];
  final hardNegs = [
    for (final c in cases)
      if (c.judgment == ReuseBudgetJudgment.hardNegative) c,
  ];
  final sharedSrcs = [
    for (final c in cases)
      if (c.judgment == ReuseBudgetJudgment.sharedSource) c,
  ];

  // Global fixed-review-budget top-B slice.
  final topBudget = filtered.take(reviewBudget).toList();
  final budgetPairs = {for (final c in topBudget) c.pairKey};

  var posAtB = 0;
  var negAtB = 0;
  var sharedAtB = 0;
  var unjudgedAtB = 0;
  for (final c in topBudget) {
    final g = caseByPair[c.pairKey];
    if (g == null) {
      unjudgedAtB++;
    } else if (g.judgment == ReuseBudgetJudgment.positive) {
      posAtB++;
    } else if (g.judgment == ReuseBudgetJudgment.hardNegative) {
      negAtB++;
    } else {
      sharedAtB++;
    }
  }
  // Shared sources are excluded from the positive/negative precision denominator.
  final judgedAtB = posAtB + negAtB;

  // Per-target Recall@1, @5, @10, MRR, and span IoU across positives.
  var h1 = 0;
  var h5 = 0;
  var h10 = 0;
  var mrrSum = 0.0;
  var iouSum = 0.0;
  var iouCount = 0;

  for (final g in positives) {
    final ranked = byTarget[g.targetKey] ?? const [];
    final idx = ranked.indexWhere((c) => c.sourceKey == g.sourceKey);
    if (idx >= 0) {
      final rank = idx + 1;
      if (rank <= 1) h1++;
      if (rank <= 5) h5++;
      if (rank <= 10) h10++;
      mrrSum += 1.0 / rank;
      final iou = _candidateSpanIou(ranked[idx], g);
      if (iou != null) {
        iouSum += iou;
        iouCount++;
      }
    }
  }

  final negTriggered = hardNegs.where((n) => budgetPairs.contains(n.pairKey)).length;
  final sharedTriggered = sharedSrcs.where((s) => budgetPairs.contains(s.pairKey)).length;

  // Per-stratum breakdown preserving deterministic sorted order.
  final byStratum = <String, List<ReuseBudgetCase>>{};
  for (final c in cases) {
    (byStratum[c.stratum] ??= []).add(c);
  }
  final strata = <ReuseBudgetStratumMetrics>[];
  final sortedStrata = byStratum.keys.toList()..sort();
  for (final stratum in sortedStrata) {
    final group = byStratum[stratum]!;
    final kind = switch (group.first.judgment) {
      ReuseBudgetJudgment.positive => 'positive',
      ReuseBudgetJudgment.hardNegative => 'hard_negative',
      ReuseBudgetJudgment.sharedSource => 'shared_source',
    };
    var s1 = 0;
    var s5 = 0;
    var s10 = 0;
    var sMrr = 0.0;
    var sIouSum = 0.0;
    var sIouCount = 0;
    var sTrig = 0;
    for (final g in group) {
      if (g.judgment == ReuseBudgetJudgment.positive) {
        final ranked = byTarget[g.targetKey] ?? const [];
        final idx = ranked.indexWhere((c) => c.sourceKey == g.sourceKey);
        if (idx >= 0) {
          final rank = idx + 1;
          if (rank <= 1) s1++;
          if (rank <= 5) s5++;
          if (rank <= 10) s10++;
          sMrr += 1.0 / rank;
          final iou = _candidateSpanIou(ranked[idx], g);
          if (iou != null) {
            sIouSum += iou;
            sIouCount++;
          }
        }
      } else if (budgetPairs.contains(g.pairKey)) {
        sTrig++;
      }
    }
    strata.add(
      ReuseBudgetStratumMetrics(
        stratum: stratum,
        judgmentKind: kind,
        caseCount: group.length,
        hitsAt1: s1,
        hitsAt5: s5,
        hitsAt10: s10,
        recallAt1: WilsonInterval.compute(s1, group.length),
        recallAt5: WilsonInterval.compute(s5, group.length),
        recallAt10: WilsonInterval.compute(s10, group.length),
        mrr: group.isEmpty ? 0.0 : sMrr / group.length,
        meanSpanIou: sIouCount > 0 ? sIouSum / sIouCount : null,
        spanScoredCount: sIouCount,
        triggeredAtBudget: sTrig,
        falsePositiveRateAtBudget: WilsonInterval.compute(sTrig, group.length),
      ),
    );
  }

  return ReuseBudgetChannelReport(
    channelId: channelId,
    label: label,
    totalCandidates: filtered.length,
    reviewBudget: reviewBudget,
    reviewedCount: topBudget.length,
    positivesCount: positives.length,
    hardNegativesCount: hardNegs.length,
    sharedSourcesCount: sharedSrcs.length,
    recallAt1: WilsonInterval.compute(h1, positives.length),
    recallAt5: WilsonInterval.compute(h5, positives.length),
    recallAt10: WilsonInterval.compute(h10, positives.length),
    mrr: positives.isEmpty ? 0.0 : mrrSum / positives.length,
    judgedAtBudget: judgedAtB,
    positivesAtBudget: posAtB,
    hardNegativesAtBudget: negAtB,
    sharedSourcesAtBudget: sharedAtB,
    unjudgedAtBudget: unjudgedAtB,
    judgedPrecisionAtBudget: WilsonInterval.compute(posAtB, judgedAtB),
    hardNegativeFpRate: WilsonInterval.compute(negTriggered, hardNegs.length),
    sharedSourceTriggerRate: WilsonInterval.compute(sharedTriggered, sharedSrcs.length),
    meanSpanIou: iouCount > 0 ? iouSum / iouCount : null,
    spanScoredCount: iouCount,
    strata: strata,
    elapsedMs: elapsedMs,
  );
}

/// Runs the full `STUDY-13` fixed-review-budget evaluation across `lexical`,
/// `semantic_exact`, `semantic_hnsw` (on identical vectors), `hybrid` (RRF),
/// and an optional pinned external baseline (e.g. Passim).
ReuseBudgetEvaluationReport evaluateReuseAtBudget(
  ReuseBudgetDataset dataset, {
  ExternalReuseBaseline? externalBaseline,
  int reviewBudget = 10,
  int seed = 42,
  String? datasetPath,
  String? externalPath,
}) {
  final budget = reviewBudget.clamp(1, 500);
  // Top-10 diagnostics remain available at smaller budgets. At larger budgets,
  // a fixed top-10 semantic retrieval would silently discard reviewable pairs.
  final semanticDepth = math.max(10, budget);
  final eligibleTargets = {for (final c in dataset.cases) c.targetKey};
  final packs = _buildPacksFromDataset(dataset);
  final passageByKey = {for (final p in dataset.passages) p.key: p};

  // -------------------------------------------------------------------------
  // 1. Lexical channel (ReuseIndex char 4-gram + verbatim/fuzzy alignment)
  // -------------------------------------------------------------------------
  final swLex = Stopwatch()..start();
  final targetPackIds = {for (final c in dataset.cases) c.targetPack};
  final sourcePacks = [
    for (final p in packs)
      if (!targetPackIds.contains(p.info.id)) p,
  ];
  final targetPacks = [
    for (final p in packs)
      if (targetPackIds.contains(p.info.id)) p,
  ];

  final lexCandidates = <ReuseBudgetCandidate>[];
  if (sourcePacks.isNotEmpty && targetPacks.isNotEmpty) {
    final idxChar = ReuseIndex.build(
      sourcePacks,
      recipe: const ReuseRecipe(
        mode: ReuseMode.verbatim,
        minAlignedTokens: 3,
        feature: ReuseFeature.char,
        // Evaluation ranks unique passage pairs after collecting alignments.
        // A pack-level cap can starve eligible passages before that ranking.
        maxResults: 0x7fffffff,
      ),
    );
    final idxSurf = ReuseIndex.build(
      sourcePacks,
      recipe: const ReuseRecipe(
        mode: ReuseMode.verbatim,
        minAlignedTokens: 3,
        feature: ReuseFeature.surface,
        // Evaluation ranks unique passage pairs after collecting alignments.
        // A pack-level cap can starve eligible passages before that ranking.
        maxResults: 0x7fffffff,
      ),
    );
    for (final tPack in targetPacks) {
      bool isEligible(ReuseMatch m) => eligibleTargets.contains('${m.targetId}::${m.targetRef}');
      for (final m in [
        ...idxChar.scan(tPack, accept: isEligible),
        ...idxSurf.scan(tPack, accept: isEligible),
      ]) {
        // Convert pack-global token offsets to passage-local token offsets.
        final tPass = tPack.passageOf(m.targetStart);
        final tBase = tPack.start(tPass);
        final tLimit = tPack.end(tPass);
        final sPack = sourcePacks.firstWhere((p) => p.info.id == m.sourceId);
        final sPass = sPack.passageOf(m.sourceStart);
        final sBase = sPack.start(sPass);
        final sLimit = sPack.end(sPass);
        lexCandidates.add(
          ReuseBudgetCandidate(
            targetPack: m.targetId,
            targetRef: m.targetRef,
            sourcePack: m.sourceId,
            sourceRef: m.sourceRef,
            score: m.score,
            targetStart: m.targetStart - tBase,
            targetEnd: math.min(m.targetEnd, tLimit) - tBase,
            sourceStart: m.sourceStart - sBase,
            sourceEnd: math.min(m.sourceEnd, sLimit) - sBase,
          ),
        );
      }
    }
  }
  swLex.stop();
  final lexDeduplicated = _dedupAndSortCandidates(lexCandidates);

  // -------------------------------------------------------------------------
  // 2. Semantic Exact Cosine vs. Indexed HNSW (AnnSidecarIndex) on SAME vectors
  // -------------------------------------------------------------------------
  final vectorized = [
    for (final p in dataset.passages)
      if (p.vector.isNotEmpty) p,
  ];
  final dims = vectorized.isEmpty ? 0 : vectorized.first.vector.length;
  final hasVectors = dims > 0 && vectorized.every((p) => p.vector.length == dims);

  final exactCandidates = <ReuseBudgetCandidate>[];
  final hnswCandidates = <ReuseBudgetCandidate>[];
  var exactMs = 0.0;
  var hnswMs = 0.0;
  var annTop1Matches = 0;
  var annQueries = 0;
  var top5OverlapSum = 0.0;
  var top10OverlapSum = 0.0;
  var maxCosDelta = 0.0;
  var cosDeltaSum = 0.0;
  var cosDeltaCount = 0;

  if (hasVectors) {
    final normVecs = {for (final p in vectorized) p.key: _normalizeVec(p.vector)};
    final sourceVecs = [
      for (final p in vectorized)
        if (!targetPackIds.contains(p.packId)) p,
    ];
    final targetVecs = [
      for (final p in vectorized)
        if (eligibleTargets.contains(p.key)) p,
    ];

    // Build AnnSidecarIndex over source passages using the exact same vectors.
    final bySourcePack = <String, List<ReuseBudgetPassage>>{};
    for (final p in sourceVecs) {
      (bySourcePack[p.packId] ??= []).add(p);
    }
    final annInput =
        <
          String,
          ({String sha256, List<({int passage, int start, int end, Float32List vector})> pieces})
        >{};
    final packPassagesByIndex = <String, List<ReuseBudgetPassage>>{};
    for (final e in bySourcePack.entries) {
      packPassagesByIndex[e.key] = e.value;
      annInput[e.key] = (
        sha256: sha256Hex(utf8.encode(e.key)).substring(0, 12),
        pieces: [
          for (var i = 0; i < e.value.length; i++)
            (passage: i, start: 0, end: 1, vector: normVecs[e.value[i].key]!),
        ],
      );
    }
    final annBuilt = AnnSidecarIndex.build(annInput, seed: seed);

    for (final t in targetVecs) {
      final qv = normVecs[t.key]!;
      annQueries++;

      // Exact brute-force cosine
      final swE = Stopwatch()..start();
      final exactForT = <ReuseBudgetCandidate>[];
      for (final s in sourceVecs) {
        final sim = _dot(qv, normVecs[s.key]!);
        if (sim >= 0.40) {
          exactForT.add(
            ReuseBudgetCandidate(
              targetPack: t.packId,
              targetRef: t.ref,
              sourcePack: s.packId,
              sourceRef: s.ref,
              score: sim,
            ),
          );
        }
      }
      exactForT.sort((a, b) {
        final score = b.score.compareTo(a.score);
        return score != 0 ? score : a.sourceKey.compareTo(b.sourceKey);
      });
      swE.stop();
      exactMs += swE.elapsedMicroseconds / 1000.0;
      exactCandidates.addAll(exactForT.take(semanticDepth));

      // Indexed HNSW on the exact same vectors
      final swH = Stopwatch()..start();
      final rawHnsw = annBuilt.index.search(qv, k: semanticDepth, minCosine: 0.40);
      final hnswForT = <ReuseBudgetCandidate>[];
      for (final hit in rawHnsw) {
        final pList = packPassagesByIndex[hit.packId];
        if (pList == null || hit.passage < 0 || hit.passage >= pList.length) continue;
        final sp = pList[hit.passage];
        hnswForT.add(
          ReuseBudgetCandidate(
            targetPack: t.packId,
            targetRef: t.ref,
            sourcePack: sp.packId,
            sourceRef: sp.ref,
            score: hit.cosine,
          ),
        );
      }
      swH.stop();
      hnswMs += swH.elapsedMicroseconds / 1000.0;
      hnswCandidates.addAll(hnswForT);

      // Exact vs. HNSW agreement metrics
      if (exactForT.isNotEmpty && hnswForT.isNotEmpty) {
        if (exactForT.first.sourceKey == hnswForT.first.sourceKey) {
          annTop1Matches++;
        }
        final exactBySource = {for (final c in exactForT) c.sourceKey: c.score};
        for (final h in hnswForT) {
          final eScore = exactBySource[h.sourceKey];
          if (eScore != null) {
            final d = (h.score - eScore).abs();
            if (d > maxCosDelta) maxCosDelta = d;
            cosDeltaSum += d;
            cosDeltaCount++;
          }
        }
      } else if (exactForT.isEmpty && hnswForT.isEmpty) {
        annTop1Matches++;
      }

      double overlapAt(int k) {
        final eSet = {for (final c in exactForT.take(k)) c.sourceKey};
        final hSet = {for (final c in hnswForT.take(k)) c.sourceKey};
        final union = {...eSet, ...hSet};
        if (union.isEmpty) return 1.0;
        return eSet.intersection(hSet).length / union.length;
      }

      top5OverlapSum += overlapAt(5);
      top10OverlapSum += overlapAt(10);
    }
  }
  final exactDedup = _dedupAndSortCandidates(exactCandidates);
  final hnswDedup = _dedupAndSortCandidates(hnswCandidates);

  // -------------------------------------------------------------------------
  // 3. Hybrid channel (Reciprocal Rank Fusion of lexical + semantic_exact)
  // -------------------------------------------------------------------------
  final swHyb = Stopwatch()..start();
  const rrfK = 20.0;
  final lexByTarget = <String, List<ReuseBudgetCandidate>>{};
  for (final c in lexDeduplicated) {
    (lexByTarget[c.targetKey] ??= []).add(c);
  }
  final semByTarget = <String, List<ReuseBudgetCandidate>>{};
  for (final c in exactDedup) {
    (semByTarget[c.targetKey] ??= []).add(c);
  }
  final hybridCandidates = <ReuseBudgetCandidate>[];
  for (final tKey in eligibleTargets) {
    final lList = lexByTarget[tKey] ?? const [];
    final sList = semByTarget[tKey] ?? const [];
    final fusedScore = <String, double>{};
    final exemplar = <String, ReuseBudgetCandidate>{};
    for (var i = 0; i < lList.length; i++) {
      final c = lList[i];
      // Favor lexical when verbatim/char alignment is strong (weight 1.15).
      fusedScore[c.pairKey] = (fusedScore[c.pairKey] ?? 0.0) + 1.15 / (rrfK + i + 1);
      exemplar[c.pairKey] = c;
    }
    for (var i = 0; i < sList.length; i++) {
      final c = sList[i];
      fusedScore[c.pairKey] = (fusedScore[c.pairKey] ?? 0.0) + 1.0 / (rrfK + i + 1);
      exemplar.putIfAbsent(c.pairKey, () => c);
    }
    for (final e in fusedScore.entries) {
      final base = exemplar[e.key]!;
      hybridCandidates.add(
        ReuseBudgetCandidate(
          targetPack: base.targetPack,
          targetRef: base.targetRef,
          sourcePack: base.sourcePack,
          sourceRef: base.sourceRef,
          score: e.value,
          targetStart: base.targetStart,
          targetEnd: base.targetEnd,
          sourceStart: base.sourceStart,
          sourceEnd: base.sourceEnd,
        ),
      );
    }
  }
  swHyb.stop();
  final hybridDedup = _dedupAndSortCandidates(hybridCandidates);

  // -------------------------------------------------------------------------
  // 4. Score every channel on the exact same eligible cases
  // -------------------------------------------------------------------------
  final channelList = <ReuseBudgetChannelReport>[
    _scoreChannel(
      channelId: 'lexical',
      label: 'Lexical (ReuseIndex)',
      candidates: lexDeduplicated,
      cases: dataset.cases,
      eligibleTargets: eligibleTargets,
      reviewBudget: budget,
      elapsedMs: swLex.elapsedMicroseconds / 1000.0,
    ),
    _scoreChannel(
      channelId: 'semantic_exact',
      label: 'Semantic (Exact Cosine)',
      candidates: exactDedup,
      cases: dataset.cases,
      eligibleTargets: eligibleTargets,
      reviewBudget: budget,
      elapsedMs: exactMs,
    ),
    _scoreChannel(
      channelId: 'semantic_hnsw',
      label: 'Semantic (HNSW Index)',
      candidates: hnswDedup,
      cases: dataset.cases,
      eligibleTargets: eligibleTargets,
      reviewBudget: budget,
      elapsedMs: hnswMs,
    ),
    _scoreChannel(
      channelId: 'hybrid',
      label: 'Hybrid (Lexical + Semantic RRF)',
      candidates: hybridDedup,
      cases: dataset.cases,
      eligibleTargets: eligibleTargets,
      reviewBudget: budget,
      elapsedMs: (swLex.elapsedMicroseconds + swHyb.elapsedMicroseconds) / 1000.0 + exactMs,
    ),
  ];

  final candidatesByChannel = <String, List<ReuseBudgetCandidate>>{
    'lexical': lexDeduplicated,
    'semantic_exact': exactDedup,
    'semantic_hnsw': hnswDedup,
    'hybrid': hybridDedup,
  };

  if (externalBaseline != null) {
    final extDedup = _dedupAndSortCandidates(externalBaseline.candidates);
    channelList.add(
      _scoreChannel(
        channelId: 'external',
        label: 'External (${externalBaseline.toolName} ${externalBaseline.toolVersion})',
        candidates: extDedup,
        cases: dataset.cases,
        eligibleTargets: eligibleTargets,
        reviewBudget: budget,
        elapsedMs: 0.0,
      ),
    );
    candidatesByChannel['external'] = extDedup;
  }

  // Exact vs. HNSW summary comparison
  final semExactRep = channelList[1];
  final semHnswRep = channelList[2];
  final annVsExact = AnnVsExactVectorComparison(
    available: hasVectors && annQueries > 0,
    queryCount: annQueries,
    vectorDims: dims,
    top1Agreement: WilsonInterval.compute(annTop1Matches, annQueries),
    top5Overlap: annQueries == 0 ? 0.0 : top5OverlapSum / annQueries,
    top10Overlap: annQueries == 0 ? 0.0 : top10OverlapSum / annQueries,
    maxCosineDelta: maxCosDelta,
    meanCosineDelta: cosDeltaCount == 0 ? 0.0 : cosDeltaSum / cosDeltaCount,
    recallAt5Delta: semHnswRep.recallAt5.point - semExactRep.recallAt5.point,
    recallAt10Delta: semHnswRep.recallAt10.point - semExactRep.recallAt10.point,
    exactMs: exactMs,
    hnswMs: hnswMs,
  );

  // -------------------------------------------------------------------------
  // 5. Side-by-side misses & competing sources diagnostic across all channels
  // -------------------------------------------------------------------------
  final caseByPair = {for (final c in dataset.cases) c.pairKey: c};
  final misses = <ReuseMissDiagnostic>[];

  for (final g in dataset.cases) {
    final perChannel = <ChannelCaseDiagnostic>[];
    var interesting = false;
    var anyLexMiss = false;
    var anyTriggeredNeg = false;

    for (final ch in channelList) {
      final allCands = candidatesByChannel[ch.channelId] ?? const [];
      final topBudgetPairs = {for (final c in allCands.take(budget)) c.pairKey};
      final ranked = [
        for (final c in allCands)
          if (c.targetKey == g.targetKey) c,
      ]..sort((a, b) => b.score.compareTo(a.score));
      final idx = ranked.indexWhere((c) => c.sourceKey == g.sourceKey);
      final rank = idx >= 0 ? idx + 1 : null;
      final score = idx >= 0 ? ranked[idx].score : null;

      final String outcome;
      if (g.judgment == ReuseBudgetJudgment.positive) {
        if (rank != null && rank <= 5) {
          outcome = 'hit@$rank';
        } else if (rank != null) {
          outcome = 'below_top5@$rank';
          interesting = true;
          if (ch.channelId == 'lexical') anyLexMiss = true;
        } else {
          outcome = 'missed';
          interesting = true;
          if (ch.channelId == 'lexical') anyLexMiss = true;
        }
      } else if (g.judgment == ReuseBudgetJudgment.hardNegative) {
        if (topBudgetPairs.contains(g.pairKey)) {
          outcome = 'triggered_negative@${rank ?? 0}';
          interesting = true;
          anyTriggeredNeg = true;
        } else {
          outcome = 'clean_reject';
        }
      } else {
        if (topBudgetPairs.contains(g.pairKey)) {
          outcome = 'triggered_shared_source@${rank ?? 0}';
          interesting = true;
        } else {
          outcome = 'excluded_shared_source';
        }
      }

      final competitors = <CompetingSourceHit>[];
      for (var i = 0; i < math.min(3, ranked.length); i++) {
        final c = ranked[i];
        final other = caseByPair[c.pairKey];
        final disp = c.sourceKey == g.sourceKey
            ? (g.judgment == ReuseBudgetJudgment.positive
                  ? 'expected_gold'
                  : g.judgment == ReuseBudgetJudgment.sharedSource
                  ? 'shared_source'
                  : 'hard_negative')
            : other == null
            ? 'unjudged'
            : switch (other.judgment) {
                ReuseBudgetJudgment.positive => 'other_positive',
                ReuseBudgetJudgment.hardNegative => 'hard_negative',
                ReuseBudgetJudgment.sharedSource => 'shared_source',
              };
        competitors.add(
          CompetingSourceHit(
            rank: i + 1,
            sourcePack: c.sourcePack,
            sourceRef: c.sourceRef,
            score: c.score,
            disposition: disp,
          ),
        );
      }

      perChannel.add(
        ChannelCaseDiagnostic(
          channelId: ch.channelId,
          outcome: outcome,
          goldRank: rank,
          goldScore: score,
          competingSources: competitors,
        ),
      );
    }

    if (interesting) {
      final tag = g.judgment == ReuseBudgetJudgment.sharedSource
          ? 'competing_shared_source'
          : anyTriggeredNeg
          ? (g.stratum == 'boilerplate' ? 'boilerplate_distractor' : 'topical_distractor')
          : (g.stratum == 'translated_pair' && anyLexMiss)
          ? 'cross_lingual_lexical_gap'
          : (g.stratum == 'paraphrase' && anyLexMiss)
          ? 'paraphrase_lexical_gap'
          : (g.stratum == 'ocr_noise' && anyLexMiss)
          ? 'ocr_lexical_drop'
          : 'ranked_below_cutoff';

      // Preserve passage language metadata note without leaking private user text.
      final targetLang = passageByKey[g.targetKey]?.language ?? '';
      final sourceLang = passageByKey[g.sourceKey]?.language ?? '';
      final langNote = targetLang.isNotEmpty && sourceLang.isNotEmpty && targetLang != sourceLang
          ? '[$targetLang↔$sourceLang] ${g.adjudicationNote}'.trim()
          : g.adjudicationNote;

      misses.add(
        ReuseMissDiagnostic(
          caseId: g.caseId,
          targetPack: g.targetPack,
          targetRef: g.targetRef,
          expectedSourcePack: g.sourcePack,
          expectedSourceRef: g.sourceRef,
          stratum: g.stratum,
          judgment: g.judgment,
          diagnosticTag: tag,
          byChannel: perChannel,
          adjudicationNote: langNote,
        ),
      );
    }
  }

  final dsArg = datasetPath == null ? '--dataset=builtin' : '--dataset=@$datasetPath';
  final extArg = externalPath == null ? '' : ' --external=@$externalPath';
  return ReuseBudgetEvaluationReport(
    datasetId: dataset.datasetId,
    datasetVersion: dataset.version,
    evidenceKind: dataset.evidenceKind,
    licence: dataset.licence,
    attribution: dataset.attribution,
    split: dataset.split,
    reviewBudget: budget,
    seed: seed,
    channels: channelList,
    annVsExact: annVsExact,
    missesAndCompetitors: misses,
    exclusions: dataset.exclusions,
    externalBaseline: externalBaseline,
    reproducibleCommand:
        'folio reuse-budget $dsArg$extArg --budget=$budget --seed=$seed --format=markdown',
  );
}

// ---------------------------------------------------------------------------
// Built-in Rights-Cleared CC0 Multi-Stratum Latin + Translated Panel
// ---------------------------------------------------------------------------

/// Built-in CC0 multi-stratum `STUDY-13` evaluation dataset covering Latin
/// direct quotations, OCR-noisy print Latin, Latin paraphrases, a Latin↔English
/// translated pair (`ARI-06` style), shared-source controls, scholastic
/// boilerplate, and topical-overlap hard negatives.
ReuseBudgetDataset builtinStudy13Dataset() {
  // 8-dimensional unit-normalized deterministic concept-space vectors so both
  // exact brute-force cosine and HNSW AnnSidecarIndex run offline reproducibly.
  // Axes: [0]=wisdom/light, [1]=justice/law, [2]=soul/intellect, [3]=creation/order,
  //       [4]=civic/virtue, [5]=boiler/formula, [6]=shared_psalm, [7]=distractor.
  const passages = <ReuseBudgetPassage>[
    // --- SOURCE WORKS ---
    ReuseBudgetPassage(
      packId: 'src_sapientia_la',
      ref: '1.1',
      language: 'la',
      role: 'source',
      title: 'De Sapientia Antiqua (CC0 Held-Out Source)',
      author: 'Auctor Primus',
      text:
          'Sapientia prima illuminat intellectum humanum et ordinat rationem ad veritatem perpetuam.',
      vector: [0.92, 0.05, 0.35, 0.10, 0.04, 0.00, 0.05, 0.00],
    ),
    ReuseBudgetPassage(
      packId: 'src_sapientia_la',
      ref: '1.2',
      language: 'la',
      role: 'source',
      title: 'De Sapientia Antiqua (CC0 Held-Out Source)',
      author: 'Auctor Primus',
      text: 'Iustitia vera servat pacem civitatis et defendit populum contra iniuriam tyrannorum.',
      vector: [0.06, 0.94, 0.05, 0.04, 0.32, 0.00, 0.02, 0.00],
    ),
    ReuseBudgetPassage(
      packId: 'src_sapientia_la',
      ref: '2.1',
      language: 'la',
      role: 'source',
      title: 'De Sapientia Antiqua (CC0 Held-Out Source)',
      author: 'Auctor Primus',
      text:
          'Anima rationalis contemplatur formas aeternas sine corporeo organo per lumen intellectus.',
      vector: [0.22, 0.04, 0.95, 0.12, 0.03, 0.00, 0.04, 0.00],
    ),
    ReuseBudgetPassage(
      packId: 'src_sapientia_la',
      ref: '2.2',
      language: 'la',
      role: 'source',
      title: 'De Sapientia Antiqua (CC0 Held-Out Source)',
      author: 'Auctor Primus',
      text: 'Ordo universi procedit ab uno principio immobili quod movet omnia sicut desideratum.',
      vector: [0.14, 0.03, 0.12, 0.96, 0.05, 0.00, 0.04, 0.00],
    ),
    ReuseBudgetPassage(
      packId: 'src_chronica_la',
      ref: '3.1',
      language: 'la',
      role: 'source',
      title: 'Chronica Scholastica (CC0 Distractor Source)',
      author: 'Auctor Secundus',
      text: 'Incipit liber tertius in nomine domini nostri amen explicit prologus caput primum.',
      vector: [0.02, 0.02, 0.02, 0.02, 0.02, 0.99, 0.02, 0.02],
    ),
    ReuseBudgetPassage(
      packId: 'src_chronica_la',
      ref: '3.2',
      language: 'la',
      role: 'source',
      title: 'Chronica Scholastica (CC0 Distractor Source)',
      author: 'Auctor Secundus',
      text:
          'Ratio dialectica dividit syllogismum demonstrativum per figuras et modos in schola logicorum.',
      vector: [0.58, 0.08, 0.44, 0.10, 0.06, 0.02, 0.03, 0.66],
    ),
    ReuseBudgetPassage(
      packId: 'src_psalter_common_la',
      ref: 'Ps.110.10',
      language: 'la',
      role: 'shared_antecedent',
      title: 'Shared Antecedent Proverbium (CC0 Control)',
      author: 'Fons Communis',
      text: 'Initium sapientiae timor domini intellectus bonus omnibus facientibus eum.',
      vector: [0.30, 0.04, 0.18, 0.06, 0.04, 0.05, 0.93, 0.00],
    ),
    ReuseBudgetPassage(
      packId: 'src_sibling_commentary_la',
      ref: '4.1',
      language: 'la',
      role: 'source',
      title: 'Commentarium Fratris (CC0 Shared-Source Control)',
      author: 'Auctor Tertius',
      text:
          'Nam scriptum est initium sapientiae timor domini intellectus bonus omnibus facientibus eum.',
      vector: [0.31, 0.04, 0.19, 0.06, 0.04, 0.06, 0.92, 0.00],
    ),

    // --- TARGET WORKS (Latin held-out + English translated target) ---
    ReuseBudgetPassage(
      packId: 'tgt_tractatus_la',
      ref: 'T.1',
      language: 'la',
      role: 'target',
      title: 'Tractatus Posterior (CC0 Held-Out Target)',
      author: 'Magister Quartus',
      text:
          'Hic dicendum quod sapientia prima illuminat intellectum humanum et ordinat rationem ad veritatem perpetuam.',
      vector: [0.91, 0.05, 0.36, 0.11, 0.04, 0.01, 0.05, 0.00],
    ),
    ReuseBudgetPassage(
      packId: 'tgt_tractatus_la',
      ref: 'T.4',
      language: 'la',
      role: 'target',
      title: 'Tractatus Posterior (CC0 Held-Out Target)',
      author: 'Magister Quartus',
      // Scholastic boilerplate incipit/explicit formula (hard negative)
      text: 'Incipit liber tertius in nomine domini nostri amen explicit prologus caput primum.',
      vector: [0.02, 0.02, 0.02, 0.02, 0.02, 0.99, 0.02, 0.02],
    ),
    ReuseBudgetPassage(
      packId: 'tgt_tractatus_la',
      ref: 'T.2',
      language: 'la',
      role: 'target',
      title: 'Tractatus Posterior (CC0 Held-Out Target)',
      author: 'Magister Quartus',
      // OCR-degraded print variant: I/J, u/v, s/f, rn/m, dropped letters
      text: 'Ivftitia vera fervat pacem ciuitatis et defendit popvlvm contra inivriam tyrannorvm.',
      vector: [0.06, 0.93, 0.05, 0.04, 0.33, 0.00, 0.02, 0.00],
    ),
    ReuseBudgetPassage(
      packId: 'tgt_tractatus_la',
      ref: 'T.3',
      language: 'la',
      role: 'target',
      title: 'Tractatus Posterior (CC0 Held-Out Target)',
      author: 'Magister Quartus',
      // Conceptual paraphrase with very low surface lexical overlap
      text:
          'Mens incorporea species immutabiles absque instrumento sensibili claritate mentis intuetur.',
      vector: [0.23, 0.04, 0.94, 0.13, 0.03, 0.00, 0.04, 0.01],
    ),
    ReuseBudgetPassage(
      packId: 'tgt_tractatus_la',
      ref: 'T.5',
      language: 'la',
      role: 'target',
      title: 'Tractatus Posterior (CC0 Held-Out Target)',
      author: 'Magister Quartus',
      // Topical overlap (same philosophical vocabulary, different argument — hard negative)
      text:
          'Syllogismus dialecticus in schola disputatur sed alia quaestio de grammatica proponitur.',
      vector: [0.55, 0.08, 0.42, 0.10, 0.06, 0.02, 0.03, 0.69],
    ),
    ReuseBudgetPassage(
      packId: 'tgt_tractatus_la',
      ref: 'T.6',
      language: 'la',
      role: 'target',
      title: 'Tractatus Posterior (CC0 Held-Out Target)',
      author: 'Magister Quartus',
      // Independently cites the same shared proverb as src_sibling_commentary_la
      text:
          'Sicut legitur initium sapientiae timor domini intellectus bonus omnibus facientibus eum.',
      vector: [0.30, 0.04, 0.18, 0.06, 0.04, 0.05, 0.93, 0.00],
    ),
    ReuseBudgetPassage(
      packId: 'tgt_translation_en',
      ref: 'E.1',
      language: 'en',
      role: 'target',
      title: 'English Philosophical Treatise (CC0 Cross-Lingual Target)',
      author: 'Translator Quintus',
      // Translated parallel of src_sapientia_la::2.2 (zero Latin lexical overlap)
      text:
          'The order of the universe proceeds from one unmoved first principle which moves all things as desired.',
      vector: [0.15, 0.03, 0.12, 0.95, 0.05, 0.00, 0.04, 0.00],
    ),
    ReuseBudgetPassage(
      packId: 'tgt_translation_en',
      ref: 'E.2',
      language: 'en',
      role: 'target',
      title: 'English Philosophical Treatise (CC0 Cross-Lingual Target)',
      author: 'Translator Quintus',
      // Translated parallel of src_sapientia_la::1.1
      text:
          'First wisdom illuminates the human intellect and directs reason toward perpetual truth.',
      vector: [0.91, 0.05, 0.36, 0.10, 0.04, 0.00, 0.05, 0.00],
    ),
  ];

  const cases = <ReuseBudgetCase>[
    ReuseBudgetCase(
      caseId: 'lat_verbatim_1',
      targetPack: 'tgt_tractatus_la',
      targetRef: 'T.1',
      sourcePack: 'src_sapientia_la',
      sourceRef: '1.1',
      stratum: 'verbatim',
      judgment: ReuseBudgetJudgment.positive,
      targetStart: 3,
      targetEnd: 14,
      sourceStart: 0,
      sourceEnd: 11,
      adjudicationNote: 'Direct Latin quotation after scholastic introducer "Hic dicendum quod".',
    ),
    ReuseBudgetCase(
      caseId: 'lat_ocr_noise_1',
      targetPack: 'tgt_tractatus_la',
      targetRef: 'T.2',
      sourcePack: 'src_sapientia_la',
      sourceRef: '1.2',
      stratum: 'ocr_noise',
      judgment: ReuseBudgetJudgment.positive,
      targetStart: 0,
      targetEnd: 11,
      sourceStart: 0,
      sourceEnd: 11,
      adjudicationNote: 'Historical print OCR deformation (u/v, i/j, long-s/f) of Latin source.',
    ),
    ReuseBudgetCase(
      caseId: 'lat_paraphrase_1',
      targetPack: 'tgt_tractatus_la',
      targetRef: 'T.3',
      sourcePack: 'src_sapientia_la',
      sourceRef: '2.1',
      stratum: 'paraphrase',
      judgment: ReuseBudgetJudgment.positive,
      adjudicationNote:
          'Conceptual Latin paraphrase with synonym substitution (no exact token span).',
    ),
    ReuseBudgetCase(
      caseId: 'tr_pair_la_en_1',
      targetPack: 'tgt_translation_en',
      targetRef: 'E.1',
      sourcePack: 'src_sapientia_la',
      sourceRef: '2.2',
      stratum: 'translated_pair',
      judgment: ReuseBudgetJudgment.positive,
      adjudicationNote: 'Latin→English translated parallel (ARI-06 cross-lingual stratum).',
    ),
    ReuseBudgetCase(
      caseId: 'tr_pair_la_en_2',
      targetPack: 'tgt_translation_en',
      targetRef: 'E.2',
      sourcePack: 'src_sapientia_la',
      sourceRef: '1.1',
      stratum: 'translated_pair',
      judgment: ReuseBudgetJudgment.positive,
      adjudicationNote: 'Latin→English translated parallel of wisdom/intellect source.',
    ),
    ReuseBudgetCase(
      caseId: 'hn_boilerplate_1',
      targetPack: 'tgt_tractatus_la',
      targetRef: 'T.4',
      sourcePack: 'src_chronica_la',
      sourceRef: '3.1',
      stratum: 'boilerplate',
      judgment: ReuseBudgetJudgment.hardNegative,
      adjudicationNote: 'Generic incipit/explicit liturgical formula; not literary borrowing.',
    ),
    ReuseBudgetCase(
      caseId: 'hn_topical_1',
      targetPack: 'tgt_tractatus_la',
      targetRef: 'T.5',
      sourcePack: 'src_chronica_la',
      sourceRef: '3.2',
      stratum: 'topical_overlap',
      judgment: ReuseBudgetJudgment.hardNegative,
      adjudicationNote: 'Shared scholastic logic vocabulary without passage reuse.',
    ),
    ReuseBudgetCase(
      caseId: 'shared_source_1',
      targetPack: 'tgt_tractatus_la',
      targetRef: 'T.6',
      sourcePack: 'src_sibling_commentary_la',
      sourceRef: '4.1',
      stratum: 'shared_source',
      judgment: ReuseBudgetJudgment.sharedSource,
      commonSourceId: 'src_psalter_common_la::Ps.110.10',
      adjudicationNote:
          'Both witnesses independently quote Ps. 110:10; excluded from direct borrowing.',
    ),
  ];

  return const ReuseBudgetDataset(
    datasetId: 'crispfolio-study-13-reuse-budget-v1',
    version: '1.0.0',
    evidenceKind: BenchmarkEvidenceKind.syntheticRegression,
    licence: 'CC0-1.0',
    attribution: 'CrispFolio STUDY-13 Multi-Stratum Adjudicated Evaluation Panel (CC0-1.0)',
    split: 'held_out',
    vectorModel: 'pinned-8d-concept-unit-vectors-v1',
    passages: passages,
    cases: cases,
    exclusions: [
      'Shared-source sibling pair (shared_source_1) is tracked separately from positive direct borrowing and hard-negative false positives.',
      'Built-in CC0 panel exercises all STUDY-13 strata offline; supply an external held-out adjudicated JSON + Passim export for empirical corpus claims.',
    ],
  );
}

/// Built-in pinned Passim-format external baseline corresponding to
/// [builtinStudy13Dataset] (n-gram lexical alignment: high precision on exact
/// Latin & shared-source strings, sensitive to severe OCR and blind to
/// cross-lingual translation & conceptual paraphrase).
ExternalReuseBaseline builtinStudy13PassimBaseline() {
  const cands = <ReuseBudgetCandidate>[
    ReuseBudgetCandidate(
      targetPack: 'tgt_tractatus_la',
      targetRef: 'T.1',
      sourcePack: 'src_sapientia_la',
      sourceRef: '1.1',
      score: 0.96,
      targetStart: 3,
      targetEnd: 13,
      sourceStart: 0,
      sourceEnd: 10,
    ),
    // Passim boilerplate hit (demonstrates boilerplate hard-negative trigger)
    ReuseBudgetCandidate(
      targetPack: 'tgt_tractatus_la',
      targetRef: 'T.4',
      sourcePack: 'src_chronica_la',
      sourceRef: '3.1',
      score: 0.95,
      targetStart: 0,
      targetEnd: 11,
      sourceStart: 0,
      sourceEnd: 11,
    ),
    // Passim shared-source sibling hit
    ReuseBudgetCandidate(
      targetPack: 'tgt_tractatus_la',
      targetRef: 'T.6',
      sourcePack: 'src_sibling_commentary_la',
      sourceRef: '4.1',
      score: 0.89,
      targetStart: 2,
      targetEnd: 11,
      sourceStart: 3,
      sourceEnd: 12,
    ),
    // Passim shared antecedent hit
    ReuseBudgetCandidate(
      targetPack: 'tgt_tractatus_la',
      targetRef: 'T.6',
      sourcePack: 'src_psalter_common_la',
      sourceRef: 'Ps.110.10',
      score: 0.88,
      targetStart: 2,
      targetEnd: 11,
      sourceStart: 0,
      sourceEnd: 9,
    ),
    // Passim partial OCR hit
    ReuseBudgetCandidate(
      targetPack: 'tgt_tractatus_la',
      targetRef: 'T.2',
      sourcePack: 'src_sapientia_la',
      sourceRef: '1.2',
      score: 0.61,
      targetStart: 2,
      targetEnd: 8,
      sourceStart: 2,
      sourceEnd: 8,
    ),
  ];
  final canonical = jsonEncode([
    for (final c in cands)
      {
        'target_pack': c.targetPack,
        'target_ref': c.targetRef,
        'source_pack': c.sourcePack,
        'source_ref': c.sourceRef,
        'score': c.score,
      },
  ]);
  return ExternalReuseBaseline(
    toolName: 'Passim-format',
    toolVersion: 'v0.3-ref',
    datasetId: 'crispfolio-study-13-reuse-budget-v1',
    candidates: cands,
    parameters: const {'n': 5, 'min_match': 3, 'min_align': 20},
    rawSha256: sha256Hex(utf8.encode(canonical)),
  );
}
