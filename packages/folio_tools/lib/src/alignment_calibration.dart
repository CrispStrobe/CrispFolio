/// Offline evaluation of alignment score thresholds. Candidate scores are not
/// probabilities; a precision target on development labels has no guarantee
/// on another corpus, language, or model.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';

import 'align_benchmark.dart';

/// Parse the XL-WA zero-based TSV format. Exact duplicated pairs carry no
/// additional annotation information; count them separately for audit.
typedef TsvAlignmentGold = ({List<GoldSentence> rows, int duplicateLinks});

TsvAlignmentGold parseAlignmentGoldTsv(String text, {required String refPrefix}) {
  final rows = <GoldSentence>[];
  var duplicates = 0;
  final pattern = RegExp(r'^(0|[1-9][0-9]*)-(0|[1-9][0-9]*)$');
  for (final (i, line) in const LineSplitter().convert(text).indexed) {
    Never invalid(String why) => throw FormatException('Row ${i + 1}: $why');
    final fields = line.split('\t');
    if (fields.length != 3) invalid('Expected three TSV fields');
    final s = alignmentTokens(fields[0]).length, t = alignmentTokens(fields[1]).length;
    if (s == 0 || t == 0) invalid('Empty text');
    final links = <(int, int)>{};
    for (final link in alignmentTokens(fields[2])) {
      final match = pattern.firstMatch(link);
      if (match == null) invalid('Malformed link');
      final a = int.tryParse(match.group(1)!), b = int.tryParse(match.group(2)!);
      if (a == null || b == null || a >= s || b >= t) invalid('Link outside text');
      if (!links.add((a, b))) duplicates++;
    }
    rows.add(
      GoldSentence(
        ref: '$refPrefix:${i + 1}',
        source: fields[0],
        target: fields[1],
        sure: Set.unmodifiable(links),
      ),
    );
  }
  if (rows.isEmpty) throw const FormatException('Empty dataset');
  return (rows: List.unmodifiable(rows), duplicateLinks: duplicates);
}

/// Check split independence for either side, not just for row identifiers.
/// This deliberately also catches exact copied source or target sentences.
void verifyDisjointAlignmentSplits(List<GoldSentence> development, List<GoldSentence> test) {
  String key(String text) => alignmentTokens(text).join(' ');
  final sources = {for (final row in development) key(row.source)};
  final targets = {for (final row in development) key(row.target)};
  if (test.any((row) => sources.contains(key(row.source)) || targets.contains(key(row.target)))) {
    throw ArgumentError('Development and test text overlap');
  }
}

/// A label-blind split, keeping connected components of identical source or
/// target strings on the same side. Components are ordered by first occurrence;
/// take every fourth component for development. This is not a work-level split.
({List<int> development, List<int> test}) groupedAlignmentSplit(List<GoldSentence> gold) {
  if (gold.length < 2) throw ArgumentError('Need at least two rows');
  final parent = [for (var i = 0; i < gold.length; i++) i];
  int root(int i) {
    while (parent[i] != i) {
      parent[i] = parent[parent[i]];
      i = parent[i];
    }
    return i;
  }

  void join(int a, int b) {
    final x = root(a), y = root(b);
    if (x != y) parent[x > y ? x : y] = x > y ? y : x;
  }

  final source = <String, int>{}, target = <String, int>{};
  for (final (i, row) in gold.indexed) {
    final s = alignmentTokens(row.source).join(' '), t = alignmentTokens(row.target).join(' ');
    join(i, source.putIfAbsent(s, () => i));
    join(i, target.putIfAbsent(t, () => i));
  }
  final groups = <int, int>{};
  final dev = <int>[], test = <int>[];
  for (var i = 0; i < gold.length; i++) {
    final group = groups.putIfAbsent(root(i), () => groups.length);
    (group % 4 == 0 ? dev : test).add(i);
  }
  if (dev.isEmpty || test.isEmpty) throw ArgumentError('No disjoint groups for evaluation');
  verifyDisjointAlignmentSplits([for (final i in dev) gold[i]], [for (final i in test) gold[i]]);
  return (development: List.unmodifiable(dev), test: List.unmodifiable(test));
}

