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
  bool stripSemiticProclitics = false,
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
    final tokens = [
      for (var t = sStart; t < sEnd; t++)
        _normToken(sourceText.value(t), lang, stripSemiticProclitics: stripSemiticProclitics),
    ];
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
    final cTokens = [
      for (var t = cStart; t < cEnd; t++)
        _normToken(citingText.value(t), lang, stripSemiticProclitics: stripSemiticProclitics),
    ];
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

/// Extracts explicit `quote` annotations attached to [citingPassage] in
/// [citing], preserving their declared [QuotationReviewStatus] (`verified`,
/// `editorial`, `candidate`, or `rejected`) (`SCH-05`).
List<QuotationCandidate> explicitPassageQuotations(Pack citing, int citingPassage) {
  if (citingPassage < 0 || citingPassage >= citing.passageCount) return const [];
  final pStart = citing.start(citingPassage);
  final pEnd = citing.end(citingPassage);
  final out = <QuotationCandidate>[];
  for (final a in citing.annotationsOf(citingPassage)) {
    if (a.type != 'quote') continue;
    final sourceId = (a.data['source'] ?? '').trim();
    final sourceRef = (a.data['ref'] ?? '').trim();
    if (sourceId.isEmpty && sourceRef.isEmpty) continue;
    final statusRaw = (a.data['status'] ?? 'editorial').trim().toLowerCase();
    final status = switch (statusRaw) {
      'verified' || 'reviewed' => QuotationReviewStatus.verified,
      'candidate' || 'automatic' => QuotationReviewStatus.candidate,
      'rejected' => QuotationReviewStatus.rejected,
      _ => QuotationReviewStatus.editorial,
    };
    if (status == QuotationReviewStatus.rejected) continue;
    final start = a.start.clamp(pStart, pEnd);
    final end = a.end.clamp(start, pEnd);
    final excerpt = end > start
        ? citing.text(start, end).trim()
        : (a.data['excerpt'] ?? citing.passageText(citingPassage)).trim();
    final sourceExcerpt = (a.data['text'] ?? excerpt).trim();
    out.add(
      QuotationCandidate(
        citingEditionId: citing.info.id,
        citingRef: citing.refs[citingPassage],
        citingStart: start - pStart,
        citingEnd: end - pStart,
        citingExcerpt: excerpt,
        sourceEditionId: sourceId,
        sourceRef: sourceRef,
        sourceStart: 0,
        sourceEnd: 0,
        sourceExcerpt: sourceExcerpt,
        sharedTokens: (end - start).clamp(0, 100000),
        confidence: status == QuotationReviewStatus.candidate ? 0.65 : 1.0,
        citingAttribution: citing.info.attribution,
        sourceAttribution: (a.data['attribution'] ?? sourceId).trim(),
        sourceLicence: (a.data['licence'] ?? '').trim(),
        status: status,
        evidenceKind: status == QuotationReviewStatus.candidate
            ? ParallelEvidenceKind.candidateParallel
            : ParallelEvidenceKind.documentedDependence,
        note: (a.data['note'] ?? '').trim(),
      ),
    );
  }
  return out;
}

