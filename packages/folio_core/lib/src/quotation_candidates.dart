/// Quotation and citation candidate detection with exact source spans,
/// review status, and held-out precision/recall evaluation (`SCH-05`).
///
/// Pure Dart, no `dart:io`.
library;

import 'fold.dart';
import 'pack.dart';
import 'scholastic_refs.dart';

/// Review lifecycle of a quotation or citation candidate (`SCH-05`).
enum QuotationReviewStatus {
  /// Automatically detected lexical overlap awaiting scholarly review.
  candidate,

  /// Confirmed by a human reviewer.
  verified,

  /// Directly encoded in an edition's apparatus or footnote layer.
  editorial,

  /// Reviewed and rejected as a false positive / coincidence.
  rejected,
}

/// One quotation or citation candidate connecting a span in a citing edition to
/// a span in a cited source edition, with explicit review status and evidence.
class QuotationCandidate {
  const QuotationCandidate({
    required this.citingEditionId,
    required this.citingRef,
    required this.citingStart,
    required this.citingEnd,
    required this.citingExcerpt,
    required this.sourceEditionId,
    required this.sourceRef,
    required this.sourceStart,
    required this.sourceEnd,
    required this.sourceExcerpt,
    required this.sharedTokens,
    required this.confidence,
    required this.citingAttribution,
    required this.sourceAttribution,
    required this.sourceLicence,
    this.status = QuotationReviewStatus.candidate,
    this.evidenceKind = ParallelEvidenceKind.candidateParallel,
    this.note = '',
  });

  final String citingEditionId;
  final String citingRef;

  /// Inclusive start / exclusive end token indices within the citing passage.
  final int citingStart;
  final int citingEnd;
  final String citingExcerpt;

  final String sourceEditionId;
  final String sourceRef;

  /// Inclusive start / exclusive end token indices within the source passage.
  final int sourceStart;
  final int sourceEnd;
  final String sourceExcerpt;

  /// Number of contiguous normalized matching tokens in the span.
  final int sharedTokens;

  /// Heuristic confidence score in `[0.0, 1.0]`.
  final double confidence;
  final String citingAttribution;
  final String sourceAttribution;
  final String sourceLicence;
  final QuotationReviewStatus status;
  final ParallelEvidenceKind evidenceKind;
  final String note;

  /// Stable key for passage-level deduplication and held-out evaluation.
  String get pairKey => '$citingEditionId:$citingRef->$sourceEditionId:$sourceRef';

  QuotationCandidate copyWith({
    QuotationReviewStatus? status,
    ParallelEvidenceKind? evidenceKind,
    String? note,
  }) => QuotationCandidate(
    citingEditionId: citingEditionId,
    citingRef: citingRef,
    citingStart: citingStart,
    citingEnd: citingEnd,
    citingExcerpt: citingExcerpt,
    sourceEditionId: sourceEditionId,
    sourceRef: sourceRef,
    sourceStart: sourceStart,
    sourceEnd: sourceEnd,
    sourceExcerpt: sourceExcerpt,
    sharedTokens: sharedTokens,
    confidence: confidence,
    citingAttribution: citingAttribution,
    sourceAttribution: sourceAttribution,
    sourceLicence: sourceLicence,
    status: status ?? this.status,
    evidenceKind: evidenceKind ?? this.evidenceKind,
    note: note ?? this.note,
  );

  Map<String, Object?> toJson() => {
    'citingEditionId': citingEditionId,
    'citingRef': citingRef,
    'citingStart': citingStart,
    'citingEnd': citingEnd,
    'citingExcerpt': citingExcerpt,
    'sourceEditionId': sourceEditionId,
    'sourceRef': sourceRef,
    'sourceStart': sourceStart,
    'sourceEnd': sourceEnd,
    'sourceExcerpt': sourceExcerpt,
    'sharedTokens': sharedTokens,
    'confidence': confidence,
    'citingAttribution': citingAttribution,
    'sourceAttribution': sourceAttribution,
    'sourceLicence': sourceLicence,
    'status': status.name,
    'evidenceKind': evidenceKind.name,
    if (note.isNotEmpty) 'note': note,
  };
}

