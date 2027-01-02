import 'dart:convert';
import 'dart:math' as math;

import 'methods_appendix.dart';
import 'pack.dart';
import 'text_reuse.dart';

// ---------------------------------------------------------------------------
// Independent Annotation, Blinded Review & Multi-Reviewer Adjudication
// (STUDY-06) — Pure Dart, zero dart:io
// ---------------------------------------------------------------------------

double _round4(double v) => v.isFinite ? (v * 10000).roundToDouble() / 10000 : 0.0;

String _csvCell(String s) {
  if (s.contains(',') || s.contains('"') || s.contains('\n') || s.contains('\r')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

/// Deterministic stable span identifier for a directed candidate pair.
String stableReuseSpanId({
  required String sourceId,
  required int sourceStart,
  required int sourceEnd,
  required String targetId,
  required int targetStart,
  required int targetEnd,
}) => 'span:$sourceId:$sourceStart-$sourceEnd->$targetId:$targetStart-$targetEnd';

/// One candidate item in a blinded (or unblinded) offline scholarly review set.
class BlindedReviewItem {
  const BlindedReviewItem({
    required this.itemId,
    required this.spanId,
    required this.sourceId,
    required this.sourceRef,
    required this.sourceStart,
    required this.sourceEnd,
    required this.sourceText,
    required this.targetId,
    required this.targetRef,
    required this.targetStart,
    required this.targetEnd,
    required this.targetText,
    required this.sourceSha256,
    required this.targetSha256,
    this.detectorTier,
    this.detectorScore,
  });

  final String itemId;
  final String spanId;
  final String sourceId;
  final String sourceRef;
  final int sourceStart;
  final int sourceEnd;
  final String sourceText;
  final String targetId;
  final String targetRef;
  final int targetStart;
  final int targetEnd;
  final String targetText;
  final String sourceSha256;
  final String targetSha256;

  /// Omitted when `blinded == true` during export.
  final String? detectorTier;
  final double? detectorScore;

  Map<String, Object?> toJson({bool blinded = true}) => {
    'item_id': itemId,
    'span_id': spanId,
    'source_id': sourceId,
    'source_ref': sourceRef,
    'source_start': sourceStart,
    'source_end': sourceEnd,
    'source_text': sourceText,
    'target_id': targetId,
    'target_ref': targetRef,
    'target_start': targetStart,
    'target_end': targetEnd,
    'target_text': targetText,
    'source_sha256': sourceSha256,
    'target_sha256': targetSha256,
    if (!blinded && detectorTier != null) 'detector_tier': detectorTier,
    if (!blinded && detectorScore != null) 'detector_score': _round4(detectorScore!),
  };
}

/// Builds a deterministically shuffled blinded review packet from candidate
/// [matches], stamping each item with a stable span ID and pack SHA-256 digests
/// so edition changes can be detected when offline reviewers return decisions.
List<BlindedReviewItem> buildBlindedReviewSet(
  List<ReuseMatch> matches,
  Map<String, Pack> packsById, {
  int seed = 42,
  bool shuffle = true,
}) {
  final shas = <String, String>{for (final e in packsById.entries) e.key: sha256Hex(e.value.bytes)};
  final order = List<int>.generate(matches.length, (i) => i);
  if (shuffle && order.length > 1) {
    final rng = math.Random(seed);
    for (var i = order.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final tmp = order[i];
      order[i] = order[j];
      order[j] = tmp;
    }
  }
  final out = <BlindedReviewItem>[];
  for (var idx = 0; idx < order.length; idx++) {
    final m = matches[order[idx]];
    final spanId = stableReuseSpanId(
      sourceId: m.sourceId,
      sourceStart: m.sourceStart,
      sourceEnd: m.sourceEnd,
      targetId: m.targetId,
      targetStart: m.targetStart,
      targetEnd: m.targetEnd,
    );
    out.add(
      BlindedReviewItem(
        itemId: 'R-${(idx + 1).toString().padLeft(4, '0')}',
        spanId: spanId,
        sourceId: m.sourceId,
        sourceRef: m.sourceRef,
        sourceStart: m.sourceStart,
        sourceEnd: m.sourceEnd,
        sourceText: m.sourceText,
        targetId: m.targetId,
        targetRef: m.targetRef,
        targetStart: m.targetStart,
        targetEnd: m.targetEnd,
        targetText: m.targetText,
        sourceSha256: shas[m.sourceId] ?? '',
        targetSha256: shas[m.targetId] ?? '',
        detectorTier: m.tier,
        detectorScore: m.score,
      ),
    );
  }
  return out;
}

/// Formats a blinded review set as JSONL (one item per line).
String exportBlindedReviewJsonl(List<BlindedReviewItem> items, {bool blinded = true}) =>
    [for (final i in items) jsonEncode(i.toJson(blinded: blinded))].join('\n');

/// One independent reviewer's decision on a span (recorded offline).
class ReviewerDecision {
  const ReviewerDecision({
    required this.spanId,
    required this.reviewer,
    required this.verdict,
    this.sourceId = '',
    this.sourceRef = '',
    this.targetId = '',
    this.targetRef = '',
    this.sourceStart,
    this.sourceEnd,
    this.targetStart,
    this.targetEnd,
    this.sourceSha256 = '',
    this.targetSha256 = '',
    this.timestamp = '',
    this.note = '',
  });

  final String spanId;
  final String reviewer;

  /// Canonical label (e.g. `confirmed`, `allusion`, `paraphrase`, `sharedSource`, `falsePositive`).
  final String verdict;
  final String sourceId;
  final String sourceRef;
  final String targetId;
  final String targetRef;
  final int? sourceStart;
  final int? sourceEnd;
  final int? targetStart;
  final int? targetEnd;
  final String sourceSha256;
  final String targetSha256;
  final String timestamp;
  final String note;

  Map<String, Object?> toJson({bool includeNote = true}) => {
    'span_id': spanId,
    'reviewer': reviewer,
    'verdict': verdict,
    if (sourceId.isNotEmpty) 'source_id': sourceId,
    if (sourceRef.isNotEmpty) 'source_ref': sourceRef,
    if (targetId.isNotEmpty) 'target_id': targetId,
    if (targetRef.isNotEmpty) 'target_ref': targetRef,
    if (sourceStart != null) 'source_start': sourceStart,
    if (sourceEnd != null) 'source_end': sourceEnd,
    if (targetStart != null) 'target_start': targetStart,
    if (targetEnd != null) 'target_end': targetEnd,
    if (sourceSha256.isNotEmpty) 'source_sha256': sourceSha256,
    if (targetSha256.isNotEmpty) 'target_sha256': targetSha256,
    if (timestamp.isNotEmpty) 'timestamp': timestamp,
    if (includeNote && note.isNotEmpty) 'note': note,
  };

  factory ReviewerDecision.fromJson(Map<String, Object?> j) {
    final sId = (j['source_id'] as String?)?.trim() ?? '';
    final tId = (j['target_id'] as String?)?.trim() ?? '';
    final sStart = (j['source_start'] as num?)?.toInt();
    final sEnd = (j['source_end'] as num?)?.toInt();
    final tStart = (j['target_start'] as num?)?.toInt();
    final tEnd = (j['target_end'] as num?)?.toInt();
    final rawSpan = (j['span_id'] as String?)?.trim() ?? '';
    final spanId = rawSpan.isNotEmpty
        ? rawSpan
        : stableReuseSpanId(
            sourceId: sId,
            sourceStart: sStart ?? 0,
            sourceEnd: sEnd ?? 0,
            targetId: tId,
            targetStart: tStart ?? 0,
            targetEnd: tEnd ?? 0,
          );
    return ReviewerDecision(
      spanId: spanId,
      reviewer: ((j['reviewer'] as String?)?.trim() ?? '').isEmpty
          ? 'anonymous'
          : (j['reviewer'] as String).trim(),
      verdict: (j['verdict'] as String?)?.trim() ?? '',
      sourceId: sId,
      sourceRef: (j['source_ref'] as String?)?.trim() ?? '',
      targetId: tId,
      targetRef: (j['target_ref'] as String?)?.trim() ?? '',
      sourceStart: sStart,
      sourceEnd: sEnd,
      targetStart: tStart,
      targetEnd: tEnd,
      sourceSha256: (j['source_sha256'] as String?)?.trim() ?? '',
      targetSha256: (j['target_sha256'] as String?)?.trim() ?? '',
      timestamp: (j['timestamp'] as String?)?.trim() ?? '',
      note: (j['note'] as String?)?.trim() ?? '',
    );
  }
}

/// Parses independent reviewer decisions from JSON array, JSONL, or CSV/TSV.
List<ReviewerDecision> parseReviewerDecisions(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return const [];
  if (trimmed.startsWith('[')) {
    final decoded = jsonDecode(trimmed);
    if (decoded is! List) throw const FormatException('Expected JSON array');
    return [
      for (final item in decoded)
        if (item is Map) ReviewerDecision.fromJson(item.cast<String, Object?>()),
    ];
  }
  if (trimmed.startsWith('{')) {
    final out = <ReviewerDecision>[];
    for (final raw in const LineSplitter().convert(trimmed)) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      final decoded = jsonDecode(line);
      if (decoded is Map) {
        out.add(ReviewerDecision.fromJson(decoded.cast<String, Object?>()));
      }
    }
    return out;
  }

  // CSV / TSV: span_id,reviewer,verdict[,source_id,source_ref,target_id,target_ref,note]
  final out = <ReviewerDecision>[];
  for (final raw in const LineSplitter().convert(trimmed)) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final sep = line.contains('\t') ? '\t' : ',';
    final parts = line.split(sep).map((s) => s.trim().replaceAll('"', '')).toList();
    if (parts.length < 3) continue;
    if (parts[0].toLowerCase() == 'span_id' && parts[1].toLowerCase() == 'reviewer') continue;
    out.add(
      ReviewerDecision(
        spanId: parts[0],
        reviewer: parts[1],
        verdict: parts[2],
        sourceId: parts.length > 3 ? parts[3] : '',
        sourceRef: parts.length > 4 ? parts[4] : '',
        targetId: parts.length > 5 ? parts[5] : '',
        targetRef: parts.length > 6 ? parts[6] : '',
        note: parts.length > 7 ? parts[7] : '',
      ),
    );
  }
  return out;
}

