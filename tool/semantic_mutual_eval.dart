/// Candidate-pool score normalisation and reciprocal retrieval. These are
/// offline diagnostic alternatives, not calibrated reader confidence.
library;

import 'dart:math' as math;

import 'package:folio_tools/folio_tools.dart';
import 'semantic_retrieval_eval.dart';

/// Rank zero means the reference has been deliberately removed from the
/// candidate pool. It is not a successful retrieval or an unknown score.
typedef MutualObservation = ({bool correct, int rank, double margin, bool mutual});

enum SemanticScoreMode { cosine, csls }

const mutualMargins = [0.0, .005, .01, .02, .04, .08, .12, .2];

/// Symmetric matrix with optional cross-domain similarity local scaling.
/// Top-k means are computed only from candidates in this split, without labels.
List<List<double>> localScaling(List<List<double>> cosine, int k) {
  if (k < 1 ||
      cosine.length < 2 ||
      cosine.first.length < 2 ||
      cosine.any((row) => row.length != cosine.first.length || row.any((s) => !s.isFinite))) {
    throw ArgumentError('Invalid similarity matrix');
  }
  double meanTop(Iterable<double> values) {
    final ordered = values.toList()..sort((a, b) => b.compareTo(a));
    final n = math.min(k, ordered.length);
    return ordered.take(n).fold(0.0, (a, b) => a + b) / n;
  }

  final rowMean = cosine.map(meanTop).toList();
  final colMean = [
    for (var j = 0; j < cosine.first.length; j++) meanTop(cosine.map((row) => row[j])),
  ];
  return [
    for (var i = 0; i < cosine.length; i++)
      [for (var j = 0; j < cosine[i].length; j++) 2 * cosine[i][j] - rowMean[i] - colMean[j]],
  ];
}

List<List<double>> _transpose(List<List<double>> matrix) => [
  for (var j = 0; j < matrix.first.length; j++) [for (final row in matrix) row[j]],
];

/// A reciprocal link requires unique top candidates in both directions.
/// Even a tie between two valid references remains ambiguous for a single
/// destination. Rank counts incorrect ties pessimistically.
List<MutualObservation> _observe(
  List<RetrievalQuery> queries,
  List<RetrievalQuery> candidates,
  List<List<double>> matrix,
) {
  final reverse = _transpose(matrix);
  List<int> top(List<double> scores) {
    final max = scores.reduce(math.max);
    return [
      for (final (i, s) in scores.indexed)
        if (s == max) i,
    ];
  }

  return [
    for (final (i, q) in queries.indexed)
      (() {
        final row = matrix[i];
        final best = top(row);
        final ordered = row.toList()..sort((a, b) => b.compareTo(a));
        final correctIndexes = {
          for (final (j, c) in candidates.indexed)
            if (q.answers.contains(c.text)) j,
        };
        final trueScore = correctIndexes.isEmpty
            ? null
            : correctIndexes.map((j) => row[j]).reduce(math.max);
        final back = best.length == 1 ? top(reverse[best.single]) : const <int>[];
        return (
          correct: best.every(correctIndexes.contains),
          rank: trueScore == null
              ? 0
              : 1 +
                    row.indexed
                        .where((e) => !correctIndexes.contains(e.$1) && e.$2 >= trueScore)
                        .length,
          margin: ordered.first - ordered[1],
          mutual: best.length == 1 && back.length == 1 && back.single == i,
        );
      })(),
  ];
}

({List<MutualObservation> forward, List<MutualObservation> reverse}) mutualRetrieval(
  List<GoldSentence> gold,
  double Function(String, String) cosine, {
  SemanticScoreMode mode = SemanticScoreMode.cosine,
  int neighbors = 10,
  Set<String> omitSource = const {},
  Set<String> omitTarget = const {},
}) {
  final allSource = retrievalQueries(gold), allTarget = retrievalQueries(gold, reverse: true);
  if (!omitSource.every((s) => allSource.any((q) => q.text == s)) ||
      !omitTarget.every((s) => allTarget.any((q) => q.text == s))) {
    throw ArgumentError('Unknown omitted candidate');
  }
  final source = allSource.where((q) => !omitSource.contains(q.text)).toList();
  final target = allTarget.where((q) => !omitTarget.contains(q.text)).toList();
  if (source.length < 2 || target.length < 2 || neighbors < 1) {
    throw ArgumentError('Need two candidate pools');
  }
  final raw = [
    for (final a in source) [for (final b in target) cosine(a.text, b.text)],
  ];
  if (raw.any((row) => row.any((v) => !v.isFinite))) throw ArgumentError('Invalid similarity');
  final matrix = mode == SemanticScoreMode.csls ? localScaling(raw, neighbors) : raw;
  return (
    forward: _observe(source, target, matrix),
    reverse: _observe(target, source, _transpose(matrix)),
  );
}

