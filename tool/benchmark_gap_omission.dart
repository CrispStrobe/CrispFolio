/// Independent-work counterfactual omission experiment (local E5 / CSLS).
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_tools/folio_tools.dart' hide Sentence;
import 'package:folio_translate/folio_translate.dart';
import 'alignment_model_eval.dart';
import 'benchmark_xlwa.dart' as xlwa;
import 'semantic_gap_path.dart';
import 'semantic_mutual_eval.dart' show localScaling;
import 'semantic_retrieval_eval.dart';
import 'semantic_vector_cache.dart';
import 'semantic_window_retrieval.dart';

const _panels = {
  'development': (
    bytes: 35957,
    sha: '3aee6450b1f1a74e928f4a5a603029b525872471cc451cd6358fc6cfca99ea82',
    count: 26,
  ),
  'qualification': (
    bytes: 26091,
    sha: 'a56db1a4f38efd95daf75b944afd94d3ba8a72f9e9a89ad470bbff03321835db',
    count: 21,
  ),
};
const _margins = [0.0, .001, .0025, .005, .0075, .01, .015, .02, .03];
const _rule =
    'Frozen Xenophon base (.01 floor, .0025 extra-unit penalty, unguarded); '
    'choose among nine fixed strict forced-omission margins on Plutarch development alone. '
    'Require >=90% precision and nonempty acceptances per overlapping scenario, >=95% aggregate precision, '
    'zero wholly absent-unit links (including disjoint controls), and no ambiguity/budget failures; '
    'maximize correct, then minimize wrong, then prefer larger margin. If none qualify, freeze a diagnostic '
    'fallback among nonempty overlapping scenarios: minimize absent directional edges, then false edges, '
    'maximize correct, then prefer larger margin; never declare the fallback qualified. No qualification refit.';

