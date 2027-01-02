import 'dart:math' as math;

import 'diachronic.dart';
import 'notebook.dart';
import 'pack.dart';
import 'query.dart';
import 'reuse_eval.dart';
import 'text_reuse.dart';
import 'textometry.dart';

// ---------------------------------------------------------------------------
// Assisted Discovery & Research Hypotheses (STUDY-07) — Pure Dart, zero dart:io
// ---------------------------------------------------------------------------

/// Category of suggested scholarly research hypothesis.
enum HypothesisKind { unusualConstruction, diachronicShift, possibleAllusion }

/// Explicit human-review gate state. Automated discovery NEVER promotes a
/// suggestion to [confirmedByHuman] without an explicit human action.
enum HypothesisReviewStatus { unreviewedSuggestion, deferred, rejected, confirmedByHuman }

double _round4(double v) => v.isFinite ? (v * 10000).roundToDouble() / 10000 : 0.0;

String _csvCell(String s) {
  if (s.contains(',') || s.contains('"') || s.contains('\n') || s.contains('\r')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

/// Complementary error function $\operatorname{erfc}(x)$ (Abramowitz & Stegun 7.1.26)
/// used for exact two-sided $\chi^2_1$ p-values from Dunning $G^2$.
double _erfc(double x) {
  final z = x.abs();
  final t = 1.0 / (1.0 + 0.5 * z);
  final ans =
      t *
      math.exp(
        -z * z -
            1.26551223 +
            t *
                (1.00002368 +
                    t *
                        (0.37409196 +
                            t *
                                (0.09678418 +
                                    t *
                                        (-0.18628806 +
                                            t *
                                                (0.27886807 +
                                                    t *
                                                        (-1.13520398 +
                                                            t *
                                                                (1.48851587 +
                                                                    t *
                                                                        (-0.82215223 +
                                                                            t * 0.17087277)))))))),
      );
  return x >= 0 ? ans : 2.0 - ans;
}

double _chiSq1PValue(double stat) {
  if (!stat.isFinite || stat <= 0) return 1.0;
  return _erfc(math.sqrt(stat / 2.0)).clamp(0.0, 1.0);
}

/// Inspectable primary-source passage supporting a suggested hypothesis.
class HypothesisEvidence {
  const HypothesisEvidence({
    required this.packId,
    required this.ref,
    required this.snippet,
    this.otherPackId = '',
    this.otherRef = '',
    this.otherSnippet = '',
  });

  final String packId;
  final String ref;
  final String snippet;
  final String otherPackId;
  final String otherRef;
  final String otherSnippet;

  Map<String, Object?> toJson() => {
    'pack_id': packId,
    'ref': ref,
    'snippet': snippet,
    if (otherPackId.isNotEmpty) 'other_pack_id': otherPackId,
    if (otherRef.isNotEmpty) 'other_ref': otherRef,
    if (otherSnippet.isNotEmpty) 'other_snippet': otherSnippet,
  };
}

/// Provenance and permission audit for optional AI/model assistance.
class HypothesisModelAssistance {
  const HypothesisModelAssistance({
    required this.modelVersion,
    required this.permitted,
    this.blockedPacks = const [],
    this.blockedReason = '',
    this.verificationPrompt = '',
    this.disclaimer = 'ai-generated / unreviewed — requires human verification',
  });

  final String modelVersion;
  final bool permitted;
  final List<String> blockedPacks;
  final String blockedReason;
  final String verificationPrompt;
  final String disclaimer;

  Map<String, Object?> toJson() => {
    'model_version': modelVersion,
    'permitted': permitted,
    if (blockedPacks.isNotEmpty) 'blocked_packs': blockedPacks,
    if (blockedReason.isNotEmpty) 'blocked_reason': blockedReason,
    if (permitted && verificationPrompt.isNotEmpty) 'verification_prompt': verificationPrompt,
    'disclaimer': disclaimer,
  };
}

/// One ranked, inspectable scholarly hypothesis generated from statistical
/// evidence against an explicit reference corpus (STUDY-07).
class ResearchHypothesis {
  const ResearchHypothesis({
    required this.id,
    required this.key,
    required this.kind,
    required this.title,
    required this.summary,
    required this.effectMetric,
    required this.effectSize,
    required this.targetFrequency,
    required this.referenceFrequency,
    required this.pValue,
    required this.fdrQValue,
    required this.bonferroniPValue,
    required this.passesFdr,
    required this.ciLow,
    required this.ciHigh,
    required this.alternativeExplanations,
    required this.evidence,
    this.reviewStatus = HypothesisReviewStatus.unreviewedSuggestion,
    this.reviewer,
    this.reviewNote,
    this.modelAssistance,
  });

  final String id;

  /// Canonical evaluation key (e.g. `construction:lemma:ratio`, `shift:ratio`,
  /// `allusion:aug:1.1->thom:1.1`) for unseen-work Precision@K evaluation.
  final String key;
  final HypothesisKind kind;
  final String title;
  final String summary;
  final String effectMetric;
  final double effectSize;
  final int targetFrequency;
  final int referenceFrequency;
  final double pValue;

  /// Benjamini–Hochberg FDR-adjusted $q$-value across all tests in the run.
  final double fdrQValue;

  /// Bonferroni-adjusted $p$-value ($\min(1, m \cdot p)$).
  final double bonferroniPValue;
  final bool passesFdr;
  final double ciLow;
  final double ciHigh;
  final List<String> alternativeExplanations;
  final List<HypothesisEvidence> evidence;
  final HypothesisReviewStatus reviewStatus;
  final String? reviewer;
  final String? reviewNote;
  final HypothesisModelAssistance? modelAssistance;

  /// Always true until an explicit human reviewer records [confirmedByHuman].
  bool get humanReviewRequired => reviewStatus != HypothesisReviewStatus.confirmedByHuman;

  /// Records an explicit human review decision without mutating statistical
  /// provenance. Refuses empty reviewer identifiers.
  ResearchHypothesis reviewedBy({
    required String reviewer,
    required HypothesisReviewStatus status,
    String? note,
  }) {
    final who = reviewer.trim();
    if (who.isEmpty) {
      throw ArgumentError('Human reviewer identifier must not be empty');
    }
    return ResearchHypothesis(
      id: id,
      key: key,
      kind: kind,
      title: title,
      summary: summary,
      effectMetric: effectMetric,
      effectSize: effectSize,
      targetFrequency: targetFrequency,
      referenceFrequency: referenceFrequency,
      pValue: pValue,
      fdrQValue: fdrQValue,
      bonferroniPValue: bonferroniPValue,
      passesFdr: passesFdr,
      ciLow: ciLow,
      ciHigh: ciHigh,
      alternativeExplanations: alternativeExplanations,
      evidence: evidence,
      reviewStatus: status,
      reviewer: who,
      reviewNote: note,
      modelAssistance: modelAssistance,
    );
  }

  ResearchHypothesis _withMultipleTesting({
    required double fdrQ,
    required double bonfP,
    required bool passes,
    HypothesisModelAssistance? assistance,
  }) => ResearchHypothesis(
    id: id,
    key: key,
    kind: kind,
    title: title,
    summary: summary,
    effectMetric: effectMetric,
    effectSize: effectSize,
    targetFrequency: targetFrequency,
    referenceFrequency: referenceFrequency,
    pValue: pValue,
    fdrQValue: fdrQ,
    bonferroniPValue: bonfP,
    passesFdr: passes,
    ciLow: ciLow,
    ciHigh: ciHigh,
    alternativeExplanations: alternativeExplanations,
    evidence: evidence,
    reviewStatus: HypothesisReviewStatus.unreviewedSuggestion,
    modelAssistance: assistance ?? modelAssistance,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'key': key,
    'kind': kind.name,
    'title': title,
    'summary': summary,
    'effect_metric': effectMetric,
    'effect_size': _round4(effectSize),
    'target_frequency': targetFrequency,
    'reference_frequency': referenceFrequency,
    'p_value': _round4(pValue),
    'fdr_q_value': _round4(fdrQValue),
    'bonferroni_p_value': _round4(bonferroniPValue),
    'passes_fdr': passesFdr,
    'ci_low': _round4(ciLow),
    'ci_high': _round4(ciHigh),
    'alternative_explanations': alternativeExplanations,
    'evidence': [for (final e in evidence) e.toJson()],
    'review_status': reviewStatus.name,
    'human_review_required': humanReviewRequired,
    if (reviewer != null) 'reviewer': reviewer,
    if (reviewNote != null && reviewNote!.isNotEmpty) 'review_note': reviewNote,
    if (modelAssistance != null) 'model_assistance': modelAssistance!.toJson(),
  };
}

/// Complete ranked hypothesis discovery report with explicit reference corpus,
/// multiple-testing controls, OCR warning, and permission-checked optional AI
/// assistance summary.
class HypothesisSuggestionReport {
  const HypothesisSuggestionReport({
    required this.targetIds,
    required this.referenceIds,
    required this.fdrAlpha,
    required this.totalTestsRun,
    required this.hypotheses,
    required this.ocrWarning,
    this.modelAssistanceSummary,
  });

  final List<String> targetIds;
  final List<String> referenceIds;
  final double fdrAlpha;
  final int totalTestsRun;
  final List<ResearchHypothesis> hypotheses;
  final CorpusOcrWarning ocrWarning;
  final HypothesisModelAssistance? modelAssistanceSummary;

  int get fdrSignificantCount => hypotheses.where((h) => h.passesFdr).length;

  String toCsv() {
    final b = StringBuffer()
      ..writeln(
        'id,key,kind,title,effect_metric,effect_size,target_freq,reference_freq,'
        'p_value,fdr_q_value,bonferroni_p,passes_fdr,ci_low,ci_high,review_status,'
        'alternative_explanations',
      );
    for (final h in hypotheses) {
      b.writeln(
        [
          _csvCell(h.id),
          _csvCell(h.key),
          _csvCell(h.kind.name),
          _csvCell(h.title),
          _csvCell(h.effectMetric),
          _round4(h.effectSize).toString(),
          h.targetFrequency.toString(),
          h.referenceFrequency.toString(),
          _round4(h.pValue).toString(),
          _round4(h.fdrQValue).toString(),
          _round4(h.bonferroniPValue).toString(),
          h.passesFdr.toString(),
          _round4(h.ciLow).toString(),
          _round4(h.ciHigh).toString(),
          _csvCell(h.reviewStatus.name),
          _csvCell(h.alternativeExplanations.join('; ')),
        ].join(','),
      );
    }
    return b.toString();
  }

  String toMarkdown() {
    final b = StringBuffer()
      ..writeln('# Research Hypothesis Suggestions (Unreviewed)')
      ..writeln()
      ..writeln(
        '> **Human Review Required:** Every item below is a statistical suggestion only and is never promoted to a scholarly attribution without explicit human review.',
      )
      ..writeln()
      ..writeln('- **Target corpus:** ${targetIds.join(', ')}')
      ..writeln('- **Explicit reference corpus:** ${referenceIds.join(', ')}')
      ..writeln(
        '- **Multiple-testing control:** Benjamini–Hochberg FDR (α=$fdrAlpha) + Bonferroni across $totalTestsRun tests ($fdrSignificantCount pass FDR)',
      )
      ..writeln();
    if (ocrWarning.hasWarning) {
      b.writeln('> **OCR Caution:** ${ocrWarning.message}');
      b.writeln();
    }
    if (modelAssistanceSummary case final ai?) {
      b.writeln(
        ai.permitted
            ? '- **Optional model assistance:** `${ai.modelVersion}` (permitted; `${ai.disclaimer}`)'
            : '- **Optional model assistance (`${ai.modelVersion}`):** **BLOCKED** — ${ai.blockedReason}',
      );
      b.writeln();
    }
    b.writeln(
      '| Rank | Kind | Hypothesis | Effect | Freq (T/R) | Raw p | BH q | 95% CI | Alternative explanations |',
    );
    b.writeln('|---|---|---|---|---|---|---|---|---|');
    for (var i = 0; i < hypotheses.length; i++) {
      final h = hypotheses[i];
      b.writeln(
        '| ${i + 1} | ${h.kind.name} | ${h.title} | ${h.effectMetric}=${_round4(h.effectSize)} '
        '| ${h.targetFrequency}/${h.referenceFrequency} | ${_round4(h.pValue)} '
        '| ${_round4(h.fdrQValue)}${h.passesFdr ? '*' : ''} '
        '| [${_round4(h.ciLow)}, ${_round4(h.ciHigh)}] '
        '| ${h.alternativeExplanations.join('; ')} |',
      );
    }
    return b.toString();
  }

  Map<String, Object?> toJson() => {
    'target_ids': targetIds,
    'reference_ids': referenceIds,
    'multiple_testing_method': 'Benjamini-Hochberg FDR + Bonferroni',
    'fdr_alpha': fdrAlpha,
    'total_tests_run': totalTestsRun,
    'fdr_significant_count': fdrSignificantCount,
    'human_review_required': true,
    'ocr_warning': ocrWarning.toJson(),
    if (modelAssistanceSummary != null) 'model_assistance': modelAssistanceSummary!.toJson(),
    'hypotheses': [for (final h in hypotheses) h.toJson()],
  };
}

List<HypothesisEvidence> _sampleEvidenceForTerm(List<Pack> packs, String term, {int limit = 2}) {
  final out = <HypothesisEvidence>[];
  Query? q;
  try {
    q = Query.parse(term);
  } catch (_) {
    q = null;
  }
  for (final p in packs) {
    if (out.length >= limit) break;
    if (q != null) {
      final hits = q.run(p);
      for (final h in hits) {
        if (out.length >= limit) break;
        final pIdx = h.passage;
        final ref = pIdx < p.passageCount ? p.refs[pIdx] : '';
        final s = p.start(pIdx);
        final e = math.min(p.end(pIdx), s + 24);
        out.add(HypothesisEvidence(packId: p.info.id, ref: ref, snippet: p.text(s, e).trim()));
      }
    }
  }
  return out;
}

/// Checks whether optional AI assistance is permitted across [packs], failing
/// closed if any pack carries ND, no-AI, NC, or private/restricted permissions.
HypothesisModelAssistance evaluateHypothesisModelPermissions(
  List<Pack> packs,
  String modelVersion, {
  String prompt = '',
}) {
  final blocked = <String>[];
  for (final p in packs) {
    if (forbidsReuseAiTriage(p.info) || ResearchNotebook.isRestrictedPack(p.info)) {
      blocked.add('${p.info.id} (${p.info.licence.id})');
    }
  }
  if (blocked.isNotEmpty) {
    return HypothesisModelAssistance(
      modelVersion: modelVersion,
      permitted: false,
      blockedPacks: blocked,
      blockedReason:
          'Corpus permissions forbid model assistance on: ${blocked.join(', ')}. '
          'No model prompt emitted.',
    );
  }
  return HypothesisModelAssistance(
    modelVersion: modelVersion,
    permitted: true,
    verificationPrompt: prompt,
  );
}

/// Generates ranked, inspectable scholarly hypotheses comparing [targets]
/// against an explicit [references] corpus, applying Benjamini–Hochberg FDR +
/// Bonferroni multiple-testing controls, listing alternative explanations,
/// checking corpus permissions for optional model assistance, and keeping every
/// item strictly in [HypothesisReviewStatus.unreviewedSuggestion].
HypothesisSuggestionReport suggestResearchHypotheses(
  List<Pack> targets,
  List<Pack> references, {
  int maxSuggestions = 25,
  double fdrAlpha = 0.05,
  int binYears = 100,
  bool includeConstructions = true,
  bool includeShifts = true,
  bool includeAllusions = true,
  Set<String> commonSourceIds = const {},
  String? assistantModelVersion,
}) {
  if (targets.isEmpty) {
    throw ArgumentError('At least one target pack is required');
  }
  if (references.isEmpty) {
    throw ArgumentError('At least one explicit reference pack is required');
  }

  final allPacks = <Pack>[...targets, ...references];
  final ocrWarn = assessCorpusOcrShare(allPacks);
  final rawCandidates = <ResearchHypothesis>[];
  var seq = 0;

  // 1. Unusual lexical / morphosyntactic constructions (target vs explicit reference).
  if (includeConstructions) {
    final hasMorph =
        targets.any((p) => p.layer('pos') != null || p.layer('morph') != null) &&
        references.any((p) => p.layer('pos') != null || p.layer('morph') != null);
    final units = <FeatureUnit>[
      FeatureUnit.auto,
      if (hasMorph) FeatureUnit.pos,
      if (hasMorph) FeatureUnit.deprel,
    ];
    final targetSc = Subcorpus('target', [for (final p in targets) SubcorpusSlice(p)]);
    final refSc = Subcorpus('reference', [for (final p in references) SubcorpusSlice(p)]);

    for (final unit in units) {
      final kw = corpusKeyness(
        targetSc,
        refSc,
        unit: unit,
        minTargetCount: 2,
        minTotalCount: 2,
        includeNegative: false,
        sortBy: KeynessSort.logLikelihood,
        limit: 20,
      );
      for (final item in kw.items) {
        if (item.logLikelihood <= 0) continue;
        final pVal = _chiSq1PValue(item.logLikelihood);
        // Asymptotic Wald 95% CI on log2 ratio with Laplace smoothing (+0.5).
        final seLog2 =
            math.sqrt((1.0 / (item.targetCount + 0.5)) + (1.0 / (item.referenceCount + 0.5))) /
            math.ln2;
        final ciLow = item.logRatio - 1.96 * seLog2;
        final ciHigh = item.logRatio + 1.96 * seLog2;

        final alts = <String>[];
        if (item.griesDp >= 0.65 || (targets.length >= 2 && item.targetRangePct <= 50.0)) {
          alts.add(
            'High dispersion skew (DP=${_round4(item.griesDp)}, range=${item.targetRangePct.toStringAsFixed(0)}%): may reflect a single work or topic burst',
          );
        }
        if (item.targetCount < 5) {
          alts.add('Small frequency (n=${item.targetCount}): sensitive to sampling variance');
        }
        if (ocrWarn.hasWarning) {
          alts.add('Provisional OCR packs present: verify spelling/tokenization against scans');
        }
        if (alts.isEmpty) {
          alts.add('Genre, register, or thematic difference between target and reference corpora');
        }

        final ev = unit == FeatureUnit.auto
            ? _sampleEvidenceForTerm(targets, item.term)
            : _sampleEvidenceForTerm(
                targets,
                unit == FeatureUnit.pos ? '[pos="${item.term}"]' : '[relation="${item.term}"]',
              );
        rawCandidates.add(
          ResearchHypothesis(
            id: 'hyp-${++seq}',
            key: 'construction:${unit.name}:${item.term}',
            kind: HypothesisKind.unusualConstruction,
            title: 'Overrepresented ${unit.name} "${item.term}"',
            summary:
                '${item.targetPer10k.toStringAsFixed(1)}/10k in target vs '
                '${item.referencePer10k.toStringAsFixed(1)}/10k in reference '
                '(G²=${item.logLikelihood.toStringAsFixed(2)}, LogRatio=${item.logRatio.toStringAsFixed(2)})',
            effectMetric: 'logRatio',
            effectSize: item.logRatio,
            targetFrequency: item.targetCount,
            referenceFrequency: item.referenceCount,
            pValue: pVal,
            fdrQValue: pVal,
            bonferroniPValue: pVal,
            passesFdr: false,
            ciLow: ciLow,
            ciHigh: ciHigh,
            alternativeExplanations: alts,
            evidence: ev,
          ),
        );
      }
    }
  }

  // 2. Diachronic / distributional shifts across combined dated packs.
  if (includeShifts) {
    final seedTerms = <String>[
      for (final c
          in rawCandidates.where((h) => h.kind == HypothesisKind.unusualConstruction).take(6))
        if (c.key.startsWith('construction:auto:')) c.key.substring('construction:auto:'.length),
    ];
    if (seedTerms.isNotEmpty) {
      final uniquePacks = <String, Pack>{for (final p in allPacks) p.info.id: p}.values.toList();
      final dia = analyzeDiachronicCorpus(uniquePacks, seedTerms, binYears: binYears);
      if (dia.includedPacks.length >= 2) {
        for (final s in dia.series) {
          final nonGap = [
            for (final pt in s.points)
              if (!pt.isGap) pt,
          ];
          if (nonGap.length < 2) continue;
          final pVal = s.trajectory.pettittPValue.clamp(0.0, 1.0);
          final firstPt = nonGap.first;
          final lastPt = nonGap.last;
          final deltaRate = lastPt.ratePer10k - firstPt.ratePer10k;
          if (deltaRate.abs() < 1e-6 && s.trajectory.slope.abs() < 1e-6) continue;

          final alts = <String>[];
          if (dia.gapBinCount > 0) {
            alts.add('${dia.gapBinCount} chronological gap bin(s) between surviving dated works');
          }
          if (dia.undatedPacks.isNotEmpty) {
            alts.add('${dia.undatedPacks.length} undated text(s) excluded from timeline');
          }
          if (nonGap.any((pt) => pt.uncertainDateDocs > 0)) {
            alts.add('Approximate/uncertain edition dates (c./circa/century) included');
          }
          if (ocrWarn.hasWarning) {
            alts.add('Provisional OCR packs present in corpus');
          }
          if (alts.isEmpty) {
            alts.add('Survivorship bias or shifting genre composition across periods');
          }

          final ev = <HypothesisEvidence>[
            for (final pt in nonGap)
              for (final hit in pt.sampleHits.take(1))
                HypothesisEvidence(packId: hit.packId, ref: hit.ref, snippet: hit.snippet),
          ].take(3).toList();

          rawCandidates.add(
            ResearchHypothesis(
              id: 'hyp-${++seq}',
              key: 'shift:${s.query}',
              kind: HypothesisKind.diachronicShift,
              title: 'Chronological shift in "${s.query}"',
              summary:
                  'Rate shifts from ${firstPt.ratePer10k.toStringAsFixed(1)}/10k (${firstPt.binLabel}) '
                  'to ${lastPt.ratePer10k.toStringAsFixed(1)}/10k (${lastPt.binLabel}); '
                  'OLS slope=${s.trajectory.slope.toStringAsFixed(2)} (R²=${s.trajectory.rSquared.toStringAsFixed(2)})',
              effectMetric: 'deltaRatePer10k',
              effectSize: deltaRate,
              targetFrequency: s.totalHits,
              referenceFrequency: s.undatedHits,
              pValue: pVal,
              fdrQValue: pVal,
              bonferroniPValue: pVal,
              passesFdr: false,
              ciLow: lastPt.ciLowPer10k - firstPt.ciHighPer10k,
              ciHigh: lastPt.ciHighPer10k - firstPt.ciLowPer10k,
              alternativeExplanations: alts,
              evidence: ev,
            ),
          );
        }
      }
    }
  }

  // 3. Possible literary / conceptual allusions (target <-> explicit reference).
  if (includeAllusions) {
    final seenPairs = <String>{};
    for (final tPack in targets) {
      for (final rPack in references) {
        if (tPack.info.id == rPack.info.id) continue;
        final tess = scanTesseraeAllusions(
          rPack,
          tPack,
          config: const TesseraeConfig(maxResults: 8),
        );
        for (final tm in tess) {
          final m = tm.match;
          if (m.isAttributed) continue;
          final pKey = 'allusion:${m.sourceId}:${m.sourceRef}->${m.targetId}:${m.targetRef}';
          if (!seenPairs.add(pKey)) continue;
          // Conservative empirical p-value proxy decreasing smoothly with Tesserae score.
          final pVal = math.exp(-math.max(0.0, tm.tesseraeScore) * 0.65).clamp(0.0001, 1.0);
          final alts = <String>[
            'Possible shared common source, formulaic idiom, or independent topical convergence',
          ];
          if (commonSourceIds.isNotEmpty) {
            alts.add(
              'Check canonical anchors (${commonSourceIds.join(', ')}) for indirect transmission',
            );
          }
          if (tm.sharedConcepts.isNotEmpty) {
            alts.add(
              'Concept-bridge match (${tm.sharedConcepts.join(', ')}): confirm textual dependence',
            );
          }
          if (ocrWarn.hasWarning) {
            alts.add('Provisional OCR packs present: verify wording against witnesses');
          }

          rawCandidates.add(
            ResearchHypothesis(
              id: 'hyp-${++seq}',
              key: pKey,
              kind: HypothesisKind.possibleAllusion,
              title:
                  'Possible allusion: ${m.sourceId} ${m.sourceRef} → ${m.targetId} ${m.targetRef}',
              summary:
                  'Tesserae score ${tm.tesseraeScore.toStringAsFixed(2)} '
                  '(shared terms: ${tm.sharedTerms.take(5).join(', ')}'
                  '${tm.sharedConcepts.isNotEmpty ? '; concepts: ${tm.sharedConcepts.take(3).join(', ')}' : ''})',
              effectMetric: 'tesseraeScore',
              effectSize: tm.tesseraeScore,
              targetFrequency: m.alignedTokens,
              referenceFrequency: tm.sharedTerms.length,
              pValue: pVal,
              fdrQValue: pVal,
              bonferroniPValue: pVal,
              passesFdr: false,
              ciLow: math.max(0.0, tm.tesseraeScore * 0.8),
              ciHigh: tm.tesseraeScore * 1.2,
              alternativeExplanations: alts,
              evidence: [
                HypothesisEvidence(
                  packId: m.sourceId,
                  ref: m.sourceRef,
                  snippet: m.sourceText,
                  otherPackId: m.targetId,
                  otherRef: m.targetRef,
                  otherSnippet: m.targetText,
                ),
              ],
            ),
          );
        }
      }
    }
  }

  // 4. Multiple-testing correction: Benjamini-Hochberg FDR + Bonferroni across ALL m tests.
  final m = rawCandidates.length;
  final order = List<int>.generate(m, (i) => i)
    ..sort((a, b) {
      final pc = rawCandidates[a].pValue.compareTo(rawCandidates[b].pValue);
      if (pc != 0) return pc;
      return rawCandidates[b].effectSize.abs().compareTo(rawCandidates[a].effectSize.abs());
    });

  final bhQ = List<double>.filled(m, 1.0);
  var runningMin = 1.0;
  for (var rank = m; rank >= 1; rank--) {
    final idx = order[rank - 1];
    final q = (rawCandidates[idx].pValue * m / rank).clamp(0.0, 1.0);
    if (q < runningMin) runningMin = q;
    bhQ[idx] = runningMin;
  }

  final aiSummary = assistantModelVersion != null && assistantModelVersion.trim().isNotEmpty
      ? evaluateHypothesisModelPermissions(
          allPacks,
          assistantModelVersion.trim(),
          prompt:
              'Review the following unreviewed statistical hypotheses between targets '
              '(${targets.map((p) => p.info.id).join(', ')}) and references '
              '(${references.map((p) => p.info.id).join(', ')}). Flag alternative explanations '
              'and never assert attribution without primary-source verification.',
        )
      : null;

  final adjusted = <ResearchHypothesis>[
    for (var i = 0; i < m; i++)
      () {
        final h = rawCandidates[order[i]];
        final q = bhQ[order[i]];
        final bonf = (h.pValue * m).clamp(0.0, 1.0);
        final itemAi = aiSummary == null
            ? null
            : HypothesisModelAssistance(
                modelVersion: aiSummary.modelVersion,
                permitted: aiSummary.permitted,
                blockedPacks: aiSummary.blockedPacks,
                blockedReason: aiSummary.blockedReason,
                verificationPrompt: aiSummary.permitted
                    ? 'Inspect hypothesis "${h.title}" (${h.summary}). '
                          'List philological counter-hypotheses before human review.'
                    : '',
              );
        return h._withMultipleTesting(
          fdrQ: q,
          bonfP: bonf,
          passes: q <= fdrAlpha,
          assistance: itemAi,
        );
      }(),
  ].take(maxSuggestions).toList();

  return HypothesisSuggestionReport(
    targetIds: [for (final p in targets) p.info.id],
    referenceIds: [for (final p in references) p.info.id],
    fdrAlpha: fdrAlpha,
    totalTestsRun: m,
    hypotheses: adjusted,
    ocrWarning: ocrWarn,
    modelAssistanceSummary: aiSummary,
  );
}

/// Precision, recall, and FDR at one fixed human review budget `K`.
class HypothesisBudgetPoint {
  const HypothesisBudgetPoint({
    required this.budgetK,
    required this.evaluatedCount,
    required this.hits,
    required this.precisionAtK,
    required this.recallAtK,
    required this.fdrAtK,
  });

  final int budgetK;
  final int evaluatedCount;
  final int hits;
  final double precisionAtK;
  final double recallAtK;
  final double fdrAtK;

  Map<String, Object?> toJson() => {
    'budget_k': budgetK,
    'evaluated': evaluatedCount,
    'hits': hits,
    'precision_at_k': _round4(precisionAtK),
    'recall_at_k': _round4(recallAtK),
    'fdr_at_k': _round4(fdrAtK),
  };
}

/// Fixed-review-budget evaluation of ranked hypotheses on unseen works.
class HypothesisBudgetEval {
  const HypothesisBudgetEval({
    required this.totalSuggestions,
    required this.goldCount,
    required this.meanAveragePrecision,
    required this.points,
    required this.matchedKeys,
  });

  final int totalSuggestions;
  final int goldCount;
  final double meanAveragePrecision;
  final List<HypothesisBudgetPoint> points;
  final List<String> matchedKeys;

  String toMarkdown() {
    final b = StringBuffer()
      ..writeln('# Hypothesis Review-Budget Evaluation (Unseen Works)')
      ..writeln()
      ..writeln('- **Total suggestions:** $totalSuggestions')
      ..writeln('- **Unseen gold keys:** $goldCount')
      ..writeln('- **MAP:** ${meanAveragePrecision.toStringAsFixed(4)}')
      ..writeln()
      ..writeln('| Budget K | Evaluated | Hits | Precision@K | Recall@K | FDR@K |')
      ..writeln('|---|---|---|---|---|---|');
    for (final p in points) {
      b.writeln(
        '| ${p.budgetK} | ${p.evaluatedCount} | ${p.hits} '
        '| ${(p.precisionAtK * 100).toStringAsFixed(1)}% '
        '| ${(p.recallAtK * 100).toStringAsFixed(1)}% '
        '| ${(p.fdrAtK * 100).toStringAsFixed(1)}% |',
      );
    }
    return b.toString();
  }

  Map<String, Object?> toJson() => {
    'total_suggestions': totalSuggestions,
    'gold_count': goldCount,
    'map': _round4(meanAveragePrecision),
    'matched_keys': matchedKeys,
    'budgets': [for (final p in points) p.toJson()],
  };
}

/// Evaluates ranked [suggestions] against held-out [unseenGoldKeys] at fixed
/// human review [budgets] (e.g., top-5, top-10, top-20).
HypothesisBudgetEval evaluateHypothesesAtBudget(
  List<ResearchHypothesis> suggestions,
  Set<String> unseenGoldKeys, {
  List<int> budgets = const [5, 10, 20],
}) {
  final normGold = {for (final g in unseenGoldKeys) g.trim().toLowerCase()}..remove('');
  final points = <HypothesisBudgetPoint>[];
  for (final k in budgets) {
    final take = math.min(k, suggestions.length);
    var hits = 0;
    final seen = <String>{};
    for (var i = 0; i < take; i++) {
      final key = suggestions[i].key.trim().toLowerCase();
      if (normGold.contains(key) && seen.add(key)) hits++;
    }
    final prec = take > 0 ? hits / take : 0.0;
    final rec = normGold.isNotEmpty ? hits / normGold.length : 0.0;
    points.add(
      HypothesisBudgetPoint(
        budgetK: k,
        evaluatedCount: take,
        hits: hits,
        precisionAtK: prec,
        recallAtK: rec,
        fdrAtK: take > 0 ? 1.0 - prec : 0.0,
      ),
    );
  }

  var hitsSoFar = 0;
  var apSum = 0.0;
  final matched = <String>[];
  final seenAll = <String>{};
  for (var i = 0; i < suggestions.length; i++) {
    final key = suggestions[i].key.trim().toLowerCase();
    if (normGold.contains(key) && seenAll.add(key)) {
      hitsSoFar++;
      apSum += hitsSoFar / (i + 1);
      matched.add(suggestions[i].key);
    }
  }
  final map = normGold.isNotEmpty ? apSum / normGold.length : 0.0;

  return HypothesisBudgetEval(
    totalSuggestions: suggestions.length,
    goldCount: normGold.length,
    meanAveragePrecision: map,
    points: points,
    matchedKeys: matched,
  );
}
