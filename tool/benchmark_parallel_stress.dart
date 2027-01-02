/// Local-only cross-language reordering and corruption diagnostic.
/// References enter evaluation only, never similarities or path selection.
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

typedef Unit = ({WindowUnit label, List<String> windows});
typedef Scenario = ({String name, List<Unit> source, List<Unit> target});

Unit unit(String ref, String input) {
  final text = canonicalSentence(input);
  return (
    label: (text: text, refs: {ref}),
    // Non-overlapping windows reduce local CPU cost; no truncation.
    windows: overlappingWordWindows(text, width: 24, stride: 24),
  );
}

/// Artificial deletion of every fifth word, plus a Unicode scalar loss
/// in every seventh remaining original word. No reference information.
String damage(String text) {
  final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  return [
    for (final (i, w) in words.indexed)
      if (i % 5 != 4)
        i % 7 == 2 && w.runes.length > 2
            ? String.fromCharCodes(w.runes.take(w.runes.length - 1))
            : w,
  ].join(' ');
}

/// Fixed pseudo-random permutation independent of both text and labels.
List<T> permute<T>(List<T> items) {
  final indices = List.generate(items.length, (i) => i);
  String key(int i) => sha256.convert(utf8.encode('stress-v1:$i')).toString();
  indices.sort((a, b) => key(a).compareTo(key(b)));
  return [for (final i in indices) items[i]];
}

List<Scenario> scenarios(List<Unit> a, List<Unit> b) {
  if (a.length != b.length || a.length < 6) throw ArgumentError('Invalid panel');
  final n = a.length;
  List<Unit> omit(List<Unit> items, bool Function(int) keep) => [
    for (final (i, value) in items.indexed)
      if (keep(i)) value,
  ];
  List<Unit> corrupt(List<Unit> items) => [
    for (final (i, value) in items.indexed)
      if (i % 3 == 1) unit(value.label.refs.single, damage(value.label.text)) else value,
  ];
  final damaged = corrupt(b), damagedSource = corrupt(a);
  final localSwap = [...b];
  for (var i = 1; i + 1 < n; i += 4) {
    final tmp = localSwap[i];
    localSwap[i] = localSwap[i + 1];
    localSwap[i + 1] = tmp;
  }
  return [
    (name: 'intact', source: a, target: b),
    (name: 'source-omissions', source: omit(a, (i) => i % 4 != 0), target: b),
    (name: 'target-omissions', source: a, target: omit(b, (i) => i % 4 != 2)),
    (name: 'contiguous-omission', source: a, target: omit(b, (i) => i < n ~/ 3 || i >= 2 * n ~/ 3)),
    (name: 'adjacent-swaps', source: a, target: localSwap),
    (name: 'global-permutation', source: a, target: permute(b)),
    (name: 'target-corruption', source: a, target: damaged),
    (name: 'both-corrupted', source: damagedSource, target: damaged),
    (
      name: 'mixed',
      source: omit(a, (i) => i % 4 != 0),
      target: permute(omit(damaged, (i) => i % 4 != 2)),
    ),
    (name: 'disjoint', source: a.take(n ~/ 2).toList(), target: b.skip(n ~/ 2).toList()),
  ];
}

Map<String, Object> edgeMetrics(List<WindowUnit> a, List<WindowUnit> b, Set<(int, int)> edges) {
  final gold = {
    for (final (i, x) in a.indexed)
      for (final (j, y) in b.indexed)
        if (x.refs.intersection(y.refs).isNotEmpty) (i, j),
  };
  final correct = gold.intersection(edges).length;
  return {
    'goldEdges': gold.length,
    'correctEdges': correct,
    'acceptedEdges': edges.length,
    'falseEdges': edges.length - correct,
    'absentSourceEdges': edges.where((e) => !gold.any((g) => g.$1 == e.$1)).length,
    'absentTargetEdges': edges.where((e) => !gold.any((g) => g.$2 == e.$2)).length,
    'precision': edges.isEmpty ? 0.0 : correct / edges.length,
    'recall': gold.isEmpty ? 0.0 : correct / gold.length,
  };
}