/// Edition-drift notice when a reviewer's recorded pack SHA-256 differs from
/// the current installed edition or from another reviewer's copy.
class EditionDriftWarning {
  const EditionDriftWarning({
    required this.spanId,
    required this.packId,
    required this.reviewer,
    required this.recordedSha256,
    required this.expectedSha256,
    required this.reason,
  });

  final String spanId;
  final String packId;
  final String reviewer;
  final String recordedSha256;
  final String expectedSha256;
  final String reason;

  Map<String, Object?> toJson() => {
    'span_id': spanId,
    'pack_id': packId,
    'reviewer': reviewer,
    'recorded_sha256': recordedSha256,
    'expected_sha256': expectedSha256,
    'reason': reason,
  };
}

/// Conflict-preserving adjudication entry retaining every original reviewer vote.
class AdjudicationRecord {
  const AdjudicationRecord({
    required this.spanId,
    required this.sourceId,
    required this.sourceRef,
    required this.targetId,
    required this.targetRef,
    required this.votes,
    required this.hasDisagreement,
    this.consensusVerdict,
    this.adjudicatedVerdict,
    this.adjudicator,
    this.adjudicationNote,
    this.meanSpanIou,
  });

  final String spanId;
  final String sourceId;
  final String sourceRef;
  final String targetId;
  final String targetRef;