/// Fast single-passage quotation candidate detector for interactive reader views
/// (`SCH-05`). Indexes only [citingPassage]'s token n-grams and scans [source]
/// for contiguous normalized overlaps of at least [minSharedTokens] tokens.
///
/// Unreviewed lexical overlaps remain tagged [QuotationReviewStatus.candidate].
/// If [citingPassage] already carries a reviewed/editorial `quote` annotation
/// targeting the same `(sourceEditionId, sourceRef)`, that reviewed status is
/// preserved.
List<QuotationCandidate> extractPassageQuotationCandidates(
  Pack citing,
  int citingPassage,
  Pack source, {
  int minSharedTokens = 4,
  int maxCandidates = 20,
  bool stripSemiticProclitics = false,
}) {
  if (minSharedTokens < 2 ||
      citingPassage < 0 ||
      citingPassage >= citing.passageCount ||
      source.passageCount == 0) {
    return const [];
  }
  final lang = source.info.language;
  final citingText = citing.layer('text')!;
  final sourceText = source.layer('text')!;

  final cStart = citing.start(citingPassage), cEnd = citing.end(citingPassage);
  final cTokens = [
    for (var t = cStart; t < cEnd; t++)
      _normToken(citingText.value(t), lang, stripSemiticProclitics: stripSemiticProclitics),
  ];
  if (cTokens.length < minSharedTokens) return const [];

  final citingWordSet = <String>{};
  final citingIndex = <String, List<int>>{};
  for (var i = 0; i <= cTokens.length - minSharedTokens; i++) {
    final slice = cTokens.sublist(i, i + minSharedTokens);
    if (slice.any((w) => w.isEmpty)) continue;
    citingWordSet.addAll(slice);
    (citingIndex[slice.join(' ')] ??= []).add(i);
  }
  if (citingIndex.isEmpty) return const [];

  // Pre-index any reviewed/editorial `quote` annotations on this passage.
  final reviewedByTarget = <String, QuotationCandidate>{
    for (final q in explicitPassageQuotations(citing, citingPassage))
      if (q.sourceEditionId == source.info.id && q.sourceRef.isNotEmpty) q.sourceRef: q,
  };

  final results = <QuotationCandidate>[];
  for (var sp = 0; sp < source.passageCount && results.length < maxCandidates; sp++) {
    if (citing.info.id == source.info.id && sp == citingPassage) continue;
    final sStart = source.start(sp), sEnd = source.end(sp);
    if (sEnd - sStart < minSharedTokens) continue;

    // Fast skip: only allocate/match if the source passage shares at least one n-gram word.
    var hasAny = false;
    for (var t = sStart; t < sEnd; t++) {
      if (citingWordSet.contains(
        _normToken(sourceText.value(t), lang, stripSemiticProclitics: stripSemiticProclitics),
      )) {
        hasAny = true;
        break;
      }
    }
    if (!hasAny) continue;

    final sTokens = [
      for (var t = sStart; t < sEnd; t++)
        _normToken(sourceText.value(t), lang, stripSemiticProclitics: stripSemiticProclitics),
    ];
    ({int cOff, int sOff, int len})? best;
    for (var j = 0; j <= sTokens.length - minSharedTokens; j++) {
      if (!citingWordSet.contains(sTokens[j])) continue;
      final slice = sTokens.sublist(j, j + minSharedTokens);
      if (slice.any((w) => w.isEmpty)) continue;
      final cHits = citingIndex[slice.join(' ')];
      if (cHits == null) continue;
      for (final cOff in cHits) {
        var len = minSharedTokens;
        while (cOff + len < cTokens.length &&
            j + len < sTokens.length &&
            cTokens[cOff + len].isNotEmpty &&
            cTokens[cOff + len] == sTokens[j + len]) {
          len++;
        }
        if (best == null || len > best.len) {
          best = (cOff: cOff, sOff: j, len: len);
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
    final reviewed = reviewedByTarget[source.refs[sp]];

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
        confidence: reviewed != null && reviewed.status != QuotationReviewStatus.candidate
            ? 1.0
            : double.parse(confidence.toStringAsFixed(3)),
        citingAttribution: citing.info.attribution,
        sourceAttribution: source.info.attribution,
        sourceLicence: source.info.licence.id,
        status: reviewed?.status ?? QuotationReviewStatus.candidate,
        evidenceKind: reviewed?.evidenceKind ?? ParallelEvidenceKind.candidateParallel,
        note: reviewed?.note ?? '',
      ),
    );
  }

  results.sort((a, b) {
    final rankA = a.status == QuotationReviewStatus.verified
        ? 0
        : a.status == QuotationReviewStatus.editorial
        ? 1
        : 2;
    final rankB = b.status == QuotationReviewStatus.verified
        ? 0
        : b.status == QuotationReviewStatus.editorial
        ? 1
        : 2;
    if (rankA != rankB) return rankA.compareTo(rankB);
    return b.sharedTokens.compareTo(a.sharedTokens);
  });
  return results;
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

/// One held-out commentary-to-source benchmark panel with gold quotation pairs
/// (`SCH-05`).
class QuotationBenchmarkPanel {
  const QuotationBenchmarkPanel({
    required this.name,
    required this.language,
    required this.citing,
    required this.source,
    required this.gold,
  });

  final String name;
  final String language;
  final Pack citing;
  final Pack source;
  final List<QuotationGold> gold;
}

/// Per-panel evaluation breakdown inside a [QuotationBenchmarkReport] (`SCH-05`).
class QuotationBenchmarkPanelResult {
  const QuotationBenchmarkPanelResult({
    required this.name,
    required this.language,
    required this.evaluation,
    required this.candidates,
  });

  final String name;
  final String language;
  final QuotationEvaluation evaluation;
  final List<QuotationCandidate> candidates;

  Map<String, Object?> toJson() => {
    'name': name,
    'language': language,
    'evaluation': evaluation.toJson(),
  };
}

/// Aggregate multi-panel precision, recall, F1, and span-accuracy report across
/// held-out commentary pairs (`SCH-05`).
class QuotationBenchmarkReport {
  const QuotationBenchmarkReport({
    required this.minSharedTokens,
    required this.panels,
    required this.aggregate,
  });

  final int minSharedTokens;
  final List<QuotationBenchmarkPanelResult> panels;
  final QuotationEvaluation aggregate;

  Map<String, Object?> toJson() => {
    'minSharedTokens': minSharedTokens,
    'aggregate': aggregate.toJson(),
    'panels': [for (final p in panels) p.toJson()],
  };
}

/// Runs [extractQuotationCandidates] and [evaluateQuotationCandidates] across a
/// list of held-out [panels], preserving each panel's metrics and aggregating
/// micro-averaged precision, recall, F1, exact span accuracy, and unreviewed
/// candidate counts (`SCH-05`).
QuotationBenchmarkReport runQuotationBenchmark(
  List<QuotationBenchmarkPanel> panels, {
  int minSharedTokens = 4,
  int maxCandidatesPerPanel = 500,
  bool stripSemiticProclitics = false,
}) {
  final results = <QuotationBenchmarkPanelResult>[];
  var tp = 0;
  var fp = 0;
  var fn = 0;
  var spanExact = 0;
  var predicted = 0;
  var gold = 0;
  var unreviewed = 0;

  for (final panel in panels) {
    final candidates = extractQuotationCandidates(
      panel.citing,
      panel.source,
      minSharedTokens: minSharedTokens,
      maxCandidates: maxCandidatesPerPanel,
      stripSemiticProclitics: stripSemiticProclitics,
    );
    final eval = evaluateQuotationCandidates(candidates, panel.gold);
    results.add(
      QuotationBenchmarkPanelResult(
        name: panel.name,
        language: panel.language,
        evaluation: eval,
        candidates: List<QuotationCandidate>.unmodifiable(candidates),
      ),
    );
    tp += eval.truePositives;
    fp += eval.falsePositives;
    fn += eval.falseNegatives;
    spanExact += eval.spanExactMatches;
    predicted += eval.totalPredicted;
    gold += eval.totalGold;
    unreviewed += eval.unreviewedCount;
  }

  return QuotationBenchmarkReport(
    minSharedTokens: minSharedTokens,
    panels: List<QuotationBenchmarkPanelResult>.unmodifiable(results),
    aggregate: QuotationEvaluation(
      truePositives: tp,
      falsePositives: fp,
      falseNegatives: fn,
      spanExactMatches: spanExact,
      totalPredicted: predicted,
      totalGold: gold,
      unreviewedCount: unreviewed,
    ),
  );
}

/// Serializes [candidates] to a UTF-8 TSV table preserving exact spans,
/// review status, evidence kind, source attribution, and licence (`SCH-05`).
String exportQuotationCandidatesTsv(List<QuotationCandidate> candidates) {
  String cell(String s) => s.replaceAll('\t', ' ').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
  final out = StringBuffer(
    'citing_edition\tciting_ref\tciting_start\tciting_end\t'
    'source_edition\tsource_ref\tsource_start\tsource_end\t'
    'shared_tokens\tconfidence\tstatus\tevidence_kind\t'
    'citing_excerpt\tsource_excerpt\tsource_licence\tsource_attribution\n',
  );
  for (final c in candidates) {
    out.writeln(
      [
        cell(c.citingEditionId),
        cell(c.citingRef),
        '${c.citingStart}',
        '${c.citingEnd}',
        cell(c.sourceEditionId),
        cell(c.sourceRef),
        '${c.sourceStart}',
        '${c.sourceEnd}',
        '${c.sharedTokens}',
        c.confidence.toStringAsFixed(3),
        cell(c.status.name),
        cell(c.evidenceKind.name),
        cell(c.citingExcerpt),
        cell(c.sourceExcerpt),
        cell(c.sourceLicence),
        cell(c.sourceAttribution),
      ].join('\t'),
    );
  }
  return out.toString();
}

/// Formats a [QuotationBenchmarkReport] as a reproducible Markdown table with
/// per-panel and micro-averaged precision, recall, F1, and span accuracy
/// (`SCH-05`).
String exportQuotationBenchmarkMarkdown(QuotationBenchmarkReport report) {
  String pct(double v) => '${(v * 100).toStringAsFixed(1)}%';
  final out = StringBuffer()
    ..writeln('| Panel | Lang | TP | FP | FN | Precision | Recall | F1 | Span Acc | Unreviewed |')
    ..writeln('|---|---|---:|---:|---:|---:|---:|---:|---:|---:|');
  for (final p in report.panels) {
    final e = p.evaluation;
    out.writeln(
      '| ${p.name} | `${p.language}` | ${e.truePositives} | ${e.falsePositives} | '
      '${e.falseNegatives} | ${pct(e.precision)} | ${pct(e.recall)} | ${pct(e.f1)} | '
      '${pct(e.spanAccuracy)} | ${e.unreviewedCount} |',
    );
  }
  final a = report.aggregate;
  out.writeln(
    '| **Aggregate** (`min=${report.minSharedTokens}`) | — | **${a.truePositives}** | '
    '**${a.falsePositives}** | **${a.falseNegatives}** | **${pct(a.precision)}** | '
    '**${pct(a.recall)}** | **${pct(a.f1)}** | **${pct(a.spanAccuracy)}** | '
    '**${a.unreviewedCount}** |',
  );
  return out.toString();
}

/// Aggregate summary of extracted [QuotationCandidate]s (`SCH-05`).
class QuotationSummary {
  const QuotationSummary({
    required this.totalCandidates,
    required this.verifiedCount,
    required this.editorialCount,
    required this.unreviewedCount,
    required this.rejectedCount,
    required this.uniqueCitingPassages,
    required this.uniqueSourcePassages,
    required this.topSourceRefs,
  });

  final int totalCandidates;
  final int verifiedCount;
  final int editorialCount;
  final int unreviewedCount;
  final int rejectedCount;
  final int uniqueCitingPassages;
  final int uniqueSourcePassages;
  final List<({String ref, int count})> topSourceRefs;

  Map<String, Object?> toJson() => {
    'totalCandidates': totalCandidates,
    'verifiedCount': verifiedCount,
    'editorialCount': editorialCount,
    'unreviewedCount': unreviewedCount,
    'rejectedCount': rejectedCount,
    'uniqueCitingPassages': uniqueCitingPassages,
    'uniqueSourcePassages': uniqueSourcePassages,
    'topSourceRefs': [
      for (final e in topSourceRefs) {'ref': e.ref, 'count': e.count},
    ],
  };
}

/// Computes summary statistics across extracted quotation [candidates] (`SCH-05`).
QuotationSummary summarizeQuotationCandidates(
  List<QuotationCandidate> candidates, {
  int topLimit = 5,
}) {
  var verified = 0;
  var editorial = 0;
  var unreviewed = 0;
  var rejected = 0;
  final citingRefs = <String>{};
  final sourceRefs = <String>{};
  final sourceCounts = <String, int>{};
  for (final c in candidates) {
    switch (c.status) {
      case QuotationReviewStatus.verified:
        verified++;
      case QuotationReviewStatus.editorial:
        editorial++;
      case QuotationReviewStatus.candidate:
        unreviewed++;
      case QuotationReviewStatus.rejected:
        rejected++;
    }
    citingRefs.add('${c.citingEditionId}:${c.citingRef}');
    sourceRefs.add('${c.sourceEditionId}:${c.sourceRef}');
    sourceCounts[c.sourceRef] = (sourceCounts[c.sourceRef] ?? 0) + 1;
  }
  final ranked = sourceCounts.entries.toList()
    ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key));
  return QuotationSummary(
    totalCandidates: candidates.length,
    verifiedCount: verified,
    editorialCount: editorial,
    unreviewedCount: unreviewed,
    rejectedCount: rejected,
    uniqueCitingPassages: citingRefs.length,
    uniqueSourcePassages: sourceRefs.length,
    topSourceRefs: [for (final e in ranked.take(topLimit)) (ref: e.key, count: e.value)],
  );
}

