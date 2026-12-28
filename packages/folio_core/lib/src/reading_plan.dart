import 'dart:math' as math;

import 'pack.dart';

/// One day of edition-local reading: exact inclusive anchors, not a claim
/// that the edition has all intervening canonical chapters or verses.
class ReadingDay {
  const ReadingDay(this.first, this.last, this.words);

  final String first;
  final String last;
  final int words;

  int minutes({int wordsPerMinute = 180}) {
    if (wordsPerMinute <= 0) throw ArgumentError.value(wordsPerMinute);
    return (words / wordsPerMinute).ceil();
  }

  Map<String, Object?> toJson() => {'first': first, 'last': last, 'words': words};
}

/// Source-order chapter/section plan. No network, canonical chapter counts,
/// or synthetic references. Every actual passage is assigned exactly once.
class ReadingPlan {
  ReadingPlan._(this.edition, this.fingerprint, this.days);

  final String edition;

  /// SHA-256 of the precise installed pack, supplied by the caller.
  final String fingerprint;
  final List<ReadingDay> days;

  factory ReadingPlan.forPack(Pack pack, int requestedDays, String fingerprint) {
    if (requestedDays < 1 || requestedDays > 366) {
      throw ArgumentError.value(requestedDays, 'requestedDays', 'Expected 1–366');
    }
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(fingerprint)) {
      throw ArgumentError.value(fingerprint, 'fingerprint', 'Expected SHA-256');
    }
    if ({for (var i = 0; i < pack.passageCount; i++) pack.refs[i]}.length != pack.passageCount) {
      throw ArgumentError('Reading plans require distinct passage references');
    }
    if (pack.passageCount == 0) return ReadingPlan._(pack.info.id, fingerprint, const []);
    String section(String ref) {
      final parts = ref.split('.');
      return parts.take(pack.info.references == 'bible' ? 2 : 1).join('.');
    }

    var starts = <int>[0];
    for (var i = 1; i < pack.passageCount; i++) {
      if (section(pack.refs[i]) != section(pack.refs[i - 1])) starts.add(i);
    }
    // A work without chapter divisions can still be read in smaller pieces.
    if (starts.length == 1) starts = List.generate(pack.passageCount, (i) => i);
    starts.add(pack.passageCount);
    final units = starts.length - 1;
    final count = math.min(requestedDays, units);
    return ReadingPlan._(
      pack.info.id,
      fingerprint,
      List.unmodifiable([
        for (var day = 0; day < count; day++)
          ReadingDay(
            pack.refs[starts[day * units ~/ count]],
            pack.refs[starts[(day + 1) * units ~/ count] - 1],
            pack.end(starts[(day + 1) * units ~/ count] - 1) -
                pack.start(starts[day * units ~/ count]),
          ),
      ]),
    );
  }

  Map<String, Object?> toJson() => {
    'edition': edition,
    'fingerprint': fingerprint,
    'days': [for (final day in days) day.toJson()],
  };
}

/// Device-local, explicitly marked completion. A changed pack or plan size
/// never silently inherits completion. Calendar dates ignore DST transitions.
class ReadingProgress {
  ReadingProgress(this.plan, DateTime start, [Map<int, int> completions = const {}])
    : start = DateTime.utc(start.year, start.month, start.day),
      completions = Map.unmodifiable({
        for (final e in completions.entries)
          if (e.key >= 0 && e.key < plan.days.length && e.value > 0) e.key: e.value,
      });

  final ReadingPlan plan;
  final DateTime start;
  final Map<int, int> completions;

  int get completed => completions.length;
  int get next => List.generate(
    plan.days.length,
    (i) => i,
  ).firstWhere((i) => !completions.containsKey(i), orElse: () => plan.days.length);

  int scheduledDay(DateTime localDate) =>
      DateTime.utc(localDate.year, localDate.month, localDate.day).difference(start).inDays;

  ReadingProgress mark(int day) {
    if (day < 0 || day >= plan.days.length) throw RangeError.index(day, plan.days);
    return ReadingProgress(plan, start, {...completions, day: (completions[day] ?? 0) + 1});
  }

