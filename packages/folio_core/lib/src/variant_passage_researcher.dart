/// Variant passage researcher (`CAT-10`).
///
/// Searches installed editions for retrieval candidates matching a structured
/// combination of required and optional terms, synonym/reading alternatives,
/// surface/lemma/root layers, minimum term coverage, and configurable token
/// window & ordering constraints.
///
/// Every returned hit is explicitly labelled as an unreviewed retrieval
/// candidate ([QuotationReviewStatus.candidate]) with transparent score
/// breakdown and exact source token spans — never presented as a proven
/// textual variant or proven dependence.
///
/// Pure Dart, no `dart:io`.
library;

import 'dart:math' as math;

import 'fold.dart';
import 'pack.dart';
import 'quotation_candidates.dart';
import 'search_export.dart';

/// Whether a term slot must appear in every candidate window or contributes
/// optional coverage weight.
enum VariantTermRequirement { required, optional }

/// Token layer matched by a [VariantQueryTerm].
enum VariantTermLayer { surface, lemma, root }

/// Token ordering constraint within a candidate window.
enum VariantOrderConstraint { unordered, ordered }

/// One structured term slot in a [VariantPassageQuery] (`CAT-10`).
class VariantQueryTerm {
  VariantQueryTerm({
    required Iterable<String> alternatives,
    this.layer = VariantTermLayer.surface,
    this.requirement = VariantTermRequirement.required,
    this.weight = 1.0,
    this.cliticAware = false,
  }) : alternatives = List.unmodifiable([
         for (final a in alternatives)
           if (a.trim().isNotEmpty) a.trim(),
       ]);

  /// Primary term plus optional synonyms / alternative readings.
  final List<String> alternatives;
  final VariantTermLayer layer;
  final VariantTermRequirement requirement;
  final double weight;

  /// When true on Arabic surface terms, also matches common proclitic forms
  /// (`ال`, `و`, `وال`, `ب`, `بال`, `ل`, `لل`, `ف`, `فال`, `ك`, `كال`).
  final bool cliticAware;

  bool get isEmpty => alternatives.isEmpty;

  Map<String, Object?> toJson() => {
    'alternatives': alternatives,
    'layer': layer.name,
    'requirement': requirement.name,
    'weight': weight,
    if (cliticAware) 'cliticAware': true,
  };
}

/// Structured search specification for [searchVariantPassages] (`CAT-10`).
class VariantPassageQuery {
  const VariantPassageQuery({
    required this.terms,
    this.minCoverage = 0.6,
    this.windowTokens = 25,
    this.order = VariantOrderConstraint.unordered,
    this.allowCrossPassage = false,
    this.fallbackToSurface = false,
    this.limit = 25,
  });

  final List<VariantQueryTerm> terms;

  /// Minimum fraction (`0.0..1.0`) of active query terms that must match inside
  /// the candidate window (in addition to all `required` terms).
  final double minCoverage;

  /// Maximum token span width (`endToken - startToken`) for a candidate window.
  final int windowTokens;

  /// Whether matched term positions must follow the query term order.
  final VariantOrderConstraint order;

  /// When true, candidate windows may span consecutive passages in the same pack.
  final bool allowCrossPassage;

  /// When true and a pack lacks `lemma` or `root`, falls back to folded surface
  /// tokens while noting the fallback; when false, skips packs missing the
  /// requested layer and reports them explicitly in [VariantSearchReport.warnings].
  final bool fallbackToSurface;

  /// Maximum ranked candidates to return.
  final int limit;

  bool get isEmpty => terms.every((t) => t.isEmpty);