/// Expose raw HMM posterior-link scores for an offline comparison, without
/// the reader's stemming/lemma layers and attached function-word heuristics.
/// Learn from all supplied paired texts (transductive), never gold link labels.
/// Retain exact whitespace-token coordinates even when position-only marks
/// are excluded from the learner. No model or corpus is downloaded.
List<ScoredAlignmentRow> scoreFoldedStatisticalAlignment(
  List<GoldSentence> gold, {
  required String sourceLang,
  required String targetLang,
}) {
  if (gold.isEmpty) throw ArgumentError('Empty gold');
  final lexical = RegExp(r'[\p{L}\p{N}]', unicode: true);
  final sourceTypes = <String, int>{}, targetTypes = <String, int>{};
  ({List<int> indices, List<int> types}) encode(String text, String lang, Map<String, int> vocab) {
    final tokens = alignmentTokens(text);
    final indices = <int>[], types = <int>[];
    for (final (i, word) in tokens.indexed) {
      if (!lexical.hasMatch(word)) continue;
      indices.add(i);
      final key = fold(word, lang);
      types.add(vocab.putIfAbsent(key, () => vocab.length));
    }
    return (indices: indices, types: types);
  }

  final sources = [for (final r in gold) encode(r.source, sourceLang, sourceTypes)];
  final targets = [for (final r in gold) encode(r.target, targetLang, targetTypes)];
  final aligner = WordAligner([
    for (var i = 0; i < gold.length; i++) (source: sources[i].types, target: targets[i].types),
  ])..train().forEach((_) {});
  return [
    for (final (i, r) in gold.indexed)
      ScoredAlignmentRow(
        r,
        _statisticalMatrix(
          aligner,
          i,
          alignmentTokens(r.source).length,
          alignmentTokens(r.target).length,
          sources[i].indices,
          targets[i].indices,
        ),
      ),
  ];
}

Float32List _statisticalMatrix(
  WordAligner aligner,
  int row,
  int width,
  int height,
  List<int> source,
  List<int> target,
) {
  final scores = Float32List(width * height);
  if (source.isEmpty || target.isEmpty) return scores;
  for (final link in aligner.links(row, threshold: 0)) {
    // Floating point multiplication may round a theoretical maximum up by an
    // ulp. Clamp only the raw posterior's upper bound, not general model input.
    scores[source[link.source] * height + target[link.target]] = link.score.clamp(0, 1);
  }
  return scores;
}

/// One model matrix in the original whitespace-token coordinates. NaN denotes
/// a cell for which the model has no evidence, not a negative prediction.
class ScoredAlignmentRow {
  ScoredAlignmentRow(GoldSentence gold, Float32List matrix)
    : _ref = gold.ref,
      _source = gold.source,
      _target = gold.target,
      sourceCount = alignmentTokens(gold.source).length,
      targetCount = alignmentTokens(gold.target).length,
      _scores = Float32List.fromList(matrix) {
    if (sourceCount == 0 || targetCount == 0 || _scores.length != sourceCount * targetCount) {
      throw ArgumentError('Model matrix has wrong shape');
    }
    if (_scores.any((s) => !s.isNaN && (!s.isFinite || s < 0 || s > 1))) {
      throw ArgumentError('Model score outside [0,1]');
    }
  }

  final String _ref, _source, _target;
  final int sourceCount, targetCount;
  final Float32List _scores;

  /// Do not reuse scores for a different row or revised matching text even if
  /// both sentences still have the same number of tokens.
  bool matches(GoldSentence row) =>
      row.ref == _ref && row.source == _source && row.target == _target;
  int get unknownCells => _scores.where((s) => s.isNaN).length;

  Set<(int, int)> linksAt(double threshold) {
    if (!threshold.isFinite || threshold <= 0 || threshold > 1) {
      throw ArgumentError.value(threshold, 'threshold');
    }
    return {
      for (final (i, score) in _scores.indexed)
        if (score >= threshold) (i ~/ targetCount, i % targetCount),
    };
  }
}

typedef AlignmentThresholdResult = ({double threshold, AlignmentScore score});