  /// Every original reviewer decision retained verbatim (never overwritten).
  final List<ReviewerDecision> votes;
  final bool hasDisagreement;
  final String? consensusVerdict;
  final String? adjudicatedVerdict;
  final String? adjudicator;
  final String? adjudicationNote;

  /// Mean token-span Jaccard overlap (IoU) when >=2 reviewers provided offsets.
  final double? meanSpanIou;

  String? get finalVerdict => adjudicatedVerdict ?? consensusVerdict;

  AdjudicationRecord resolve({
    required String verdict,
    required String adjudicator,
    String? note,
  }) => AdjudicationRecord(
    spanId: spanId,
    sourceId: sourceId,
    sourceRef: sourceRef,
    targetId: targetId,
    targetRef: targetRef,
    votes: votes,
    hasDisagreement: hasDisagreement,
    consensusVerdict: consensusVerdict,
    adjudicatedVerdict: verdict,
    adjudicator: adjudicator,
    adjudicationNote: note,
    meanSpanIou: meanSpanIou,
  );

  Map<String, Object?> toJson({bool includePrivateNotes = true}) => {
    'span_id': spanId,
    if (sourceId.isNotEmpty) 'source_id': sourceId,
    if (sourceRef.isNotEmpty) 'source_ref': sourceRef,
    if (targetId.isNotEmpty) 'target_id': targetId,
    if (targetRef.isNotEmpty) 'target_ref': targetRef,
    'has_disagreement': hasDisagreement,
    if (consensusVerdict != null) 'consensus_verdict': consensusVerdict,
    if (adjudicatedVerdict != null) 'adjudicated_verdict': adjudicatedVerdict,
    if (adjudicator != null) 'adjudicator': adjudicator,
    if (includePrivateNotes && adjudicationNote != null && adjudicationNote!.isNotEmpty)
      'adjudication_note': adjudicationNote,
    if (finalVerdict != null) 'final_verdict': finalVerdict,
    if (meanSpanIou != null) 'mean_span_iou': _round4(meanSpanIou!),
    'votes': [for (final v in votes) v.toJson(includeNote: includePrivateNotes)],
  };
}