  /// Derives a starter [VariantPassageQuery] from a passage/token selection
  /// `[startToken, endToken)` in [pack], picking up to [maxTerms] distinctive
  /// content terms (marking the first [requiredCount] as `required` and the
  /// rest as `optional`).
  factory VariantPassageQuery.fromSelection(
    Pack pack,
    int startToken,
    int endToken, {
    VariantTermLayer layer = VariantTermLayer.surface,
    int maxTerms = 6,
    int requiredCount = 2,
    double minCoverage = 0.5,
    int windowTokens = 30,
    bool cliticAware = true,
  }) {
    final from = startToken.clamp(0, pack.tokenCount);
    final to = endToken.clamp(from, pack.tokenCount);
    final lang = pack.info.language;
    final textLayer = pack.layer('text')!;
    final chosenLayer = switch (layer) {
      VariantTermLayer.surface => textLayer,
      VariantTermLayer.lemma => pack.layer('lemma') ?? textLayer,
      VariantTermLayer.root => pack.layer('root') ?? textLayer,
    };
    final effectiveLayer = switch (layer) {
      VariantTermLayer.lemma when pack.layer('lemma') == null => VariantTermLayer.surface,
      VariantTermLayer.root when pack.layer('root') == null => VariantTermLayer.surface,
      _ => layer,
    };

    final seen = <String>{};
    final extracted = <String>[];
    for (var t = from; t < to; t++) {
      final raw = chosenLayer.value(t).trim();
      final folded = fold(raw, lang);
      if (folded.length < 3 || _stopTokens.contains(folded)) continue;
      if (seen.add(folded)) extracted.add(raw);
      if (extracted.length >= maxTerms) break;
    }

    return VariantPassageQuery(
      terms: [
        for (var i = 0; i < extracted.length; i++)
          VariantQueryTerm(
            alternatives: [extracted[i]],
            layer: effectiveLayer,
            requirement: i < requiredCount
                ? VariantTermRequirement.required
                : VariantTermRequirement.optional,
            cliticAware: cliticAware && effectiveLayer == VariantTermLayer.surface,
          ),
      ],
      minCoverage: minCoverage,
      windowTokens: windowTokens,
    );
  }
}

/// One matched term occurrence inside a [VariantPassageCandidate] span.
class VariantTermMatch {
  const VariantTermMatch({
    required this.termIndex,
    required this.matchedAlternative,
    required this.tokenIndex,
    required this.surfaceForm,
    required this.layerUsed,
    required this.requirement,
  });

  final int termIndex;
  final String matchedAlternative;
  final int tokenIndex;
  final String surfaceForm;
  final VariantTermLayer layerUsed;
  final VariantTermRequirement requirement;

  Map<String, Object?> toJson() => {
    'termIndex': termIndex,
    'matchedAlternative': matchedAlternative,
    'tokenIndex': tokenIndex,
    'surfaceForm': surfaceForm,
    'layerUsed': layerUsed.name,
    'requirement': requirement.name,
  };
}

/// Ranked variant-passage retrieval candidate (`CAT-10`).
class VariantPassageCandidate {
  const VariantPassageCandidate({
    required this.editionId,
    required this.editionTitle,
    required this.author,
    required this.language,
    required this.ref,
    required this.endRef,
    required this.passageIndex,
    required this.startToken,
    required this.endToken,
    required this.excerpt,
    required this.matchedTerms,
    required this.missingOptionalTerms,
    required this.coverageRatio,
    required this.orderScore,
    required this.compactnessScore,
    required this.score,
    required this.explanation,
    required this.attribution,
    required this.licence,
    this.sourceVersion = '',
    this.status = QuotationReviewStatus.candidate,
  });

  static const String candidateNotice =
      'Retrieval candidate (unreviewed) — not a proven textual variant or dependence.';

  final String editionId;
  final String editionTitle;
  final String author;
  final String language;
  final String ref;
  final String endRef;
  final int passageIndex;

  /// Exact half-open source token span `[startToken, endToken)` in [editionId].
  final int startToken;
  final int endToken;
  final String excerpt;
  final List<VariantTermMatch> matchedTerms;
  final List<String> missingOptionalTerms;
  final double coverageRatio;
  final double orderScore;
  final double compactnessScore;
  final double score;
  final String explanation;
  final String attribution;
  final String licence;
  final String sourceVersion;
  final QuotationReviewStatus status;

  bool get crossesPassages => endRef != ref;
  String get targetKey => '$editionId:$ref';

  Map<String, Object?> toJson() => {
    'editionId': editionId,
    'editionTitle': editionTitle,
    if (author.isNotEmpty) 'author': author,
    'language': language,
    'ref': ref,
    if (crossesPassages) 'endRef': endRef,
    'passageIndex': passageIndex,
    'startToken': startToken,
    'endToken': endToken,
    'excerpt': excerpt,
    'matchedTerms': [for (final m in matchedTerms) m.toJson()],
    if (missingOptionalTerms.isNotEmpty) 'missingOptionalTerms': missingOptionalTerms,
    'coverageRatio': double.parse(coverageRatio.toStringAsFixed(3)),
    'orderScore': double.parse(orderScore.toStringAsFixed(3)),
    'compactnessScore': double.parse(compactnessScore.toStringAsFixed(3)),
    'score': double.parse(score.toStringAsFixed(3)),
    'explanation': explanation,
    'status': status.name,
    'candidateNotice': candidateNotice,
    'attribution': attribution,
    'licence': licence,
    if (sourceVersion.isNotEmpty) 'sourceVersion': sourceVersion,
  };
}