/// Report observed precision/recall at a fixed, predeclared threshold grid.
List<AlignmentThresholdResult> alignmentThresholdSweep({
  required String pair,
  required List<GoldSentence> gold,
  required List<ScoredAlignmentRow> scored,
  required List<double> thresholds,
}) {
  if (gold.isEmpty || gold.length != scored.length || thresholds.isEmpty) {
    throw ArgumentError('Incomplete evaluation inputs');
  }
  for (final (i, row) in gold.indexed) {
    if (!scored[i].matches(row)) {
      throw ArgumentError('Gold/model coordinates differ at row ${i + 1}');
    }
  }
  return [
    for (final threshold in thresholds)
      (
        threshold: threshold,
        score: evaluateAlignment(
          pair: pair,
          aligner: 'model-threshold',
          gold: gold,
          predicted: [for (final row in scored) row.linksAt(threshold)],
        ),
      ),
  ];
}

/// Choose a threshold on *development* results. With a precision target, take
/// the highest-recall candidate that meets it and the minimum support; otherwise
/// choose minimum AER. Abstain if no sufficiently supported candidate qualifies.
/// This only selects an operating point; it is not probabilistic calibration.
AlignmentThresholdResult? chooseAlignmentThreshold(
  List<AlignmentThresholdResult> development, {
  double? minPrecision,
  int minPredictions = 1,
}) {
  if (minPredictions < 1 ||
      (minPrecision != null && (!minPrecision.isFinite || minPrecision < 0 || minPrecision > 1))) {
    throw ArgumentError('Invalid precision/support target');
  }
  AlignmentThresholdResult? best;
  for (final candidate in development) {
    final s = candidate.score;
    if (s.predicted < minPredictions || (minPrecision != null && s.precision < minPrecision)) {
      continue;
    }
    final b = best;
    if (b == null) {
      best = candidate;
      continue;
    }
    final quality = minPrecision == null
        ? b.score.aer.compareTo(s.aer)
        : s.recall.compareTo(b.score.recall);
    final precision = s.precision.compareTo(b.score.precision);
    if (quality > 0 ||
        (quality == 0 &&
            (precision > 0 || (precision == 0 && candidate.threshold > b.threshold)))) {
      best = candidate;
    }
  }
  return best;
}

/// Edition-local reviewed reference rows with explicit sure/possible pair sets.
/// This transport is intended for local licensed benchmark conversion only.
/// Reject ambiguous references, duplicate pairs and non-integer coordinates.
List<GoldSentence> parseAlignmentGoldJson(String text) {
  final decoded = jsonDecode(text);
  if (decoded is! List || decoded.isEmpty) throw const FormatException('Expected rows');
  final refs = <String>{};
  final out = <GoldSentence>[];
  for (final (i, row) in decoded.indexed) {
    Never invalid(String why) => throw FormatException('Row ${i + 1}: $why');
    if (row is! Map ||
        row.length != 5 ||
        !const ['ref', 'source', 'target'].every((key) => row[key] is String) ||
        row['sure'] is! List ||
        row['possible'] is! List) {
      invalid('Unexpected keys or values');
    }
    final ref = row['ref'] as String,
        source = row['source'] as String,
        target = row['target'] as String;
    if (ref.isEmpty || !refs.add(ref)) invalid('Empty or repeated reference');
    final n = alignmentTokens(source).length, m = alignmentTokens(target).length;
    if (n == 0 || m == 0) invalid('Empty text');
    final seen = <(int, int)>{};
    Set<(int, int)> pairs(List<dynamic> values) {
      final result = <(int, int)>{};
      for (final value in values) {
        if (value is! List || value.length != 2 || value[0] is! int || value[1] is! int) {
          invalid('Malformed coordinates');
        }
        final a = value[0] as int, b = value[1] as int;
        if (a < 0 || b < 0 || a >= n || b >= m) invalid('Link outside text');
        if (!seen.add((a, b))) invalid('Duplicate or conflicting link');
        result.add((a, b));
      }
      return Set.unmodifiable(result);
    }

    out.add(
      GoldSentence(
        ref: ref,
        source: source,
        target: target,
        sure: pairs(row['sure'] as List),
        possible: pairs(row['possible'] as List),
      ),
    );
  }
  return List.unmodifiable(out);
}
