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
import 'semantic_window_similarity.dart';
import 'semantic_vector_cache.dart';
import 'package:crypto/crypto.dart';

void main(List<String> args) {
  if ((args.length != 3 &&
          !(args.length == 4 && (args[3] == '--local' || args[3].startsWith('--local-cache='))) &&
          !(args.length == 5 &&
              args[3].startsWith('--local-cache=') &&
              args[4].startsWith('--batch='))) ||
      !['pilot', 'complement'].contains(args[2])) {
    stderr.writeln(
      'Usage: benchmark_cicero_pooling.dart <Cicero local JSON> <E5 GGUF> <pilot|complement> [--local|--local-cache=directory [--batch=N]]',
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
  final cache = args.length >= 4 && args[3].startsWith('--local-cache=')
      ? Directory(args[3].substring(14))
      : null;
  final batch = args.length == 5 ? int.parse(args[4].substring(8)) : null;
  if (batch != null && batch < 0) throw ArgumentError('Invalid batch');
  const batchSize = 12;
  final prompt = meaningModels.firstWhere((m) => m.id == 'meaning').prompt;
  final baseline = <String, Float32List>{}, pooled = <String, Float32List>{};
  final local = args.length >= 4;
  final embedded = <String, List<EmbeddedWindow>>{};
  var truncated = 0, windows = 0, largest = 0;
  final texts = {
    for (final row in test) ...[canonicalSentence(row.source), canonicalSentence(row.target)],
  };
  final ordered = texts.toList();
  final identity = vectorIdentity(ordered, inputSha: inputSha, modelSha: model.sha, prompt: prompt);
  final cacheIdentity = jsonEncode({...identity, 'windowFormat': 1, 'budget': 256});
  final encoder = cache == null || batch != null
      ? MeaningModel(GgufFile(xlwa.checked(args[1], model.bytes, model.sha)))
      : null;
  Float32List decodeVector(Object? raw) {
    final v = Float32List.fromList((raw as List).map((x) => (x as num).toDouble()).toList());
    if (v.length != 384 || v.any((x) => !x.isFinite) || v.every((x) => x == 0)) {
      throw ArgumentError('Invalid model vector');
    }
    return v;
  }

  Map<String, Object> encodeRow(int i, String text) {
    int count(String t) => encoder!.encode('$prompt$t', longest: 257).length;
    final original = encoder!.vector('$prompt$text');
    final n = count(text);
    final chunks = n > 256
        ? tokenWindows(text, count)
        : [(text: text, words: text.split(RegExp(r'\s+')).length)];
    return {
      'index': i,
      'truncated': n > 256,
      'baseline': original,
      'windows': [
        for (final c in chunks)
          {
            'words': c.words,
            'tokens': count(c.text),
            'vector': n > 256 ? encoder.vector('$prompt${c.text}') : original,
          },
      ],
    };
  }

  File fileFor(int i) => File('${cache!.path}/${args[2]}-$i.json');
  if (batch != null) {
    cache!.createSync(recursive: true);
    final start = batch * batchSize;
    if (start >= ordered.length) throw ArgumentError('Batch out of range');
    final rows = <Map<String, Object>>[];
    for (var i = start; i < ordered.length && i < start + batchSize; i++) {
      rows.add(encodeRow(i, ordered[i]));
    }
    final file = fileFor(batch), temp = File('${file.path}.tmp');
    temp.writeAsStringSync(jsonEncode({'identity': cacheIdentity, 'rows': rows}), flush: true);
    temp.renameSync(file.path);
    stderr.writeln(
      'Encoded ${args[2]} batch $batch of ${(ordered.length + batchSize - 1) ~/ batchSize}',
    );
    return;
  }
  final records = <Object?>[];
  final cacheDigests = <String>[];
  if (cache != null) {
    for (var i = 0; i * batchSize < ordered.length; i++) {
      final raw = fileFor(i).readAsBytesSync();
      cacheDigests.add(sha256.convert(raw).toString());
      final d = jsonDecode(utf8.decode(raw)) as Map;
      if (d['identity'] != cacheIdentity || d['rows'] is! List) {
        throw StateError('Cache identity mismatch');
      }
      final batchRows = d['rows'] as List;
      final expected = ordered.length - i * batchSize;
      if (batchRows.length != (expected < batchSize ? expected : batchSize)) {
        throw StateError('Incomplete batch');
      }
      records.addAll(batchRows);
    }
  }
  for (final (i, text) in ordered.indexed) {
    final row = cache == null ? encodeRow(i, text) : records[i] as Map;
    if (row['index'] != i || row['truncated'] is! bool || row['windows'] is! List) {
      throw StateError('Invalid cache row');
    }
    final original = decodeVector(row['baseline']);
    baseline[text] = original;
    final chunks = <EmbeddedWindow>[];
    for (final c in row['windows'] as List) {
      final n = c['tokens'] as int, words = c['words'] as int;
      if (n < 1 || n > 256 || words < 1) throw StateError('Invalid window');
      if (n > largest) largest = n;
      chunks.add((vector: decodeVector(c['vector']), words: words));
    }
    if (chunks.isEmpty ||
        chunks.fold(0, (n, c) => n + c.words) != text.split(RegExp(r'\s+')).length ||
        (row['truncated'] == true) != (chunks.length > 1)) {
      throw StateError('Window coverage mismatch');
    }
    if (row['truncated'] == true) truncated++;
    windows += chunks.length;
    var k = 0;
    pooled[text] = chunks.length == 1
        ? original
        : poolWindows([
            for (final c in chunks) (text: '', words: c.words),
          ], (_) => chunks[k++].vector);
    if (local) embedded[text] = chunks;
    if ((i + 1) % 8 == 0 || i + 1 == ordered.length) {
      stderr.writeln('${args[2]} vectors ${i + 1}/${ordered.length}');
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
    Map<String, Object> metrics(double Function(String, String) sim) {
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
      'baseline': metrics(similarity(baseline)),
      'pooled': metrics(similarity(pooled)),
      if (local) 'localWindows': metrics((a, b) => windowSimilarity(embedded[a]!, embedded[b]!)),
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
      if (local)
        'localWindowDesign':
            'Word-weighted bidirectional best window dot products (late interaction), fixed 256-token windows, no tuning. One-window scoring identical to baseline.',
      if (cache != null) 'vectorBatchSha256': cacheDigests,
      'results': results,
    }),
  );
}