/// Complete report from [searchVariantPassages], including explicit layer
/// warnings for skipped packs.
class VariantSearchReport {
  const VariantSearchReport({
    required this.candidates,
    required this.searchedEditions,
    required this.warnings,
  });

  final List<VariantPassageCandidate> candidates;
  final List<String> searchedEditions;
  final List<String> warnings;

  Map<String, Object?> toJson() => {
    'searchedEditions': searchedEditions,
    'candidateCount': candidates.length,
    if (warnings.isNotEmpty) 'warnings': warnings,
    'candidateNotice': VariantPassageCandidate.candidateNotice,
    'candidates': [for (final c in candidates) c.toJson()],
  };
}

/// Searches [corpus] for ranked [VariantPassageCandidate] spans matching [query].
VariantSearchReport searchVariantPassages(Iterable<Pack> corpus, VariantPassageQuery query) {
  final activeTerms = [
    for (final t in query.terms)
      if (!t.isEmpty) t,
  ];
  if (activeTerms.isEmpty) {
    return const VariantSearchReport(candidates: [], searchedEditions: [], warnings: []);
  }

  final window = query.windowTokens < 1 ? 1 : query.windowTokens;
  final minCov = query.minCoverage.clamp(0.0, 1.0);
  final minMatchedCount = math.max(1, (activeTerms.length * minCov).ceil());
  final totalWeight = activeTerms.fold<double>(0.0, (s, t) => s + t.weight);
  final requiredIndices = <int>{
    for (var i = 0; i < activeTerms.length; i++)
      if (activeTerms[i].requirement == VariantTermRequirement.required) i,
  };

  final allCandidates = <VariantPassageCandidate>[];
  final searched = <String>[];
  final warnings = <String>[];

  for (final pack in corpus) {
    final info = pack.info;
    final lang = info.language;
    final textLayer = pack.layer('text');
    if (textLayer == null || pack.tokenCount == 0) continue;

    // Resolve requested layer per term; never silently skip missing layers.
    final resolvedLayers = <(Layer, VariantTermLayer)>[];
    final missing = <String>{};
    for (final t in activeTerms) {
      final wantedName = switch (t.layer) {
        VariantTermLayer.surface => 'form',
        VariantTermLayer.lemma => 'lemma',
        VariantTermLayer.root => 'root',
      };
      final layer = pack.layer(wantedName);
      if (layer != null) {
        resolvedLayers.add((layer, t.layer));
      } else if (t.layer == VariantTermLayer.surface) {
        resolvedLayers.add((textLayer, VariantTermLayer.surface));
      } else if (query.fallbackToSurface) {
        resolvedLayers.add((pack.layer('form') ?? textLayer, VariantTermLayer.surface));
        warnings.add('${info.id}: missing $wantedName layer (fell back to surface)');
      } else {
        missing.add(wantedName);
      }
    }
    if (missing.isNotEmpty) {
      warnings.add('Skipped ${info.id}: missing layer(s) ${missing.join(', ')}');
      continue;
    }
    searched.add(info.id);

    // Precompute folded alternative lookup sets per term slot.
    final altSets = <Map<String, String>>[];
    for (final t in activeTerms) {
      final map = <String, String>{};
      for (final alt in t.alternatives) {
        final folded = fold(alt, lang);
        if (folded.isNotEmpty) map.putIfAbsent(folded, () => alt);
        if (t.cliticAware && t.layer == VariantTermLayer.surface && _hasArabic(alt)) {
          for (final v in expandArabicClitics(alt)) {
            final fv = fold(v, lang);
            if (fv.isNotEmpty) map.putIfAbsent(fv, () => alt);
          }
        }
      }
      altSets.add(map);
    }

    // Collect every token hit across the pack: (tokenIndex, termIndex, matchedAlt, layerUsed).
    final occurrences = <({int token, int termIdx, String alt, VariantTermLayer layerUsed})>[];
    for (var tok = 0; tok < pack.tokenCount; tok++) {
      for (var ti = 0; ti < activeTerms.length; ti++) {
        final (layer, layerUsed) = resolvedLayers[ti];
        final val = layer.value(tok);
        if (val.isEmpty) continue;
        final folded = layerUsed == VariantTermLayer.surface && layer == pack.layer('form')
            ? val
            : fold(val, lang);
        final matchedAlt = altSets[ti][folded];
        if (matchedAlt != null) {
          occurrences.add((token: tok, termIdx: ti, alt: matchedAlt, layerUsed: layerUsed));
        }
      }
    }
    if (occurrences.isEmpty) continue;

    // Group or scan candidate windows anchored at each occurrence.
    final bestByAnchorPassage = <int, VariantPassageCandidate>{};
    for (var i = 0; i < occurrences.length; i++) {
      final anchor = occurrences[i];
      final startPassage = pack.passageOf(anchor.token);
      final maxEndToken = query.allowCrossPassage
          ? math.min(pack.tokenCount, anchor.token + window)
          : math.min(pack.end(startPassage), anchor.token + window);

      // Collect earliest matching occurrence per term inside [anchor.token, maxEndToken).
      final picked = <int, ({int token, String alt, VariantTermLayer layerUsed})>{};
      for (var j = i; j < occurrences.length; j++) {
        final occ = occurrences[j];
        if (occ.token >= maxEndToken) break;
        if (!query.allowCrossPassage && pack.passageOf(occ.token) != startPassage) break;
        // For ordered constraint, ensure we keep the first occurrence respecting increasing order.
        if (!picked.containsKey(occ.termIdx)) {
          picked[occ.termIdx] = (token: occ.token, alt: occ.alt, layerUsed: occ.layerUsed);
        }
      }

      if (picked.length < minMatchedCount) continue;
      if (!requiredIndices.every(picked.containsKey)) continue;

      final sortedTermIndices = picked.keys.toList()..sort();
      final matchedList = <VariantTermMatch>[
        for (final ti in sortedTermIndices)
          VariantTermMatch(
            termIndex: ti,
            matchedAlternative: picked[ti]!.alt,
            tokenIndex: picked[ti]!.token,
            surfaceForm: textLayer.value(picked[ti]!.token),
            layerUsed: picked[ti]!.layerUsed,
            requirement: activeTerms[ti].requirement,
          ),
      ];

      // Check ordered constraint if requested: matched token positions must be strictly/monotonically increasing in term order.
      var inOrderPairs = 0;
      var totalPairs = 0;
      for (var a = 0; a < matchedList.length; a++) {
        for (var b = a + 1; b < matchedList.length; b++) {
          totalPairs++;
          if (matchedList[a].tokenIndex <= matchedList[b].tokenIndex) inOrderPairs++;
        }
      }
      final orderScore = totalPairs == 0 ? 1.0 : inOrderPairs / totalPairs;
      if (query.order == VariantOrderConstraint.ordered && orderScore < 1.0) continue;

      var spanStart = matchedList.first.tokenIndex;
      var spanEnd = matchedList.first.tokenIndex + 1;
      for (final m in matchedList) {
        if (m.tokenIndex < spanStart) spanStart = m.tokenIndex;
        if (m.tokenIndex + 1 > spanEnd) spanEnd = m.tokenIndex + 1;
      }
      final spanWidth = spanEnd - spanStart;
      if (spanWidth > window) continue;

      final matchedWeight = [
        for (final ti in sortedTermIndices) activeTerms[ti].weight,
      ].fold<double>(0.0, (s, w) => s + w);
      final weightedCoverage = totalWeight > 0 ? matchedWeight / totalWeight : 0.0;
      final coverageRatio = matchedList.length / activeTerms.length;
      final compactnessScore = matchedList.length <= 1
          ? 1.0
          : (matchedList.length / spanWidth).clamp(0.0, 1.0);
      final score = 0.55 * weightedCoverage + 0.25 * compactnessScore + 0.20 * orderScore;

      final missingOpt = <String>[
        for (var ti = 0; ti < activeTerms.length; ti++)
          if (!picked.containsKey(ti)) activeTerms[ti].alternatives.first,
      ];

      final startP = pack.passageOf(spanStart);
      final endP = pack.passageOf(spanEnd - 1);
      final excerpt = pack.text(spanStart, spanEnd).trim();
      final explanation =
          'Matched ${matchedList.length}/${activeTerms.length} terms '
          '(${(coverageRatio * 100).round()}% coverage, span $spanWidth tok, '
          'order ${(orderScore * 100).round()}%): '
          '${matchedList.map((m) => '${m.surfaceForm}←${m.matchedAlternative}').join(', ')}';

      final candidate = VariantPassageCandidate(
        editionId: info.id,
        editionTitle: info.title,
        author: info.author ?? '',
        language: info.language,
        ref: pack.refs[startP],
        endRef: pack.refs[endP],
        passageIndex: startP,
        startToken: spanStart,
        endToken: spanEnd,
        excerpt: excerpt,
        matchedTerms: List.unmodifiable(matchedList),
        missingOptionalTerms: List.unmodifiable(missingOpt),
        coverageRatio: coverageRatio,
        orderScore: orderScore,
        compactnessScore: compactnessScore,
        score: score,
        explanation: explanation,
        attribution: info.attribution,
        licence: info.licence.id,
        sourceVersion: info.revision ?? '',
      );

      final existing = bestByAnchorPassage[startP];
      if (existing == null ||
          candidate.score > existing.score ||
          (candidate.score == existing.score &&
              (candidate.endToken - candidate.startToken) <
                  (existing.endToken - existing.startToken))) {
        bestByAnchorPassage[startP] = candidate;
      }
    }

    allCandidates.addAll(bestByAnchorPassage.values);
  }

  allCandidates.sort((a, b) {
    final s = b.score.compareTo(a.score);
    if (s != 0) return s;
    final c = b.coverageRatio.compareTo(a.coverageRatio);
    if (c != 0) return c;
    return a.targetKey.compareTo(b.targetKey);
  });

  final capped = query.limit > 0 && allCandidates.length > query.limit
      ? allCandidates.sublist(0, query.limit)
      : allCandidates;

  return VariantSearchReport(
    candidates: List.unmodifiable(capped),
    searchedEditions: List.unmodifiable(searched),
    warnings: List.unmodifiable(warnings),
  );
}