/// Held-out gold quotation/citation annotation for evaluating candidate
/// precision and recall (`SCH-05`).
class QuotationGold {
  const QuotationGold({
    required this.citingEditionId,
    required this.citingRef,
    required this.sourceEditionId,
    required this.sourceRef,
    this.citingStart,
    this.citingEnd,
    this.sourceStart,
    this.sourceEnd,
  });

  final String citingEditionId;
  final String citingRef;
  final String sourceEditionId;
  final String sourceRef;
  final int? citingStart;
  final int? citingEnd;
  final int? sourceStart;
  final int? sourceEnd;

  String get pairKey => '$citingEditionId:$citingRef->$sourceEditionId:$sourceRef';
}

/// Held-out precision/recall summary for quotation candidate detection (`SCH-05`).
class QuotationEvaluation {
  const QuotationEvaluation({
    required this.truePositives,
    required this.falsePositives,
    required this.falseNegatives,
    required this.spanExactMatches,
    required this.totalPredicted,
    required this.totalGold,
    required this.unreviewedCount,
  });

  final int truePositives;
  final int falsePositives;
  final int falseNegatives;
  final int spanExactMatches;
  final int totalPredicted;
  final int totalGold;
  final int unreviewedCount;

  double get precision => totalPredicted == 0 ? 0.0 : truePositives / totalPredicted;
  double get recall => totalGold == 0 ? 0.0 : truePositives / totalGold;
  double get f1 => (precision + recall) == 0 ? 0.0 : 2 * precision * recall / (precision + recall);
  double get spanAccuracy => truePositives == 0 ? 0.0 : spanExactMatches / truePositives;

  Map<String, Object?> toJson() => {
    'truePositives': truePositives,
    'falsePositives': falsePositives,
    'falseNegatives': falseNegatives,
    'spanExactMatches': spanExactMatches,
    'totalPredicted': totalPredicted,
    'totalGold': totalGold,
    'unreviewedCount': unreviewedCount,
    'precision': precision,
    'recall': recall,
    'f1': f1,
    'spanAccuracy': spanAccuracy,
  };
}

