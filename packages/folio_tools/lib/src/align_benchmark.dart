/// Word-alignment benchmarking and evaluation metrics (Precision, Recall, F1,
/// and Alignment Error Rate / AER) per language pair.
library;

import 'package:folio_core/folio_core.dart';

import 'translation.dart';

/// One gold-aligned sentence pair with zero-based whitespace-token coordinates.
/// Possible links are additional to the sure links (Ugarit / Och & Ney AER).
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

  GoldSentence reversed() => GoldSentence(
    ref: ref,
    source: target,
    target: source,
    sure: {for (final (s, t) in sure) (t, s)},
    possible: {for (final (s, t) in possible) (t, s)},
  );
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
    required this.sentencesWithPredictions,
  });

  final String pair;
  final String aligner;
  final int sentences;
  final int predicted;
  final int sureTotal;
  final int sureHit;
  final int possibleHit;
  final int milliseconds;
  final int sentencesWithPredictions;
  int get falseLinks => predicted - possibleHit;
  int get missedSure => sureTotal - sureHit;

  /// Aggregate only; never includes source text or individual annotations.
  Map<String, Object> toJson() => {
    'pair': pair,
    'aligner': aligner,
    'sentences': sentences,
    'sentencesWithPredictions': sentencesWithPredictions,
    'predicted': predicted,
    'sureTotal': sureTotal,
    'sureHit': sureHit,
    'possibleHit': possibleHit,
    'falseLinks': falseLinks,
    'missedSure': missedSure,
    'precision': precision,
    'recall': recall,
    'f1': f1,
    'aer': aer,
  };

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
  var covered = 0;
  final refs = <String>{};
  for (var i = 0; i < gold.length; i++) {
    final g = gold[i], p = predicted[i];
    if (g.ref.isEmpty || !refs.add(g.ref)) {
      throw ArgumentError('Empty or repeated gold reference at row ${i + 1}');
    }
    final allP = g.allPossible;
    final sourceCount = alignmentTokens(g.source).length;
    final targetCount = alignmentTokens(g.target).length;
    if (sourceCount == 0 || targetCount == 0) {
      throw ArgumentError('Empty sentence at row ${i + 1}');
    }
    for (final (s, t) in allP.followedBy(p)) {
      if (s < 0 || s >= sourceCount || t < 0 || t >= targetCount) {
        throw ArgumentError('Link out of bounds at row ${i + 1}');
      }
    }
    if (p.isNotEmpty) covered++;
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
    sentencesWithPredictions: covered,
  );
}

/// The exact tokenisation used by the gold coordinate system. Punctuation
/// tokens are not deleted or renumbered.
List<String> alignmentTokens(String line) =>
    line.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

/// One result for all proposals and one for the subset marked sure.
typedef StatisticalAlignmentReport = ({
  AlignmentScore all,
  AlignmentScore sure,
  List<Set<(int, int)>> allLinks,
  List<Set<(int, int)>> sureLinks,
});

/// Compare label-free independent directions in a single coordinate system.
/// Intersection is conservative; union favours recall. Do not equate either
/// with a calibrated probability or verified editorial correspondence.
List<Set<(int, int)>> combineAlignmentDirections(
  List<Set<(int, int)>> forward,
  List<Set<(int, int)>> reverse, {
  bool intersection = true,
}) {
  if (forward.length != reverse.length) throw ArgumentError('Direction lengths differ');
  return [
    for (var i = 0; i < forward.length; i++)
      if (intersection)
        forward[i].intersection({for (final (s, t) in reverse[i]) (t, s)})
      else
        forward[i].union({for (final (s, t) in reverse[i]) (t, s)}),
  ];
}

/// A simple label-free baseline: for each lexical source token choose the
/// target lexical token with the closest proportional word centre. Punctuation
/// is skipped, but indices remain those of the original strings.
AlignmentScore benchmarkPositionAligner({required String pair, required List<GoldSentence> gold}) {
  final lexical = RegExp(r'[\p{L}\p{N}]', unicode: true);
  List<int> words(String line) => [
    for (final (i, token) in alignmentTokens(line).indexed)
      if (lexical.hasMatch(token)) i,
  ];
  final predicted = <Set<(int, int)>>[];
  for (final g in gold) {
    final s = words(g.source), t = words(g.target);
    predicted.add({
      if (t.isNotEmpty)
        for (var i = 0; i < s.length; i++) (s[i], t[((i + 0.5) * t.length / s.length).floor()]),
    });
  }
  return evaluateAlignment(pair: pair, aligner: 'position', gold: gold, predicted: predicted);
}