/// Margin null is the descriptive all-query result; a selected gate always
/// uses a strict positive score gap and may also require reciprocal top-one.
Map<String, Object> mutualMetrics(
  List<MutualObservation> rows, {
  double? margin,
  bool requireMutual = false,
}) {
  if (rows.isEmpty) throw ArgumentError('No queries');
  final accepted = rows
      .where((r) => (!requireMutual || r.mutual) && (margin == null || r.margin > margin))
      .toList();
  final correct = accepted.where((r) => r.correct).length;
  return {
    'queries': rows.length,
    'accepted': accepted.length,
    'correct': correct,
    'precision': accepted.isEmpty ? 0.0 : correct / accepted.length,
    'coverage': accepted.length / rows.length,
    'unmatchedQueries': rows.where((r) => r.rank == 0).length,
    'unmatchedAccepted': accepted.where((r) => r.rank == 0).length,
    'meanReciprocalRank':
        rows.fold(0.0, (n, r) => n + (r.rank == 0 ? 0 : 1 / r.rank)) / rows.length,
  };
}

typedef MutualGate = ({SemanticScoreMode mode, bool reciprocal, double margin});

Map<String, Object> gateMetrics(
  Map<SemanticScoreMode, List<MutualObservation>> rows,
  MutualGate gate,
) => mutualMetrics(rows[gate.mode]!, margin: gate.margin, requireMutual: gate.reciprocal);

/// Development-only selection. Largest retained sample first, then precision;
/// stable prespecified order resolves ties. No access to test labels.
MutualGate? chooseMutualGate(
  Map<SemanticScoreMode, List<MutualObservation>> development, {
  int minimum = 30,
  double precision = .9,
}) {
  if (minimum < 1 ||
      precision <= 0 ||
      precision > 1 ||
      !precision.isFinite ||
      development.length != SemanticScoreMode.values.length ||
      !SemanticScoreMode.values.every(development.containsKey) ||
      development.values.any((r) => r.isEmpty || r.length != development.values.first.length)) {
    throw ArgumentError('Invalid development gate');
  }
  MutualGate? choice;
  var bestCount = -1;
  var bestPrecision = -1.0;
  for (final mode in SemanticScoreMode.values) {
    for (final reciprocal in [false, true]) {
      for (final margin in mutualMargins) {
        final gate = (mode: mode, reciprocal: reciprocal, margin: margin);
        final m = gateMetrics(development, gate);
        final accepted = m['accepted'] as int, p = m['precision'] as double;
        if (accepted >= minimum &&
            p >= precision &&
            (accepted > bestCount || accepted == bestCount && p > bestPrecision)) {
          choice = gate;
          bestCount = accepted;
          bestPrecision = p;
        }
      }
    }
  }
  return choice;
}

/// Freeze omission-specific selection on development data. A high overall
/// precision must not hide false links to absent translations. Maximize the
/// number of correct proposals, then precision, then prefer reciprocity.
/// No qualifying gate means abstention, not fallback to a closed-set gate.
MutualGate? chooseOmissionRiskGate(
  Map<SemanticScoreMode, List<MutualObservation>> development, {
  int minimum = 30,
  double precision = .9,
  double maximumMissingAcceptance = .05,
}) {
  if (minimum < 1 ||
      !precision.isFinite ||
      precision <= 0 ||
      precision > 1 ||
      !maximumMissingAcceptance.isFinite ||
      maximumMissingAcceptance < 0 ||
      maximumMissingAcceptance > 1 ||
      development.length != SemanticScoreMode.values.length ||
      !SemanticScoreMode.values.every(development.containsKey) ||
      development.values.any((r) => r.isEmpty || r.length != development.values.first.length)) {
    throw ArgumentError('Invalid omission development gate');
  }
  final absent = development.values.first.where((r) => r.rank == 0).length;
  if (absent == 0 ||
      absent == development.values.first.length ||
      development.values.any((r) => r.where((o) => o.rank == 0).length != absent)) {
    throw ArgumentError('Need matching nonempty present and absent development references');
  }
  MutualGate? choice;
  var bestCorrect = -1;
  var bestPrecision = -1.0;
  for (final mode in SemanticScoreMode.values) {
    for (final reciprocal in [true, false]) {
      for (final margin in mutualMargins) {
        final gate = (mode: mode, reciprocal: reciprocal, margin: margin);
        final metrics = gateMetrics(development, gate);
        final accepted = metrics['accepted'] as int;
        final correct = metrics['correct'] as int;
        final p = metrics['precision'] as double;
        final missing = metrics['unmatchedAccepted'] as int;
        if (accepted < minimum || p < precision || missing / absent > maximumMissingAcceptance) {
          continue;
        }
        if (correct > bestCorrect ||
            correct == bestCorrect &&
                (p > bestPrecision || p == bestPrecision && reciprocal && !choice!.reciprocal)) {
          choice = gate;
          bestCorrect = correct;
          bestPrecision = p;
        }
      }
    }
  }
  return choice;
}
