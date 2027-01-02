import 'dart:math' as math;
import 'dart:typed_data';

/// A unique reciprocal best candidate under CSLS. Margins are differences of
/// scaled scores, not calibrated probabilities of correspondence.
typedef CslsLink = ({
  int source,
  int target,
  double score,
  double sourceMargin,
  double targetMargin,
});

/// Bounded exact candidate retrieval. Budget exhaustion never returns a
/// partially computed result or invokes the similarity function.
class CslsReciprocalResult {
  const CslsReciprocalResult({
    required this.links,
    required this.requiredComparisons,
    required this.requiredSummaryCells,
    required this.comparisons,
    required this.budgetExceeded,
  });

  final List<CslsLink> links;
  final BigInt requiredComparisons, requiredSummaryCells;
  final int comparisons;
  final bool budgetExceeded;
}

/// Exact cross-domain similarity local scaling with two exhaustive passes.
/// [similarity] must return the same finite score for a pair on both passes;
/// callers may compute dot products from already-normalized embeddings.
/// The function needs no dense source-by-target matrix and never reads gold
/// labels or passage positions. Ties for first place abstain.
///
/// Space is O((sourceCount + targetCount) * neighbors), including candidate
/// summaries, plus returned links. Pairwise work is still quadratic, and
/// insertion into top-k summaries costs at most O(neighbors) per score.
/// The score-call and summary-cell budgets are checked before allocating.
/// This is a synchronous primitive: a reader should run it in a worker or
/// isolate and may cancel via a throwing similarity callback.
CslsReciprocalResult reciprocalCsls(
  int sourceCount,
  int targetCount,
  double Function(int source, int target) similarity, {
  int neighbors = 10,
  double minimumMargin = 0,
  int maxComparisons = 20000000,
  int maxSummaryCells = 2000000,
}) {
  if (sourceCount < 2 ||
      targetCount < 2 ||
      sourceCount > 0x7fffffff ||
      targetCount > 0x7fffffff ||
      neighbors < 1 ||
      !minimumMargin.isFinite ||
      minimumMargin < 0 ||
      maxComparisons < 0 ||
      maxSummaryCells < 0) {
    throw ArgumentError('Invalid reciprocal CSLS inputs');
  }
  final ka = math.min(neighbors, targetCount), kb = math.min(neighbors, sourceCount);
  final n = BigInt.from(sourceCount), m = BigInt.from(targetCount);
  final required = BigInt.two * n * m;
  // Conservative simultaneous census: top-k values, means, two best scores
  // and a winning index per unit. Count typed-array cells, not peak bytes.
  final cells = n * (BigInt.from(ka) + BigInt.from(4)) + m * (BigInt.from(kb) + BigInt.from(4));
  if (required > BigInt.from(maxComparisons) || cells > BigInt.from(maxSummaryCells)) {
    return CslsReciprocalResult(
      links: const [],
      requiredComparisons: required,
      requiredSummaryCells: cells,
      comparisons: 0,
      budgetExceeded: true,
    );
  }
  final a = _TopK(sourceCount, ka), b = _TopK(targetCount, kb);
  var comparisons = 0;
  double checked(int i, int j) {
    final score = similarity(i, j);
    comparisons++;
    if (!score.isFinite) throw ArgumentError('Nonfinite similarity');
    return score;
  }

  for (var i = 0; i < sourceCount; i++) {
    for (var j = 0; j < targetCount; j++) {
      final score = checked(i, j);
      a.add(i, score);
      b.add(j, score);
    }
  }
  final am = a.means(), bm = b.means();
  final ab = _BestTwo(sourceCount), bb = _BestTwo(targetCount);
  for (var i = 0; i < sourceCount; i++) {
    for (var j = 0; j < targetCount; j++) {
      final scaled = 2 * checked(i, j) - am[i] - bm[j];
      if (!scaled.isFinite) throw ArgumentError('Nonfinite scaled similarity');
      ab.add(i, j, scaled);
      bb.add(j, i, scaled);
    }
  }
  final links = <CslsLink>[];
  for (var i = 0; i < sourceCount; i++) {
    final j = ab.indices[i];
    if (j < 0 || bb.indices[j] != i) continue;
    final sourceMargin = ab.first[i] - ab.second[i], targetMargin = bb.first[j] - bb.second[j];
    if (!sourceMargin.isFinite || !targetMargin.isFinite) {
      throw ArgumentError('Nonfinite score margin');
    }
    if (sourceMargin > minimumMargin && targetMargin > minimumMargin) {
      links.add((
        source: i,
        target: j,
        score: ab.first[i],
        sourceMargin: sourceMargin,
        targetMargin: targetMargin,
      ));
    }
  }
  return CslsReciprocalResult(
    links: List.unmodifiable(links),
    requiredComparisons: required,
    requiredSummaryCells: cells,
    comparisons: comparisons,
    budgetExceeded: false,
  );
}

class _TopK {
  _TopK(this.count, this.k)
    : values = Float64List(count * k)..fillRange(0, count * k, -double.infinity);
  final int count, k;
  final Float64List values;
  void add(int i, double score) {
    final start = i * k, end = start + k;
    if (score <= values[end - 1]) return;
    var pos = end - 1;
    while (pos > start && score > values[pos - 1]) {
      values[pos] = values[pos - 1];
      pos--;
    }
    values[pos] = score;
  }

  Float64List means() {
    final out = Float64List(count);
    for (var i = 0; i < count; i++) {
      var sum = 0.0;
      for (var j = 0; j < k; j++) {
        sum += values[i * k + j];
      }
      out[i] = sum / k;
      if (!out[i].isFinite) throw ArgumentError('Nonfinite top-k mean');
    }
    return out;
  }
}

class _BestTwo {
  _BestTwo(int n)
    : first = Float64List(n)..fillRange(0, n, -double.infinity),
      second = Float64List(n)..fillRange(0, n, -double.infinity),
      indices = Int32List(n)..fillRange(0, n, -1);
  final Float64List first, second;
  final Int32List indices;
  void add(int unit, int candidate, double score) {
    if (score > first[unit]) {
      second[unit] = first[unit];
      first[unit] = score;
      indices[unit] = candidate;
    } else if (score > second[unit]) {
      // An equal first score becomes the runner-up, so the gap is zero.
      second[unit] = score;
    }
  }
}
