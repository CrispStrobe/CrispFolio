/// Fresh Latin/English window support diagnostic, frozen on Caesar before
/// scoring Tacitus. No labels enter either path or window support.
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
import 'semantic_gap_window_support.dart';
import 'semantic_mutual_eval.dart' show localScaling;
import 'semantic_retrieval_eval.dart';
import 'semantic_vector_cache.dart';
import 'semantic_window_retrieval.dart';

const _panels = {
  'development': (
    bytes: 28449,
    sha: '1171e1c046e3a1b31257ff7d6cab05bb1109af191943803923ec0f987ac3dae7',
  ),
  'qualification': (
    bytes: 25621,
    sha: '42a43ba6e052018e5cf34cb0b4f3c58d19c95afbc66d867dfa1d9efeceb95a75',
  ),
};
typedef Policy = ({double cosine, double coverage, double margin, double? contrast});
const floors = [.72, .76, .80, .84, .88, .92];
const coverages = [.5, .75, 1.0];
const margins = [0.0, .0025, .005, .01];
const rule =
    'Freeze on Caesar only: 72 combinations of absolute cosine, every-member window coverage '
    'and exact forced-omission margin. Require nonempty >=90% precision in every overlapping scenario, '
    '>=95% aggregate precision, >=35% aggregate recall, zero wholly absent directional edges and '
    'zero disjoint false edges. Maximize correct then minimize false then stable grid order. '
    'If none qualifies, diagnostic fallback among nonempty results: minimize absent directional '
    'edges, then false edges, then maximize correct; never qualify a fallback. No refit on Tacitus.';
const refinedRule =
    'Development-only refinement after the initial 72-policy grid failed: additionally test 96 outside-window contrast policies '
    'on the SAME Caesar development vectors; preserve all original eligibility and selection constraints. '
    'Strictly prefer best in-block window over best outside-window competitor by the specified margin; '
    'qualify on previously unseen Tacitus only after freezing the expanded development receipt. $rule';
List<Policy> grid({bool refined = false}) => [
  for (final cosine in floors)
    for (final coverage in coverages)
      for (final margin in margins)
        (cosine: cosine, coverage: coverage, margin: margin, contrast: null),
  if (refined)
    for (final cosine in [.72, .80])
      for (final coverage in [.25, .5, .75])
        for (final margin in margins)
          for (final contrast in [0.0, .005, .01, .02])
            (cosine: cosine, coverage: coverage, margin: margin, contrast: contrast),
];
Map<String, double> policyJson(Policy p) => {
  'cosine': p.cosine,
  'coverage': p.coverage,
  'margin': p.margin,
  if (p.contrast != null) 'contrast': p.contrast!,
};
Policy readPolicy(Object? raw, {bool refined = false}) {
  if (raw is! Map || raw['cosine'] is! num || raw['coverage'] is! num || raw['margin'] is! num) {
    throw ArgumentError('Missing frozen policy');
  }
  final p = (
    cosine: (raw['cosine'] as num).toDouble(),
    coverage: (raw['coverage'] as num).toDouble(),
    margin: (raw['margin'] as num).toDouble(),
    contrast: (raw['contrast'] as num?)?.toDouble(),
  );
  if (!grid(refined: refined).contains(p)) throw ArgumentError('Policy outside frozen grid');
  return p;
}

Map<String, Object> summarize(List<Map<String, Object>> rows) {
  var gold = 0, correct = 0, accepted = 0, absent = 0, disjoint = 0, empty = 0, rejected = 0;
  var worst = 1.0;
  for (final r in rows) {
    final n = r['goldEdges'] as int, c = r['correctEdges'] as int, a = r['acceptedEdges'] as int;
    gold += n;
    correct += c;
    accepted += a;
    absent += (r['absentSourceEdges'] as int) + (r['absentTargetEdges'] as int);
    if (r['ambiguous'] == true || r['budgetExceeded'] == true) rejected++;
    if (n == 0) {
      disjoint += a;
    } else {
      if (a == 0) empty++;
      final p = a == 0 ? 0.0 : c / a;
      if (p < worst) worst = p;
    }
  }
  final precision = accepted == 0 ? 0.0 : correct / accepted;
  final recall = gold == 0 ? 0.0 : correct / gold;
  return {
    'goldEdges': gold,
    'correctEdges': correct,
    'acceptedEdges': accepted,
    'falseEdges': accepted - correct,
    'absentDirectionalEdges': absent,
    'disjointAcceptedEdges': disjoint,
    'emptyOverlappingScenarios': empty,
    'rejectedScenarios': rejected,
    'worstOverlappingPrecision': worst,
    'precision': precision,
    'recall': recall,
    'eligible':
        rejected == 0 &&
        empty == 0 &&
        worst >= .9 &&
        precision >= .95 &&
        recall >= .35 &&
        absent == 0 &&
        disjoint == 0,
  };
}

typedef Unit = ({WindowUnit label, List<String> windows});

