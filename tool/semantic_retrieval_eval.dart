/// Independent sentence-reference retrieval with distractors. Candidate
/// ordering is not used as evidence; multiple exact translated references
/// are admitted rather than silently counted as false negatives.
library;

import 'dart:math' as math;
import 'package:folio_tools/folio_tools.dart';

String canonicalSentence(String text) => alignmentTokens(text).join(' ');

typedef RetrievalQuery = ({String text, Set<String> answers});
typedef RetrievalResult = ({bool correct, int rank, double margin});

List<RetrievalQuery> retrievalQueries(List<GoldSentence> gold, {bool reverse = false}) {
  final groups = <String, Set<String>>{};
  for (final row in gold) {
    final a = canonicalSentence(reverse ? row.target : row.source);
    final b = canonicalSentence(reverse ? row.source : row.target);
    if (a.isEmpty || b.isEmpty) throw ArgumentError('Empty reference');
    groups.putIfAbsent(a, () => {}).add(b);
  }
  return [for (final entry in groups.entries) (text: entry.key, answers: entry.value)];
}

/// The pool is all unique targets in this split. Rank against all distractors;
/// ties with incorrect candidates count pessimistically, and a zero margin
/// cannot be accepted by the abstention policy.
List<RetrievalResult> rankReferences(
  List<RetrievalQuery> queries,
  double Function(String, String) similarity,
) {
  final pool = {for (final q in queries) ...q.answers};
  if (queries.isEmpty || pool.length < 2) throw ArgumentError('Need distractors');
  return [
    for (final q in queries)
      (() {
        final scores = [
          for (final c in pool) (score: similarity(q.text, c), correct: q.answers.contains(c)),
        ]..sort((a, b) => b.score.compareTo(a.score));
        if (scores.any((s) => !s.score.isFinite)) throw ArgumentError('Invalid similarity');
        final trueScore = scores.firstWhere((s) => s.correct).score;
        final correct = scores.where((s) => s.score == scores.first.score).every((s) => s.correct);
        return (
          correct: correct,
          rank: 1 + scores.where((s) => !s.correct && s.score >= trueScore).length,
          margin: scores.first.score - scores[1].score,
        );
      })(),
  ];
}

/// Select already-ranked queries omitted from a previous pilot. Match the
/// canonical query string rather than row identity (duplicates may share
/// a query), and retain ranks against the full pool, not a smaller rerank.
List<RetrievalResult> nonPilotResults(
  List<RetrievalQuery> queries,
  List<RetrievalResult> results,
  List<RetrievalQuery> pilot,
) {
  if (queries.length != results.length) throw ArgumentError('Mismatched queries and ranks');
  final excluded = pilot.map((q) => q.text).toSet();
  return [
    for (final (i, q) in queries.indexed)
      if (!excluded.contains(q.text)) results[i],
  ];
}

Map<String, Object> retrievalMetrics(List<RetrievalResult> rows, {double? margin}) {
  if (rows.isEmpty) throw ArgumentError('No queries');
  final accepted = rows.where((r) => margin == null || r.margin > margin).toList();
  final correct = accepted.where((r) => r.correct).length;
  return {
    'queries': rows.length,
    'accepted': accepted.length,
    'correct': correct,
    'precision': accepted.isEmpty ? 0.0 : correct / accepted.length,
    'coverage': accepted.length / rows.length,
    'meanReciprocalRank': rows.fold(0.0, (n, r) => n + 1 / r.rank) / rows.length,
  };
}

const semanticMargins = [0.0, .005, .01, .02, .04, .08, .12, .2];

/// Choose using development only. No qualifying margin means no operating
/// point (not permission to choose a more attractive held-out threshold).
double? chooseSemanticMargin(List<RetrievalResult> dev) {
  for (final margin in semanticMargins) {
    final m = retrievalMetrics(dev, margin: margin);
    if ((m['accepted'] as int) >= 8 && (m['precision'] as double) >= .9) return margin;
  }
  return null;
}

double lengthRatio(List<GoldSentence> dev, {bool reverse = false}) {
  final ratios = [
    for (final row in dev)
      math.log(
        alignmentTokens(reverse ? row.source : row.target).length /
            alignmentTokens(reverse ? row.target : row.source).length,
      ),
  ]..sort();
  if (ratios.isEmpty || ratios.any((r) => !r.isFinite)) throw ArgumentError('Invalid lengths');
  return ratios[ratios.length ~/ 2];
}

double lengthSimilarity(String a, String b, double ratio) =>
    -(math.log(alignmentTokens(b).length / alignmentTokens(a).length) - ratio).abs();
