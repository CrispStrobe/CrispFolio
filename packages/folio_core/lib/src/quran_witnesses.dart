import 'dart:convert';

import 'fold.dart';

/// Converts a CE year to the approximate Islamic Hijri (AH) year (`EIW-10`).
int ceToAhYear(int ceYear) => ((ceYear - 621.5) * 1.0306888).round();

/// Converts an Islamic Hijri (AH) year to the approximate CE year (`EIW-10`).
int ahToCeYear(int ahYear) => (621.5 + ahYear / 1.0306888).round();

/// Formats a CE date or range together with its approximate AH equivalent.
String formatAhCeRange(int earlyCe, int lateCe) {
  final earlyAh = ceToAhYear(earlyCe);
  final lateAh = ceToAhYear(lateCe);
  if (earlyCe == lateCe) return '$earlyCe CE ($earlyAh AH)';
  return '$earlyCe–$lateCe CE ($earlyAh–$lateAh AH)';
}

/// One time-slice bin for the Early Islamic Works witness timeline (`EIW-10`).
typedef WitnessTimelineBin = ({int startCe, int endCe, int startAh, int endAh, int count});

/// A catalogue assertion of passage coverage, with an independently visible
/// precision and dating basis. It is not a transcription or variant reading.
class QuranWitness {
  const QuranWitness({
    required this.id,
    required this.name,
    required this.date,
    required this.early,
    required this.late,
    required this.script,
    required this.material,
    required this.region,
    required this.precision,
    required this.exercise,
    required this.ranges,
  });

  final String id, name, date, material, region, precision;
  final int early, late;
  final bool exercise;
  final List<String> script;

  /// Zero-based, inclusive verse ordinals.
  final List<(int, int)> ranges;

  Uri get source => Uri.https('islamicworks.vercel.app', '/works/$id');
  bool get counted => !exercise && const {'exact', 'partial', 'conservative'}.contains(precision);
  bool covers(int ordinal) => ranges.any((r) => r.$1 <= ordinal && ordinal <= r.$2);

  /// Total distinct verses covered by this witness's sorted intervals.
  int get coveredVerseCount {
    var total = 0;
    var next = 0;
    for (final (a, b) in ranges) {
      if (b < next) continue;
      final start = a < next ? next : a;
      total += b - start + 1;
      next = b + 1;
    }
    return total;
  }

  /// Coarse preservation tier for catalogue filtering (`EIW-10`):
  /// `complete` (≥90%), `substantial` (10–90%), `fragment` (<10%), or `exercise`.
  String get preservation {
    if (exercise) return 'exercise';
    final n = coveredVerseCount;
    if (n >= 5600) return 'complete';
    if (n >= 600) return 'substantial';
    return 'fragment';
  }

  /// Whether dating spans more than a century or precision is uncounted.
  bool get isDateUncertain => !counted || (late - early) > 100;

  /// Compact CE/AH display string derived from [early] and [late].
  String get ahCeLabel => formatAhCeRange(early, late);
}

class QuranWitnessIndex {
  QuranWitnessIndex._(this.lengths, this.witnesses);
  final List<int> lengths;
  final List<QuranWitness> witnesses;

  factory QuranWitnessIndex.parse(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    if (json['licence'] != 'CC-BY-4.0' || json['credit'] != 'Early Islamic Works') {
      throw const FormatException('Unknown catalogue rights');
    }
    final lengths = List<int>.from(json['v'] as List);
    if (lengths.length != 114 ||
        lengths.any((n) => n <= 0) ||
        lengths.fold(0, (a, b) => a + b) != 6236) {
      throw const FormatException('Unexpected Quran verse inventory');
    }
    final seen = <String>{};
    final witnesses = <QuranWitness>[];
    for (final m in json['mss'] as List) {
      final id = m['id'] as String;
      final early = m['early'] as int, late = m['late'] as int;
      if (!RegExp(r'^[a-z0-9][a-z0-9-]*$').hasMatch(id) || !seen.add(id) || early > late) {
        throw const FormatException('Invalid witness identity or date');
      }
      final ranges = <(int, int)>[];
      for (final r in m['r'] as List) {
        if (r is! List || r.length != 2 || r[0] is! int || r[1] is! int) {
          throw const FormatException('Invalid range');
        }
        final a = r[0] as int, b = r[1] as int;
        if (a < 0 || a > b || b >= 6236) {
          throw const FormatException('Invalid range bounds');
        }
        ranges.add((a, b));
      }
      ranges.sort((a, b) => a.$1.compareTo(b.$1));
      witnesses.add(
        QuranWitness(
          id: id,
          name: m['name'] as String,
          date: m['date'] as String,
          early: early,
          late: late,
          script: List<String>.unmodifiable(List<String>.from(m['script'] as List)),
          material: m['material'] as String,
          region: m['region'] as String,
          precision: m['p'] as String,
          exercise: m['pen'] == true,
          ranges: List.unmodifiable(ranges),
        ),
      );
    }
    return QuranWitnessIndex._(List.unmodifiable(lengths), List.unmodifiable(witnesses));
  }

  static final _digits = RegExp(r'^[0-9٠-٩۰-۹]+$');
  static int? parseNumber(String text) {
    final digits = text.trim();
    return _digits.hasMatch(digits) ? int.tryParse(fold(digits, 'ar'), radix: 10) : null;
  }

  int ordinal(String ref) {
    final parts = ref.split(RegExp(r'[:.]'));
    if (parts.length != 2) throw const FormatException('Use sūra:āya');
    final s = parseNumber(parts[0]), a = parseNumber(parts[1]);
    if (s == null || a == null || s < 1 || s > lengths.length || a < 1 || a > lengths[s - 1]) {
      throw const FormatException('Reference out of range');
    }
    return lengths.take(s - 1).fold(0, (a, b) => a + b) + a - 1;
  }

