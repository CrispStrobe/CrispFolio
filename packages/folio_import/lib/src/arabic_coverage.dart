import 'arabic_coverage.g.dart';
import 'hallberg_coverage.g.dart';

/// Percentage of Arabic words with at least one source mark U+064B–U+0652.
/// Null means unmeasured. One mark does not imply full or accurate pointing.
double? arabicMarkedPercent(String id) {
  final counts = (arabicWordCounts[id] ?? hallbergArabicWordCounts[id]);
  return counts == null ? null : 100 * counts.$1 / counts.$2;
}

enum ArabicMetric {
  words,
  letters,
  finalMarks,
  everyLetter;

  double? percent(String id) {
    if (this == words) return arabicMarkedPercent(id);
    final counts = (arabicWordCounts[id] ?? hallbergArabicWordCounts[id]),
        evidence = (arabicEvidence[id] ?? hallbergArabicEvidence[id]);
    if (counts == null || evidence == null) return null;
    final (marked, total) = switch (this) {
      letters => (evidence.$2, evidence.$1),
      finalMarks => (evidence.$3, counts.$2),
      everyLetter => (evidence.$4, counts.$2),
      words => (counts.$1, counts.$2),
    };
    return marked == null || total == null || total == 0 ? null : 100 * marked / total;
  }
}

bool rawArabicOcr(String id) => (arabicEvidence[id] ?? hallbergArabicEvidence[id])?.$6 ?? false;

class ArabicCoverageFilter {
  const ArabicCoverageFilter({
    this.min = 0,
    this.max = 100,
    this.unknown = false,
    this.metric = ArabicMetric.words,
    this.excludeOcr = false,
    this.tierA = false,
  }) : assert(min >= 0 && min <= max && max <= 100);

  final ArabicMetric metric;
  final bool excludeOcr, tierA;
  final int min;
  final int max;
  final bool unknown;

  bool matches(String language, String id) {
    if (language.split('-').first != 'ar') return false;
    if (excludeOcr && rawArabicOcr(id)) return false;
    if (tierA && (arabicEvidence[id] ?? hallbergArabicEvidence[id])?.$5 != 'A') return false;
    final value = metric.percent(id);
    return unknown ? value == null : value != null && value >= min && value <= max;
  }
}
