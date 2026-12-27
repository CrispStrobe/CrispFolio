import 'arabic_coverage.g.dart';

/// Percentage of Arabic words with at least one source mark U+064B–U+0652.
/// Null means unmeasured. One mark does not imply full or accurate pointing.
double? arabicMarkedPercent(String id) {
  final counts = arabicWordCounts[id];
  return counts == null ? null : 100 * counts.$1 / counts.$2;
}

class ArabicCoverageFilter {
  const ArabicCoverageFilter({this.min = 0, this.max = 100, this.unknown = false})
    : assert(min >= 0 && min <= max && max <= 100);

  final int min;
  final int max;
  final bool unknown;

  bool matches(String language, String id) {
    if (language.split('-').first != 'ar') return false;
    final value = arabicMarkedPercent(id);
    return unknown ? value == null : value != null && value >= min && value <= max;
  }
}