/// Detects candidate quotations/citations from [source] appearing inside
/// [citing] by matching contiguous normalized token n-grams of length at least
/// [minSharedTokens], preserving exact token spans and source excerpts.
///
/// All automatically detected matches are tagged [QuotationReviewStatus.candidate]
/// and [ParallelEvidenceKind.candidateParallel] so unreviewed hits are never
/// presented as verified dependence.
List<QuotationCandidate> extractQuotationCandidates(
  Pack citing,
  Pack source, {
  int minSharedTokens = 4,
  int maxCandidates = 200,
}) {
  if (minSharedTokens < 2 || citing.passageCount == 0 || source.passageCount == 0) {
    return const [];
  }
  final lang = source.info.language;
  final citingText = citing.layer('text')!;
  final sourceText = source.layer('text')!;

  // Index normalized source n-grams of length [minSharedTokens].
  final sourceFolded = <List<String>>[];
  final index = <String, List<(int passage, int offset)>>{};
  for (var sp = 0; sp < source.passageCount; sp++) {
    final sStart = source.start(sp), sEnd = source.end(sp);
    final tokens = [for (var t = sStart; t < sEnd; t++) _normToken(sourceText.value(t), lang)];
    sourceFolded.add(tokens);
    if (tokens.length < minSharedTokens) continue;
    for (var i = 0; i <= tokens.length - minSharedTokens; i++) {
      final slice = tokens.sublist(i, i + minSharedTokens);
      if (slice.any((w) => w.isEmpty)) continue;
      final key = slice.join(' ');
      (index[key] ??= []).add((sp, i));
    }
  }
  if (index.isEmpty) return const [];

  final results = <QuotationCandidate>[];
  final seenPairs = <String>{};

  for (var cp = 0; cp < citing.passageCount && results.length < maxCandidates; cp++) {
    final cStart = citing.start(cp), cEnd = citing.end(cp);
    final cTokens = [for (var t = cStart; t < cEnd; t++) _normToken(citingText.value(t), lang)];
    if (cTokens.length < minSharedTokens) continue;

    // Track best longest contiguous match per source passage.
    final bestPerSource = <int, ({int cOff, int sOff, int len})>{};
    for (var i = 0; i <= cTokens.length - minSharedTokens; i++) {
      final slice = cTokens.sublist(i, i + minSharedTokens);
      if (slice.any((w) => w.isEmpty)) continue;
      final hits = index[slice.join(' ')];
      if (hits == null) continue;
      for (final (sp, sOff) in hits) {
        if (citing.info.id == source.info.id && cp == sp) continue;
        final sTokens = sourceFolded[sp];
        // Extend match greedily to maximal contiguous span.
        var len = minSharedTokens;
        while (i + len < cTokens.length &&
            sOff + len < sTokens.length &&
            cTokens[i + len].isNotEmpty &&
            cTokens[i + len] == sTokens[sOff + len]) {
          len++;
        }
        final prev = bestPerSource[sp];
        if (prev == null || len > prev.len) {
          bestPerSource[sp] = (cOff: i, sOff: sOff, len: len);
        }
      }
    }

    for (final MapEntry(key: sp, value: hit) in bestPerSource.entries) {
      if (results.length >= maxCandidates) break;
      final pairKey = '${citing.info.id}:${citing.refs[cp]}->${source.info.id}:${source.refs[sp]}';
      if (!seenPairs.add(pairKey)) continue;

      final cSpanStart = cStart + hit.cOff;
      final cSpanEnd = cSpanStart + hit.len;
      final sSpanStart = source.start(sp) + hit.sOff;
      final sSpanEnd = sSpanStart + hit.len;
      final ratio = hit.len / sourceFolded[sp].length.clamp(1, 1000000);
      final confidence = (0.55 + 0.06 * (hit.len - minSharedTokens) + 0.15 * ratio).clamp(
        0.55,
        0.95,
      );

      results.add(
        QuotationCandidate(
          citingEditionId: citing.info.id,
          citingRef: citing.refs[cp],
          citingStart: hit.cOff,
          citingEnd: hit.cOff + hit.len,
          citingExcerpt: citing.text(cSpanStart, cSpanEnd).trim(),
          sourceEditionId: source.info.id,
          sourceRef: source.refs[sp],
          sourceStart: hit.sOff,
          sourceEnd: hit.sOff + hit.len,
          sourceExcerpt: source.text(sSpanStart, sSpanEnd).trim(),
          sharedTokens: hit.len,
          confidence: double.parse(confidence.toStringAsFixed(3)),
          citingAttribution: citing.info.attribution,
          sourceAttribution: source.info.attribution,
          sourceLicence: source.info.licence.id,
        ),
      );
    }
  }

  results.sort((a, b) => b.sharedTokens.compareTo(a.sharedTokens));
  return results;
}

