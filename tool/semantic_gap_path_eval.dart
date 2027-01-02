/// Reference-aware evaluation and development-only operating point choice.
/// Reference IDs are never given to the path optimizer.
library;

import 'dart:math' as math;

import 'semantic_gap_regret.dart';
import 'semantic_window_retrieval.dart';

typedef GapCase = ({
  String name,
  List<WindowUnit> source,
  List<WindowUnit> target,
  Map<String, List<List<double>>> scores,
});
typedef GapPolicy = ({String method, double floor, double mergePenalty, double minimumRegret});

const minimumGapPrecision = .90;
const minimumGapRecall = .50;
const maximumAbsentAcceptance = .05;

Map<String, Object> gapPathMetrics(
  GapCase scenario,
  GapRegretPath path, {
  double minimumRegret = 0,
}) {
  final gold = <(int, int)>{
    for (final (i, a) in scenario.source.indexed)
      for (final (j, b) in scenario.target.indexed)
        if (a.refs.intersection(b.refs).isNotEmpty) (i, j),
  };
  final absentSources = {
    for (var i = 0; i < scenario.source.length; i++)
      if (!gold.any((e) => e.$1 == i)) i,
  };
  final absentTargets = {
    for (var j = 0; j < scenario.target.length; j++)
      if (!gold.any((e) => e.$2 == j)) j,
  };
  final moves = retainedGapMoves(path, minimumRegret: minimumRegret);
  final edges = gapEdges(path, minimumRegret: minimumRegret);
  final good = edges.intersection(gold).length;
  final linkedSource = edges.map((e) => e.$1).toSet();
  final linkedTarget = edges.map((e) => e.$2).toSet();
  final wrongSource = linkedSource.intersection(absentSources).length;
  final wrongTarget = linkedTarget.intersection(absentTargets).length;
  final sourceRefs = {for (final u in scenario.source) ...u.refs};
  final targetRefs = {for (final u in scenario.target) ...u.refs};
  int partial(List<WindowUnit> units, Set<String> opposite) => units
      .where(
        (u) => u.refs.intersection(opposite).isNotEmpty && u.refs.difference(opposite).isNotEmpty,
      )
      .length;
  double ratio(int a, int b) => b == 0 ? 0 : a / b;
  return {
    'sourceUnits': scenario.source.length,
    'targetUnits': scenario.target.length,
    'goldEdges': gold.length,
    'acceptedEdges': edges.length,
    'correctEdges': good,
    'falseEdges': edges.length - good,
    'precision': ratio(good, edges.length),
    'recall': ratio(good, gold.length),
    'absentSourceUnits': absentSources.length,
    'absentTargetUnits': absentTargets.length,
    'absentSourceAccepted': wrongSource,
    'absentTargetAccepted': wrongTarget,
    'absentSourceRate': ratio(wrongSource, absentSources.length),
    'absentTargetRate': ratio(wrongTarget, absentTargets.length),
    'partialSourceUnits': partial(scenario.source, targetRefs),
    'partialTargetUnits': partial(scenario.target, sourceRefs),
    'unlinkedSourceUnits': scenario.source.length - linkedSource.length,
    'unlinkedTargetUnits': scenario.target.length - linkedTarget.length,
    'oneToOne': moves.where((m) => m.to - m.from == 1 && m.end - m.start == 1).length,
    'oneToTwo': moves.where((m) => m.end - m.start == 2).length,
    'twoToOne': moves.where((m) => m.to - m.from == 2).length,
    'forcedMoves': path.forced.length,
    'retainedMoves': moves.length,
    'weakForcedMoves': path.forced.length - moves.length,
    'minRetainedRegretMicrounits': moves.isEmpty
        ? 0
        : moves.map((m) => path.regretMicrounits[m]!).reduce(math.min),
    'alternativeMatchedMoves': path.optimalMatchedMoves - path.forced.length,
    'optimalPaths': path.optimalPaths.toString(),
    'optimalScoreMicrounits': path.optimalScore,
  };
}

Map<String, Object> evaluateGapPolicy(GapCase scenario, GapPolicy policy) => gapPathMetrics(
  scenario,
  gapAwareRegretPath(
    scenario.scores[policy.method]!,
    floor: policy.floor,
    mergePenalty: policy.mergePenalty,
  ),
  minimumRegret: policy.minimumRegret,
);

/// Every development scenario must meet the predeclared safety and
/// coverage constraints. If none qualifies, return no operating point.
Map<String, Object> summarizeGapPolicy(List<Map<String, Object>> rows) {
  if (rows.isEmpty) throw ArgumentError('No development cases');
  final accepted = rows.fold(0, (n, r) => n + (r['acceptedEdges'] as int));
  final correct = rows.fold(0, (n, r) => n + (r['correctEdges'] as int));
  final minPrecision = rows.map((r) => r['precision'] as double).reduce(math.min);
  final minRecall = rows.map((r) => r['recall'] as double).reduce(math.min);
  final maxAbsent = rows
      .map((r) => math.max(r['absentSourceRate'] as double, r['absentTargetRate'] as double))
      .reduce(math.max);
  return {
    'correctEdges': correct,
    'acceptedEdges': accepted,
    'precision': accepted == 0 ? 0.0 : correct / accepted,
    'minimumScenarioPrecision': minPrecision,
    'minimumScenarioRecall': minRecall,
    'maximumAbsentUnitAcceptance': maxAbsent,
    'qualifies':
        minPrecision >= minimumGapPrecision &&
        minRecall >= minimumGapRecall &&
        maxAbsent <= maximumAbsentAcceptance,
  };
}

({GapPolicy? selected, List<Map<String, Object>> grid}) selectGapPolicy(List<GapCase> development) {
  if (development.isEmpty || development.map((c) => c.name).toSet().length != development.length) {
    throw ArgumentError('Invalid development cohort');
  }
  GapPolicy? best;
  int bestCorrect = -1;
  double bestPrecision = -1;
  final grid = <Map<String, Object>>[];
  for (final method in ['full', 'local']) {
    for (final floor in gapFloors) {
      for (final penalty in gapMergePenalties) {
        // Compute each path once, then evaluate all regret filters.
        final paths = [
          for (final c in development)
            gapAwareRegretPath(c.scores[method]!, floor: floor, mergePenalty: penalty),
        ];
        for (final regret in gapRegretThresholds) {
          final policy = (
            method: method,
            floor: floor,
            mergePenalty: penalty,
            minimumRegret: regret,
          );
          final metrics = summarizeGapPolicy([
            for (final (i, c) in development.indexed)
              gapPathMetrics(c, paths[i], minimumRegret: regret),
          ]);
          grid.add({...gapPolicyJson(policy), ...metrics});
          final correct = metrics['correctEdges'] as int,
              precision = metrics['precision'] as double;
          if (metrics['qualifies'] == true &&
              (correct > bestCorrect || correct == bestCorrect && precision > bestPrecision)) {
            best = policy;
            bestCorrect = correct;
            bestPrecision = precision;
          }
        }
      }
    }
  }
  return (selected: best, grid: grid);
}

Map<String, Object> gapPolicyJson(GapPolicy p) => {
  'method': p.method,
  'floor': p.floor,
  'mergePenalty': p.mergePenalty,
  'minimumRegret': p.minimumRegret,
};
