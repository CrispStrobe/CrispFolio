/// Offline reader TextMatcher benchmark using known LDLT editorial regions.
/// Repack into different paragraph groupings, with or without artificial gaps.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart' hide Span;
import 'package:folio_tools/folio_tools.dart' hide Sentence;
import 'package:folio_translate/folio_translate.dart';
import 'alignment_model_eval.dart';
import 'benchmark_xlwa.dart' as xlwa;
import 'semantic_span_eval.dart';
import 'semantic_vector_cache.dart';
import '../packages/folio_tools/tool/align_passages.dart' show readEdition;

typedef Side = ({Pack pack, Map<int, Interval> references});

Side makeSide(List<GoldSentence> rows, bool reverse, bool gaps) {
  final lang = reverse ? 'en' : 'la';
  final info = PackInfo(
    id: 'stress-$lang',
    title: 'Local editorial stress test',
    language: lang,
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution: 'LDLT Bellum Alexandrinum',
    source: 'local',
  );
  final builder = PackBuilder(info);
  final refs = <int, Interval>{};
  var included = 0;
  for (final (i, row) in rows.indexed) {
    if (gaps && i % 11 == (reverse ? 7 : 3)) continue;
    final p = readEdition('segment.txt', lang, utf8.encode(reverse ? row.target : row.source));
    final from = builder.tokenCount;
    if (included++ % (reverse ? 4 : 3) == 0) {
      builder.passage('page-${builder.passageCount + 1}');
    }
    final text = p.layer('text')!, after = p.layer('after')!;
    for (var t = 0; t < p.tokenCount; t++) {
      builder.token(
        text.value(t),
        after: t == p.tokenCount - 1 ? '${after.value(t).trimRight()} ' : after.value(t),
      );
    }
    refs[i] = (from: from, to: builder.tokenCount);
  }
  return (pack: Pack.open(builder.build()), references: refs);
}

/// Reuse identical raw embeddings across regroupings, never centered vectors
/// (centering must be recomputed for the actual text in each run).
class CachedEncoder implements Encoder {
  CachedEncoder(this.model);
  final MeaningModel model;
  final cache = <String, Float32List>{};
  int truncated = 0;

  @override
  Stream<Float32List> encode(List<String> texts) async* {
    for (final text in texts) {
      if (!cache.containsKey(text)) {
        if (model.encode(text, longest: 257).length > 256) truncated++;
        cache[text] = model.vector(text);
        if (cache.length % 16 == 0) stderr.writeln('encoded ${cache.length}');
      }
      yield cache[text]!;
    }
  }
}

/// Replays raw embedding vectors in reader order; centering is performed by
/// the production alignmentSemantics function for each reconstructed side.
class RecordedEncoder implements Encoder {
  RecordedEncoder(this.vectors);
  final Map<String, Float32List> vectors;

  @override
  Stream<Float32List> encode(List<String> texts) async* {
    for (final t in texts) {
      final v = vectors[t];
      if (v == null) throw StateError('Missing recorded vector');
      yield v;
    }
  }
}

