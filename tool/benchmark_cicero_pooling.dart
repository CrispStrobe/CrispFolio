/// Fixed cross-work retrieval comparison: truncated E5 versus nontruncating
/// greedy word-window pooling. No threshold fitting or corpus publication.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_tools/folio_tools.dart' hide Sentence;
import 'package:folio_translate/folio_translate.dart';
import 'alignment_model_eval.dart';
import 'benchmark_xlwa.dart' as xlwa;
import 'semantic_mutual_eval.dart';
import 'semantic_retrieval_eval.dart';
import 'semantic_window_pool.dart';

void main(List<String> args) {
  if (args.length != 3 || !['pilot', 'complement'].contains(args[2])) {
    stderr.writeln(
      'Usage: benchmark_cicero_pooling.dart <Cicero local JSON> <E5 GGUF> <pilot|complement>',
    );
    exitCode = 64;
    return;
  }
  const inputSha = '0a580fc329052ed98333aa6cb4e56f9d6217d5cf7a99c308df3a91916ef3b82b';
  final data =
      jsonDecode(utf8.decode(xlwa.checked(args[0], 153605, inputSha))) as Map<String, dynamic>;
  final rows = parseAlignmentGoldJson(jsonEncode(data['rows']));
  if (rows.length != 104 || rows.any((r) => r.allPossible.isNotEmpty)) {
    throw StateError('Unexpected reference census');
  }
  final pilot = xlwa.sample(rows, 48);
  final pilotRefs = pilot.map((r) => r.ref).toSet();
  final complement = rows.where((r) => !pilotRefs.contains(r.ref)).toList();
  verifyDisjointAlignmentSplits(pilot, complement);
  final test = args[2] == 'pilot' ? pilot : complement;
  const model = BenchmarkEncoder.e5Small;
  final encoder = MeaningModel(GgufFile(xlwa.checked(args[1], model.bytes, model.sha)));
  final prompt = meaningModels.firstWhere((m) => m.id == 'meaning').prompt;
  final baseline = <String, Float32List>{}, pooled = <String, Float32List>{};
  var truncated = 0, windows = 0, largest = 0;
  final texts = {
    for (final row in test) ...[canonicalSentence(row.source), canonicalSentence(row.target)],
  };
  for (final (i, text) in texts.indexed) {
    int count(String t) => encoder.encode('$prompt$t', longest: 257).length;
    final original = encoder.vector('$prompt$text');
    baseline[text] = original;
    if (count(text) > 256) {
      truncated++;
      final chunks = tokenWindows(text, count);
      windows += chunks.length;
      for (final c in chunks) {
        final n = count(c.text);
        if (n > largest) largest = n;
      }
      pooled[text] = poolWindows(chunks, (t) => encoder.vector('$prompt$t'));
    } else {
      windows++;
      final n = count(text);
      if (n > largest) largest = n;
      pooled[text] = original;
    }
    if ((i + 1) % 8 == 0 || i + 1 == texts.length) {
      stderr.writeln('${args[2]} vectors ${i + 1}/${texts.length}');
    }
  }
  double Function(String, String) similarity(Map<String, Float32List> vectors) => (a, b) {
    final x = vectors[a]!, y = vectors[b]!;
    if (x.length != y.length) throw ArgumentError('Dimension mismatch');
    var sum = 0.0;
    for (var i = 0; i < x.length; i++) {
      sum += x[i] * y[i];
    }
    return sum;
  };
  final results = <Map<String, Object>>[];
  for (final reverse in [false, true]) {
    final q = retrievalQueries(test, reverse: reverse);
    final oldMargin = reverse ? 0.0 : .005, fullMargin = reverse ? .005 : .01;
    final omit = {
      for (final (i, q) in retrievalQueries(test, reverse: !reverse).indexed)
        if (i % 5 == 0) q.text,
    };
    Map<String, Object> metrics(Map<String, Float32List> vectors) {
      final sim = similarity(vectors);
      final r = rankReferences(q, sim);
      final closed = mutualRetrieval(test, sim, mode: SemanticScoreMode.csls);
      final missing = mutualRetrieval(
        test,
        sim,
        mode: SemanticScoreMode.csls,
        omitSource: reverse ? omit : const {},
        omitTarget: reverse ? const {} : omit,
      );
      return {
        'test': retrievalMetrics(r),
        'pilotFrozen': retrievalMetrics(r, margin: oldMargin),
        'fullFrozen': retrievalMetrics(r, margin: fullMargin),
        'cslsReciprocal': mutualMetrics(
          reverse ? closed.reverse : closed.forward,
          margin: 0,
          requireMutual: true,
        ),
        'cslsReciprocalOmissions': mutualMetrics(
          reverse ? missing.reverse : missing.forward,
          margin: 0,
          requireMutual: true,
        ),
      };
    }

    results.add({
      'direction': reverse ? 'reverse' : 'forward',
      'pilotFrozenMargin': oldMargin,
      'fullFrozenMargin': fullMargin,
      'baseline': metrics(baseline),
      'pooled': metrics(pooled),
    });
  }
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'repository': data['repository'],
      'revision': data['revision'],
      'licence': data['licence'],
      'inputSha256': inputSha,
      'model': model.repository,
      'modelSha256': model.sha,
      'modelLicence': model.licence,
      'modelRevision': model.revision,
      'scope': args[2],
      'eligibleRows': rows.length,
      'sampleRows': test.length,
      'uniqueTexts': texts.length,
      'baselineTruncated': truncated,
      'pooledTruncated': 0,
      'pooledWindows': windows,
      'maxPooledTokens': largest,
      'selection':
          'Original 48-section deterministic sample or its disjoint 56-section complement, separate candidate pools. Fixed published Balex cosine margins and reciprocal CSLS margin zero; every fifth opposite-side candidate omitted. Greedy nonoverlapping prompt-inclusive 256-token windows, weighted by whitespace word count and normalized. No fitted Cicero setting or word gold.',
      'results': results,
    }),
  );
}
