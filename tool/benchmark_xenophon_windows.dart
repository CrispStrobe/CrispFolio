/// Untuned Greek/English section and unequal-boundary retrieval experiment.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_tools/folio_tools.dart' hide Sentence;
import 'package:folio_translate/folio_translate.dart';
import 'alignment_model_eval.dart';
import 'benchmark_xlwa.dart' as xlwa;
import 'semantic_retrieval_eval.dart';
import 'semantic_vector_cache.dart';
import 'semantic_window_retrieval.dart';
import 'semantic_gap_path.dart';
import 'semantic_gap_policy.dart';
import 'package:crypto/crypto.dart';
import 'semantic_mutual_eval.dart' show localScaling;

const inputSha = 'ab2225f67a621b500db1fae607fead0b2210fc0fe3ba22f778c464734f38bfe4';
const inputBytes = 200680;

void main(List<String> args) {
  if ((args.length != 4 &&
          !(args.length == 5 &&
              (['--gap-path', '--gap-select'].contains(args[4]) ||
                  args[4].startsWith('--gap-frozen=')))) ||
      !['panel', 'validation', 'qualification', 'holdout', 'full'].contains(args[3]) ||
      (!args[2].startsWith('--encode-out=') &&
          !args[2].startsWith('--resume-out=') &&
          args[2] != '--vectors')) {
    stderr.writeln(
      'Usage: benchmark_xenophon_windows.dart <local JSON> <model|cache> <--encode-out=path|--resume-out=path|--vectors> <panel|validation|qualification|holdout|full> [--gap-path|--gap-select|--gap-frozen=receipt]',
    );
    exitCode = 64;
    return;
  }
  final panel = prepareXenophon(args[0], args[3]);
  final data = panel.data, census = panel.census, rows = panel.rows;
  final source = panel.source, merged = panel.merged, texts = panel.texts;
  final windowTexts = panel.windowTexts, ordered = panel.ordered, identity = panel.identity;
  const model = BenchmarkEncoder.e5Small;
  final prompt = meaningModels.firstWhere((m) => m.id == 'meaning').prompt;
  if (args[2] != '--vectors') {
    final encoder = MeaningModel(GgufFile(xlwa.checked(args[1], model.bytes, model.sha)));
    var count = 0;
    ({Float32List vector, bool truncated}) encode(String text) {
      final truncated = encoder.encode('$prompt$text', longest: 257).length > 256;
      if (truncated && windowTexts.contains(text)) {
        throw StateError('Local window exceeds model budget');
      }
      if (++count % 20 == 0 || count == ordered.length) {
        stderr.writeln('Anabasis vectors $count/${ordered.length}');
      }
      return (vector: encoder.vector('$prompt$text'), truncated: truncated);
    }

    final path = File(args[2].substring(args[2].indexOf('=') + 1));
    if (args[2].startsWith('--resume-out=')) {
      resumeDiagnosticVectors(
        path,
        ordered,
        identity,
        encode,
        requireUntruncated: windowTexts.contains,
      );
    } else {
      writeDiagnosticVectors(path, ordered, identity, encode);
    }
    return;
  }
  final scored = scoreXenophon(panel, File(args[1]));
  final cache = scored.cache;
  final gapPaths = args.length == 5;
  final select = gapPaths && args[4] == '--gap-select';
  if (select && args[3] != 'panel') {
    throw ArgumentError('Selection only allowed on original development panel');
  }
  GapPolicy? frozen;
  String? frozenDigest;
  if (gapPaths && args[4].startsWith('--gap-frozen=')) {
    if (args[3] != 'qualification') {
      throw ArgumentError('Frozen qualification only allowed on chapter 1.3');
    }
    final raw = File(args[4].substring('--gap-frozen='.length)).readAsBytesSync();
    final selection = jsonDecode(utf8.decode(raw)) as Map;
    if (selection['scope'] != 'panel' ||
        selection['inputSha256'] != inputSha ||
        selection['modelSha256'] != model.sha ||
        selection['sampleReferences'] != 47 ||
        selection['gapPolicySelection']?['rule'] != gapPolicyRule) {
      throw StateError('Wrong development receipt');
    }
    frozen = readGapPolicy(selection['gapPolicySelection']['chosen']);
    if (frozen == null) throw StateError('No eligible frozen policy');
    frozenDigest = sha256.convert(raw).toString();
  }
  final casesForSelection = <GapCase>[];
  Map<String, Object> orderedMetrics(
    String caseName,
    String mode,
    List<WindowUnit> a,
    List<WindowUnit> b,
    List<List<double>> matrix,
  ) {
    final scaled = localScaling(matrix, 10);
    if (select && mode == 'local') {
      casesForSelection.add((name: caseName, source: a, target: b, scores: scaled));
    }
    return {
      for (final guarded in [false, true])
        guarded ? 'guarded' : 'unguarded': gapPathMetrics(
          a,
          b,
          gapAwarePath(scaled, guarded: guarded),
        ),
      if (frozen != null && mode == 'local')
        'frozen': gapPathMetrics(a, b, runGapPolicy(scaled, frozen)),
    };
  }

  Map<String, Object> scenarios(String boundaries, Map<String, XenophonScenario> cases) => {
    for (final entry in cases.entries)
      entry.key: {
        for (final matrix in entry.value.matrices.entries)
          matrix.key: {
            for (final csls in [false, true])
              csls ? 'csls' : 'cosine': windowRetrievalMetrics(
                entry.value.source,
                entry.value.target,
                matrix.value,
                csls: csls,
              ),
            if (gapPaths)
              'gapPath': orderedMetrics(
                '$boundaries/${entry.key}',
                matrix.key,
                entry.value.source,
                entry.value.target,
                matrix.value,
              ),
          },
      },
  };
  final results = {for (final c in scored.cases.entries) c.key: scenarios(c.key, c.value)};
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'repository': data['repository'],
      'revision': data['revision'],
      'licence': data['licence'],
      'inputBytes': inputBytes,
      'inputSha256': inputSha,
      'model': model.repository,
      'modelRevision': model.revision,
      'modelSha256': model.sha,
      'modelLicence': model.licence,
      'uniqueTextsEncoded': ordered.length,
      'wholeInputs': texts.length,
      'uniqueLocalWindows': windowTexts.length,
      'wholeInputsTruncated': cache.truncated,
      'localWindowsTruncated': 0,
      'localVectorCacheSha256': cache.digest,
      'bookOneReferences': census.length,
      'scope': args[3],
      'sampleRefs': rows.map((r) => r['ref']).toList(),
      'sampleReferences': source.length,
      'mergedTargetUnits': merged.length,
      'protocol':
          'Full E5 versus 24 whitespace word windows stride 12, symmetric average of directional local maxima. Cosine and CSLS k=10; reciprocal top-one and top-two with strict cutoff ties abstaining. Merge adjacent English addresses within chapters; omit every fifth source or target unit independently. No fit or index evidence, editorial section proxies, no reader defaults.',
      if (gapPaths)
        'gapPathProtocol':
            'Monotone 1..2 by 1..2 blocks, free omissions, CSLS k=10, strict .02 score floor per edge and .015 per extra unit penalty; all-unit strictly better outside-block guard versus unguarded. Distinct optimal match sequences within 1e-12 abstain. Fixed exploratory policy, no fitting; max 1,000,000 DP states.',
      if (select) 'gapPolicySelection': selectGapPolicy(casesForSelection),
      if (frozen != null) 'frozenGapPolicy': gapPolicyJson(frozen),
      'frozenPolicySourceSha256': ?frozenDigest,
      'results': results,
    }),
  );
}