double? _intervalIou(int? aStart, int? aEnd, int? bStart, int? bEnd) {
  if (aStart == null || aEnd == null || bStart == null || bEnd == null) return null;
  if (aEnd <= aStart || bEnd <= bStart) return null;
  final inter = math.max(0, math.min(aEnd, bEnd) - math.max(aStart, bStart));
  final union = (aEnd - aStart) + (bEnd - bStart) - inter;
  return union > 0 ? inter / union : 0.0;
}

double? _decisionSpanIou(ReviewerDecision a, ReviewerDecision b) {
  final sIou = _intervalIou(a.sourceStart, a.sourceEnd, b.sourceStart, b.sourceEnd);
  final tIou = _intervalIou(a.targetStart, a.targetEnd, b.targetStart, b.targetEnd);
  if (sIou != null && tIou != null) return (sIou + tIou) / 2.0;
  return sIou ?? tIou;
}

/// Result of merging two or more independent offline reviewers' decision sets.
class AdjudicationMergeResult {
  const AdjudicationMergeResult({
    required this.records,
    required this.reviewers,
    required this.driftWarnings,
  });

  final List<AdjudicationRecord> records;
  final List<String> reviewers;
  final List<EditionDriftWarning> driftWarnings;

  List<AdjudicationRecord> get conflicts => [
    for (final r in records)
      if (r.hasDisagreement) r,
  ];

  Map<String, Object?> toJson({bool includePrivateNotes = true}) => {
    'reviewers': reviewers,
    'total_spans': records.length,
    'disagreement_count': conflicts.length,
    'drift_warning_count': driftWarnings.length,
    'drift_warnings': [for (final w in driftWarnings) w.toJson()],
    'records': [for (final r in records) r.toJson(includePrivateNotes: includePrivateNotes)],
  };
}