  ReadingProgress clear(int day) => ReadingProgress(plan, start, {...completions}..remove(day));

  Map<String, Object?> toJson() => {
    'edition': plan.edition,
    'fingerprint': plan.fingerprint,
    'days': plan.days.length,
    'start': start.toIso8601String(),
    'completed': {for (final e in completions.entries) '${e.key}': e.value},
  };

  static ReadingProgress? restore(ReadingPlan plan, Object? json) {
    if (json is! Map<String, Object?> ||
        json['edition'] != plan.edition ||
        json['fingerprint'] != plan.fingerprint ||
        json['days'] != plan.days.length ||
        json['start'] is! String ||
        json['completed'] is! Map<String, Object?>) {
      return null;
    }
    final start = DateTime.tryParse(json['start'] as String);
    if (start == null ||
        !start.isUtc ||
        start.toIso8601String() != json['start'] ||
        start != DateTime.utc(start.year, start.month, start.day)) {
      return null;
    }
    final counts = <int, int>{};
    for (final e in (json['completed'] as Map<String, Object?>).entries) {
      final day = int.tryParse(e.key);
      final count = e.value;
      if (day == null ||
          day < 0 ||
          day >= plan.days.length ||
          day.toString() != e.key ||
          count is! int ||
          count < 1 ||
          count > 2147483647) {
        return null;
      }
      counts[day] = count;
    }
    return ReadingProgress(plan, start, counts);
  }

  /// Reconstruct the schedule from the local edition before accepting any
  /// imported progress. A copied reference cannot redirect the reader.
  static ReadingProgress? fromExport(Pack pack, String fingerprint, Object? data) {
    if (data is! Map<String, Object?>) return null;
    final progress = data['progress'];
    final schedule = data['plan'];
    if (progress is! Map<String, Object?> ||
        schedule is! Map<String, Object?> ||
        schedule['edition'] != pack.info.id ||
        schedule['fingerprint'] != fingerprint) {
      return null;
    }
    final days = progress['days'];
    final entries = schedule['days'];
    if (days is! int || days < 1 || days > 366 || entries is! List || entries.length != days) {
      return null;
    }
    final local = ReadingPlan.forPack(pack, days, fingerprint);
    if (local.days.length != days) return null;
    for (final (i, day) in local.days.indexed) {
      final row = entries[i];
      if (row is! Map<String, Object?> ||
          row['first'] != day.first ||
          row['last'] != day.last ||
          row['words'] != day.words) {
        return null;
      }
    }
    return restore(local, progress);
  }
}

/// Approximate position at the start of the displayed passage, not observed
/// reading completion. Counts come from actual edition tokens.
class SectionReadingPosition {
  const SectionReadingPosition(this.wordsBefore, this.sectionWords);
  final int wordsBefore, sectionWords;
  double get fraction => sectionWords == 0 ? 0 : wordsBefore / sectionWords;
  int get estimatedMinutesLeft => ((sectionWords - wordsBefore) / 180).ceil();
}

/// Build once per pack; scrolling only performs a binary lookup.
class ReadingSectionIndex {
  ReadingSectionIndex(this.pack) {
    for (var i = 0; i < pack.passageCount; i++) {
      if (i == 0 || _section(pack.refs[i]) != _section(pack.refs[i - 1])) {
        _starts.add(i);
      }
    }
  }

  final Pack pack;
  final _starts = <int>[];

  String _section(String ref) =>
      ref.split('.').take(pack.info.references == 'bible' ? 2 : 1).join('.');

  SectionReadingPosition at(int passage) {
    if (passage < 0 || passage >= pack.passageCount) throw RangeError.value(passage);
    var low = 0, high = _starts.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (_starts[mid] <= passage) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    final first = pack.start(_starts[low - 1]);
    final last = low == _starts.length ? pack.tokenCount : pack.start(_starts[low]);
    return SectionReadingPosition(pack.start(passage) - first, last - first);
  }
}
