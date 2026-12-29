/// Offline cross-encoder agreement; never store the underlying text or links.
library;

import 'package:folio_tools/folio_tools.dart' hide Sentence;
import 'alignment_model_eval.dart';
import 'benchmark_xlwa.dart' as xlwa;

typedef OperatingPoint = ({WordMatching method, double threshold});
typedef Links = List<Set<(int, int)>>;

/// Match the individual model selection rule used by alignment_model_eval.
/// Select exclusively on development labels, with minimum support.
OperatingPoint? chooseModelPoint(String pair, List<GoldSentence> gold, MethodScores scored) {
  final candidates =
      [
        for (final method in methods)
          if (chooseAlignmentThreshold(
                alignmentThresholdSweep(
                  pair: pair,
                  gold: gold,
                  scored: scored[method]!,
                  thresholds: xlwa.thresholds,
                ),
                minPredictions: 30,
              )
              case final choice?)
            (method: method, choice: choice),
      ]..sort((a, b) {
        final aer = a.choice.score.aer.compareTo(b.choice.score.aer);
        if (aer != 0) return aer;
        final precision = b.choice.score.precision.compareTo(a.choice.score.precision);
        return precision == 0 ? a.method.index.compareTo(b.method.index) : precision;
      });
  final selected = candidates.firstOrNull;
  return selected == null ? null : (method: selected.method, threshold: selected.choice.threshold);
}

/// Reject stale or misordered coordinates before combining model links.
Links checkedLinks(List<GoldSentence> gold, MethodScores scored, OperatingPoint point) {
  final rows = scored[point.method];
  if (rows == null || rows.length != gold.length) throw ArgumentError('Incomplete scores');
  return [
    for (final (i, row) in rows.indexed)
      if (row.matches(gold[i]))
        row.linksAt(point.threshold)
      else
        throw ArgumentError('Mismatched coordinates'),
  ];
}

Links agree(Links a, Links b, {bool union = false}) {
  if (a.length != b.length) throw ArgumentError('Mismatched rows');
  return [
    for (final (i, row) in a.indexed)
      if (union) row.union(b[i]) else row.intersection(b[i]),
  ];
}

/// Two predeclared candidate families: independent dev-minimum-AER rules,
/// and fixed mutual-best cosine (inter/.7) for both models. Report both;
/// recommend a precision operating point only on development support.
Map<String, Object?> evaluateAgreement({
  required String pair,
  required List<GoldSentence> dev,
  required List<GoldSentence> test,
  required MethodScores firstDev,
  required MethodScores secondDev,
  required MethodScores firstTest,
  required MethodScores secondTest,
}) {
  verifyDisjointAlignmentSplits(dev, test);
  const fixed = (method: WordMatching.inter, threshold: .7);
  final firstPoint = chooseModelPoint(pair, dev, firstDev);
  final secondPoint = chooseModelPoint(pair, dev, secondDev);
  final options = [
    (id: 'mutual-best', first: fixed, second: fixed),
    if (firstPoint != null && secondPoint != null)
      (id: 'individual-dev-min-aer', first: firstPoint, second: secondPoint),
  ];

  Map<String, Object> point(OperatingPoint p) => {
    'method': p.method.name,
    'threshold': p.threshold,
  };

  Map<String, AlignmentScore> measures(List<GoldSentence> g, Links a, Links b) {
    AlignmentScore count(String name, Links links) =>
        evaluateAlignment(pair: pair, aligner: name, gold: g, predicted: links);
    return {
      'first': count('first', a),
      'second': count('second', b),
      'intersection': count('intersection', agree(a, b)),
      'union': count('union', agree(a, b, union: true)),
    };
  }

  Map<String, Object> results(Map<String, AlignmentScore> values) => {
    for (final entry in values.entries) entry.key: entry.value.toJson(),
  };

  final development = [
    for (final opt in options)
      measures(
        dev,
        checkedLinks(dev, firstDev, opt.first),
        checkedLinks(dev, secondDev, opt.second),
      ),
  ];
  final qualified =
      [
        for (final (i, scores) in development.indexed)
          if (scores['intersection']!.predicted >= 30 && scores['intersection']!.precision >= .8) i,
      ]..sort((a, b) {
        final recall = development[b]['intersection']!.recall.compareTo(
          development[a]['intersection']!.recall,
        );
        return recall == 0 ? a.compareTo(b) : recall;
      });
  // Selection is final before consulting held-out scores. No production change
  // is warranted by this development-only rule, even if a candidate qualifies.
  final selected = qualified.firstOrNull;
  return {
    'devPrecision80Intersection': selected == null ? null : options[selected].id,
    'minDevelopmentPredictions': 30,
    'developmentPrecisionTarget': .8,
    'options': [
      for (final (i, opt) in options.indexed)
        {
          'id': opt.id,
          'first': point(opt.first),
          'second': point(opt.second),
          'development': results(development[i]),
          'test': results(
            measures(
              test,
              checkedLinks(test, firstTest, opt.first),
              checkedLinks(test, secondTest, opt.second),
            ),
          ),
        },
    ],
  };
}
