/// Pooled E5 sentence retrieval on the same independent reference segments,
/// using the reader's symmetric query prompt and no ordinal position clues.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_tools/folio_tools.dart' hide Sentence;
import 'package:folio_translate/folio_translate.dart';
import 'alignment_model_eval.dart';
import 'benchmark_alpheios_alignment.dart' as alpheios;
import 'benchmark_ugarit.dart' as ugarit;
import 'benchmark_ugarit_models.dart' as ugarit_models;
import 'benchmark_xlwa.dart' as xlwa;
import 'semantic_retrieval_eval.dart';

void main(List<String> args) {
  final full = args.length == 5 && args.last == '--full-balex';
  if ((args.length != 4 && !full) ||
      !const ['ugarit', 'alpheios', 'balex'].contains(args[0]) ||
      (full && args[0] != 'balex')) {
    stderr.writeln(
      'Usage: benchmark_classical_retrieval.dart <ugarit|alpheios|balex> <source> <en|la|pt> <E5-small GGUF> [--full-balex]',
    );
    exitCode = 64;
    return;
  }
  late final List<GoldSentence> dev, test;
  List<GoldSentence>? pilotTest;
  late final String pair;
  late final Map<String, Object> input;
  if (args[0] == 'ugarit') {
    final suites = ugarit_models.loadVerifiedUgarit(directory: args[1]);
    final i = ugarit.files.indexWhere((f) => f.readerLang == args[2]);
    if (i < 0) throw ArgumentError.value(args[2]);
    final f = ugarit.files[i], gold = suites[i];
    final split = groupedAlignmentSplit(gold);
    dev = xlwa.sample([for (final at in split.development) gold[at]], 12);
    test = xlwa.sample([for (final at in split.test) gold[at]], 24);
    pair = 'grc-${f.readerLang}';
    input = {
      'repository': ugarit.repository,
      'revision': ugarit.revision,
      'licence': ugarit.licence,
      'bytes': f.bytes,
      'sha256': f.hash,
    };
  } else if (args[0] == 'balex') {
    if (args[2] != 'en') throw ArgumentError.value(args[2]);
    final decoded =
        jsonDecode(
              utf8.decode(
                xlwa.checked(
                  args[1],
                  190373,
                  'c04d34a479723ce8aac67b768a4e8b7fb8ce9f27a0daf2d8f04a62fa92869f06',
                ),
              ),
            )
            as Map<String, dynamic>;
    final d = parseAlignmentGoldJson(jsonEncode(decoded['development']));
    final t = parseAlignmentGoldJson(jsonEncode(decoded['test']));
    if (d.length != 174 || t.length != 146 || [...d, ...t].any((r) => r.allPossible.isNotEmpty)) {
      throw ArgumentError('Unexpected editorial reference census');
    }
    verifyDisjointAlignmentSplits(d, t);
    pilotTest = xlwa.sample(t, 48);
    dev = full ? d : xlwa.sample(d, 24);
    test = full ? t : pilotTest;
    pair = 'la-en';
    input = {
      'repository': decoded['repository'] as String,
      'revision': decoded['revision'] as String,
      'licence': decoded['licence'] as String,
      'convertedBytes': 190373,
      'convertedSha256': 'c04d34a479723ce8aac67b768a4e8b7fb8ce9f27a0daf2d8f04a62fa92869f06',
      'referenceType':
          'matching editorial segment addresses, not word gold or independently adjudicated sentence spans',
      'availableDevelopmentRows': d.length,
      'availableTestRows': t.length,
      'split': full
          ? 'chapters 1–39 vs 40–78, full eligible census, incomplete and inconsistent paragraphs held'
          : 'chapters 1–39 vs 40–78, even deterministic samples, incomplete and inconsistent paragraphs held',
    };
  } else {
    if (args[2] != 'en') throw ArgumentError.value(args[2]);
    final rows = alpheios.loadVerifiedAlpheios(args[1]);
    dev = rows.dev;
    test = rows.test;
    pair = 'la-en';
    input = {
      'source': alpheios.source,
      'licence': alpheios.licence,
      'bytes': alpheios.inputBytes,
      'sha256': alpheios.inputSha,
    };
  }
  verifyDisjointAlignmentSplits(dev, test);
  const encoder = BenchmarkEncoder.e5Small;
  final model = MeaningModel(GgufFile(xlwa.checked(args[3], encoder.bytes, encoder.sha)));
  // Same symmetric query prompt as MeaningSearchModel; unlike word matching,
  // use the pooled representation. No source/target position is considered.
  final prompt = meaningModels.firstWhere((m) => m.id == 'meaning').prompt;
  final vectors = <String, Float32List>{};
  var truncated = 0;
  final texts = {
    for (final row in [...dev, ...test]) ...[
      canonicalSentence(row.source),
      canonicalSentence(row.target),
    ],
  };
  for (final (i, text) in texts.indexed) {
    if (model.encode('$prompt$text', longest: 257).length > 256) truncated++;
    vectors[text] = model.vector('$prompt$text');
    if ((i + 1) % 8 == 0 || i + 1 == texts.length) {
      stderr.writeln('$pair vectors ${i + 1}/${texts.length}');
    }
  }
  double cosine(String a, String b) {
    final x = vectors[a]!, y = vectors[b]!;
    if (x.length != y.length) throw ArgumentError('Mismatched dimensions');
    var sum = 0.0;
    for (var i = 0; i < x.length; i++) {
      sum += x[i] * y[i];
    }
    return sum;
  }

  Map<String, Object?> direction(bool reverse) {
    final dq = retrievalQueries(dev, reverse: reverse),
        tq = retrievalQueries(test, reverse: reverse);
    final d = rankReferences(dq, cosine);
    final margin = chooseSemanticMargin(d);
    final t = rankReferences(tq, cosine);
    final ratio = lengthRatio(dev, reverse: reverse);
    // Stress the previously published pilot operating point on a larger pool,
    // including the query strings not selected for its 48-row sample.
    final previousMargin = reverse ? 0.0 : .005;
    final unseen = full
        ? nonPilotResults(tq, t, retrievalQueries(pilotTest!, reverse: reverse))
        : <RetrievalResult>[];
    return {
      'direction': reverse ? 'reverse' : 'forward',
      'developmentCandidates': {for (final q in dq) ...q.answers}.length,
      'testCandidates': {for (final q in tq) ...q.answers}.length,
      'development': retrievalMetrics(d),
      'developmentMarginSweep': [
        for (final m in semanticMargins) {'margin': m, ...retrievalMetrics(d, margin: m)},
      ],
      'devSelectedMargin90': margin,
      'test': retrievalMetrics(t),
      'testAtSelectedMargin': margin == null ? null : retrievalMetrics(t, margin: margin),
      if (full) ...{
        'publishedPilotMargin': previousMargin,
        'testAtPublishedPilotMargin': retrievalMetrics(t, margin: previousMargin),
        'nonPilotQueriesFullPool': retrievalMetrics(unseen),
        'nonPilotAtPublishedPilotMargin': retrievalMetrics(unseen, margin: previousMargin),
      },
      'testLengthOnly': retrievalMetrics(
        rankReferences(tq, (a, b) => lengthSimilarity(a, b, ratio)),
      ),
    };
  }

  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'pair': pair,
      if (full) 'scope': 'full-balex-census',
      'input': input,
      'model': encoder.repository,
      'revision': encoder.revision,
      'bytes': encoder.bytes,
      'sha256': encoder.sha,
      'licence': encoder.licence,
      'prompt': prompt,
      'developmentRows': dev.length,
      'testRows': test.length,
      'uniqueTextsEncoded': texts.length,
      'textsTruncatedAt256': truncated,
      'selection':
          'deduplicated candidate pool per split; both directions; no positions; 90% dev precision with eight minimum accepted; diagnostic only, not sentence span gold',
      'results': [direction(false), direction(true)],
    }),
  );
}