/// Conflict-preserving merge across arbitrary offline reviewer decision lists,
/// checking SHA-256 edition drift against [currentPacks] (when supplied) and
/// between reviewers.
AdjudicationMergeResult mergeReviewerDecisions(
  List<ReviewerDecision> allDecisions, {
  Map<String, Pack>? currentPacks,
}) {
  final currentShas = <String, String>{
    if (currentPacks != null)
      for (final e in currentPacks.entries) e.key: sha256Hex(e.value.bytes),
  };

  final bySpan = <String, List<ReviewerDecision>>{};
  final reviewersSet = <String>{};
  for (final d in allDecisions) {
    if (d.spanId.isEmpty || d.verdict.isEmpty) continue;
    reviewersSet.add(d.reviewer);
    (bySpan[d.spanId] ??= []).add(d);
  }

  final records = <AdjudicationRecord>[];
  final drift = <EditionDriftWarning>[];

  for (final entry in bySpan.entries) {
    final spanId = entry.key;
    // Retain latest decision per reviewer while preserving every distinct reviewer.
    final byReviewer = <String, ReviewerDecision>{};
    for (final v in entry.value) {
      byReviewer[v.reviewer] = v;
    }
    final votes = byReviewer.values.toList()..sort((a, b) => a.reviewer.compareTo(b.reviewer));

    var sId = '';
    var sRef = '';
    var tId = '';
    var tRef = '';
    for (final v in votes) {
      if (sId.isEmpty && v.sourceId.isNotEmpty) sId = v.sourceId;
      if (sRef.isEmpty && v.sourceRef.isNotEmpty) sRef = v.sourceRef;
      if (tId.isEmpty && v.targetId.isNotEmpty) tId = v.targetId;
      if (tRef.isEmpty && v.targetRef.isNotEmpty) tRef = v.targetRef;
    }

    // Check edition SHA-256 drift against current packs and across reviewers.
    final firstSrcSha = votes
        .map((v) => v.sourceSha256)
        .firstWhere((s) => s.isNotEmpty, orElse: () => '');
    final firstTgtSha = votes
        .map((v) => v.targetSha256)
        .firstWhere((s) => s.isNotEmpty, orElse: () => '');
    for (final v in votes) {
      final curSrc = currentShas[v.sourceId.isNotEmpty ? v.sourceId : sId];
      if (curSrc != null && v.sourceSha256.isNotEmpty && v.sourceSha256 != curSrc) {
        drift.add(
          EditionDriftWarning(
            spanId: spanId,
            packId: v.sourceId.isNotEmpty ? v.sourceId : sId,
            reviewer: v.reviewer,
            recordedSha256: v.sourceSha256,
            expectedSha256: curSrc,
            reason: 'source_edition_changed_since_review',
          ),
        );
      } else if (firstSrcSha.isNotEmpty &&
          v.sourceSha256.isNotEmpty &&
          v.sourceSha256 != firstSrcSha) {
        drift.add(
          EditionDriftWarning(
            spanId: spanId,
            packId: v.sourceId.isNotEmpty ? v.sourceId : sId,
            reviewer: v.reviewer,
            recordedSha256: v.sourceSha256,
            expectedSha256: firstSrcSha,
            reason: 'reviewers_annotated_different_source_editions',
          ),
        );
      }
      final curTgt = currentShas[v.targetId.isNotEmpty ? v.targetId : tId];
      if (curTgt != null && v.targetSha256.isNotEmpty && v.targetSha256 != curTgt) {
        drift.add(
          EditionDriftWarning(
            spanId: spanId,
            packId: v.targetId.isNotEmpty ? v.targetId : tId,
            reviewer: v.reviewer,
            recordedSha256: v.targetSha256,
            expectedSha256: curTgt,
            reason: 'target_edition_changed_since_review',
          ),
        );
      } else if (firstTgtSha.isNotEmpty &&
          v.targetSha256.isNotEmpty &&
          v.targetSha256 != firstTgtSha) {
        drift.add(
          EditionDriftWarning(
            spanId: spanId,
            packId: v.targetId.isNotEmpty ? v.targetId : tId,
            reviewer: v.reviewer,
            recordedSha256: v.targetSha256,
            expectedSha256: firstTgtSha,
            reason: 'reviewers_annotated_different_target_editions',
          ),
        );
      }
    }

    final distinctVerdicts = {for (final v in votes) v.verdict};
    final disagree = votes.length >= 2 && distinctVerdicts.length > 1;
    final consensus = distinctVerdicts.length == 1 ? distinctVerdicts.first : null;

    // Pairwise mean token-span IoU if span offsets were provided.
    var iouSum = 0.0;
    var iouPairs = 0;
    for (var i = 0; i < votes.length; i++) {
      for (var j = i + 1; j < votes.length; j++) {
        final iou = _decisionSpanIou(votes[i], votes[j]);
        if (iou != null) {
          iouSum += iou;
          iouPairs++;
        }
      }
    }

    records.add(
      AdjudicationRecord(
        spanId: spanId,
        sourceId: sId,
        sourceRef: sRef,
        targetId: tId,
        targetRef: tRef,
        votes: votes,
        hasDisagreement: disagree,
        consensusVerdict: consensus,
        meanSpanIou: iouPairs > 0 ? iouSum / iouPairs : null,
      ),
    );
  }

  records.sort((a, b) => a.spanId.compareTo(b.spanId));
  return AdjudicationMergeResult(
    records: records,
    reviewers: reviewersSet.toList()..sort(),
    driftWarnings: drift,
  );
}

// ---------------------------------------------------------------------------
// Inter-Annotator Agreement (Raw, Cohen's κ, Fleiss's κ, Krippendorff's α, Span IoU)
// ---------------------------------------------------------------------------

/// Inter-annotator agreement statistics across merged multi-reviewer records.
class InterAnnotatorAgreement {
  const InterAnnotatorAgreement({
    required this.reviewerCount,
    required this.totalSpans,
    required this.multiRatedSpans,
    required this.rawAgreement,
    required this.cohensKappa,
    required this.fleissKappa,
    required this.krippendorffAlpha,
    required this.meanSpanIou,
    required this.labelDistribution,
    required this.disagreementPairs,
  });

  final int reviewerCount;
  final int totalSpans;
  final int multiRatedSpans;
  final double rawAgreement;
  final double? cohensKappa;
  final double? fleissKappa;
  final double? krippendorffAlpha;
  final double? meanSpanIou;
  final Map<String, int> labelDistribution;
  final Map<String, int> disagreementPairs;

