import 'dart:math' as math;

import 'fold.dart';
import 'pack.dart';
import 'textometry.dart';

// ---------------------------------------------------------------------------
// Authorship Verification & Distinctive Vocabulary
// - Craig's Zeta & Log-Odds Zeta (R stylo::oppose)
// - General Impostors Authorship Verification (Koppel & Winter / stylo::imposters)
// - Multi-MFW Bootstrap Consensus Stylometry
// Pure Dart, zero dart:io dependencies.
// ---------------------------------------------------------------------------

double _auRound4(double v) => v.isFinite ? (v * 10000).roundToDouble() / 10000 : 0.0;

String _auCsvCell(String s) {
  if (s.contains(',') || s.contains('"') || s.contains('\n') || s.contains('\r')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

/// Distance metric used inside General Impostors and Bootstrap Consensus.
enum AuthorshipMetric {
  /// Würzburg / Cosine Delta on z-scored MFW frequencies (Evert et al. 2017).
  cosineDelta,

  /// Classic Burrows' Delta (Manhattan distance on z-scored MFW frequencies).
  burrowsDelta,

  /// Ruzicka / MinMax distance on relative MFW frequencies (Koppel & Winter 2014).
  minmax,
}

/// Calibrated verification verdict with an explicit abstention zone.
enum AuthorshipVerdict {
  likelySameAuthor,
  inconclusive,
  likelyDifferentAuthor,
}

List<String> _auExtractFeatures(Pack pack, FeatureUnit feature) {
  if (pack.tokenCount == 0) return const [];
  final stream = extractFeatureStream(
    pack,
    List<int>.generate(pack.tokenCount, (i) => i),
    feature,
  );
  final lexical = feature != FeatureUnit.pos &&
      feature != FeatureUnit.morph &&
      feature != FeatureUnit.deprel;
  final lang = pack.info.language;
  final out = <String>[];
  for (final item in stream) {
    final norm = lexical ? fold(item, lang).trim() : item.trim();
    if (norm.isEmpty) continue;
    out.add(norm);
  }
  return out;
}

// ===========================================================================
// 1. Craig's Zeta & Log-Odds Zeta (R stylo::oppose)
// ===========================================================================

/// One distinctive feature scored by Craig's Zeta across equal-sized slices.
class ZetaTerm {
  const ZetaTerm({
    required this.term,
    required this.zeta,
    required this.logOddsZeta,
    required this.primaryProportion,
    required this.secondaryProportion,
    required this.primarySlices,
    required this.secondarySlices,
    required this.primaryCount,
    required this.secondaryCount,
  });

  final String term;

  /// Craig's Zeta = $p_A - p_B \in [-1, +1]$.
  final double zeta;

  /// Smoothed log-odds difference of slice proportions (Schöch 2018).
  final double logOddsZeta;

  /// Fraction of primary-corpus slices containing [term].
  final double primaryProportion;

  /// Fraction of secondary-corpus slices containing [term].
  final double secondaryProportion;

  final int primarySlices;
  final int secondarySlices;
  final int primaryCount;
  final int secondaryCount;

  Map<String, Object?> toJson() => {
    'term': term,
    'zeta': _auRound4(zeta),
    'log_odds_zeta': _auRound4(logOddsZeta),
    'primary_proportion': _auRound4(primaryProportion),
    'secondary_proportion': _auRound4(secondaryProportion),
    'primary_slices': primarySlices,
    'secondary_slices': secondarySlices,
    'primary_count': primaryCount,
    'secondary_count': secondaryCount,
  };
}

/// Complete Craig's Zeta comparison contrasting primary vs. secondary corpora.
class CraigsZetaResult {
  const CraigsZetaResult({
    required this.primaryLabel,
    required this.secondaryLabel,
    required this.featureUnit,
    required this.sliceTokens,
    required this.primarySliceCount,
    required this.secondarySliceCount,
    required this.primaryTokenCount,
    required this.secondaryTokenCount,
    required this.preferred,
    required this.avoided,
    required this.warnings,
  });

  final String primaryLabel;
  final String secondaryLabel;
  final FeatureUnit featureUnit;
  final int sliceTokens;
  final int primarySliceCount;
  final int secondarySliceCount;
  final int primaryTokenCount;
  final int secondaryTokenCount;

  /// Top positive-Zeta markers consistently preferred by [primaryLabel].
  final List<ZetaTerm> preferred;

  /// Top negative-Zeta markers consistently preferred by [secondaryLabel] (avoided by primary).
  final List<ZetaTerm> avoided;

  final List<String> warnings;

  String toCsv() {
    final buf = StringBuffer()
      ..writeln(
        'polarity,term,zeta,log_odds_zeta,primary_prop,secondary_prop,'
        'primary_slices,secondary_slices,primary_count,secondary_count',
      );
    for (final t in preferred) {
      buf.writeln(
        [
          'preferred',
          _auCsvCell(t.term),
          t.zeta.toStringAsFixed(4),
          t.logOddsZeta.toStringAsFixed(4),
          t.primaryProportion.toStringAsFixed(4),
          t.secondaryProportion.toStringAsFixed(4),
          '${t.primarySlices}',
          '${t.secondarySlices}',
          '${t.primaryCount}',
          '${t.secondaryCount}',
        ].join(','),
      );
    }
    for (final t in avoided) {
      buf.writeln(
        [
          'avoided',
          _auCsvCell(t.term),
          t.zeta.toStringAsFixed(4),
          t.logOddsZeta.toStringAsFixed(4),
          t.primaryProportion.toStringAsFixed(4),
          t.secondaryProportion.toStringAsFixed(4),
          '${t.primarySlices}',
          '${t.secondarySlices}',
          '${t.primaryCount}',
          '${t.secondaryCount}',
        ].join(','),
      );
    }
    return buf.toString();
  }

  String toMarkdown() {
    final buf = StringBuffer()
      ..writeln('# Craig’s Zeta Distinctive Vocabulary ($primaryLabel vs. $secondaryLabel)')
      ..writeln()
      ..writeln(
        '- **Slice size:** $sliceTokens tokens  |  **Feature:** ${featureUnit.name}',
      )
      ..writeln(
        '- **Primary ($primaryLabel):** $primarySliceCount slices ($primaryTokenCount tokens)  |  '
        '**Secondary ($secondaryLabel):** $secondarySliceCount slices ($secondaryTokenCount tokens)',
      );
    for (final w in warnings) {
      buf.writeln('> Note: $w');
    }
    buf
      ..writeln()
      ..writeln('## Preferred by $primaryLabel (Positive Zeta)')
      ..writeln('| Term | Zeta | Log-Odds | Primary slices | Secondary slices | Counts (A / B) |')
      ..writeln('|---|---:|---:|---:|---:|---:|');
    for (final t in preferred) {
      buf.writeln(
        '| ${t.term} | +${t.zeta.toStringAsFixed(3)} | ${t.logOddsZeta.toStringAsFixed(2)} | '
        '${t.primarySlices}/$primarySliceCount (${(t.primaryProportion * 100).toStringAsFixed(0)}%) | '
        '${t.secondarySlices}/$secondarySliceCount (${(t.secondaryProportion * 100).toStringAsFixed(0)}%) | '
        '${t.primaryCount} / ${t.secondaryCount} |',
      );
    }
    buf
      ..writeln()
      ..writeln('## Avoided by $primaryLabel / Preferred by $secondaryLabel (Negative Zeta)')
      ..writeln('| Term | Zeta | Log-Odds | Primary slices | Secondary slices | Counts (A / B) |')
      ..writeln('|---|---:|---:|---:|---:|---:|');
    for (final t in avoided) {
      buf.writeln(
        '| ${t.term} | ${t.zeta.toStringAsFixed(3)} | ${t.logOddsZeta.toStringAsFixed(2)} | '
        '${t.primarySlices}/$primarySliceCount (${(t.primaryProportion * 100).toStringAsFixed(0)}%) | '
        '${t.secondarySlices}/$secondarySliceCount (${(t.secondaryProportion * 100).toStringAsFixed(0)}%) | '
        '${t.primaryCount} / ${t.secondaryCount} |',
      );
    }
    return buf.toString();
  }

  Map<String, Object?> toJson() => {
    'primary_label': primaryLabel,
    'secondary_label': secondaryLabel,
    'feature': featureUnit.name,
    'slice_tokens': sliceTokens,
    'primary_slices': primarySliceCount,
    'secondary_slices': secondarySliceCount,
    'primary_tokens': primaryTokenCount,
    'secondary_tokens': secondaryTokenCount,
    'warnings': warnings,
    'preferred': [for (final t in preferred) t.toJson()],
    'avoided': [for (final t in avoided) t.toJson()],
  };
}

/// Computes Craig's Zeta and Log-Odds Zeta across equal-sized contiguous slices
/// of [primaryPacks] vs. [secondaryPacks].
CraigsZetaResult computeCraigsZeta({
  required Map<String, Pack> primaryPacks,
  required Map<String, Pack> secondaryPacks,
  String primaryLabel = 'Primary',
  String secondaryLabel = 'Secondary',
  FeatureUnit feature = FeatureUnit.auto,
  int sliceTokens = 200,
  int limit = 25,
  int minTermLength = 2,
}) {
  if (primaryPacks.isEmpty || secondaryPacks.isEmpty) {
    throw ArgumentError('Both primary and secondary corpora must be non-empty for Craig’s Zeta.');
  }
  final effLimit = limit.clamp(1, 200);
  final primaryStream = <String>[];
  for (final id in primaryPacks.keys.toList()..sort()) {
    primaryStream.addAll(_auExtractFeatures(primaryPacks[id]!, feature));
  }
  final secondaryStream = <String>[];
  for (final id in secondaryPacks.keys.toList()..sort()) {
    secondaryStream.addAll(_auExtractFeatures(secondaryPacks[id]!, feature));
  }

  final warnings = <String>[];
  final minLen = math.min(primaryStream.length, secondaryStream.length);
  if (minLen == 0) {
    return CraigsZetaResult(
      primaryLabel: primaryLabel,
      secondaryLabel: secondaryLabel,
      featureUnit: feature,
      sliceTokens: sliceTokens,
      primarySliceCount: 0,
      secondarySliceCount: 0,
      primaryTokenCount: primaryStream.length,
      secondaryTokenCount: secondaryStream.length,
      preferred: const [],
      avoided: const [],
      warnings: const ['One of the corpora contains no extractable tokens.'],
    );
  }

  var effSlice = sliceTokens.clamp(10, 50000);
  if (minLen < effSlice * 2) {
    effSlice = math.max(5, minLen ~/ 3);
    warnings.add(
      'Short corpus detected (min $minLen tokens): adapted slice size from $sliceTokens to $effSlice tokens to obtain multiple slices.',
    );
  }

  List<Set<String>> sliceStream(List<String> stream) {
    final slices = <Set<String>>[];
    for (var i = 0; i + effSlice <= stream.length; i += effSlice) {
      slices.add(stream.sublist(i, i + effSlice).toSet());
    }
    if (slices.isEmpty && stream.isNotEmpty) {
      slices.add(stream.toSet());
    }
    return slices;
  }

  final slicesA = sliceStream(primaryStream);
  final slicesB = sliceStream(secondaryStream);

  final countsA = <String, int>{};
  for (final t in primaryStream) {
    if (t.length < minTermLength && feature != FeatureUnit.pos) continue;
    countsA[t] = (countsA[t] ?? 0) + 1;
  }
  final countsB = <String, int>{};
  for (final t in secondaryStream) {
    if (t.length < minTermLength && feature != FeatureUnit.pos) continue;
    countsB[t] = (countsB[t] ?? 0) + 1;
  }

  final dfA = <String, int>{};
  for (final s in slicesA) {
    for (final t in s) {
      if (t.length < minTermLength && feature != FeatureUnit.pos) continue;
      dfA[t] = (dfA[t] ?? 0) + 1;
    }
  }
  final dfB = <String, int>{};
  for (final s in slicesB) {
    for (final t in s) {
      if (t.length < minTermLength && feature != FeatureUnit.pos) continue;
      dfB[t] = (dfB[t] ?? 0) + 1;
    }
  }

  final vocab = <String>{...dfA.keys, ...dfB.keys};
  final nA = slicesA.length;
  final nB = slicesB.length;
  const eps = 0.005;

  final scored = <ZetaTerm>[];
  for (final term in vocab) {
    final sa = dfA[term] ?? 0;
    final sb = dfB[term] ?? 0;
    final pA = sa / nA;
    final pB = sb / nB;
    final zeta = pA - pB;
    final loA = math.log((pA + eps) / (1.0 - pA + eps));
    final loB = math.log((pB + eps) / (1.0 - pB + eps));
    scored.add(
      ZetaTerm(
        term: term,
        zeta: zeta,
        logOddsZeta: loA - loB,
        primaryProportion: pA,
        secondaryProportion: pB,
        primarySlices: sa,
        secondarySlices: sb,
        primaryCount: countsA[term] ?? 0,
        secondaryCount: countsB[term] ?? 0,
      ),
    );
  }

  final preferred = scored.where((t) => t.zeta > 0).toList()
    ..sort((a, b) {
      final c = b.zeta.compareTo(a.zeta);
      if (c != 0) return c;
      final l = b.logOddsZeta.compareTo(a.logOddsZeta);
      return l != 0 ? l : a.term.compareTo(b.term);
    });

  final avoided = scored.where((t) => t.zeta < 0).toList()
    ..sort((a, b) {
      final c = a.zeta.compareTo(b.zeta);
      if (c != 0) return c;
      final l = a.logOddsZeta.compareTo(b.logOddsZeta);
      return l != 0 ? l : a.term.compareTo(b.term);
    });

  return CraigsZetaResult(
    primaryLabel: primaryLabel,
    secondaryLabel: secondaryLabel,
    featureUnit: feature,
    sliceTokens: effSlice,
    primarySliceCount: nA,
    secondarySliceCount: nB,
    primaryTokenCount: primaryStream.length,
    secondaryTokenCount: secondaryStream.length,
    preferred: preferred.take(effLimit).toList(),
    avoided: avoided.take(effLimit).toList(),
    warnings: warnings,
  );
}

// ===========================================================================
// 2. General Impostors Authorship Verification (Koppel & Winter / stylo::imposters)
// ===========================================================================

/// Feature driving similarity or divergence between disputed text and candidate.
class ImpostorFeatureSignal {
  const ImpostorFeatureSignal({
    required this.feature,
    required this.disputedPer10k,
    required this.candidateMeanPer10k,
    required this.impostorMeanPer10k,
    required this.candidateAffinity,
  });

  final String feature;
  final double disputedPer10k;
  final double candidateMeanPer10k;
  final double impostorMeanPer10k;

  /// Positive if disputed is closer to candidate than to impostor centroid; negative otherwise.
  final double candidateAffinity;

  Map<String, Object?> toJson() => {
    'feature': feature,
    'disputed_per_10k': _auRound4(disputedPer10k),
    'candidate_mean_per_10k': _auRound4(candidateMeanPer10k),
    'impostor_mean_per_10k': _auRound4(impostorMeanPer10k),
    'candidate_affinity': _auRound4(candidateAffinity),
  };
}

/// Complete General Impostors authorship verification result.
class ImpostorsResult {
  const ImpostorsResult({
    required this.disputedId,
    required this.candidateIds,
    required this.impostorIds,
    required this.metric,
    required this.featureUnit,
    required this.mfw,
    required this.iterations,
    required this.featureFraction,
    required this.seed,
    required this.score,
    required this.lowThreshold,
    required this.highThreshold,
    required this.verdict,
    required this.candidateWins,
    required this.impostorWins,
    required this.topMatchingImpostors,
    required this.discriminatingFeatures,
    required this.warnings,
  });

  final String disputedId;
  final List<String> candidateIds;
  final List<String> impostorIds;
  final AuthorshipMetric metric;
  final FeatureUnit featureUnit;
  final int mfw;
  final int iterations;
  final double featureFraction;
  final int seed;

  /// Fraction of random-subspace iterations where a candidate beat all sampled impostors (`0..1`).
  final double score;
  final double lowThreshold;
  final double highThreshold;
  final AuthorshipVerdict verdict;
  final int candidateWins;
  final int impostorWins;

  /// Impostor pack IDs ranked by how often they outranked the candidate.
  final List<({String id, int wins, double winRate})> topMatchingImpostors;

  /// Most informative style features separating candidate vs. impostor pool.
  final List<ImpostorFeatureSignal> discriminatingFeatures;

  final List<String> warnings;

  String get verdictLabel => switch (verdict) {
    AuthorshipVerdict.likelySameAuthor => 'LIKELY SAME AUTHOR',
    AuthorshipVerdict.inconclusive => 'INCONCLUSIVE (ABSTENTION ZONE)',
    AuthorshipVerdict.likelyDifferentAuthor => 'LIKELY DIFFERENT AUTHOR',
  };

  String toCsv() {
    final buf = StringBuffer()
      ..writeln('section,item,value_1,value_2,value_3')
      ..writeln(
        'summary,${_auCsvCell(disputedId)},${score.toStringAsFixed(4)},'
        '${verdict.name},$candidateWins/$iterations',
      );
    for (final imp in topMatchingImpostors) {
      buf.writeln(
        'impostor,${_auCsvCell(imp.id)},${imp.wins},${imp.winRate.toStringAsFixed(4)},',
      );
    }
    for (final f in discriminatingFeatures) {
      buf.writeln(
        'feature,${_auCsvCell(f.feature)},${f.candidateAffinity.toStringAsFixed(4)},'
        '${f.disputedPer10k.toStringAsFixed(2)},${f.candidateMeanPer10k.toStringAsFixed(2)}',
      );
    }
    return buf.toString();
  }

  String toMarkdown() {
    final buf = StringBuffer()
      ..writeln('# General Impostors Authorship Verification')
      ..writeln()
      ..writeln('- **Disputed text:** `$disputedId`')
      ..writeln('- **Candidate author texts:** ${candidateIds.map((e) => '`$e`').join(', ')}')
      ..writeln('- **Impostor pool (${impostorIds.length}):** ${impostorIds.map((e) => '`$e`').join(', ')}')
      ..writeln(
        '- **Score:** **${score.toStringAsFixed(3)}** ($candidateWins / $iterations iterations)  |  '
        '**Verdict:** **$verdictLabel** (abstention zone ${lowThreshold.toStringAsFixed(2)}–${highThreshold.toStringAsFixed(2)})',
      )
      ..writeln(
        '- **Method:** ${metric.name}, MFW=$mfw, feature=${featureUnit.name}, '
        'subspace=${(featureFraction * 100).toStringAsFixed(0)}%, seed=$seed',
      );
    for (final w in warnings) {
      buf.writeln('> Note: $w');
    }
    if (topMatchingImpostors.isNotEmpty) {
      buf
        ..writeln()
        ..writeln('## Closest Competing Impostors')
        ..writeln('| Impostor | Wins against candidate | Win rate |')
        ..writeln('|---|---:|---:|');
      for (final imp in topMatchingImpostors) {
        buf.writeln(
          '| `${imp.id}` | ${imp.wins} | ${(imp.winRate * 100).toStringAsFixed(1)}% |',
        );
      }
    }
    if (discriminatingFeatures.isNotEmpty) {
      buf
        ..writeln()
        ..writeln('## Top Discriminating Style Features')
        ..writeln('| Feature | Disputed (/10k) | Candidate (/10k) | Impostors (/10k) | Candidate affinity |')
        ..writeln('|---|---:|---:|---:|---:|');
      for (final f in discriminatingFeatures) {
        final sign = f.candidateAffinity >= 0 ? '+' : '';
        buf.writeln(
          '| ${f.feature} | ${f.disputedPer10k.toStringAsFixed(1)} | '
          '${f.candidateMeanPer10k.toStringAsFixed(1)} | ${f.impostorMeanPer10k.toStringAsFixed(1)} | '
          '$sign${f.candidateAffinity.toStringAsFixed(3)} |',
        );
      }
    }
    return buf.toString();
  }

  Map<String, Object?> toJson() => {
    'disputed_id': disputedId,
    'candidate_ids': candidateIds,
    'impostor_ids': impostorIds,
    'metric': metric.name,
    'feature': featureUnit.name,
    'mfw': mfw,
    'iterations': iterations,
    'feature_fraction': _auRound4(featureFraction),
    'seed': seed,
    'score': _auRound4(score),
    'low_threshold': _auRound4(lowThreshold),
    'high_threshold': _auRound4(highThreshold),
    'verdict': verdict.name,
    'candidate_wins': candidateWins,
    'impostor_wins': impostorWins,
    'top_matching_impostors': [
      for (final imp in topMatchingImpostors)
        {'id': imp.id, 'wins': imp.wins, 'win_rate': _auRound4(imp.winRate)},
    ],
    'discriminating_features': [for (final f in discriminatingFeatures) f.toJson()],
    'warnings': warnings,
  };
}

class _FeatureProfile {
  const _FeatureProfile({
    required this.id,
    required this.totalTokens,
    required this.relFreq,
    required this.zScores,
  });

  final String id;
  final int totalTokens;
  final List<double> relFreq;
  final List<double> zScores;
}

({List<String> vocab, Map<String, _FeatureProfile> profiles}) _buildProfiles(
  Map<String, Pack> allPacks, {
  required FeatureUnit feature,
  required int mfw,
}) {
  final docCounts = <String, Map<String, int>>{};
  final docTotals = <String, int>{};
  final globalCounts = <String, int>{};

  for (final id in allPacks.keys.toList()..sort()) {
    final feats = _auExtractFeatures(allPacks[id]!, feature);
    final counts = <String, int>{};
    for (final f in feats) {
      counts[f] = (counts[f] ?? 0) + 1;
      globalCounts[f] = (globalCounts[f] ?? 0) + 1;
    }
    docCounts[id] = counts;
    docTotals[id] = feats.length;
  }

  final vocabList = globalCounts.entries.toList()
    ..sort((a, b) {
      final c = b.value.compareTo(a.value);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
  final vocab = vocabList.take(mfw.clamp(5, 5000)).map((e) => e.key).toList();
  final F = vocab.length;
  final ids = allPacks.keys.toList()..sort();
  final N = ids.length;

  final relMatrix = <String, List<double>>{};
  for (final id in ids) {
    final tot = docTotals[id]!;
    final c = docCounts[id]!;
    relMatrix[id] = [
      for (final w in vocab) tot > 0 ? (c[w] ?? 0) / tot : 0.0,
    ];
  }

  // Column means and standard deviations across all samples for z-scoring.
  final means = List<double>.filled(F, 0.0);
  final stds = List<double>.filled(F, 1.0);
  for (var j = 0; j < F; j++) {
    var sum = 0.0;
    for (final id in ids) {
      sum += relMatrix[id]![j];
    }
    final mu = N > 0 ? sum / N : 0.0;
    means[j] = mu;
    var varSum = 0.0;
    for (final id in ids) {
      final d = relMatrix[id]![j] - mu;
      varSum += d * d;
    }
    final sd = N > 1 ? math.sqrt(varSum / (N - 1)) : 0.0;
    stds[j] = sd > 1e-12 ? sd : 1.0;
  }

  final profiles = <String, _FeatureProfile>{};
  for (final id in ids) {
    final rf = relMatrix[id]!;
    final z = [for (var j = 0; j < F; j++) (rf[j] - means[j]) / stds[j]];
    profiles[id] = _FeatureProfile(id: id, totalTokens: docTotals[id]!, relFreq: rf, zScores: z);
  }
  return (vocab: vocab, profiles: profiles);
}

double _subspaceDistance(
  _FeatureProfile a,
  _FeatureProfile b,
  List<int> featIdx,
  AuthorshipMetric metric,
) {
  if (featIdx.isEmpty) return 1.0;
  switch (metric) {
    case AuthorshipMetric.cosineDelta:
      var dot = 0.0;
      var na = 0.0;
      var nb = 0.0;
      for (final j in featIdx) {
        final va = a.zScores[j];
        final vb = b.zScores[j];
        dot += va * vb;
        na += va * va;
        nb += vb * vb;
      }
      final denom = math.sqrt(na) * math.sqrt(nb);
      if (denom <= 1e-12) return 1.0;
      return (1.0 - (dot / denom)).clamp(0.0, 2.0);
    case AuthorshipMetric.burrowsDelta:
      var sum = 0.0;
      for (final j in featIdx) {
        sum += (a.zScores[j] - b.zScores[j]).abs();
      }
      return sum / featIdx.length;
    case AuthorshipMetric.minmax:
      var minSum = 0.0;
      var maxSum = 0.0;
      for (final j in featIdx) {
        final va = a.relFreq[j];
        final vb = b.relFreq[j];
        minSum += va < vb ? va : vb;
        maxSum += va > vb ? va : vb;
      }
      if (maxSum <= 1e-12) return 1.0;
      return (1.0 - (minSum / maxSum)).clamp(0.0, 1.0);
  }
}

/// Runs Koppel & Winter's General Impostors authorship verification testing
/// whether [disputedPack] shares authorship with [candidatePacks] relative to
/// the distractor pool [impostorPacks].
ImpostorsResult verifyAuthorshipImpostors({
  required String disputedId,
  required Pack disputedPack,
  required Map<String, Pack> candidatePacks,
  required Map<String, Pack> impostorPacks,
  AuthorshipMetric metric = AuthorshipMetric.cosineDelta,
  FeatureUnit feature = FeatureUnit.auto,
  int mfw = 200,
  int iterations = 100,
  double featureFraction = 0.5,
  double lowThreshold = 0.35,
  double highThreshold = 0.65,
  int seed = 42,
  int topFeatures = 12,
}) {
  if (candidatePacks.isEmpty) {
    throw ArgumentError('At least one candidate-author pack is required.');
  }
  if (impostorPacks.isEmpty) {
    throw ArgumentError('At least one impostor pack is required.');
  }

  final candIds = candidatePacks.keys.toList()..sort();
  final impIds = impostorPacks.keys.toList()..sort();
  final all = <String, Pack>{
    disputedId: disputedPack,
    ...candidatePacks,
    ...impostorPacks,
  };

  final warnings = <String>[];
  if (impIds.length < 3) {
    warnings.add(
      'Small impostor pool (${impIds.length} texts); General Impostors calibration is more reliable with 5+ distractor texts.',
    );
  }

  final built = _buildProfiles(all, feature: feature, mfw: mfw);
  final vocab = built.vocab;
  final profiles = built.profiles;
  final dispProf = profiles[disputedId]!;
  if (dispProf.totalTokens < 50) {
    warnings.add(
      'Short disputed text (${dispProf.totalTokens} tokens); interpret verification score with caution.',
    );
  }

  final F = vocab.length;
  final effIters = iterations.clamp(10, 1000);
  final effFrac = featureFraction.clamp(0.15, 1.0);
  final subSize = math.max(1, (F * effFrac).round());
  final impSampleSize = math.max(1, math.min(impIds.length, (impIds.length / 2).ceil()));

  final rng = math.Random(seed);
  final allFeatIndices = List<int>.generate(F, (i) => i);
  var candidateWins = 0;
  final impWinCounts = <String, int>{for (final id in impIds) id: 0};

  for (var iter = 0; iter < effIters; iter++) {
    // Fisher-Yates partial shuffle for random feature subspace.
    final featCopy = List<int>.from(allFeatIndices);
    for (var i = 0; i < subSize; i++) {
      final j = i + rng.nextInt(F - i);
      final tmp = featCopy[i];
      featCopy[i] = featCopy[j];
      featCopy[j] = tmp;
    }
    final featSub = featCopy.sublist(0, subSize);

    // Random subset of impostors.
    final impCopy = List<String>.from(impIds);
    for (var i = 0; i < impSampleSize; i++) {
      final j = i + rng.nextInt(impCopy.length - i);
      final tmp = impCopy[i];
      impCopy[i] = impCopy[j];
      impCopy[j] = tmp;
    }
    final sampledImps = impCopy.sublist(0, impSampleSize);

    var bestCandDist = double.infinity;
    for (final cid in candIds) {
      final d = _subspaceDistance(dispProf, profiles[cid]!, featSub, metric);
      if (d < bestCandDist) bestCandDist = d;
    }

    var bestImpDist = double.infinity;
    var bestImpId = sampledImps.first;
    for (final iid in sampledImps) {
      final d = _subspaceDistance(dispProf, profiles[iid]!, featSub, metric);
      if (d < bestImpDist) {
        bestImpDist = d;
        bestImpId = iid;
      }
    }

    if (bestCandDist < bestImpDist) {
      candidateWins++;
    } else {
      impWinCounts[bestImpId] = (impWinCounts[bestImpId] ?? 0) + 1;
    }
  }

  final score = candidateWins / effIters;
  final verdict = score >= highThreshold
      ? AuthorshipVerdict.likelySameAuthor
      : score <= lowThreshold
          ? AuthorshipVerdict.likelyDifferentAuthor
          : AuthorshipVerdict.inconclusive;

  final topImps = [
    for (final e in impWinCounts.entries)
      if (e.value > 0) (id: e.key, wins: e.value, winRate: e.value / effIters),
  ]..sort((a, b) {
      final c = b.wins.compareTo(a.wins);
      return c != 0 ? c : a.id.compareTo(b.id);
    });

  // Compute per-feature affinity (how much closer disputed is to candidate z-centroid than impostor z-centroid).
  final signals = <ImpostorFeatureSignal>[];
  for (var j = 0; j < F; j++) {
    var candZ = 0.0;
    var candRf = 0.0;
    for (final cid in candIds) {
      candZ += profiles[cid]!.zScores[j];
      candRf += profiles[cid]!.relFreq[j];
    }
    candZ /= candIds.length;
    candRf /= candIds.length;

    var impZ = 0.0;
    var impRf = 0.0;
    for (final iid in impIds) {
      impZ += profiles[iid]!.zScores[j];
      impRf += profiles[iid]!.relFreq[j];
    }
    impZ /= impIds.length;
    impRf /= impIds.length;

    final dZ = dispProf.zScores[j];
    final affinity = (dZ - impZ).abs() - (dZ - candZ).abs();
    signals.add(
      ImpostorFeatureSignal(
        feature: vocab[j],
        disputedPer10k: dispProf.relFreq[j] * 10000.0,
        candidateMeanPer10k: candRf * 10000.0,
        impostorMeanPer10k: impRf * 10000.0,
        candidateAffinity: affinity,
      ),
    );
  }
  signals.sort((a, b) => b.candidateAffinity.abs().compareTo(a.candidateAffinity.abs()));

  return ImpostorsResult(
    disputedId: disputedId,
    candidateIds: candIds,
    impostorIds: impIds,
    metric: metric,
    featureUnit: feature,
    mfw: F,
    iterations: effIters,
    featureFraction: effFrac,
    seed: seed,
    score: score,
    lowThreshold: lowThreshold,
    highThreshold: highThreshold,
    verdict: verdict,
    candidateWins: candidateWins,
    impostorWins: effIters - candidateWins,
    topMatchingImpostors: topImps,
    discriminatingFeatures: signals.take(topFeatures.clamp(1, 50)).toList(),
    warnings: warnings,
  );
}

// ===========================================================================
// 3. Multi-MFW Bootstrap Consensus Stylometry
// ===========================================================================

/// Consensus attribution summary for one candidate author across MFW bands.
class ConsensusCandidateScore {
  const ConsensusCandidateScore({
    required this.author,
    required this.packIds,
    required this.supportPercent,
    required this.wins,
    required this.totalTrials,
    required this.meanDistance,
  });

  final String author;
  final List<String> packIds;

  /// Percentage (`0..100`) of bootstrap × MFW trials won by [author].
  final double supportPercent;
  final int wins;
  final int totalTrials;
  final double meanDistance;

  Map<String, Object?> toJson() => {
    'author': author,
    'pack_ids': packIds,
    'support_percent': _auRound4(supportPercent),
    'wins': wins,
    'total_trials': totalTrials,
    'mean_distance': _auRound4(meanDistance),
  };
}

/// Winner at one specific MFW band in a bootstrap consensus sweep.
class ConsensusBandRow {
  const ConsensusBandRow({
    required this.mfw,
    required this.winner,
    required this.winnerSupportPercent,
  });

  final int mfw;
  final String winner;
  final double winnerSupportPercent;

  Map<String, Object?> toJson() => {
    'mfw': mfw,
    'winner': winner,
    'winner_support_percent': _auRound4(winnerSupportPercent),
  };
}

/// Multi-MFW Bootstrap Consensus stylometric attribution result.
class BootstrapConsensusResult {
  const BootstrapConsensusResult({
    required this.disputedId,
    required this.metric,
    required this.featureUnit,
    required this.mfwBands,
    required this.bootstrapSamples,
    required this.seed,
    required this.candidates,
    required this.bandBreakdown,
    required this.stableAcrossBands,
    required this.warnings,
  });

  final String disputedId;
  final AuthorshipMetric metric;
  final FeatureUnit featureUnit;
  final List<int> mfwBands;
  final int bootstrapSamples;
  final int seed;
  final List<ConsensusCandidateScore> candidates;
  final List<ConsensusBandRow> bandBreakdown;

  /// `true` if the same candidate author wins every evaluated MFW band.
  final bool stableAcrossBands;
  final List<String> warnings;

  String toCsv() {
    final buf = StringBuffer()
      ..writeln('author,support_percent,wins,total_trials,mean_distance,pack_ids');
    for (final c in candidates) {
      buf.writeln(
        [
          _auCsvCell(c.author),
          c.supportPercent.toStringAsFixed(2),
          '${c.wins}',
          '${c.totalTrials}',
          c.meanDistance.toStringAsFixed(4),
          _auCsvCell(c.packIds.join(';')),
        ].join(','),
      );
    }
    return buf.toString();
  }

  String toMarkdown() {
    final buf = StringBuffer()
      ..writeln('# Bootstrap Consensus Stylometry (`$disputedId`)')
      ..writeln()
      ..writeln(
        '- **Method:** ${metric.name}  |  **Feature:** ${featureUnit.name}  |  '
        '**MFW bands:** ${mfwBands.join(', ')}  |  **Bootstrap draws/band:** $bootstrapSamples  |  **Seed:** $seed',
      )
      ..writeln(
        '- **Cross-band stability:** ${stableAcrossBands ? 'STABLE (same winner at all MFW bands)' : 'MIXED (winner shifts across MFW bands)'}',
      );
    for (final w in warnings) {
      buf.writeln('> Note: $w');
    }
    buf
      ..writeln()
      ..writeln('| Rank | Candidate | Consensus support | Wins | Mean distance | Reference packs |')
      ..writeln('|---:|---|---:|---:|---:|---|');
    for (var i = 0; i < candidates.length; i++) {
      final c = candidates[i];
      buf.writeln(
        '| ${i + 1} | **${c.author}** | ${c.supportPercent.toStringAsFixed(1)}% | '
        '${c.wins}/${c.totalTrials} | ${c.meanDistance.toStringAsFixed(4)} | '
        '${c.packIds.map((p) => '`$p`').join(', ')} |',
      );
    }
    buf
      ..writeln()
      ..writeln('## Per-MFW Band Breakdown')
      ..writeln('| MFW | Top candidate | Band support |')
      ..writeln('|---:|---|---:|');
    for (final b in bandBreakdown) {
      buf.writeln('| ${b.mfw} | ${b.winner} | ${b.winnerSupportPercent.toStringAsFixed(1)}% |');
    }
    return buf.toString();
  }

  Map<String, Object?> toJson() => {
    'disputed_id': disputedId,
    'metric': metric.name,
    'feature': featureUnit.name,
    'mfw_bands': mfwBands,
    'bootstrap_samples': bootstrapSamples,
    'seed': seed,
    'stable_across_bands': stableAcrossBands,
    'warnings': warnings,
    'candidates': [for (final c in candidates) c.toJson()],
    'band_breakdown': [for (final b in bandBreakdown) b.toJson()],
  };
}

/// Runs multi-MFW bootstrap consensus stylometry comparing [disputedPack]
/// against grouped [candidateAuthors] (each mapping an author label to one or
/// more pack IDs and [Pack]s).
BootstrapConsensusResult bootstrapConsensusStylometry({
  required String disputedId,
  required Pack disputedPack,
  required Map<String, Map<String, Pack>> candidateAuthors,
  AuthorshipMetric metric = AuthorshipMetric.cosineDelta,
  FeatureUnit feature = FeatureUnit.auto,
  List<int> mfwBands = const [50, 100, 150, 200, 300],
  int bootstrapSamples = 40,
  int seed = 42,
}) {
  if (candidateAuthors.length < 2) {
    throw ArgumentError('At least 2 candidate authors are required for bootstrap consensus.');
  }
  final all = <String, Pack>{disputedId: disputedPack};
  final authorToPackIds = <String, List<String>>{};
  for (final e in candidateAuthors.entries) {
    if (e.value.isEmpty) continue;
    final ids = e.value.keys.toList()..sort();
    authorToPackIds[e.key] = ids;
    all.addAll(e.value);
  }
  if (authorToPackIds.length < 2) {
    throw ArgumentError('At least 2 non-empty candidate authors are required.');
  }

  final maxBand = mfwBands.isEmpty ? 200 : mfwBands.reduce(math.max);
  final built = _buildProfiles(all, feature: feature, mfw: maxBand);
  final maxVocab = built.vocab.length;
  final profiles = built.profiles;
  final dispProf = profiles[disputedId]!;

  final warnings = <String>[];
  final effectiveBands = <int>{};
  for (final b in mfwBands) {
    final clamped = b.clamp(5, math.max(5, maxVocab)).toInt();
    effectiveBands.add(clamped);
  }
  final sortedBands = effectiveBands.toList()..sort();
  if (sortedBands.length < mfwBands.length) {
    warnings.add(
      'Corpus vocabulary ($maxVocab features) capped MFW bands to: ${sortedBands.join(', ')}.',
    );
  }

  final effDraws = bootstrapSamples.clamp(5, 500);
  final rng = math.Random(seed);
  final authorNames = authorToPackIds.keys.toList()..sort();
  final totalWins = <String, int>{for (final a in authorNames) a: 0};
  final distSums = <String, double>{for (final a in authorNames) a: 0.0};
  final totalTrials = sortedBands.length * effDraws;
  final bandRows = <ConsensusBandRow>[];

  for (final band in sortedBands) {
    final fLimit = math.min(band, maxVocab);
    final bandWins = <String, int>{for (final a in authorNames) a: 0};

    for (var draw = 0; draw < effDraws; draw++) {
      // Bootstrap resample feature indices with replacement.
      final featIdx = [for (var i = 0; i < fLimit; i++) rng.nextInt(fLimit)];
      var bestAuthor = authorNames.first;
      var bestDist = double.infinity;
      for (final author in authorNames) {
        var authorMin = double.infinity;
        for (final pid in authorToPackIds[author]!) {
          final d = _subspaceDistance(dispProf, profiles[pid]!, featIdx, metric);
          if (d < authorMin) authorMin = d;
        }
        distSums[author] = distSums[author]! + authorMin;
        if (authorMin < bestDist) {
          bestDist = authorMin;
          bestAuthor = author;
        }
      }
      totalWins[bestAuthor] = totalWins[bestAuthor]! + 1;
      bandWins[bestAuthor] = bandWins[bestAuthor]! + 1;
    }

    final rankedBand = bandWins.entries.toList()
      ..sort((a, b) {
        final c = b.value.compareTo(a.value);
        return c != 0 ? c : a.key.compareTo(b.key);
      });
    bandRows.add(
      ConsensusBandRow(
        mfw: fLimit,
        winner: rankedBand.first.key,
        winnerSupportPercent: (rankedBand.first.value / effDraws) * 100.0,
      ),
    );
  }

  final candidates = [
    for (final a in authorNames)
      ConsensusCandidateScore(
        author: a,
        packIds: authorToPackIds[a]!,
        supportPercent: totalTrials > 0 ? (totalWins[a]! / totalTrials) * 100.0 : 0.0,
        wins: totalWins[a]!,
        totalTrials: totalTrials,
        meanDistance: totalTrials > 0 ? distSums[a]! / totalTrials : 0.0,
      ),
  ]..sort((a, b) {
      final c = b.wins.compareTo(a.wins);
      if (c != 0) return c;
      return a.meanDistance.compareTo(b.meanDistance);
    });

  final distinctWinners = bandRows.map((b) => b.winner).toSet();
  final stable = distinctWinners.length == 1;
  if (!stable) {
    warnings.add(
      'Top candidate varies across MFW bands (${distinctWinners.join(' / ')}); treat attribution as tentative.',
    );
  }

  return BootstrapConsensusResult(
    disputedId: disputedId,
    metric: metric,
    featureUnit: feature,
    mfwBands: sortedBands,
    bootstrapSamples: effDraws,
    seed: seed,
    candidates: candidates,
    bandBreakdown: bandRows,
    stableAcrossBands: stable,
    warnings: warnings,
  );
}