// ---------------------------------------------------------------------------
// Precision / Recall Evaluation Harness (CAT-10)
// ---------------------------------------------------------------------------

/// One benchmark case for evaluating [searchVariantPassages].
class VariantBenchmarkCase {
  const VariantBenchmarkCase({
    required this.id,
    required this.description,
    required this.query,
    required this.expectedTargets,
  });

  final String id;
  final String description;
  final VariantPassageQuery query;

  /// Expected `editionId:ref` keys that should be retrieved.
  final Set<String> expectedTargets;
}

/// Precision / recall metrics over one or more [VariantBenchmarkCase]s.
class VariantBenchmarkMetrics {
  const VariantBenchmarkMetrics({
    required this.truePositives,
    required this.falsePositives,
    required this.falseNegatives,
  });

  final int truePositives;
  final int falsePositives;
  final int falseNegatives;

  double get precision => (truePositives + falsePositives) == 0
      ? 1.0
      : truePositives / (truePositives + falsePositives);

  double get recall => (truePositives + falseNegatives) == 0
      ? 1.0
      : truePositives / (truePositives + falseNegatives);

  double get f1 => (precision + recall) == 0 ? 0.0 : 2 * precision * recall / (precision + recall);
}

/// Evaluates [cases] against [corpus], reporting micro-averaged precision,
/// recall, and F1 over exact `editionId:ref` retrieval targets.
VariantBenchmarkMetrics evaluateVariantResearcher(
  Iterable<Pack> corpus,
  Iterable<VariantBenchmarkCase> cases,
) {
  var tp = 0, fp = 0, fn = 0;
  for (final c in cases) {
    final report = searchVariantPassages(corpus, c.query);
    final predicted = {for (final hit in report.candidates) hit.targetKey};
    for (final p in predicted) {
      if (c.expectedTargets.contains(p)) {
        tp++;
      } else {
        fp++;
      }
    }
    for (final e in c.expectedTargets) {
      if (!predicted.contains(e)) fn++;
    }
  }
  return VariantBenchmarkMetrics(truePositives: tp, falsePositives: fp, falseNegatives: fn);
}

bool _hasArabic(String s) => RegExp(r'[\u0600-\u06FF]').hasMatch(s);

const _stopTokens = {
  'the',
  'and',
  'for',
  'that',
  'with',
  'from',
  'this',
  'est',
  'sunt',
  'non',
  'sed',
  'aut',
  'vel',
  'quod',
  'quia',
  'καί',
  'και',
  'του',
  'των',
  'την',
  'τον',
  'من',
  'في',
  'على',
  'إلى',
  'الى',
  'عن',
  'أن',
  'ان',
  'هو',
  'هي',
  'التي',
  'الذي',
};
