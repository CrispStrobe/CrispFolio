/// Region-overlap scoring for editorial segment references. The rectangles
/// measure correspondence of spans, not individual word-to-word links.
library;

import 'dart:math' as math;

typedef Span = ({int from, int to, int start, int end});
typedef Interval = ({int from, int to});

int overlap(int a, int b, int c, int d) => math.max(0, math.min(b, d) - math.max(a, c));

double fraction(int n, int d) => d == 0 ? 0 : n / d;

/// Both sets must be ordered, in bounds and nonoverlapping on either side.
/// Unpaired source/target regions can be present as gaps, never rectangles.
Map<String, Object> spanMetrics(
  List<Span> reference,
  List<Span> proposed,
  int sourceTokens,
  int targetTokens, {
  List<Interval> unmatchedSource = const [],
  List<Interval> unmatchedTarget = const [],
}) {
  void validate(List<Span> rows) {
    var a = 0, b = 0;
    for (final r in rows) {
      if (r.from < a ||
          r.start < b ||
          r.to <= r.from ||
          r.end <= r.start ||
          r.to > sourceTokens ||
          r.end > targetTokens) {
        throw ArgumentError('Unordered, overlapping, empty or out-of-bounds span');
      }
      a = r.to;
      b = r.end;
    }
  }

  validate(reference);
  validate(proposed);
  int area(Span r) => (r.to - r.from) * (r.end - r.start);
  int sumArea(List<Span> rows) => rows.fold(0, (n, r) => n + area(r));
  var hits = 0;
  for (final r in reference) {
    for (final p in proposed) {
      hits += overlap(r.from, r.to, p.from, p.to) * overlap(r.start, r.end, p.start, p.end);
    }
  }
  int wronglyLinked(List<Interval> missing, bool reverse) {
    var last = 0, total = 0;
    final limit = reverse ? targetTokens : sourceTokens;
    for (final m in missing) {
      if (m.from < last || m.to <= m.from || m.to > limit) {
        throw ArgumentError('Invalid unmatched region');
      }
      last = m.to;
      for (final r in reference) {
        if (overlap(m.from, m.to, reverse ? r.start : r.from, reverse ? r.end : r.to) > 0) {
          throw ArgumentError('Unmatched region overlaps reference');
        }
      }
      for (final p in proposed) {
        total += overlap(m.from, m.to, reverse ? p.start : p.from, reverse ? p.end : p.to);
      }
    }
    return total;
  }

  final gold = sumArea(reference), predicted = sumArea(proposed);
  final exact = proposed.toSet().intersection(reference.toSet()).length;
  final sourceMissing = unmatchedSource.fold(0, (n, r) => n + r.to - r.from);
  final targetMissing = unmatchedTarget.fold(0, (n, r) => n + r.to - r.from);
  return {
    'referenceSpans': reference.length,
    'proposedSpans': proposed.length,
    'exactSpans': exact,
    'exactPrecision': fraction(exact, proposed.length),
    'exactRecall': fraction(exact, reference.length),
    'referenceArea': gold,
    'proposedArea': predicted,
    'intersectionArea': hits,
    'regionPrecision': fraction(hits, predicted),
    'regionRecall': fraction(hits, gold),
    'regionF1': fraction(2 * hits, gold + predicted),
    'sourceTokens': sourceTokens,
    'targetTokens': targetTokens,
    'sourceMissingTokens': sourceMissing,
    'targetMissingTokens': targetMissing,
    'sourceMissingWronglyLinked': wronglyLinked(unmatchedSource, false),
    'targetMissingWronglyLinked': wronglyLinked(unmatchedTarget, true),
  };
}