/// Formats extracted quotation [candidates] as a Markdown report with summary
/// statistics and side-by-side citing/source excerpts (`SCH-05`).
String exportQuotationCandidatesMarkdown(List<QuotationCandidate> candidates) {
  String mdCell(String s) => s.replaceAll('|', r'\|').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
  final summary = summarizeQuotationCandidates(candidates);
  final out = StringBuffer()
    ..writeln('# Quotation Candidates Report')
    ..writeln()
    ..writeln(
      '- Total: **${summary.totalCandidates}** · Verified: **${summary.verifiedCount}** · '
      'Editorial: **${summary.editorialCount}** · Unreviewed candidates: **${summary.unreviewedCount}** · '
      'Unique source passages: **${summary.uniqueSourcePassages}**',
    )
    ..writeln();
  if (candidates.isEmpty) {
    out.writeln('_No quotation candidates found._');
    return out.toString();
  }
  out
    ..writeln('| Citing | Source | Tokens | Status | Citing Excerpt | Source Excerpt |')
    ..writeln('|---|---|---:|---|---|---|');
  for (final c in candidates) {
    out.writeln(
      '| ${mdCell('${c.citingEditionId} ${c.citingRef}')} | '
      '${mdCell('${c.sourceEditionId} ${c.sourceRef}')} | '
      '${c.sharedTokens} | `${c.status.name}` | '
      '${mdCell(c.citingExcerpt)} | ${mdCell(c.sourceExcerpt)} |',
    );
  }
  return out.toString();
}

