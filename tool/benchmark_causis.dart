/// Historical chapter reference diagnostic. No raw text or vectors in receipts.
/// All ranking and path operations are label-free; no threshold refitting.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:folio_core/src/semantic_csls.dart';

import 'semantic_gap_path.dart';
import 'semantic_gap_window_support.dart';
import 'semantic_vector_cache.dart';

const manifestSha = '5f8c8a8e96ca6866bc5811ee95f6dd26ec035736e9e15bc7abd5ab927cdc6b3a';
const chaptersSha = '3bd727a9fb9bb812bb65f77cb69a779ba4e84824064b607207d724680b0380ce';
const modelSha = '0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8';
typedef Unit = ({String ref, List<String> windows});

void main(List<String> args) {
  if (args.length != 3) throw ArgumentError('Expected encoding.json chapters.json vectors.jsonl');
  Object? checked(String path, String hash) {
    final raw = File(path).readAsBytesSync();
    if (sha256.convert(raw).toString() != hash) throw ArgumentError('Unexpected input');
    return jsonDecode(utf8.decode(raw));
  }

  final manifest = checked(args[0], manifestSha) as Map<String, dynamic>;
  final chapters = checked(args[1], chaptersSha) as Map<String, dynamic>;
  final strings = [
    for (final row in manifest['pairs']['windows']['rows'] as List) row['source'] as String,
  ];
  final cache = readDiagnosticVectors(
    File(args[2]),
    strings,
    vectorIdentity(strings, inputSha: manifestSha, modelSha: modelSha, prompt: 'query: '),
  );
  if (cache.truncated != 0 ||
      cache.vectors.values.any(
        (v) => v.length != 384 || (v.fold(0.0, (a, b) => a + b * b) - 1).abs() > 1e-4,
      )) {
    throw ArgumentError('Invalid or truncated vectors');
  }
  List<Unit> units(String lang) => [
    for (final row in chapters[lang] as List)
      (ref: row['ref'] as String, windows: (row['windows'] as List).cast<String>()),
  ];
  final a = units('ar'), b = units('la');
  final dot = <(String, String), double>{};
  double similarity(String x, String y) => dot.putIfAbsent((x, y), () {
    final av = cache.vectors[x]!, bv = cache.vectors[y]!;
    var sum = 0.0;
    for (var d = 0; d < av.length; d++) {
      sum += av[d] * bv[d];
    }
    return sum;
  });
  double balanced(Unit x, Unit y) {
    double average(List<String> u, List<String> v, bool reverse) =>
        u.fold(
          0.0,
          (s, w) =>
              s + v.map((z) => reverse ? similarity(z, w) : similarity(w, z)).reduce(math.max),
        ) /
        u.length;
    return (average(x.windows, y.windows, false) + average(y.windows, x.windows, true)) / 2;
  }

  Map<String, Object> run(List<Unit> aa, List<Unit> bb) {
    final raw = [
      for (final x in aa) [for (final y in bb) balanced(x, y)],
    ];
    final base = reciprocalCsls(aa.length, bb.length, (i, j) => raw[i][j]);
    double mean(List<double> v) {
      final sorted = [...v]..sort((x, y) => y.compareTo(x));
      final n = math.min(10, sorted.length);
      return sorted.take(n).fold(0.0, (a, b) => a + b) / n;
    }

    final rm = raw.map(mean).toList();
    final cm = [
      for (var j = 0; j < bb.length; j++) mean([for (final r in raw) r[j]]),
    ];
    final scaled = [
      for (var i = 0; i < aa.length; i++)
        [for (var j = 0; j < bb.length; j++) 2 * raw[i][j] - rm[i] - cm[j]],
    ];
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
    final filtered = filterGapWindowSupport(
      evidence.filter(0),
      aa.map((u) => u.windows).toList(),
      bb.map((u) => u.windows).toList(),
      similarity,
      scorer,
      floor: .72,
      coverage: .25,
      minimumContrast: .01,
    );
    // Labels are introduced here, after scoring and the frozen path.
    String ref(Unit u) => u.ref == '4b' ? '4' : u.ref;
    final gold = <(int, int)>{
      for (var i = 0; i < aa.length; i++)
        for (var j = 0; j < bb.length; j++)
          if (ref(aa[i]) == ref(bb[j])) (i, j),
    };
    Map<String, Object> metrics(Set<(int, int)> edges) {
      final correct = gold.intersection(edges).length;
      final sa = gold.map((e) => e.$1).toSet(), sb = gold.map((e) => e.$2).toSet();
      return {
        'gold': gold.length,
        'accepted': edges.length,
        'correct': correct,
        'false': edges.length - correct,
        'absentSourceEdges': edges.where((e) => !sa.contains(e.$1)).length,
        'absentTargetEdges': edges.where((e) => !sb.contains(e.$2)).length,
        'chapter4Targets': [
          for (final (i, j) in edges)
            if (aa[i].ref == '4') bb[j].ref,
        ]..sort(),
      };
    }

    Set<(int, int)> edges(GapPath path) => {
      for (final r in path.blocks)
        for (var i = r.from; i < r.to; i++)
          for (var j = r.start; j < r.end; j++) (i, j),
    };
    return {
      'reciprocal': metrics(base.links.map((e) => (e.source, e.target)).toSet()),
      'path': metrics(edges(evidence.path)),
      'filteredPath': metrics(edges(filtered)),
      'pathAmbiguous': evidence.path.ambiguous,
    };
  }

  print(
    const JsonEncoder.withIndent('  ').convert({
      'manifestSha256': manifestSha,
      'chaptersSha256': chaptersSha,
      'modelSha256': modelSha,
      'vectorSha256': cache.digest,
      'uniqueVectors': strings.length,
      'truncatedVectors': 0,
      'policy': {
        'cslsNeighbors': 10,
        'groupSize': 2,
        'scoreFloor': .01,
        'mergePenalty': .0025,
        'cosineFloor': .72,
        'coverage': .25,
        'minimumContrast': .01,
        'omissionMargin': 0,
      },
      'referenceType':
          'Editorial chapter labels, including natural 1:2 split; omission scenarios are simulated.',
      'cases': {
        'intact': run(a, b),
        'targetOmissions': run(a, [
          for (var j = 0; j < b.length; j++)
            if (j % 5 != 0) b[j],
        ]),
        'sourceOmissions': run([
          for (var i = 0; i < a.length; i++)
            if (i % 5 != 0) a[i],
        ], b),
        'disjoint': run(a.take(15).toList(), b.skip(16).toList()),
      },
      'qualifies': false,
    }),
  );
}