typedef XenophonPanel = ({
  Map<String, dynamic> data,
  List<Map<String, dynamic>> census,
  List<Map<String, dynamic>> rows,
  List<WindowUnit> source,
  List<WindowUnit> target,
  List<WindowUnit> merged,
  Set<String> texts,
  Map<String, List<String>> windows,
  Set<String> windowTexts,
  List<String> ordered,
  Map<String, Object> identity,
});

XenophonPanel prepareXenophon(String input, String scope) {
  if (!['panel', 'holdout', 'validation', 'qualification', 'full'].contains(scope)) {
    throw ArgumentError('Unknown Xenophon scope');
  }
  final data =
      jsonDecode(utf8.decode(xlwa.checked(input, inputBytes, inputSha))) as Map<String, dynamic>;
  final census = (data['rows'] as List).cast<Map<String, dynamic>>();
  if (census.length != 205 || census.map((r) => r['ref']).toSet().length != 205) {
    throw StateError('Unexpected book-one census');
  }
  // The earlier panel is development. Freeze disjoint book-one chapters 4
  // and 7 (one-third and two-thirds positions) before evaluating their scores.
  final chapters = switch (scope) {
    'panel' => ['1.1', '1.5', '1.10'],
    'holdout' => ['1.4', '1.7'],
    'validation' => ['1.4', '1.6'],
    'qualification' => ['1.3'],
    _ => const <String>[],
  };
  final rows = chapters.isEmpty
      ? census
      : census
            .where((r) => chapters.contains((r['ref'] as String).split('.').take(2).join('.')))
            .toList();
  final expected = switch (scope) {
    'panel' => 47,
    'holdout' => 39,
    'validation' => 30,
    'qualification' => 21,
    _ => 205,
  };
  if (rows.length != expected) throw StateError('Unexpected panel census');
  List<WindowUnit> units(String field) => [
    for (final row in rows)
      (text: canonicalSentence(row[field] as String), refs: {row['ref'] as String}),
  ];
  final source = units('source'), target = units('target');
  String chapter(WindowUnit u) => u.refs.first.split('.').take(2).join('.');
  // Merge pairs only within each chapter on the destination side. The
  // retrieval scorer receives ordinary text; it cannot use reference IDs.
  final merged = <WindowUnit>[];
  for (var i = 0; i < target.length;) {
    final a = target[i++];
    if (i < target.length && chapter(a) == chapter(target[i])) {
      final b = target[i++];
      merged.add((text: '${a.text} ${b.text}', refs: {...a.refs, ...b.refs}));
    } else {
      merged.add(a);
    }
  }
  final texts = {
    for (final u in [...source, ...target, ...merged]) u.text,
  };
  final windows = {for (final t in texts) t: overlappingWordWindows(t)};
  final windowTexts = {for (final chunk in windows.values) ...chunk};
  final ordered = {...texts, ...windowTexts}.toList();
  const model = BenchmarkEncoder.e5Small;
  final prompt = meaningModels.firstWhere((m) => m.id == 'meaning').prompt;
  final identity = vectorIdentity(ordered, inputSha: inputSha, modelSha: model.sha, prompt: prompt);
  return (
    data: data,
    census: census,
    rows: rows,
    source: source,
    target: target,
    merged: merged,
    texts: texts,
    windows: windows,
    windowTexts: windowTexts,
    ordered: ordered,
    identity: identity,
  );
}