String _normToken(String token, String lang, {bool stripSemiticProclitics = false}) {
  var folded = fold(token.replaceAll(_nonWord, ''), lang).trim();
  if (!stripSemiticProclitics || folded.length < 4) return folded;
  final base = lang.toLowerCase().split(RegExp(r'[-_]')).first;
  if (base == 'ar' || base == 'arb' || base == 'ara') {
    const prefixes = {'و', 'ف', 'ب', 'ك', 'ل'};
    if (folded.startsWith('لل') && folded.length >= 4) {
      return 'ال${folded.substring(2)}';
    }
    if (prefixes.contains(folded[0]) && folded.length >= 4) {
      return folded.substring(1);
    }
  } else if (base == 'he' || base == 'hbo' || base == 'heb' || base == 'jrb') {
    const prefixes = {'ו', 'ב', 'כ', 'ל', 'מ', 'ש'};
    if (prefixes.contains(folded[0]) && folded.length >= 4) {
      return folded.substring(1);
    }
  } else if (base == 'syc' || base == 'syr' || base == 'arc') {
    const prefixes = {'ܘ', 'ܒ', 'ܕ', 'ܠ'};
    if (prefixes.contains(folded[0]) && folded.length >= 4) {
      return folded.substring(1);
    }
  }
  return folded;
}

final _nonWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