/// Fast single-passage quotation candidate search (`SCH-05`), indexing only the
/// selected [citingPassage] tokens so interactive reader lookups scan [source]
/// without building a full-corpus n-gram index.
List<QuotationCandidate> extractPassageQuotationCandidates(
  Pack citing,
  int citingPassage,
  Pack source, {
  int minSharedTokens = 4,
  int maxCandidates = 20,
}) {
  if (minSharedTokens < 2 ||
      citingPassage < 0 ||
      citingPassage >= citing.passageCount ||
      source.passageCount == 0 ||
      maxCandidates <= 0) {
    return const [];
  }
  final lang = source.info.language;
  final citingText = citing.layer('text')!;
  final sourceText = source.layer('text')!;
  final cStart = citing.start(citingPassage), cEnd = citing.end(citingPassage);
  final cTokens = [for (var t = cStart; t < cEnd; t++) _normToken(citingText.value(t), lang)];
  if (cTokens.length < minSharedTokens) return const [];

  final seedIndex = <String, List<int>>{};
  for (var i = 0; i <= cTokens.length - minSharedTokens; i++) {
    var valid = true;
    for (var k = 0; k < minSharedTokens; k++) {
      if (cTokens[i + k].isEmpty) {
        valid = false;
        break;
      }
    }
    if (!valid) continue;
    (seedIndex[cTokens[i]] ??= []).add(i);
  }
  if (seedIndex.isEmpty) return const [];

  final results = <QuotationCandidate>[];
  for (var sp = 0; sp < source.passageCount; sp++) {
    if (citing.info.id == source.info.id && citingPassage == sp) continue;
    final sStart = source.start(sp), sEnd = source.end(sp);
    if (sEnd - sStart < minSharedTokens) continue;

    var hasSeed = false;
    for (var t = sStart; t <= sEnd - minSharedTokens; t++) {
      if (seedIndex.containsKey(_normToken(sourceText.value(t), lang))) {
        hasSeed = true;
        break;
      }
    }
    if (!hasSeed) continue;

    final sTokens = [for (var t = sStart; t < sEnd; t++) _normToken(sourceText.value(t), lang)];
    ({int cOff, int sOff, int len})? best;
    for (var sOff = 0; sOff <= sTokens.length - minSharedTokens; sOff++) {
      final starts = seedIndex[sTokens[sOff]];
      if (starts == null) continue;
      for (final cOff in starts) {
        var len = 0;
        while (cOff + len < cTokens.length &&
            sOff + len < sTokens.length &&
            cTokens[cOff + len].isNotEmpty &&
            cTokens[cOff + len] == sTokens[sOff + len]) {
          len++;
        }
        if (len >= minSharedTokens && (best == null || len > best.len)) {
          best = (cOff: cOff, sOff: sOff, len: len);
        }
      }
    }
    if (best == null) continue;

    final cSpanStart = cStart + best.cOff;
    final cSpanEnd = cSpanStart + best.len;
    final sSpanStart = sStart + best.sOff;
    final sSpanEnd = sSpanStart + best.len;
    final ratio = best.len / sTokens.length.clamp(1, 1000000);
    final confidence = (0.55 + 0.06 * (best.len - minSharedTokens) + 0.15 * ratio).clamp(
      0.55,
      0.95,
    );
    results.add(
      QuotationCandidate(
        citingEditionId: citing.info.id,
        citingRef: citing.refs[citingPassage],
        citingStart: best.cOff,
        citingEnd: best.cOff + best.len,
        citingExcerpt: citing.text(cSpanStart, cSpanEnd).trim(),
        sourceEditionId: source.info.id,
        sourceRef: source.refs[sp],
        sourceStart: best.sOff,
        sourceEnd: best.sOff + best.len,
        sourceExcerpt: source.text(sSpanStart, sSpanEnd).trim(),
        sharedTokens: best.len,
        confidence: double.parse(confidence.toStringAsFixed(3)),
        citingAttribution: citing.info.attribution,
        sourceAttribution: source.info.attribution,
        sourceLicence: source.info.licence.id,
      ),
    );
  }

  results.sort((a, b) => b.sharedTokens.compareTo(a.sharedTokens));
  return results.length > maxCandidates ? results.sublist(0, maxCandidates) : results;
}

/// Evaluates predicted quotation/citation candidates against a held-out [gold]
/// set, excluding rejected candidates from positive predictions (`SCH-05`).
QuotationEvaluation evaluateQuotationCandidates(
  List<QuotationCandidate> predicted,
  List<QuotationGold> gold,
) {
  final active = [
    for (final p in predicted)
      if (p.status != QuotationReviewStatus.rejected) p,
  ];
  final goldByKey = <String, QuotationGold>{for (final g in gold) g.pairKey: g};
  final matchedGold = <String>{};
  var tp = 0;
  var fp = 0;
  var spanExact = 0;
  var unreviewed = 0;

  for (final p in active) {
    if (p.status == QuotationReviewStatus.candidate) unreviewed++;
    final g = goldByKey[p.pairKey];
    if (g != null && matchedGold.add(g.pairKey)) {
      tp++;
      final citingOk =
          g.citingStart == null || (p.citingStart == g.citingStart && p.citingEnd == g.citingEnd);
      final sourceOk =
          g.sourceStart == null || (p.sourceStart == g.sourceStart && p.sourceEnd == g.sourceEnd);
      if (citingOk && sourceOk) spanExact++;
    } else {
      fp++;
    }
  }
  final fn = goldByKey.length - matchedGold.length;

  return QuotationEvaluation(
    truePositives: tp,
    falsePositives: fp,
    falseNegatives: fn,
    spanExactMatches: spanExact,
    totalPredicted: active.length,
    totalGold: goldByKey.length,
    unreviewedCount: unreviewed,
  );
}

String _normToken(String token, String lang) => fold(token.replaceAll(_nonWord, ''), lang).trim();

final _nonWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
