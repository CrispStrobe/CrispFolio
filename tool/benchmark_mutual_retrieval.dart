/// Local Arabic/German/English PUD and Latin/English Balex retrieval diagnostic.
/// The shared row IDs provide translation references, never word links.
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
import 'semantic_vector_cache.dart';

const pudBytes = 85292;
const pudSha = '661d6c5f6bd9a90b3ec66f97ef808affadef39f96ea6d8e3e4d0c1ec3da3b0fb';
const validationBytes = 75460;
const validationSha = '2d7ee5469ca2bdcfcfc3b73b199b448659fde09b1eb26525aadee36727cf2922';
const balexBytes = 190373;
const balexSha = 'c04d34a479723ce8aac67b768a4e8b7fb8ce9f27a0daf2d8f04a62fa92869f06';

void main(List<String> args) {
  if (args.length < 3 ||
      args.length > 4 ||
      !const ['pud', 'balex', 'pud-validation'].contains(args[0]) ||
      (args.length == 4 && args[3] != '--vectors' && !args[3].startsWith('--encode-out='))) {
    stderr.writeln(
      'Usage: benchmark_mutual_retrieval.dart <pud|balex|pud-validation> <verified local JSON> <E5-small GGUF|local vector cache> [--encode-out=path|--vectors]',
    );
    exitCode = 64;
    return;
  }
  final validation = args[0] == 'pud-validation';
  final pud = args[0] != 'balex';
  final inputBytes = validation
      ? validationBytes
      : pud
      ? pudBytes
      : balexBytes;
  final inputSha = validation
      ? validationSha
      : pud
      ? pudSha
      : balexSha;
  final languages = pud ? ['ar', 'de', 'en'] : ['la', 'en'];
  final input =
      jsonDecode(utf8.decode(xlwa.checked(args[1], inputBytes, inputSha))) as Map<String, dynamic>;
  List<Map<String, dynamic>> split(String name, int count) {
    final raw = (input[name] as List).cast<Map<String, dynamic>>();
    if (!pud) {
      final rows = parseAlignmentGoldJson(jsonEncode(raw));
      if (rows.length != (name == 'development' ? 174 : 146) ||
          rows.any((r) => r.allPossible.isNotEmpty)) {
        throw ArgumentError('Unexpected Balex editorial census');
      }
      return [
        for (final r in xlwa.sample(rows, count))
          {
            'ref': r.ref,
            'texts': {'la': r.source, 'en': r.target},
          },
      ];
    }
    if (raw.length != count ||
        raw.any(
          (r) =>
              r['ref'] is! String ||
              (r['texts'] as Map).length != languages.length ||
              languages.any(
                (l) =>
                    r['texts'][l] is! String || canonicalSentence(r['texts'][l] as String).isEmpty,
              ),
        )) {
      throw ArgumentError('Invalid sample');
    }
    final ids = raw.map((r) => (r['ref'] as String).substring(0, 6)).toSet();
    if (ids.length != count) throw ArgumentError('Repeated document group');
    return raw;
  }

  final dev = split('development', 60), test = split('test', validation ? 100 : 120);
  String group(Map<String, dynamic> r) =>
      pud ? (r['ref'] as String).substring(0, 6) : (r['ref'] as String).split('.').first;
  final devGroups = dev.map(group).toSet();
  if (test.any((r) => devGroups.contains(group(r)))) {
    throw ArgumentError('Cross-split documents or chapters');
  }
  if (validation) {
    final priorDocs = (input['pilotTestRefs'] as List)
        .cast<String>()
        .map((r) => r.substring(0, 6))
        .toSet();
    if (priorDocs.length != 120 || test.any((r) => priorDocs.contains(group(r)))) {
      throw ArgumentError('Validation reuses pilot documents');
    }
  }
  List<GoldSentence> pair(List<Map<String, dynamic>> rows, String a, String b) => [
    for (final r in rows)
      GoldSentence(
        ref: r['ref'] as String,
        source: r['texts'][a] as String,
        target: r['texts'][b] as String,
        sure: const {},
      ),
  ];
  for (var i = 0; i < languages.length; i++) {
    for (var j = i + 1; j < languages.length; j++) {
      verifyDisjointAlignmentSplits(
        pair(dev, languages[i], languages[j]),
        pair(test, languages[i], languages[j]),
      );
    }
  }

  const encoder = BenchmarkEncoder.e5Small;
  final prompt = meaningModels.firstWhere((m) => m.id == 'meaning').prompt;
  final strings = {
    for (final row in [...dev, ...test])
      for (final lang in languages) canonicalSentence(row['texts'][lang] as String),
  }.toList();
  final identity = vectorIdentity(
    strings,
    inputSha: inputSha,
    modelSha: encoder.sha,
    prompt: prompt,
  );
  final cached = args.length == 4 && args[3] == '--vectors';
  final encodePath = args.length == 4 && args[3].startsWith('--encode-out=')
      ? args[3].substring('--encode-out='.length)
      : null;
  late final Map<String, Float32List> vectors;
  var truncated = 0;
  String? vectorDigest;
  if (cached) {
    final read = readDiagnosticVectors(File(args[2]), strings, identity);
    vectors = read.vectors;
    truncated = read.truncated;
    vectorDigest = read.digest;
  } else {
    final model = MeaningModel(GgufFile(xlwa.checked(args[2], encoder.bytes, encoder.sha)));
    var count = 0;
    ({Float32List vector, bool truncated}) encode(String text) {
      final isTruncated = model.encode('$prompt$text', longest: 257).length > 256;
      final vector = model.vector('$prompt$text');
      count++;
      if (count % 12 == 0 || count == strings.length) {
        stderr.writeln('${args[0]} vectors $count/${strings.length}');
      }
      return (vector: vector, truncated: isTruncated);
    }

    if (encodePath != null) {
      writeDiagnosticVectors(File(encodePath), strings, identity, encode);
      return;
    }
    vectors = {};
    for (final text in strings) {
      final result = encode(text);
      if (result.truncated) truncated++;
      vectors[text] = result.vector;
    }
  }
  double similarity(String a, String b) {
    final x = vectors[a]!, y = vectors[b]!;
    if (x.length != y.length) throw ArgumentError('Dimension mismatch');
    var score = 0.0;
    for (var i = 0; i < x.length; i++) {
      score += x[i] * y[i];
    }
    return score;
  }

  Map<String, Object> experiment(String a, String b) {
    final d = pair(dev, a, b), t = pair(test, a, b);
    final cache = <(String, String), double>{};
    double score(String x, String y) => cache.putIfAbsent((x, y), () => similarity(x, y));

    final dr = {for (final m in SemanticScoreMode.values) m: mutualRetrieval(d, score, mode: m)};
    final tr = {for (final m in SemanticScoreMode.values) m: mutualRetrieval(t, score, mode: m)};
    // Remove every fifth unique candidate in the fixed sampled order, not
    // based on score or labels. Source queries remain present. Repeat the
    // omission on the opposite side for the reverse direction.
    Map<SemanticScoreMode, List<MutualObservation>> omitted(List<GoldSentence> rows, bool reverse) {
      final missing = {
        for (final (i, q) in retrievalQueries(rows, reverse: !reverse).indexed)
          if (i % 5 == 0) q.text,
      };
      return {
        for (final mode in SemanticScoreMode.values)
          mode: (() {
            final result = mutualRetrieval(
              rows,
              score,
              mode: mode,
              omitSource: reverse ? missing : const {},
              omitTarget: reverse ? const {} : missing,
            );
            return reverse ? result.reverse : result.forward;
          })(),
      };
    }

    Map<String, Object?> direction(bool reverse) {
      final dv = {for (final m in dr.keys) m: reverse ? dr[m]!.reverse : dr[m]!.forward};
      final tv = {for (final m in tr.keys) m: reverse ? tr[m]!.reverse : tr[m]!.forward};
      final gate = chooseMutualGate(dv);
      final ratio = lengthRatio(d, reverse: reverse);
      final od = omitted(d, reverse), ot = omitted(t, reverse);
      final openGate = chooseMutualGate(od);
      final riskGate = validation ? chooseOmissionRiskGate(od) : null;
      Map<String, Object?>? selected(
        MutualGate? g,
        Map<SemanticScoreMode, List<MutualObservation>> devRows,
        Map<SemanticScoreMode, List<MutualObservation>> testRows,
      ) => g == null
          ? null
          : {
              'mode': g.mode.name,
              'reciprocal': g.reciprocal,
              'margin': g.margin,
              'development': gateMetrics(devRows, g),
              'test': gateMetrics(testRows, g),
            };
      return {
        'direction': reverse ? '$b-$a' : '$a-$b',
        'testLengthOnly': retrievalMetrics(
          rankReferences(
            retrievalQueries(t, reverse: reverse),
            (x, y) => lengthSimilarity(x, y, ratio),
          ),
        ),
        'developmentModes': {
          for (final m in dv.keys)
            m.name: [
              for (final mutual in [false, true])
                for (final margin in mutualMargins)
                  {
                    'reciprocal': mutual,
                    'margin': margin,
                    ...mutualMetrics(dv[m]!, margin: margin, requireMutual: mutual),
                  },
            ],
        },
        'testModes': {
          for (final m in tv.keys)
            m.name: {
              'all': mutualMetrics(tv[m]!),
              'mutual': mutualMetrics(tv[m]!, margin: 0, requireMutual: true),
            },
        },
        'devSelectedGate': selected(gate, dv, tv),
        'omittedCandidateDiagnostic': {
          'rule': 'every fifth unique destination removed; same queries retained',
          'testModes': {
            for (final m in ot.keys)
              m.name: {
                'all': mutualMetrics(ot[m]!),
                'mutual': mutualMetrics(ot[m]!, margin: 0, requireMutual: true),
              },
          },
          'closedSetGateOnOmissions': gate == null ? null : gateMetrics(ot, gate),
          'developmentModes': {
            for (final m in od.keys)
              m.name: [
                for (final mutual in [false, true])
                  for (final margin in mutualMargins)
                    {
                      'reciprocal': mutual,
                      'margin': margin,
                      ...mutualMetrics(od[m]!, margin: margin, requireMutual: mutual),
                    },
              ],
          },
          'devSelectedGate': selected(openGate, od, ot),
          if (validation) 'riskSelectedGate': selected(riskGate, od, ot),
          if (validation)
            'riskGateOnIntactPool': riskGate == null ? null : gateMetrics(tv, riskGate),
        },
      };
    }

    return {
      'pair': '$a-$b',
      'results': [direction(false), direction(true)],
    };
  }

  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'source': pud
          ? 'Parallel Universal Dependencies (CoNLL 2017), modern news and Wikipedia, translation segment IDs'
          : 'LDLT Bellum Alexandrinum, Latin and English editorial segment references',
      'licence': pud ? 'CC-BY-SA-3.0' : 'CC-BY-SA-4.0',
      if (!pud) 'repository': input['repository'],
      if (!pud) 'sourceRevision': input['revision'],
      'split': pud
          ? 'one sampled segment per document'
          : 'even samples within paragraphs 1–39 vs 40–78; whole paragraphs held out',
      'inputBytes': inputBytes,
      'inputSha256': inputSha,
      'inputs': input['inputs'],
      if (validation)
        'validationProtocol':
            'Exclude all pilot and development documents; 50 news + 50 Wikipedia; 20% omitted; risk objective frozen before validation scores',
      if (validation)
        'riskSelection':
            'Development only: at least 30 accepted, precision >= 90%, missing-target acceptance <= 5%; maximize correct, then precision, then reciprocal; no fallback or reader default',
      'developmentRows': dev.length,
      'testRows': test.length,
      'model': encoder.repository,
      'revision': encoder.revision,
      'modelBytes': encoder.bytes,
      'modelSha256': encoder.sha,
      'modelLicence': encoder.licence,
      'prompt': prompt,
      'uniqueTextsEncoded': strings.length,
      'localVectorCacheSha256': ?vectorDigest,
      'textsTruncatedAt256': truncated,
      'selection':
          'CSLS k=10 and reciprocal top-one; development-only 90% precision and 30-accepted minimum; highest coverage, then precision, stable ties; no reader default',
      'results': [
        for (var i = 0; i < languages.length; i++)
          for (var j = i + 1; j < languages.length; j++) experiment(languages[i], languages[j]),
      ],
    }),
  );
}