  List<QuranWitness> select({
    int? byYear,
    bool earliest = false,
    String script = '',
    String material = '',
    String region = '',
    String preservation = '',
    bool excludeUncertainDates = false,
    bool includeUncertain = false,
  }) {
    final result = witnesses
        .where(
          (m) =>
              (includeUncertain || m.counted || preservation == 'exercise') &&
              (!excludeUncertainDates || !m.isDateUncertain) &&
              (byYear == null || (earliest ? m.early : m.late) <= byYear) &&
              (script.isEmpty || m.script.contains(script)) &&
              (material.isEmpty || m.material == material) &&
              (region.isEmpty || m.region == region) &&
              (preservation.isEmpty || m.preservation == preservation),
        )
        .toList();
    result.sort((a, b) {
      final date = (earliest ? a.early : a.late).compareTo(earliest ? b.early : b.late);
      return date != 0 ? date : a.id.compareTo(b.id);
    });
    return result;
  }

  /// Groups [selected] witnesses into chronological bins of [stepYears] CE
  /// years with paired AH boundaries (`EIW-10`).
  List<WitnessTimelineBin> timeline(
    Iterable<QuranWitness> selected, {
    int stepYears = 50,
    bool earliest = false,
  }) {
    if (stepYears <= 0) return const [];
    final counts = <int, int>{};
    for (final m in selected) {
      final y = earliest ? m.early : m.late;
      final bucket = (y ~/ stepYears) * stepYears;
      counts[bucket] = (counts[bucket] ?? 0) + 1;
    }
    final keys = counts.keys.toList()..sort();
    return [
      for (final startCe in keys)
        (
          startCe: startCe,
          endCe: startCe + stepYears - 1,
          startAh: ceToAhYear(startCe),
          endAh: ceToAhYear(startCe + stepYears - 1),
          count: counts[startCe]!,
        ),
    ];
  }

  /// Counts [selected] witnesses per holding region, most populated first
  /// (`EIW-10`).
  List<({String region, int count})> regionCounts(Iterable<QuranWitness> selected) {
    final counts = <String, int>{};
    for (final m in selected) {
      final label = m.region.trim().isEmpty ? 'Unknown' : m.region.trim();
      counts[label] = (counts[label] ?? 0) + 1;
    }
    final out = [for (final e in counts.entries) (region: e.key, count: e.value)];
    out.sort((a, b) {
      final c = b.count.compareTo(a.count);
      return c != 0 ? c : a.region.compareTo(b.region);
    });
    return out;
  }

  List<QuranWitness> forVerse(String ref, Iterable<QuranWitness> selected) {
    final n = ordinal(ref);
    return selected.where((m) => m.covers(n)).toList(growable: false);
  }

  List<int> coverage(Iterable<QuranWitness> selected) {
    final counts = List<int>.filled(6236, 0);
    for (final m in selected.where((m) => m.counted)) {
      // Sorted intervals let us skip overlaps without allocating a set of
      // thousands of verse numbers for every complete manuscript.
      var next = 0;
      for (final (a, b) in m.ranges) {
        if (b < next) continue;
        counts[a < next ? next : a]++;
        next = b + 1;
        if (next < counts.length) counts[next]--;
      }
    }
    for (var i = 1; i < counts.length; i++) {
      counts[i] += counts[i - 1];
    }
    return counts;
  }
}

/// A source-identified inscription/document parallel. Keep this separate
/// from the manuscript count and from evidence for variant readings.
class QuranMaterialParallel {
  const QuranMaterialParallel(this.title, this.date, this.region, this.target, this.source);
  final String title, date, region, target;
  final Uri source;

  static List<QuranMaterialParallel> parse(String json) {
    final results = <QuranMaterialParallel>[];
    for (final r in jsonDecode(json) as List) {
      final uri = Uri.parse(r['source_url'] as String);
      if (uri.scheme != 'https' ||
          uri.host != 'islamicworks.vercel.app' ||
          !uri.path.startsWith('/evidence/') ||
          r['credit'] != 'Early Islamic Works' ||
          r['licence'] != 'CC-BY-4.0') {
        throw const FormatException('Unknown evidence source');
      }
      results.add(
        QuranMaterialParallel(
          r['title'] as String,
          r['date'] as String,
          r['region'] as String,
          r['target'] as String,
          uri,
        ),
      );
    }
    return List.unmodifiable(results);
  }

  /// Keep all cited ranges together when a single object cites a verse
  /// both on its own and as part of a longer passage.
  static List<List<QuranMaterialParallel>> forVerse(
    QuranWitnessIndex index,
    String ref,
    Iterable<QuranMaterialParallel> parallels,
  ) {
    final ordinal = index.ordinal(ref);
    final groups = <Uri, List<QuranMaterialParallel>>{};
    for (final parallel in parallels) {
      if (parallel._covers(index, ordinal)) {
        (groups[parallel.source] ??= []).add(parallel);
      }
    }
    return groups.values.toList(growable: false);
  }

  bool covers(QuranWitnessIndex index, String ref) {
    try {
      return _covers(index, index.ordinal(ref));
    } on FormatException {
      return false;
    }
  }

  bool _covers(QuranWitnessIndex index, int n) {
    final split = target.split('-');
    if (split.length > 2) return false;
    try {
      final a = index.ordinal(split.first);
      final b = split.length == 1
          ? a
          : index.ordinal('${split.first.split(':').first}:${split.last}');
      return a <= n && n <= b;
    } on FormatException {
      return false;
    }
  }
}
