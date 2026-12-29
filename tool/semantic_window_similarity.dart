/// Offline symmetric late interaction between nonoverlapping text windows.
library;

import 'dart:math' as math;
import 'dart:typed_data';

typedef EmbeddedWindow = ({Float32List vector, int words});

/// Word-weighted best counterpart for each window in each direction. A single
/// strong fragment cannot hide poorly matched remaining windows. No learned
/// weights or position assumptions; reorderings are allowed.
double windowSimilarity(List<EmbeddedWindow> a, List<EmbeddedWindow> b) {
  if (a.isEmpty || b.isEmpty) throw ArgumentError('Empty windows');
  final dimension = a.first.vector.length;
  if (dimension == 0 ||
      [...a, ...b].any(
        (w) =>
            w.words < 1 ||
            w.vector.length != dimension ||
            w.vector.any((x) => !x.isFinite) ||
            w.vector.every((x) => x == 0),
      )) {
    throw ArgumentError('Invalid embedded window');
  }
  double dot(Float32List x, Float32List y) {
    var s = 0.0;
    for (var k = 0; k < x.length; k++) {
      s += x[k] * y[k];
    }
    return s;
  }

  final bestA = List<double>.filled(a.length, double.negativeInfinity);
  final bestB = List<double>.filled(b.length, double.negativeInfinity);
  for (var i = 0; i < a.length; i++) {
    for (var j = 0; j < b.length; j++) {
      final score = dot(a[i].vector, b[j].vector);
      bestA[i] = math.max(bestA[i], score);
      bestB[j] = math.max(bestB[j], score);
    }
  }
  double mean(List<EmbeddedWindow> w, List<double> best) {
    var total = 0.0, count = 0;
    for (var i = 0; i < w.length; i++) {
      total += w[i].words * best[i];
      count += w[i].words;
    }
    return total / count;
  }

  return (mean(a, bestA) + mean(b, bestB)) / 2;
}