  String toMarkdown() {
    final b = StringBuffer()
      ..writeln('# Inter-Annotator Agreement Report')
      ..writeln()
      ..writeln('| Metric | Value |')
      ..writeln('|---|---|')
      ..writeln('| Reviewers | $reviewerCount |')
      ..writeln('| Total spans | $totalSpans |')
      ..writeln('| Multi-rated spans | $multiRatedSpans |')
      ..writeln('| Raw agreement (Po) | ${(rawAgreement * 100).toStringAsFixed(2)}% |');
    if (cohensKappa != null) {
      b.writeln('| Cohen’s κ | ${cohensKappa!.toStringAsFixed(4)} |');
    }
    if (fleissKappa != null) {
      b.writeln('| Fleiss’s κ | ${fleissKappa!.toStringAsFixed(4)} |');
    }
    if (krippendorffAlpha != null) {
      b.writeln('| Krippendorff’s α (nominal) | ${krippendorffAlpha!.toStringAsFixed(4)} |');
    }
    if (meanSpanIou != null) {
      b.writeln('| Mean span IoU | ${(meanSpanIou! * 100).toStringAsFixed(2)}% |');
    }
    return b.toString();
  }

  Map<String, Object?> toJson() => {
    'reviewer_count': reviewerCount,
    'total_spans': totalSpans,
    'multi_rated_spans': multiRatedSpans,
    'raw_agreement': _round4(rawAgreement),
    if (cohensKappa != null) 'cohens_kappa': _round4(cohensKappa!),
    if (fleissKappa != null) 'fleiss_kappa': _round4(fleissKappa!),
    if (krippendorffAlpha != null) 'krippendorff_alpha': _round4(krippendorffAlpha!),
    if (meanSpanIou != null) 'mean_span_iou': _round4(meanSpanIou!),
    'label_distribution': labelDistribution,
    'disagreement_pairs': disagreementPairs,
  };
}