Map<String, Object> score(Scenario s, WindowSimilarity similarity) {
  final a = s.source.map((u) => u.label).toList(), b = s.target.map((u) => u.label).toList();
  final aw = s.source.map((u) => u.windows).toList(), bw = s.target.map((u) => u.windows).toList();
  final raw = [
    for (final x in aw)
      [
        for (final y in bw)
          balancedWindowScore([
            for (final u in x) [for (final v in y) similarity(u, v)],
          ]),
      ],
  ];
  final scaled = localScaling(raw, 10);
  Set<(int, int)> mutual(List<List<double>> matrix) {
    final forward = matrix.map((r) => strictTop(r, 1)).toList();
    final reverse = [
      for (var j = 0; j < b.length; j++) strictTop([for (final r in matrix) r[j]], 1),
    ];
    return {
      for (final (i, row) in forward.indexed)
        for (final j in row)
          if (reverse[j].contains(i)) (i, j),
    };
  }

  final reciprocal = mutual(scaled);
  final rawReciprocal = mutual(raw);
  final supported = {
    for (final (i, j) in reciprocal)
      if (minimumBlockWindowCoverage(
            aw,
            bw,
            (from: i, to: i + 1, start: j, end: j + 1),
            similarity,
            .72,
            minimumContrast: .01,
          ) >=
          .25)
        (i, j),
  };
  final path = gapOmissionEvidence(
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
  final supportedPath = filterGapWindowSupport(
    path.path,
    aw,
    bw,
    similarity,
    scorer,
    floor: .72,
    coverage: .25,
    minimumContrast: .01,
  );
  return {
    'sourceUnits': a.length,
    'targetUnits': b.length,
    'orderedPath': gapPathMetrics(a, b, path.path),
    'supportedOrderedPath': gapPathMetrics(a, b, supportedPath),
    'reciprocalTopOne': edgeMetrics(a, b, reciprocal),
    'rawReciprocal': edgeMetrics(a, b, rawReciprocal),
    'consensusReciprocal': edgeMetrics(a, b, reciprocal.intersection(rawReciprocal)),
    'supportedReciprocal': edgeMetrics(a, b, supported),
  };
}

void main(List<String> args) {
  if (args.length != 3 && args.length != 4) {
    throw ArgumentError(
      'Usage: benchmark_parallel_stress <panels.json> <vectors> encode <model>|score',
    );
  }
  final raw = File(args[0]).readAsBytesSync();
  final input = jsonDecode(utf8.decode(raw)) as Map<String, dynamic>;
  if (input['schema'] != 'parallel-stress-v1') throw ArgumentError('Invalid panel schema');
  final panels = <(Map<String, dynamic>, List<Scenario>)>[];
  for (final p in input['panels'] as List) {
    final rows = (p['rows'] as List).cast<Map<String, dynamic>>();
    if (rows.map((r) => r['ref']).toSet().length != rows.length) {
      throw ArgumentError('Repeated refs');
    }
    List<Unit> side(String k) => [for (final r in rows) unit(r['ref'] as String, r[k] as String)];
    panels.add((p as Map<String, dynamic>, scenarios(side('source'), side('target'))));
  }
  final windows = {
    for (final (_, suite) in panels)
      for (final s in suite)
        for (final u in [...s.source, ...s.target]) ...u.windows,
  }.toList();
  const model = BenchmarkEncoder.e5Small;
  final prompt = meaningModels.firstWhere((m) => m.id == 'meaning').prompt;
  final identity = vectorIdentity(
    windows,
    inputSha: sha256.convert(raw).toString(),
    modelSha: model.sha,
    prompt: prompt,
  );
  if (args.length == 4 && args[2] == 'encode') {
    final encoder = MeaningModel(GgufFile(xlwa.checked(args[3], model.bytes, model.sha)));
    var count = 0;
    stderr.writeln('Unique windows: ${windows.length}');
    resumeDiagnosticVectors(File(args[1]), windows, identity, (text) {
      final truncated = encoder.encode('$prompt$text', longest: 257).length > 256;
      if (truncated) throw StateError('Truncated window');
      if (++count % 20 == 0) stderr.writeln('Encoded $count new windows');
      final Float32List vector = encoder.vector('$prompt$text');
      return (vector: vector, truncated: truncated);
    }, requireUntruncated: (_) => true);
    return;
  }
  if (args.length != 3 || args[2] != 'score') throw ArgumentError('Invalid command');
  final cache = readDiagnosticVectors(File(args[1]), windows, identity);
  if (cache.truncated != 0 ||
      cache.vectors.values.any(
        (v) => v.length != 384 || (v.fold(0.0, (n, x) => n + x * x) - 1).abs() > 1e-4,
      )) {
    throw StateError('Invalid vector cache');
  }
  final results = <Map<String, Object?>>[];
  for (final (panel, suite) in panels) {
    final similarities = <(String, String), double>{};
    double similarity(String a, String b) => similarities.putIfAbsent((a, b), () {
      final x = cache.vectors[a]!, y = cache.vectors[b]!;
      var sum = 0.0;
      for (var i = 0; i < x.length; i++) {
        sum += x[i] * y[i];
      }
      return sum;
    });
    results.add({
      for (final k in ['id', 'pair', 'labelKind', 'availablePairs', 'inputs']) k: panel[k],
      'selectedRefs': [for (final row in panel['rows'] as List) row['ref']],
      'scenarios': {for (final s in suite) s.name: score(s, similarity)},
    });
  }
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'schema': 'parallel-stress-receipt-v1',
      'vectorIdentity': identity,
      'vectorSha256': cache.digest,
      'modelRepository': model.repository,
      'modelRevision': model.revision,
      'modelLicence': model.licence,
      'truncatedWindows': cache.truncated,
      'windowWidth': 24,
      'windowStride': 24,
      'policy': {
        'cslsK': 10,
        'minimumScore': .01,
        'extraUnitPenalty': .0025,
        'maxGroup': 2,
        'cosineFloor': .72,
        'coverage': .25,
        'contrast': .01,
      },
      'panels': results,
    }),
  );
}
