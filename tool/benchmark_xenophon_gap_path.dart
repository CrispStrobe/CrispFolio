/// Calibrate gap-aware paths on the examined panel; apply to new chapters.
/// No publication, reader default, word gold or address score.
library;

import 'dart:convert';
import 'dart:io';

import 'alignment_model_eval.dart';
import 'benchmark_xenophon_windows.dart';
import 'semantic_gap_regret.dart';
import 'semantic_gap_path_eval.dart';
import 'semantic_mutual_eval.dart';
import 'semantic_window_retrieval.dart';

List<GapCase> gapCases(XenophonScored scored) => [
  for (final scope in scored.cases.entries)
    for (final scenario in scope.value.entries)
      (
        name: '${scope.key}/${scenario.key}',
        source: scenario.value.source,
        target: scenario.value.target,
        scores: {for (final m in scenario.value.matrices.entries) m.key: localScaling(m.value, 10)},
      ),
];

Map<String, Object> gapReport(
  XenophonPanel panel,
  XenophonScored scored,
  List<GapCase> cases,
  GapPolicy? selected,
) {
  final raw = {
    for (final scope in scored.cases.entries)
      for (final c in scope.value.entries) '${scope.key}/${c.key}': c.value,
  };
  return {
    'refs': panel.rows.map((r) => r['ref']).toList(),
    'uniqueTextsEncoded': panel.ordered.length,
    'wholeInputsTruncated': scored.cache.truncated,
    'localWindowsTruncated': 0,
    'cacheSha256': scored.cache.digest,
    'cases': {
      for (final c in cases)
        c.name: {
          'reciprocalBaselines': {
            for (final m in raw[c.name]!.matrices.entries)
              m.key: (() {
                final r = windowRetrievalMetrics(c.source, c.target, m.value);
                return {'topOne': r['reciprocalTopOne']!, 'topTwo': r['reciprocalTopTwo']!};
              })(),
          },
          'fixedPaths': {
            for (final method in ['full', 'local'])
              method: evaluateGapPolicy(c, (
                method: method,
                floor: .04,
                mergePenalty: .02,
                minimumRegret: 0.0,
              )),
          },
          'zeroFloorPaths': {
            for (final method in ['full', 'local'])
              method: evaluateGapPolicy(c, (
                method: method,
                floor: 0.0,
                mergePenalty: 0.0,
                minimumRegret: 0.0,
              )),
          },
          'selectedPath': selected == null ? null : evaluateGapPolicy(c, selected),
        },
    },
  };
}

void main(List<String> args) {
  if (args.length < 2 || args.length > 3) {
    stderr.writeln(
      'Usage: benchmark_xenophon_gap_path.dart <verified JSON> <development cache> [holdout cache]',
    );
    exitCode = 64;
    return;
  }
  final dev = prepareXenophon(args[0], 'panel');
  final devScored = scoreXenophon(dev, File(args[1]));
  final development = gapCases(devScored);
  // Selection is completed before opening a holdout cache.
  final result = selectGapPolicy(development);
  final selected = result.selected;
  final model = BenchmarkEncoder.e5Small;
  final receipt = <String, Object?>{
    'repository': dev.data['repository'],
    'revision': dev.data['revision'],
    'licence': dev.data['licence'],
    'inputSha256': inputSha,
    'inputBytes': inputBytes,
    'modelSha256': model.sha,
    'modelRevision': model.revision,
    'modelLicence': model.licence,
    'protocol':
        'Monotone global DP; 1:1, 1:2, 2:1, free gaps. All units in matched move exceed CSLS floor; sum excess maxima / 2 minus merge penalty. Integer 1e-6 scores; only moves forced in all optimal paths; exact forbidden-move regret from alternative diagonal crossings, optionally filtered. Exact address membership used only for evaluation. Examined chapters 1,5,10 development; independently fixed chapters 4,7 held out. Artificial omissions and grouped target units as in prior benchmark.',
    'selection': {
      'minimumEachScenarioPrecision': minimumGapPrecision,
      'minimumEachScenarioRecall': minimumGapRecall,
      'maximumEachScenarioAbsentUnitAcceptance': maximumAbsentAcceptance,
      'initialFloors': initialGapFloors,
      'initialMergePenalties': initialGapMergePenalties,
      'initialQualifying': result.grid
          .where(
            (r) =>
                initialGapFloors.contains(r['floor']) &&
                initialGapMergePenalties.contains(r['mergePenalty']) &&
                r['minimumRegret'] == 0.0 &&
                r['qualifies'] == true,
          )
          .length,
      'refinedWithoutRegretQualifying': result.grid
          .where((r) => r['minimumRegret'] == 0.0 && r['qualifies'] == true)
          .length,
      'regretThresholds': gapRegretThresholds,
      'refinement':
          'Original 72 grid choices yielded no eligible policy on development. Refine low-score floors and merge penalties (224 choices, still none). Add exact forbidden-move score-loss thresholds before holdout scores, with unchanged safety and recall constraints.',
      'floors': gapFloors,
      'mergePenalties': gapMergePenalties,
      'scoringModes': ['full', 'local'],
      'objective':
          'Largest correct edge count, then aggregate precision, stable grid ties; no fallback if no qualifying policy',
      'grid': result.grid,
      'selected': selected == null ? null : gapPolicyJson(selected),
    },
    'development': gapReport(dev, devScored, development, selected),
  };
  if (args.length == 3) {
    final held = prepareXenophon(args[0], 'holdout');
    final devRefs = dev.rows.map((r) => r['ref']).toSet();
    if (held.rows.any((r) => devRefs.contains(r['ref']))) throw StateError('Reference leakage');
    for (final field in ['source', 'target']) {
      final seen = dev.rows.map((r) => r[field]).toSet();
      if (held.rows.any((r) => seen.contains(r[field]))) throw StateError('Repeated full text');
    }
    final holdScored = scoreXenophon(held, File(args[2]));
    final holdout = gapCases(holdScored);
    receipt['holdout'] = gapReport(held, holdScored, holdout, selected);
  }
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(receipt));
}