/// Computes Raw Agreement, pairwise Cohen's $\kappa$, Fleiss's $\kappa$,
/// Krippendorff's nominal $\alpha$, and mean token-span IoU on a merged set.
InterAnnotatorAgreement computeInterAnnotatorAgreement(AdjudicationMergeResult merged) {
  final multi = [
    for (final r in merged.records)
      if (r.votes.length >= 2) r,
  ];
  final labelCounts = <String, int>{};
  for (final r in merged.records) {
    for (final v in r.votes) {
      labelCounts[v.verdict] = (labelCounts[v.verdict] ?? 0) + 1;
    }
  }
  final labels = labelCounts.keys.toList()..sort();

  if (multi.isEmpty) {
    return InterAnnotatorAgreement(
      reviewerCount: merged.reviewers.length,
      totalSpans: merged.records.length,
      multiRatedSpans: 0,
      rawAgreement: 0.0,
      cohensKappa: null,
      fleissKappa: null,
      krippendorffAlpha: null,
      meanSpanIou: null,
      labelDistribution: labelCounts,
      disagreementPairs: const {},
    );
  }

  // Raw pairwise agreement + disagreement pair counts + Span IoU.
  var agreePairs = 0;
  var totalPairs = 0;
  final disPairs = <String, int>{};
  var iouSum = 0.0;
  var iouCount = 0;

  for (final r in multi) {
    if (r.meanSpanIou != null) {
      iouSum += r.meanSpanIou!;
      iouCount++;
    }
    for (var i = 0; i < r.votes.length; i++) {
      for (var j = i + 1; j < r.votes.length; j++) {
        totalPairs++;
        final a = r.votes[i].verdict;
        final b = r.votes[j].verdict;
        if (a == b) {
          agreePairs++;
        } else {
          final key = a.compareTo(b) <= 0 ? '$a <-> $b' : '$b <-> $a';
          disPairs[key] = (disPairs[key] ?? 0) + 1;
        }
      }
    }
  }
  final rawAgree = totalPairs > 0 ? agreePairs / totalPairs : 0.0;

  // Mean pairwise Cohen's kappa across reviewer pairs sharing >= 1 span.
  final revs = merged.reviewers;
  final kappas = <double>[];
  for (var i = 0; i < revs.length; i++) {
    for (var j = i + 1; j < revs.length; j++) {
      final ra = revs[i];
      final rb = revs[j];
      final paired = <(String, String)>[];
      for (final rec in multi) {
        String? va;
        String? vb;
        for (final v in rec.votes) {
          if (v.reviewer == ra) va = v.verdict;
          if (v.reviewer == rb) vb = v.verdict;
        }
        if (va != null && vb != null) paired.add((va, vb));
      }
      if (paired.isEmpty) continue;
      final n = paired.length.toDouble();
      var po = 0.0;
      final ca = <String, int>{};
      final cb = <String, int>{};
      for (final (va, vb) in paired) {
        if (va == vb) po += 1.0;
        ca[va] = (ca[va] ?? 0) + 1;
        cb[vb] = (cb[vb] ?? 0) + 1;
      }
      po /= n;
      var pe = 0.0;
      for (final l in labels) {
        pe += ((ca[l] ?? 0) / n) * ((cb[l] ?? 0) / n);
      }
      kappas.add((1.0 - pe).abs() < 1e-12 ? (po >= 0.9999 ? 1.0 : 0.0) : (po - pe) / (1.0 - pe));
    }
  }
  final cohensK = kappas.isEmpty ? null : kappas.fold(0.0, (a, b) => a + b) / kappas.length;

  // Fleiss's kappa (exact when all multi-rated items share a fixed count, generalized otherwise).
  var pBar = 0.0;
  final totalVotesMulti = multi.fold(0, (s, r) => s + r.votes.length);
  final catMarginals = <String, int>{};
  for (final r in multi) {
    final m = r.votes.length;
    final perCat = <String, int>{};
    for (final v in r.votes) {
      perCat[v.verdict] = (perCat[v.verdict] ?? 0) + 1;
      catMarginals[v.verdict] = (catMarginals[v.verdict] ?? 0) + 1;
    }
    var sumSq = 0;
    for (final c in perCat.values) {
      sumSq += c * c;
    }
    pBar += (sumSq - m) / (m * (m - 1));
  }
  pBar /= multi.length;
  var pBarE = 0.0;
  for (final l in labels) {
    final pj = (catMarginals[l] ?? 0) / math.max(1, totalVotesMulti);
    pBarE += pj * pj;
  }
  final fleissK = (1.0 - pBarE).abs() < 1e-12
      ? (pBar >= 0.9999 ? 1.0 : 0.0)
      : (pBar - pBarE) / (1.0 - pBarE);

  // Krippendorff's nominal alpha from the exact coincidence matrix.
  // D_o = sum_{u} (sum_{c!=k} n_{uc} n_{uk}) / (m_u - 1)  /  N_total
  // D_e = sum_{c!=k} n_c n_k / (N_total * (N_total - 1))
  var dObsNum = 0.0;
  var nAlpha = 0.0;
  final alphaMarginals = <String, double>{};
  for (final r in multi) {
    final m = r.votes.length;
    if (m < 2) continue;
    nAlpha += m;
    final perCat = <String, int>{};
    for (final v in r.votes) {
      perCat[v.verdict] = (perCat[v.verdict] ?? 0) + 1;
      alphaMarginals[v.verdict] = (alphaMarginals[v.verdict] ?? 0.0) + 1.0;
    }
    var withinDis = 0.0;
    for (final c1 in perCat.entries) {
      for (final c2 in perCat.entries) {
        if (c1.key != c2.key) withinDis += c1.value * c2.value;
      }
    }
    dObsNum += withinDis / (m - 1);
  }
  final dObs = nAlpha > 0 ? dObsNum / nAlpha : 0.0;
  var dExpNum = 0.0;
  for (final c1 in alphaMarginals.entries) {
    for (final c2 in alphaMarginals.entries) {
      if (c1.key != c2.key) dExpNum += c1.value * c2.value;
    }
  }
  final dExp = nAlpha > 1 ? dExpNum / (nAlpha * (nAlpha - 1)) : 0.0;
  final kAlpha = dExp.abs() < 1e-12 ? (dObs <= 1e-12 ? 1.0 : 0.0) : 1.0 - (dObs / dExp);

  return InterAnnotatorAgreement(
    reviewerCount: merged.reviewers.length,
    totalSpans: merged.records.length,
    multiRatedSpans: multi.length,
    rawAgreement: rawAgree,
    cohensKappa: cohensK,
    fleissKappa: fleissK,
    krippendorffAlpha: kAlpha,
    meanSpanIou: iouCount > 0 ? iouSum / iouCount : null,
    labelDistribution: labelCounts,
    disagreementPairs: disPairs,
  );
}

// ---------------------------------------------------------------------------
// Versioned Gold-Set Export with Work-Stratified Held-Out Splits
// ---------------------------------------------------------------------------

/// One adjudicated gold-set item assigned to a held-out evaluation split.
class GoldSetEntry {
  const GoldSetEntry({required this.record, required this.split, required this.verdict});

  final AdjudicationRecord record;

  /// `'train'`, `'dev'`, or `'test'` (work-pair stratified to prevent leakage).
  final String split;
  final String verdict;

  Map<String, Object?> toJson({bool includePrivateNotes = false}) => {
    'split': split,
    'verdict': verdict,
    'source_id': record.sourceId,
    'source_ref': record.sourceRef,
    'target_id': record.targetId,
    'target_ref': record.targetRef,
    'span_id': record.spanId,
    'label': verdict,
    'votes': [for (final v in record.votes) v.toJson(includeNote: includePrivateNotes)],
  };
}

