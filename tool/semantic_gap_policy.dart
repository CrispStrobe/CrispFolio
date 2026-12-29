/// Offline development-only selection. Path search itself never reads labels.
library;

import 'semantic_gap_path.dart';

typedef GapCase = ({
  String name,
  List<({String text, Set<String> refs})> source,
  List<({String text, Set<String> refs})> target,
  List<List<double>> scores,
});
typedef GapPolicy = ({double minimumScore, double extraUnitPenalty, bool guarded});

const gapPolicyRule =
    'Development-only: 30 fixed policies, per-case precision >=90% and at least one accepted edge, aggregate precision >=95%, zero edges involving wholly absent units, no ambiguous/budget cases; maximize correct edges, then minimize false edges, then fixed grid order (guarded first, stricter first).';

List<GapPolicy> gapPolicyGrid() => [
  for (final guarded in [true, false])
    for (final floor in [.02, .01, .005, .0025, 0.0])
      for (final penalty in [.015, .0025, 0.0])
        (minimumScore: floor, extraUnitPenalty: penalty, guarded: guarded),
];

GapPath runGapPolicy(List<List<double>> scores, GapPolicy p) => gapAwarePath(
  scores,
  minimumScore: p.minimumScore,
  extraUnitPenalty: p.extraUnitPenalty,
  guarded: p.guarded,
);
Map<String, Object> gapPolicyJson(GapPolicy p) => {
  'minimumScore': p.minimumScore,
  'extraUnitPenalty': p.extraUnitPenalty,
  'guarded': p.guarded,
};

GapPolicy? readGapPolicy(Object? raw) {
  if (raw == null) return null;
  if (raw is! Map ||
      raw['minimumScore'] is! num ||
      raw['extraUnitPenalty'] is! num ||
      raw['guarded'] is! bool) {
    throw ArgumentError('Invalid policy');
  }
  final p = (
    minimumScore: (raw['minimumScore'] as num).toDouble(),
    extraUnitPenalty: (raw['extraUnitPenalty'] as num).toDouble(),
    guarded: raw['guarded'] as bool,
  );
  if (!gapPolicyGrid().contains(p)) throw ArgumentError('Policy outside frozen grid');
  return p;
}

/// The cases are multiple stress variants of one development panel, not
/// independent samples. Aggregate counts are a selection objective only.
Map<String, Object?> selectGapPolicy(List<GapCase> development) {
  if (development.isEmpty || development.map((c) => c.name).toSet().length != development.length) {
    throw ArgumentError('Invalid development cases');
  }
  final summaries = <Map<String, Object>>[];
  GapPolicy? chosen;
  var bestCorrect = -1, bestFalse = 0;
  for (final p in gapPolicyGrid()) {
    var correct = 0, accepted = 0, absent = 0;
    var allowed = true;
    final cases = <String, Map<String, Object>>{};
    for (final c in development) {
      final x = gapPathMetrics(c.source, c.target, runGapPolicy(c.scores, p));
      cases[c.name] = x;
      correct += x['correctEdges'] as int;
      accepted += x['acceptedEdges'] as int;
      final missing = (x['absentSourceEdges'] as int) + (x['absentTargetEdges'] as int);
      absent += missing;
      allowed =
          allowed &&
          x['budgetExceeded'] == false &&
          x['ambiguous'] == false &&
          (x['acceptedEdges'] as int) > 0 &&
          (x['precision'] as double) >= .9 &&
          missing == 0;
    }
    final precision = accepted == 0 ? 0.0 : correct / accepted, falseEdges = accepted - correct;
    allowed = allowed && precision >= .95;
    summaries.add({
      'policy': gapPolicyJson(p),
      'acceptedEdges': accepted,
      'correctEdges': correct,
      'falseEdges': falseEdges,
      'absentDirectionalEdges': absent,
      'precision': precision,
      'eligible': allowed,
      'cases': cases,
    });
    if (allowed && (correct > bestCorrect || (correct == bestCorrect && falseEdges < bestFalse))) {
      chosen = p;
      bestCorrect = correct;
      bestFalse = falseEdges;
    }
  }
  return {
    'rule': gapPolicyRule,
    'chosen': chosen == null ? null : gapPolicyJson(chosen),
    'candidates': summaries,
  };
}