typedef XenophonScenario = ({
  List<WindowUnit> source,
  List<WindowUnit> target,
  Map<String, List<List<double>>> matrices,
});
typedef XenophonScored = ({
  ({Map<String, Float32List> vectors, int truncated, String digest}) cache,
  Map<String, Map<String, XenophonScenario>> cases,
});

XenophonScored scoreXenophon(XenophonPanel panel, File file) {
  final source = panel.source, target = panel.target, merged = panel.merged;
  final windows = panel.windows, windowTexts = panel.windowTexts;
  final ordered = panel.ordered, identity = panel.identity;
  final cache = readDiagnosticVectors(file, ordered, identity);
  // Independently check the per-record flags on replay; do not rely solely
  // on the encoder having rejected overlong local windows.
  if (cache.truncated > 0) {
    final records = file.readAsLinesSync().skip(1);
    for (final (i, line) in records.indexed) {
      final row = jsonDecode(line) as Map;
      if (row['truncated'] == true && windowTexts.contains(ordered[i])) {
        throw StateError('Cached local window exceeds model budget');
      }
    }
  }
  double dot(Float32List x, Float32List y) {
    if (x.length != y.length) throw ArgumentError('Dimension mismatch');
    var sum = 0.0;
    for (var i = 0; i < x.length; i++) {
      sum += x[i] * y[i];
    }
    return sum;
  }

  double full(String a, String b) => dot(cache.vectors[a]!, cache.vectors[b]!);
  final similarityCache = <(String, String), double>{};
  double local(String a, String b) => balancedWindowScore([
    for (final x in windows[a]!)
      [for (final y in windows[b]!) similarityCache.putIfAbsent((x, y), () => full(x, y))],
  ]);
  Map<String, XenophonScenario> scenario(List<WindowUnit> dst) {
    final fullMatrix = [
      for (final a in source) [for (final b in dst) full(a.text, b.text)],
    ];
    final localMatrix = [
      for (final a in source) [for (final b in dst) local(a.text, b.text)],
    ];
    final cases = <String, (List<int>, List<int>)>{
      'intact': (
        [for (var i = 0; i < source.length; i++) i],
        [for (var j = 0; j < dst.length; j++) j],
      ),
      'targetOmissions': (
        [for (var i = 0; i < source.length; i++) i],
        [
          for (var j = 0; j < dst.length; j++)
            if (j % 5 != 0) j,
        ],
      ),
      'sourceOmissions': (
        [
          for (var i = 0; i < source.length; i++)
            if (i % 5 != 0) i,
        ],
        [for (var j = 0; j < dst.length; j++) j],
      ),
    };
    return {
      for (final entry in cases.entries)
        entry.key: (
          source: [for (final i in entry.value.$1) source[i]],
          target: [for (final j in entry.value.$2) dst[j]],
          matrices: {
            for (final (name, matrix) in [('full', fullMatrix), ('local', localMatrix)])
              name: [
                for (final i in entry.value.$1) [for (final j in entry.value.$2) matrix[i][j]],
              ],
          },
        ),
    };
  }

  return (
    cache: cache,
    cases: {'equalBoundaries': scenario(target), 'unequalBoundaries': scenario(merged)},
  );
}