/// Versioned gold-set bundle with rights/SHA-256 provenance and held-out splits.
class AdjudicatedGoldSet {
  const AdjudicatedGoldSet({
    required this.version,
    required this.seed,
    required this.agreement,
    required this.entries,
    required this.unresolvedCount,
    required this.packDigests,
    required this.packLicences,
  });

  final String version;
  final int seed;
  final InterAnnotatorAgreement agreement;
  final List<GoldSetEntry> entries;
  final int unresolvedCount;
  final Map<String, String> packDigests;
  final Map<String, String> packLicences;

  /// Exports positive pairs in `folio eval-reuse --gold=@file` CSV format.
  String toEvalCsv({String? splitFilter}) {
    final out = StringBuffer()..writeln('source_id,source_ref,target_id,target_ref,label,split');
    for (final e in entries) {
      if (splitFilter != null && e.split != splitFilter) continue;
      if (e.verdict == 'falsePositive' || e.verdict == 'rejected') continue;
      out.writeln(
        [
          _csvCell(e.record.sourceId),
          _csvCell(e.record.sourceRef),
          _csvCell(e.record.targetId),
          _csvCell(e.record.targetRef),
          _csvCell(e.verdict),
          _csvCell(e.split),
        ].join(','),
      );
    }
    return out.toString();
  }

  Map<String, Object?> toJson({bool includePrivateNotes = false}) => {
    'schema_version': version,
    'seed': seed,
    'entry_count': entries.length,
    'unresolved_disagreements': unresolvedCount,
    'splits': {
      'train': entries.where((e) => e.split == 'train').length,
      'dev': entries.where((e) => e.split == 'dev').length,
      'test': entries.where((e) => e.split == 'test').length,
    },
    'pack_sha256': packDigests,
    'pack_licences': packLicences,
    'agreement': agreement.toJson(),
    'entries': [for (final e in entries) e.toJson(includePrivateNotes: includePrivateNotes)],
  };
}

/// Builds a versioned gold set from [merged] reviewer decisions with work-pair
/// stratified `train`/`dev`/`test` splits and rights/SHA-256 receipts.
AdjudicatedGoldSet buildAdjudicatedGoldSet(
  AdjudicationMergeResult merged, {
  Map<String, Pack>? packsById,
  int seed = 42,
  double devFraction = 0.15,
  double testFraction = 0.25,
  String version = '1.0.0',
}) {
  final agreement = computeInterAnnotatorAgreement(merged);
  final resolved = <AdjudicationRecord>[];
  var unresolved = 0;
  for (final r in merged.records) {
    if (r.finalVerdict != null) {
      resolved.add(r);
    } else {
      unresolved++;
    }
  }

  // Group by undirected work pair so no source-target work pair leaks across splits.
  final workGroups = <String>{};
  String groupKey(AdjudicationRecord r) {
    final ids = [r.sourceId, r.targetId]..sort();
    return '${ids[0]}::${ids[1]}';
  }

  for (final r in resolved) {
    workGroups.add(groupKey(r));
  }
  final orderedGroups = workGroups.toList()..sort();
  final rng = math.Random(seed);
  for (var i = orderedGroups.length - 1; i > 0; i--) {
    final j = rng.nextInt(i + 1);
    final tmp = orderedGroups[i];
    orderedGroups[i] = orderedGroups[j];
    orderedGroups[j] = tmp;
  }

  final groupSplit = <String, String>{};
  final nG = orderedGroups.length;
  final testCut = math.max(nG >= 2 ? 1 : 0, (nG * testFraction).round());
  final devCut = testCut + math.max(nG >= 3 ? 1 : 0, (nG * devFraction).round());
  for (var i = 0; i < nG; i++) {
    if (i < testCut) {
      groupSplit[orderedGroups[i]] = 'test';
    } else if (i < devCut) {
      groupSplit[orderedGroups[i]] = 'dev';
    } else {
      groupSplit[orderedGroups[i]] = 'train';
    }
  }

  final digests = <String, String>{};
  final licences = <String, String>{};
  if (packsById != null) {
    for (final e in packsById.entries) {
      digests[e.key] = sha256Hex(e.value.bytes);
      licences[e.key] = e.value.info.licence.id;
    }
  }

  return AdjudicatedGoldSet(
    version: version,
    seed: seed,
    agreement: agreement,
    entries: [
      for (final r in resolved)
        GoldSetEntry(record: r, split: groupSplit[groupKey(r)] ?? 'test', verdict: r.finalVerdict!),
    ],
    unresolvedCount: unresolved,
    packDigests: digests,
    packLicences: licences,
  );
}
