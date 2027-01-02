/// Offline local-window and unequal-boundary retrieval diagnostics.
library;

import 'dart:math' as math;

import 'semantic_mutual_eval.dart';

/// Fixed text-only windows; no reference boundaries or translation labels
/// are used in segmentation. Do not send a truncated window to the scorer.
List<String> overlappingWordWindows(String text, {int width = 24, int stride = 12}) {
  final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty || width < 1 || stride < 1 || stride > width) {
    throw ArgumentError('Invalid text/window size');
  }
  final out = <String>[];
  for (var start = 0; start < words.length; start += stride) {
    final end = math.min(start + width, words.length);
    out.add(words.sublist(start, end).join(' '));
    if (end == words.length) break;
  }
  return out;
}

/// Symmetric mean of best local matches; unlike max-only scoring, neither
/// side can be represented by one especially attractive sentence alone.
double balancedWindowScore(List<List<double>> matrix) {
  if (matrix.isEmpty ||
      matrix.first.isEmpty ||
      matrix.any((r) => r.length != matrix.first.length || r.any((v) => !v.isFinite))) {
    throw ArgumentError('Invalid local similarity matrix');
  }
  final rowMean = matrix.fold(0.0, (n, r) => n + r.reduce(math.max)) / matrix.length;
  final colMean =
      List.generate(
        matrix.first.length,
        (j) => matrix.map((r) => r[j]).reduce(math.max),
      ).fold(0.0, (n, v) => n + v) /
      matrix.first.length;
  return (rowMean + colMean) / 2;
}

typedef WindowUnit = ({String text, Set<String> refs});

/// Strict boundary tie abstention; internal ties inside a top-two set are
/// allowed only if none is tied with an excluded candidate.
Set<int> strictTop(List<double> values, int k) {
  if (k < 1 || values.length <= k || values.any((v) => !v.isFinite)) {
    throw ArgumentError('Need more candidates than requested top ranks');
  }
  final ordered = [...values]..sort((a, b) => b.compareTo(a));
  if (ordered[k - 1] == ordered[k]) return {};
  return {
    for (final (i, v) in values.indexed)
      if (v >= ordered[k - 1]) i,
  };
}

/// Score exact section-membership edges using labels only *after* ranking.
/// Nonmatching missing units stay as queries (no omission is silently
/// removed from the denominator). Gold edges may be many-to-one.
Map<String, Object> windowRetrievalMetrics(
  List<WindowUnit> source,
  List<WindowUnit> target,
  List<List<double>> original, {
  bool csls = true,
}) {
  if (source.length < 3 ||
      target.length < 3 ||
      original.length != source.length ||
      original.any((r) => r.length != target.length || r.any((v) => !v.isFinite)) ||
      [...source, ...target].any((u) => u.refs.isEmpty)) {
    throw ArgumentError('Invalid retrieval pools');
  }
  final matrix = csls ? localScaling(original, 10) : original;
  final transposed = [
    for (var j = 0; j < target.length; j++) [for (final row in matrix) row[j]],
  ];
  final gold = <(int, int)>{
    for (final (i, a) in source.indexed)
      for (final (j, b) in target.indexed)
        if (a.refs.intersection(b.refs).isNotEmpty) (i, j),
  };
  final absentSources = {
    for (var i = 0; i < source.length; i++)
      if (!gold.any((e) => e.$1 == i)) i,
  };
  final absentTargets = {
    for (var j = 0; j < target.length; j++)
      if (!gold.any((e) => e.$2 == j)) j,
  };
  Map<String, Object> direction(bool reverse) {
    final rows = reverse ? transposed : matrix;
    var correct = 0, accepted = 0, absentAccepted = 0;
    for (final (i, row) in rows.indexed) {
      final best = strictTop(row, 1);
      if (best.isEmpty) continue;
      accepted++;
      final j = best.single;
      if (gold.contains(reverse ? (j, i) : (i, j))) correct++;
      if ((reverse ? absentTargets : absentSources).contains(i)) absentAccepted++;
    }
    return {
      'queries': rows.length,
      'absentQueries': (reverse ? absentTargets : absentSources).length,
      'accepted': accepted,
      'correct': correct,
      'absentAccepted': absentAccepted,
    };
  }

  Map<String, Object> edges(int k) {
    final forward = matrix.map((r) => strictTop(r, k)).toList();
    final backward = transposed.map((r) => strictTop(r, k)).toList();
    final links = {
      for (final (i, candidates) in forward.indexed)
        for (final j in candidates)
          if (backward[j].contains(i)) (i, j),
    };
    final correct = links.intersection(gold).length;
    return {
      'goldEdges': gold.length,
      'acceptedEdges': links.length,
      'correctEdges': correct,
      'falseEdges': links.length - correct,
      'absentSourceEdges': links.where((e) => absentSources.contains(e.$1)).length,
      'absentTargetEdges': links.where((e) => absentTargets.contains(e.$2)).length,
      'precision': links.isEmpty ? 0.0 : correct / links.length,
      'recall': gold.isEmpty ? 0.0 : correct / gold.length,
    };
  }

  final sourceRefs = {for (final u in source) ...u.refs};
  final targetRefs = {for (final u in target) ...u.refs};
  int partial(List<WindowUnit> units, Set<String> opposite) => units
      .where(
        (u) => u.refs.intersection(opposite).isNotEmpty && u.refs.difference(opposite).isNotEmpty,
      )
      .length;
  return {
    'partialSourceUnits': partial(source, targetRefs),
    'partialTargetUnits': partial(target, sourceRefs),
    'sourceUnits': source.length,
    'targetUnits': target.length,
    'forwardTopOne': direction(false),
    'reverseTopOne': direction(true),
    'reciprocalTopOne': edges(1),
    'reciprocalTopTwo': edges(2),
  };
}
