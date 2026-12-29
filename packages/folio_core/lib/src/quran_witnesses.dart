import 'dart:convert';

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
  bool get counted =>
      !exercise &&
      const {'exact', 'partial', 'conservative'}.contains(precision);
  bool covers(int ordinal) =>
      ranges.any((r) => r.$1 <= ordinal && ordinal <= r.$2);
}

class QuranWitnessIndex {
  QuranWitnessIndex._(this.lengths, this.witnesses);
  final List<int> lengths;
  final List<QuranWitness> witnesses;

  factory QuranWitnessIndex.parse(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    if (json['licence'] != 'CC-BY-4.0' ||
        json['credit'] != 'Early Islamic Works') {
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
      if (!RegExp(r'^[a-z0-9][a-z0-9-]*$').hasMatch(id) ||
          !seen.add(id) ||
          early > late) {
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
      witnesses.add(
        QuranWitness(
          id: id,
          name: m['name'] as String,
          date: m['date'] as String,
          early: early,
          late: late,
          script: List<String>.unmodifiable(
            List<String>.from(m['script'] as List),
          ),
          material: m['material'] as String,
          region: m['region'] as String,
          precision: m['p'] as String,
          exercise: m['pen'] == true,
          ranges: List.unmodifiable(ranges),
        ),
      );
    }
    return QuranWitnessIndex._(
      List.unmodifiable(lengths),
      List.unmodifiable(witnesses),
    );
  }

  int ordinal(String ref) {
    final parts = ref.split(RegExp(r'[:.]'));
    if (parts.length != 2) throw const FormatException('Use sūra:āya');
    final s = int.tryParse(parts[0]), a = int.tryParse(parts[1]);
    if (s == null ||
        a == null ||
        s < 1 ||
        s > lengths.length ||
        a < 1 ||
        a > lengths[s - 1]) {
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
    bool includeUncertain = false,
  }) {
    final result = witnesses
        .where(
          (m) =>
              (includeUncertain || m.counted) &&
              (byYear == null || (earliest ? m.early : m.late) <= byYear) &&
              (script.isEmpty || m.script.contains(script)) &&
              (material.isEmpty || m.material == material) &&
              (region.isEmpty || m.region == region),
        )
        .toList();
    result.sort((a, b) {
      final date = (earliest ? a.early : a.late).compareTo(
        earliest ? b.early : b.late,
      );
      return date != 0 ? date : a.id.compareTo(b.id);
    });
    return result;
  }

  List<QuranWitness> forVerse(String ref, Iterable<QuranWitness> selected) {
    final n = ordinal(ref);
    return selected.where((m) => m.covers(n)).toList(growable: false);
  }

  List<int> coverage(Iterable<QuranWitness> selected) {
    final counts = List<int>.filled(6236, 0);
    for (final m in selected.where((m) => m.counted)) {
      final seen = <int>{};
      for (final (a, b) in m.ranges) {
        for (var i = a; i <= b; i++) {
          if (seen.add(i)) counts[i]++;
        }
      }
    }
    return counts;
  }
}

/// A source-identified inscription/document parallel. Keep this separate
/// from the manuscript count and from evidence for variant readings.
class QuranMaterialParallel {
  const QuranMaterialParallel(
    this.title,
    this.date,
    this.region,
    this.target,
    this.source,
  );
  final String title, date, region, target;
  final Uri source;

  static List<QuranMaterialParallel> parse(String json) {
    final results = <QuranMaterialParallel>[];
    for (final r in jsonDecode(json) as List) {
      final uri = Uri.parse(r['source_url'] as String);
      if (uri.scheme != 'https' ||
          uri.host != 'islamicworks.vercel.app' ||
          r['licence'] != 'CC-BY-4.0')
        throw const FormatException('Unknown evidence source');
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

  bool covers(QuranWitnessIndex index, String ref) {
    final split = target.split('-');
    try {
      final n = index.ordinal(ref), a = index.ordinal(split.first);
      final b = split.length == 1
          ? a
          : index.ordinal('${split.first.split(':').first}:${split.last}');
      return a <= n && n <= b;
    } on FormatException {
      return false;
    }
  }
}