void main(List<String> args) {
  final refined = args.isNotEmpty && args.last == '--contrast';
  if (refined) args = args.sublist(0, args.length - 1);
  final selectionRule = refined ? refinedRule : rule;
  if (args.length < 4 ||
      args.length > 5 ||
      !_panels.containsKey(args[3]) ||
      (args[2] != '--vectors' && !args[2].startsWith('--resume-out='))) {
    throw ArgumentError(
      'Usage: benchmark_gap_window_support.dart <local JSON> <model|cache> <--resume-out=path|--vectors> <development|qualification> [development receipt] [--contrast]',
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
      rows.length != 12 ||
      rows.map((r) => r['ref']).toSet().length != 12) {
    throw StateError('Panel identity mismatch');
  }
  List<Unit> units(String field) => [
    for (final row in rows)
      (() {
        final text = canonicalSentence(row[field] as String);
        return (
          label: (text: text, refs: {row['ref'] as String}),
          windows: overlappingWordWindows(text),
        );
      })(),
  ];
  final source = units('source'), target = units('target');
  // Merge neighboring chapter units within this book/work. Retain the union
  // of their existing windows rather than re-encode cross-boundary text.
  List<Unit> merge(List<Unit> units) => [
    for (var i = 0; i < units.length; i += 2)
      (
        label: (
          text: '${units[i].label.text} ${units[i + 1].label.text}',
          refs: {...units[i].label.refs, ...units[i + 1].label.refs},
        ),
        windows: [...units[i].windows, ...units[i + 1].windows],
      ),
  ];
  final mergedSource = merge(source), mergedTarget = merge(target);
  final ordered = {
    for (final u in [...source, ...target]) ...u.windows,
  }.toList();
  const model = BenchmarkEncoder.e5Small;
  final prompt = meaningModels.firstWhere((m) => m.id == 'meaning').prompt;
  final identity = vectorIdentity(ordered, inputSha: spec.sha, modelSha: model.sha, prompt: prompt);
  if (args[2] != '--vectors') {
    final encoder = MeaningModel(GgufFile(xlwa.checked(args[1], model.bytes, model.sha)));
    var count = 0;
    ({Float32List vector, bool truncated}) encode(String text) {
      final truncated = encoder.encode('$prompt$text', longest: 257).length > 256;
      if (truncated) throw StateError('Truncated local window');
      if (++count % 20 == 0 || count == ordered.length) {
        stderr.writeln('$panel local vectors $count/${ordered.length}');
      }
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
  Policy? frozen;
  String? frozenDigest;
  bool? frozenQualified;
  if (!development) {
    final raw = File(args[4]).readAsBytesSync();
    final saved = jsonDecode(utf8.decode(raw)) as Map;
    if (saved['panel'] != 'development' ||
        saved['inputSha256'] != _panels['development']!.sha ||
        saved['modelSha256'] != model.sha ||
        saved['selectionRule'] != selectionRule ||
        saved['selectionQualified'] is! bool) {
      throw StateError('Wrong development receipt');
    }
    frozen = readPolicy(saved['selected'], refined: refined);
    frozenDigest = sha256.convert(raw).toString();
    frozenQualified = saved['selectionQualified'] as bool;
  }
  final cache = readDiagnosticVectors(File(args[1]), ordered, identity);
  if (cache.truncated != 0 || cache.vectors.values.any((v) => v.length != 384)) {
    throw StateError('Invalid local vector cache');
  }
  final similarities = <(String, String), double>{};
  double similarity(String a, String b) => similarities.putIfAbsent((a, b), () {
    final x = cache.vectors[a]!, y = cache.vectors[b]!;
    var sum = 0.0;
    for (var i = 0; i < x.length; i++) {
      sum += x[i] * y[i];
    }
    return sum;
  });
  double local(Unit a, Unit b) => balancedWindowScore([
    for (final x in a.windows) [for (final y in b.windows) similarity(x, y)],
  ]);
  final policies = development ? grid(refined: refined) : [frozen!];
  final byPolicy = {for (final p in policies) p: <Map<String, Object>>[]};
  final results = <String, Map<String, Object>>{};
  List<int> indices(int n, int mode) => [
    for (var i = 0; i < n; i++)
      if (switch (mode) {
        0 => true,
        1 => i % 4 != 0,
        2 => !(i >= n ~/ 3 && i < n ~/ 3 + n ~/ 3),
        3 => i % 4 != 2,
        4 => i < n - n ~/ 3,
        5 => i >= n ~/ 3,
        6 => i < n ~/ 2,
        7 => i >= n ~/ 2,
        _ => throw ArgumentError('Unknown excerpt'),
      })
        i,
  ];
  for (final (boundary, a, b) in [
    ('equal', source, target),
    ('targetMerged', source, mergedTarget),
    ('sourceMerged', mergedSource, target),
  ]) {
    // All candidate pools are constructed without inspecting similarities.
    final matrix = [
      for (final x in a) [for (final y in b) local(x, y)],
    ];
    for (final (variant, omitA, omitB) in [
      ('intact', 0, 0),
      ('sourceOmissions', 1, 0),
      ('targetOmissions', 0, 1),
      ('sourceContiguous', 2, 0),
      ('targetContiguous', 0, 2),
      ('bothStaggered', 1, 3),
      ('offsetPrefixSuffix', 4, 5),
      ('offsetSuffixPrefix', 5, 4),
      ('disjointPrefixSuffix', 6, 7),
      ('disjointSuffixPrefix', 7, 6),
    ]) {
      final ii = indices(a.length, omitA), jj = indices(b.length, omitB);
      final aa = [for (final i in ii) a[i]], bb = [for (final j in jj) b[j]];
      final reduced = [
        for (final i in ii) [for (final j in jj) matrix[i][j]],
      ];
      final al = aa.map((x) => x.label).toList(), bl = bb.map((x) => x.label).toList();
      final aw = aa.map((x) => x.windows).toList(), bw = bb.map((x) => x.windows).toList();
      final scaled = localScaling(reduced, 10);
      final evidence = gapOmissionEvidence(
        scaled,
        minimumScore: .01,
        extraUnitPenalty: .0025,
        guarded: false,
      );
      final scorer = GapCandidateScorer(
        scaled,
        maxGroup: 2,
        minimumScore: .01,
        extraUnitPenalty: .0025,
        guarded: false,
        outsideMargin: 0,
      );
      final result = <String, Object>{
        'reciprocalTopOne': windowRetrievalMetrics(al, bl, reduced)['reciprocalTopOne']!,
        'previousFrozenPath': gapPathMetrics(al, bl, evidence.path),
        'previousOmissionMargin': gapPathMetrics(al, bl, evidence.filter(.01)),
      };
      for (final p in policies) {
        final path = filterGapWindowSupport(
          evidence.filter(p.margin),
          aw,
          bw,
          similarity,
          scorer,
          floor: p.cosine,
          coverage: p.coverage,
          minimumContrast: p.contrast,
        );
        byPolicy[p]!.add(gapPathMetrics(al, bl, path));
      }
      results['$boundary/$variant'] = result;
    }
  }
  Policy? selected;
  Map<String, Object>? best;
  int compare(Map<String, Object> a, Map<String, Object> b) {
    int get(Map<String, Object> row, String k) => row[k] as int;
    if (a['eligible'] != b['eligible']) return a['eligible'] == true ? 1 : -1;
    if (a['eligible'] == false) {
      final absent = get(b, 'absentDirectionalEdges').compareTo(get(a, 'absentDirectionalEdges'));
      if (absent != 0) return absent;
      final wrong = get(b, 'falseEdges').compareTo(get(a, 'falseEdges'));
      if (wrong != 0) return wrong;
    }
    final correct = get(a, 'correctEdges').compareTo(get(b, 'correctEdges'));
    if (correct != 0) return correct;
    return get(b, 'falseEdges').compareTo(get(a, 'falseEdges'));
  }

  final candidates = <Map<String, Object>>[];
  for (final p in policies) {
    final summary = summarize(byPolicy[p]!);
    candidates.add({'policy': policyJson(p), ...summary});
    if (summary['acceptedEdges'] == 0) continue;
    if (best == null || compare(summary, best) > 0) {
      best = summary;
      selected = p;
    }
  }
  if (!development) selected = frozen;
  if (selected != null) {
    for (final (i, result) in results.values.indexed) {
      result['windowSupport'] = byPolicy[selected]![i];
    }
  }
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      for (final k in [
        'repository',
        'revision',
        'licence',
        'tier',
        'panel',
        'work',
        'translators',
        'inputs',
        'readingPolicy',
      ])
        k: data[k],
      'inputBytes': spec.bytes,
      'inputSha256': spec.sha,
      'sampleRefs': rows.map((r) => r['ref']).toList(),
      'modelSha256': model.sha,
      'modelRevision': model.revision,
      'modelLicence': model.licence,
      'uniqueLocalWindows': ordered.length,
      'truncatedWindows': cache.truncated,
      'localVectorCacheSha256': cache.digest,
      'protocol':
          'Chapter windows width 24 stride 12; adjacent merged units reuse constituent windows. '
          'Raw bidirectional best-window mean, CSLS k10 per excerpt, prior frozen exact unguarded path floor .01 penalty .0025; '
          'postfilter whole proposed blocks by worst member directional absolute-cosine coverage and exact omission margin. '
          'Editorial chapter proxies; 30 scenarios per work including induced omissions, offset excerpts and disjoint controls.',
      'selectionRule': selectionRule,
      if (refined)
        'contrastProtocol':
            'Per-window best inside minus best outside score; strict margin in both directions, no reference labels.',
      if (development) ...{
        'candidates': candidates,
        'selected': selected == null ? null : policyJson(selected),
        'selectionQualified': best?['eligible'] == true,
      },
      if (!development) ...{
        'frozenPolicy': policyJson(frozen!),
        'frozenPolicySourceSha256': frozenDigest,
        'developmentQualified': frozenQualified,
        'qualification': summarize(byPolicy[frozen]!),
      },
      'results': results,
    }),
  );
}