/// Evaluates the built-in statistical aligner on supplied paired sentences.
/// Labels are used only for scoring, never fed to the learner. The learner
/// sees all paired texts, so this is transductive word alignment, not a held-out
/// sentence-alignment or generalisation benchmark.
StatisticalAlignmentReport benchmarkStatisticalAlignment({
  required String pair,
  required String sourceLang,
  required String targetLang,
  required List<GoldSentence> gold,
  String alignerName = 'statistical',
  String licence = 'CC0-1.0',
  String attribution = 'synthetic benchmark',
  String source = 'benchmark',
}) {
  // Validate coordinates before building any packs or training.
  evaluateAlignment(
    pair: pair,
    aligner: 'validation',
    gold: gold,
    predicted: [for (final _ in gold) const {}],
  );
  Pack build(String id, String lang, List<String> lines) {
    final b = PackBuilder(
      PackInfo(
        id: id,
        title: id,
        language: lang,
        licence: Licence.parse(licence),
        attribution: attribution,
        source: source,
      ),
    );
    for (var i = 0; i < lines.length; i++) {
      b.passage(gold[i].ref);
      final words = alignmentTokens(lines[i]);
      for (var j = 0; j < words.length; j++) {
        b.token(words[j], after: j + 1 == words.length ? '' : ' ');
      }
    }
    return Pack.open(b.build());
  }

  final src = build('src', sourceLang, [for (final g in gold) g.source]);
  final tgt = build('tgt', targetLang, [for (final g in gold) g.target]);
  final watch = Stopwatch()..start();
  final aligner = TranslationLinks(src, tgt);
  if (aligner.matcher != null) {
    throw StateError('Gold passage boundaries must not be rematched');
  }
  aligner.learn().forEach((_) {});
  aligner.finish();
  watch.stop();
  final linkedPack = Pack.open(aligner.pack);

  // Never score silently changed token or passage offsets.
  void verifyPack(Pack pack, List<String> lines) {
    if (pack.passageCount != gold.length) throw StateError('Passage count changed');
    for (var p = 0; p < gold.length; p++) {
      final tokens = alignmentTokens(lines[p]);
      if (pack.refs[p] != gold[p].ref || pack.end(p) - pack.start(p) != tokens.length) {
        throw StateError('Passage coordinates changed at row ${p + 1}');
      }
      for (var i = 0; i < tokens.length; i++) {
        if (pack.layer('text')!.value(pack.start(p) + i) != tokens[i]) {
          throw StateError('Token coordinates changed at row ${p + 1}');
        }
      }
    }
  }

  verifyPack(src, [for (final g in gold) g.source]);
  verifyPack(linkedPack, [for (final g in gold) g.target]);
  final predicted = <Set<(int, int)>>[], sure = <Set<(int, int)>>[];
  for (var p = 0; p < gold.length; p++) {
    final sStart = src.start(p), tStart = linkedPack.start(p);
    final links = linksOf(src, p, linkedPack);
    predicted.add({for (final l in links) (l.source - sStart, l.word - tStart)});
    sure.add({
      for (final l in links)
        if (l.sure) (l.source - sStart, l.word - tStart),
    });
  }
  AlignmentScore score(String name, List<Set<(int, int)>> links) => evaluateAlignment(
    pair: pair,
    aligner: name,
    gold: gold,
    predicted: links,
    milliseconds: watch.elapsedMilliseconds,
  );
  return (
    all: score(alignerName, predicted),
    sure: score('$alignerName-sure', sure),
    allLinks: List.unmodifiable(predicted.map(Set<(int, int)>.unmodifiable)),
    sureLinks: List.unmodifiable(sure.map(Set<(int, int)>.unmodifiable)),
  );
}

/// Compatibility wrapper for the existing synthetic benchmark.
AlignmentScore benchmarkStatisticalAligner({
  required String pair,
  required String sourceLang,
  required String targetLang,
  required List<GoldSentence> gold,
  String alignerName = 'statistical',
}) => benchmarkStatisticalAlignment(
  pair: pair,
  sourceLang: sourceLang,
  targetLang: targetLang,
  gold: gold,
  alignerName: alignerName,
).all;