void main(List<String> args) {
  if (args.length < 4 ||
      args.length > 5 ||
      !_panels.containsKey(args[3]) ||
      (args[2] != '--vectors' && !args[2].startsWith('--resume-out='))) {
    throw ArgumentError(
      'Usage: benchmark_gap_omission.dart <local JSON> <model|cache> '
      '<--resume-out=path|--vectors> <development|qualification> [development receipt for qualification]',
    );
  }
  final panel = args[3], spec = _panels[panel]!;
  final development = panel == 'development';
  if (args[2] == '--vectors' && (development ? args.length != 4 : args.length != 5)) {
    throw ArgumentError('Qualification scoring requires frozen development receipt');
  }
  final data =
      jsonDecode(utf8.decode(xlwa.checked(args[0], spec.bytes, spec.sha))) as Map<String, dynamic>;
  final rows = (data['rows'] as List).cast<Map<String, dynamic>>();
  if (data['panel'] != panel ||
      rows.length != spec.count ||
      rows.map((r) => r['ref']).toSet().length != spec.count) {
    throw StateError('Panel identity mismatch');
  }
  final chapter = {for (final row in rows) row['ref'] as String: row['chapter'] as String};
  List<WindowUnit> units(String field) => [
    for (final row in rows)
      (text: canonicalSentence(row[field] as String), refs: {row['ref'] as String}),
  ];
  final source = units('source'), target = units('target');
  List<WindowUnit> merge(List<WindowUnit> units) {
    final merged = <WindowUnit>[];
    for (var i = 0; i < units.length;) {
      final a = units[i++];
      if (i < units.length && chapter[a.refs.single] == chapter[units[i].refs.single]) {
        final b = units[i++];
        merged.add((text: '${a.text} ${b.text}', refs: {...a.refs, ...b.refs}));
      } else {
        merged.add(a);
      }
    }
    return merged;
  }

  final mergedSource = merge(source), mergedTarget = merge(target);
  final texts = {
    for (final u in [...source, ...target, ...mergedSource, ...mergedTarget]) u.text,
  };
  final windows = {for (final t in texts) t: overlappingWordWindows(t)};
  final ordered = {for (final w in windows.values) ...w}.toList();
  const model = BenchmarkEncoder.e5Small;
  final prompt = meaningModels.firstWhere((m) => m.id == 'meaning').prompt;
  final identity = vectorIdentity(ordered, inputSha: spec.sha, modelSha: model.sha, prompt: prompt);
  if (args[2] != '--vectors') {
    final encoder = MeaningModel(GgufFile(xlwa.checked(args[1], model.bytes, model.sha)));
    var count = 0;
    ({Float32List vector, bool truncated}) encode(String text) {
      final truncated = encoder.encode('$prompt$text', longest: 257).length > 256;
      if (truncated) throw StateError('Truncated local window');
      if (++count % 20 == 0) stderr.writeln('$panel local vectors $count/${ordered.length}');
      return (vector: encoder.vector('$prompt$text'), truncated: truncated);
    }

    resumeDiagnosticVectors(
      File(args[2].substring('--resume-out='.length)),
      ordered,
      identity,
      encode,
      requireUntruncated: (_) => true,
    );
    return;
  }
  final cache = readDiagnosticVectors(File(args[1]), ordered, identity);
  if (cache.truncated != 0 || cache.vectors.values.any((v) => v.length != 384)) {
    throw StateError('Invalid local vector cache');
  }
  double dot(String a, String b) {
    final x = cache.vectors[a]!, y = cache.vectors[b]!;
    var sum = 0.0;
    for (var i = 0; i < x.length; i++) {
      sum += x[i] * y[i];
    }
    return sum;
  }

  final similarityCache = <(String, String), double>{};
  double local(String a, String b) => balancedWindowScore([
    for (final x in windows[a]!)
      [for (final y in windows[b]!) similarityCache.putIfAbsent((x, y), () => dot(x, y))],
  ]);

  double? frozen;
  String? frozenDigest;
  bool? frozenSelectionQualified;
  if (!development) {
    final raw = File(args[4]).readAsBytesSync();
    final receipt = jsonDecode(utf8.decode(raw)) as Map;
    if (receipt['panel'] != 'development' ||
        receipt['inputSha256'] != _panels['development']!.sha ||
        receipt['modelSha256'] != model.sha ||
        receipt['selectionRule'] != _rule ||
        receipt['sampleReferences'] != _panels['development']!.count) {
      throw StateError('Wrong development receipt');
    }
    final chosen = receipt['chosenMargin'];
    if (chosen is! num || !_margins.contains(chosen.toDouble())) {
      throw StateError('No eligible frozen margin');
    }
    if (receipt['selectionQualified'] is! bool) throw StateError('Missing development gate result');
    frozenSelectionQualified = receipt['selectionQualified'] as bool;
    frozen = chosen.toDouble();
    frozenDigest = sha256.convert(raw).toString();
  }
  final results = <String, Object>{};
  final candidates = <double, List<Map<String, Object>>>{
    if (development)
      for (final threshold in _margins) threshold: [],
  };
  List<int> indices(int n, int omission) => [
    for (var i = 0; i < n; i++)
      if (switch (omission) {
        0 => true,
        1 => i % 5 != 0,
        2 => !(i >= n ~/ 3 && i < n ~/ 3 + n ~/ 4),
        3 => i % 5 != 2,
        4 => i < n - n ~/ 4,
        5 => i >= n ~/ 4,
        6 => i < n ~/ 3,
        7 => i >= n - n ~/ 3,
        8 => !(i >= n ~/ 2 && i < n ~/ 2 + n ~/ 4),
        _ => throw ArgumentError('Unknown omission pattern'),
      })
        i,
  ];
  for (final (boundary, a, b) in [
    ('equal', source, target),
    ('targetMerged', source, mergedTarget),
    ('sourceMerged', mergedSource, target),
  ]) {
    final matrix = [
      for (final x in a) [for (final y in b) local(x.text, y.text)],
    ];
    for (final (variant, omitSource, omitTarget) in [
      ('intact', 0, 0),
      ('sourceEveryFifth', 1, 0),
      ('targetEveryFifth', 0, 1),
      ('sourceContiguous', 2, 0),
      ('targetContiguous', 0, 2),
      ('bothStaggered', 1, 3),
      ('bothOffsetGaps', 2, 8),
      ('sourcePrefixTargetSuffix', 4, 5),
      ('sourceSuffixTargetPrefix', 5, 4),
      ('disjointPrefixSuffix', 6, 7),
      ('disjointSuffixPrefix', 7, 6),
    ]) {
      final ii = indices(a.length, omitSource), jj = indices(b.length, omitTarget);
      final aa = [for (final i in ii) a[i]], bb = [for (final j in jj) b[j]];
      final reduced = [
        for (final i in ii) [for (final j in jj) matrix[i][j]],
      ];
      final scaled = localScaling(reduced, 10);
      final evidence = gapOmissionEvidence(
        scaled,
        minimumScore: .01,
        extraUnitPenalty: .0025,
        guarded: false,
      );
      final retrieval = windowRetrievalMetrics(aa, bb, reduced, csls: true);
      results['$boundary/$variant'] = {
        'reciprocalTopOne': retrieval['reciprocalTopOne']!,
        'reciprocalTopTwo': retrieval['reciprocalTopTwo']!,
        'previousFrozenPath': gapPathMetrics(aa, bb, evidence.path),
        'strictPath': gapPathMetrics(aa, bb, gapAwarePath(scaled)),
        if (frozen != null) 'omissionMarginPath': gapPathMetrics(aa, bb, evidence.filter(frozen)),
      };
      if (development) {
        for (final threshold in _margins) {
          candidates[threshold]!.add(gapPathMetrics(aa, bb, evidence.filter(threshold)));
        }
      }
    }
  }
  double? chosen, fallback;
  var bestCorrect = -1, bestWrong = 0;
  var fallbackAbsent = 1 << 30, fallbackWrong = 1 << 30, fallbackCorrect = -1;
  final summaries = <Map<String, Object>>[];
  for (final entry in candidates.entries) {
    var correct = 0, accepted = 0, absent = 0, worstPrecision = 1.0;
    var eligible = true, usable = true;
    var negativeAccepts = 0, negativeCases = 0;
    for (final x in entry.value) {
      correct += x['correctEdges'] as int;
      accepted += x['acceptedEdges'] as int;
      absent += (x['absentSourceEdges'] as int) + (x['absentTargetEdges'] as int);
      final precision = x['precision'] as double;
      final negative = x['goldEdges'] == 0;
      if (negative) {
        negativeCases++;
        negativeAccepts += x['acceptedEdges'] as int;
      } else {
        if (precision < worstPrecision) worstPrecision = precision;
      }
      usable =
          usable &&
          x['budgetExceeded'] == false &&
          x['ambiguous'] == false &&
          (negative || (x['acceptedEdges'] as int) > 0);
      eligible = eligible && (negative ? x['acceptedEdges'] == 0 : precision >= .9);
    }
    final precision = accepted == 0 ? 0.0 : correct / accepted, wrong = accepted - correct;
    eligible = eligible && usable && absent == 0 && precision >= .95 && worstPrecision >= .9;
    summaries.add({
      'margin': entry.key,
      'correctEdges': correct,
      'acceptedEdges': accepted,
      'falseEdges': wrong,
      'absentDirectionalEdges': absent,
      'precision': precision,
      'worstOverlappingScenarioPrecision': worstPrecision,
      'disjointControlCases': negativeCases,
      'disjointControlAcceptedEdges': negativeAccepts,
      'usableDiagnostic': usable,
      'eligible': eligible,
    });
    if (usable &&
        (absent < fallbackAbsent ||
            (absent == fallbackAbsent &&
                (wrong < fallbackWrong ||
                    (wrong == fallbackWrong && correct >= fallbackCorrect))))) {
      fallback = entry.key;
      fallbackAbsent = absent;
      fallbackWrong = wrong;
      fallbackCorrect = correct;
    }
    if (eligible && (correct > bestCorrect || (correct == bestCorrect && wrong <= bestWrong))) {
      chosen = entry.key;
      bestCorrect = correct;
      bestWrong = wrong;
    }
  }
  final selectionQualified = chosen != null;
  chosen ??= fallback;
  if (development && chosen != null) {
    // All scenario rows remain inspectable for the frozen selection.
    final cases = candidates[chosen]!;
    for (final (i, name) in results.keys.indexed) {
      (results[name] as Map<String, Object>)['omissionMarginPath'] = cases[i];
    }
  }
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      for (final k in [
        'repository',
        'revision',
        'licence',
        'work',
        'translator',
        'panel',
        'inputs',
        'readingPolicy',
      ])
        k: data[k],
      'inputBytes': spec.bytes,
      'inputSha256': spec.sha,
      'sampleReferences': spec.count,
      'sampleRefs': rows.map((r) => r['ref']).toList(),
      'model': model.repository,
      'modelSha256': model.sha,
      'modelRevision': model.revision,
      'modelLicence': model.licence,
      'uniqueLocalWindows': ordered.length,
      'localWindowsTruncated': cache.truncated,
      'localVectorCacheSha256': cache.digest,
      'protocol':
          '24 whitespace word windows stride 12; symmetric directional local maxima, CSLS k=10 '
          'recomputed for each pool. Contiguous 1..2 blocks; source/target adjacent chapter-safe merges; '
          'omit every fifth or contiguous middle quarter of either side, with staggered both-side gaps, '
          'offset prefix/suffix excerpts and disjoint controls. Editorial section address proxies.',
      'selectionRule': _rule,
      if (development) ...{
        'chosenMargin': chosen,
        'selectionQualified': selectionQualified,
        'candidates': summaries,
      },
      if (!development) ...{
        'frozenMargin': frozen,
        'frozenSelectionQualified': frozenSelectionQualified,
        'frozenPolicySourceSha256': frozenDigest,
      },
      'results': results,
    }),
  );
}