Future<void> main(List<String> args) async {
  if (args.length < 4 ||
      args.length > 5 ||
      (args.length == 5 &&
          (args[1] == '-' ||
              (!['--vectors', '--global-vectors'].contains(args[4]) &&
                  !args[4].startsWith('--encode-out=')))) ||
      !['development', 'test'].contains(args[2]) ||
      !['intact', 'gaps'].contains(args[3])) {
    stderr.writeln(
      'Usage: benchmark_balex_spans.dart <verified local references JSON> <E5 GGUF or - for statistics only> <development|test> <intact|gaps> [--encode-out=path|--vectors|--global-vectors]',
    );
    exitCode = 64;
    return;
  }
  const inputSha = 'c04d34a479723ce8aac67b768a4e8b7fb8ce9f27a0daf2d8f04a62fa92869f06';
  final data =
      jsonDecode(utf8.decode(xlwa.checked(args[0], 190373, inputSha))) as Map<String, dynamic>;
  final dev = parseAlignmentGoldJson(jsonEncode(data['development']));
  final test = parseAlignmentGoldJson(jsonEncode(data['test']));
  if (dev.length != 174 ||
      test.length != 146 ||
      [...dev, ...test].any((r) => r.allPossible.isNotEmpty)) {
    throw StateError('Unexpected segment census');
  }
  verifyDisjointAlignmentSplits(dev, test);
  const model = BenchmarkEncoder.e5Small;
  final global = args.length == 5 && args[4] == '--global-vectors';
  final cached = args.length == 5 && (args[4] == '--vectors' || global);
  final encodePath = args.length == 5 && args[4].startsWith('--encode-out=')
      ? args[4].substring('--encode-out='.length)
      : null;
  Encoder? encoder;
  int encoded = 0, truncated = 0;
  String? vectorDigest;
  CachedEncoder? direct;
  final config = meaningModels.firstWhere((m) => m.id == 'meaning');
  final results = <Map<String, Object>>[];
  final split = args[2], gaps = args[3] == 'gaps';
  final eligible = split == 'development' ? dev : test;
  // Bounded reproducible central window: no selection by content or result.
  // Run each case as a separate process on memory-constrained devices.
  const windowSize = 32;
  final offset = (eligible.length - windowSize) ~/ 2;
  final rows = eligible.sublist(offset, offset + windowSize);
  {
    final a = makeSide(rows, false, gaps), b = makeSide(rows, true, gaps);
    final reference = <Span>[
      for (final i in a.references.keys)
        if (b.references[i] case final t?)
          (from: a.references[i]!.from, to: a.references[i]!.to, start: t.from, end: t.to),
    ];
    final missingA = [
      for (final e in a.references.entries)
        if (!b.references.containsKey(e.key)) e.value,
    ];
    final missingB = [
      for (final e in b.references.entries)
        if (!a.references.containsKey(e.key)) e.value,
    ];
    Map<String, Object> metrics(Iterable<Span> r) => spanMetrics(
      reference,
      r.toList(),
      a.pack.tokenCount,
      b.pack.tokenCount,
      unmatchedSource: missingA,
      unmatchedTarget: missingB,
    );
    final plain = TextMatcher(a.pack, b.pack);
    if (args[1] != '-') {
      final texts = {
        for (final p in [...plain.sourcePieces, ...plain.translationPieces]) forModel(config, p),
      }.toList();
      final identity = vectorIdentity(
        texts,
        inputSha: inputSha,
        modelSha: model.sha,
        prompt: config.prompt,
      );
      if (encodePath != null) {
        final m = MeaningModel(GgufFile(xlwa.checked(args[1], model.bytes, model.sha)));
        var count = 0;
        writeDiagnosticVectors(File(encodePath), texts, identity, (text) {
          final isTruncated = m.encode(text, longest: 257).length > 256;
          final v = m.vector(text);
          count++;
          if (count % 8 == 0 || count == texts.length) {
            stderr.writeln('span vectors $count/${texts.length}');
          }
          return (vector: v, truncated: isTruncated);
        });
        return;
      }
      if (cached) {
        final read = readDiagnosticVectors(File(args[1]), texts, identity);
        encoder = RecordedEncoder(read.vectors);
        encoded = read.vectors.length;
        truncated = read.truncated;
        vectorDigest = read.digest;
      } else {
        direct = CachedEncoder(
          MeaningModel(GgufFile(xlwa.checked(args[1], model.bytes, model.sha))),
        );
        encoder = direct;
      }
    }
    plain.run().forEach((_) {});
    TextMatcher? semantic;
    if (encoder != null) {
      semantic = TextMatcher(a.pack, b.pack);
      semantic.similarity = await alignmentSemantics(encoder, config, semantic);
      semantic.run().forEach((_) {});
      if (direct != null) {
        encoded = direct.cache.length;
        truncated = direct.truncated;
      }
    }
    GlobalSemanticEvidence? evidence;
    int? legacyWholeComparisons;
    if (global && semantic != null) {
      final compare = semantic.similarity!;
      var calls = 0;
      semantic.similarity = (i, j) {
        calls++;
        return compare(i, j);
      };
      final legacy = semantic.semanticMatchesWithAlternatives(radius: null).toList();
      legacyWholeComparisons = calls;
      semantic.similarity = compare;
      evidence = semantic.globalSemanticEvidence();
      if (jsonEncode(metrics(legacy)) != jsonEncode(metrics(evidence.supported)) ||
          legacy.length != evidence.supported.length ||
          !legacy.toSet().containsAll(evidence.supported)) {
        throw StateError('Global evidence changed whole-bead regions');
      }
      final limited = semantic.globalSemanticEvidence(
        maxComparisons: evidence.requiredComparisons - 1,
      );
      if (!limited.budgetExceeded ||
          limited.comparisons != 0 ||
          limited.anchors.isNotEmpty ||
          limited.supported.isNotEmpty) {
        throw StateError('Budget did not abstain');
      }
    }
    results.add({
      'split': split,
      'scenario': gaps ? 'asymmetric-omissions' : 'intact-regrouped',
      'rows': rows.length,
      'eligibleRows': eligible.length,
      'windowOffset': offset,
      'sourceParagraphs': a.pack.passageCount,
      'targetParagraphs': b.pack.passageCount,
      'sourcePieces': plain.sourcePieces.length,
      'targetPieces': plain.translationPieces.length,
      'statistical': metrics(plain.sentences),
      'statisticalTrust': plain.trust.name,
      if (semantic != null) ...{
        'semantic': metrics(semantic.sentences),
        'semanticTrust': semantic.trust.name,
        'semanticSupported': metrics(semantic.semanticMatches),
        if (evidence != null) ...{
          'globalSupported': metrics(evidence.supported),
          'globalAnchors': metrics(evidence.anchors),
          'globalEvidenceComparisons': evidence.comparisons,
          'globalEvidenceRequiredComparisons': evidence.requiredComparisons,
          'legacyWholeOnlyComparisons': legacyWholeComparisons!,
          'budgetAbstentionVerified': true,
        },
      },
    });
    stderr.writeln('complete $split gaps=$gaps');
  }
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'repository': data['repository'],
      'revision': data['revision'],
      'licence': data['licence'],
      'inputSha256': inputSha,
      if (encoder != null) 'model': model.repository,
      if (encoder != null) 'modelSha256': model.sha,
      if (encoder != null) 'modelLicence': model.licence,
      if (encoder != null) 'modelRevision': model.revision,
      if (encoder != null) 'prompt': config.prompt,
      if (encoder != null) 'uniqueTextsEncoded': encoded,
      if (encoder != null) 'textsTruncatedAt256': truncated,
      'vectorCacheSha256': ?vectorDigest,
      'mode': encoder == null ? 'statistical-only' : 'statistical-and-semantic',
      'design':
          'Central contiguous 32-row window per chapter-disjoint split, separate process per scenario. Original text punctuation retained; arbitrary 3 vs 4 editorial-segment paragraph groups, reference IDs hidden. Omit row residues 3/7 modulo 11 on source/target respectively in gap scenario. Fixed existing TextMatcher; no parameter selection. Region area scores are not word-link gold.',
      if (global)
        'globalGate':
            'Same navigation beads, 20-letter minimum, .18 score and .08 margin; compare every opposite-side piece, rather than four neighbours outside each bead. No fitting. Global anchors retain complete supported beads, otherwise recover unique reciprocal one-to-one constituent pieces inside the bead, rejecting crossings.',
      'results': results,
    }),
  );
}
