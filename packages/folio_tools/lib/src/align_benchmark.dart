/// Word-alignment benchmarking and evaluation metrics (Precision, Recall, F1,
/// and Alignment Error Rate / AER) per language pair.
library;

import 'package:folio_core/folio_core.dart';

import 'translation.dart';

/// One gold-aligned sentence pair (1-based `source-target` indices, optional `?`
/// for possible rather than sure links, as in Ugarit / Och & Ney AER).
class GoldSentence {
  const GoldSentence({
    required this.ref,
    required this.source,
    required this.target,
    required this.sure,
    this.possible = const {},
  });

  final String ref;
  final String source;
  final String target;

  /// Sure 0-based `(sourceWord, targetWord)` pairs.
  final Set<(int, int)> sure;

  /// Additional possible (fuzzy) 0-based `(sourceWord, targetWord)` pairs.
  final Set<(int, int)> possible;

  Set<(int, int)> get allPossible => {...sure, ...possible};
}

/// Standard Och & Ney (2003) word-alignment evaluation metrics.
class AlignmentScore {
  const AlignmentScore({
    required this.pair,
    required this.aligner,
    required this.sentences,
    required this.predicted,
    required this.sureTotal,
    required this.sureHit,
    required this.possibleHit,
    required this.milliseconds,
  });

  final String pair;
  final String aligner;
  final int sentences;
  final int predicted;
  final int sureTotal;
  final int sureHit;
  final int possibleHit;
  final int milliseconds;

  double get precision => predicted == 0 ? 0 : possibleHit / predicted;
  double get recall => sureTotal == 0 ? 0 : sureHit / sureTotal;
  double get f1 => precision + recall == 0 ? 0 : 2 * precision * recall / (precision + recall);

  /// Alignment Error Rate (lower is better): `1 - (|A ∩ S| + |A ∩ P|) / (|A| + |S|)`.
  double get aer =>
      predicted + sureTotal == 0 ? 0 : 1 - (sureHit + possibleHit) / (predicted + sureTotal);

  String toMarkdownRow() =>
      '| $pair | $aligner | $sentences | $predicted | '
      '${(precision * 100).toStringAsFixed(1)}% | '
      '${(recall * 100).toStringAsFixed(1)}% | '
      '${(f1 * 100).toStringAsFixed(1)}% | '
      '${(aer * 100).toStringAsFixed(1)}% | ${milliseconds}ms |';
}

/// Evaluates predicted `(sourceIndex, targetIndex)` links per sentence against
/// [gold] sentences using standard Precision, Recall, F1, and AER.
AlignmentScore evaluateAlignment({
  required String pair,
  required String aligner,
  required List<GoldSentence> gold,
  required List<Set<(int, int)>> predicted,
  int milliseconds = 0,
}) {
  if (gold.length != predicted.length) {
    throw ArgumentError('gold (${gold.length}) and predicted (${predicted.length}) lengths differ');
  }
  var totalPred = 0, totalSure = 0, hitSure = 0, hitPossible = 0;
  for (var i = 0; i < gold.length; i++) {
    final g = gold[i], p = predicted[i];
    final allP = g.allPossible;
    totalPred += p.length;
    totalSure += g.sure.length;
    for (final link in p) {
      if (g.sure.contains(link)) hitSure++;
      if (allP.contains(link)) hitPossible++;
    }
  }
  return AlignmentScore(
    pair: pair,
    aligner: aligner,
    sentences: gold.length,
    predicted: totalPred,
    sureTotal: totalSure,
    sureHit: hitSure,
    possibleHit: hitPossible,
    milliseconds: milliseconds,
  );
}

/// Evaluates [TranslationLinks] (built-in statistical aligner) on a set of
/// gold-aligned sentences for `(sourceLang, targetLang)`.
AlignmentScore benchmarkStatisticalAligner({
  required String pair,
  required String sourceLang,
  required String targetLang,
  required List<GoldSentence> gold,
  String alignerName = 'statistical',
}) {
  Pack build(String id, String lang, List<String> lines) {
    final b = PackBuilder(
      PackInfo(
        id: id,
        title: id,
        language: lang,
        licence: Licence.parse('CC0-1.0'),
        attribution: 'benchmark',
        source: 'benchmark',
      ),
    );
    for (var i = 0; i < lines.length; i++) {
      b.passage(gold[i].ref);
      final words = lines[i].split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
      for (var j = 0; j < words.length; j++) {
        b.token(words[j], after: j + 1 == words.length ? '' : ' ');
      }
    }
    return Pack.open(b.build());
  }

  final src = build('src', sourceLang, [for (final g in gold) g.source]);
  final tgt = build('tgt', targetLang, [for (final g in gold) g.target]);
  final watch = Stopwatch()..start();
  final aligner = TranslationLinks(src, tgt)..learn().forEach((_) {});
  aligner.finish();
  watch.stop();
  final linkedPack = Pack.open(aligner.pack);

  final predicted = <Set<(int, int)>>[];
  for (var p = 0; p < gold.length; p++) {
    final sStart = src.start(p), tStart = linkedPack.start(p);
    predicted.add({
      for (final l in linksOf(src, p, linkedPack)) (l.source - sStart, l.word - tStart),
    });
  }
  return evaluateAlignment(
    pair: pair,
    aligner: alignerName,
    gold: gold,
    predicted: predicted,
    milliseconds: watch.elapsedMilliseconds,
  );
}
