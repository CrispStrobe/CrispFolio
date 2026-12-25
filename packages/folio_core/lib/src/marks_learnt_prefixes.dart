part of 'marks.dart';

/// Short words that Hebrew and Arabic write together with the next one: and,
/// the, in, like, to, from, that. More than one can stand there.
const _prefixLetters = {
  'hebrew': {'ו', 'ה', 'ב', 'כ', 'ל', 'מ', 'ש'},
  'arabic': {'و', 'ف', 'ب', 'ل', 'ك', 'س', 'ا'},
};

/// Finds readings for words that were seen only with other prefixes, or only
/// without one. How a prefix is marked, and what it does to the letter behind
/// it, comes from the words that were seen both ways.
class _LearntPrefixes {
  _LearntPrefixes(this._letters, Map<String, int> ids, this._readings) : _ids = ids {
    final known = [
      for (final MapEntry(:key, :value) in ids.entries)
        if (_readings.containsKey(value)) (key, _readings[value]!),
    ];
    for (final (word, readings) in known) {
      for (final (prefix, stem) in _divisions(word)) {
        final alone = _of(stem);
        if (alone == null) continue;
        for (final whole in readings.keys) {
          final marks = whole.split(','), n = prefix.length;
          final rest = marks.sublist(n + 1).join(',');
          for (final other in alone.keys) {
            final (first, tail) = _cut(other);
            if (tail != rest) continue;
            final joined = marks.sublist(0, n + 1).join(',');
            for (final letter in [stem[0], '']) {
              _count(_joining, '$prefix $letter $first', joined);
              _count(_parting, '$prefix $letter $joined', first);
            }
          }
        }
      }
    }
    // Words that were never seen without a prefix.
    for (final (word, readings) in known) {
      for (final (prefix, stem) in _divisions(word)) {
        if (_of(stem) != null) continue;
        final all = _sum(readings.values.map((c) => c.times));
        for (final MapEntry(key: whole, value: count) in readings.entries) {
          final marks = whole.split(','), n = prefix.length;
          final joined = marks.sublist(0, n + 1).join(',');
          for (final (first, share) in _likely(_parting, prefix, stem[0], joined)) {
            final reading = [first, ...marks.sublist(n + 1)].join(',');
            final found = _stems[stem] ??= {};
            found[reading] = (found[reading] ?? 0) + share * count.times / all;
          }
        }
      }
    }
  }

  final Set<String> _letters;
  final Map<String, int> _ids;
  final Map<int, Map<String, _Count>> _readings;

  /// For a prefix, the first letter of a word and its marks: how often which
  /// marks stand on all of them together. And the other way round.
  final _joining = <String, Map<String, int>>{}, _parting = <String, Map<String, int>>{};
  final _stems = <String, Map<String, double>>{};

  Map<String, _Count>? _of(String word) => _readings[_ids[word]];

  static void _count(Map<String, Map<String, int>> table, String key, String value) {
    final counts = table[key] ??= {};
    counts[value] = (counts[value] ?? 0) + 1;
  }

  static num _sum(Iterable<num> numbers) => numbers.fold(0, (a, b) => a + b);

  static (String, String) _cut(String reading) {
    final comma = reading.indexOf(',');
    return (reading.substring(0, comma), reading.substring(comma + 1));
  }

  /// [word] divided behind one, two and three letters that can be prefixes.
  /// At least two letters stay.
  Iterable<(String, String)> _divisions(String word) sync* {
    for (var n = 1; n <= 3 && n + 2 <= word.length && _letters.contains(word[n - 1]); n++) {
      yield (word.substring(0, n), word.substring(n));
    }
  }

  static Iterable<(String, double)> _likely(
    Map<String, Map<String, int>> table,
    String prefix,
    String letter,
    String marks,
  ) {
    var counts = table['$prefix $letter $marks'];
    if (counts == null || _sum(counts.values) < 3) counts = table['$prefix  $marks'];
    if (counts == null) return const [];
    final all = _sum(counts.values) + 1;
    return [for (final e in counts.entries) (e.key, e.value / all)];
  }

  /// Readings for [word], which was not seen, with their shares.
  Map<String, double> readings(String word) {
    final out = <String, double>{...?_stems[word]};
    for (final (prefix, stem) in _divisions(word)) {
      final seen = _of(stem), all = seen == null ? 1 : _sum(seen.values.map((c) => c.times));
      final alone = seen == null
          ? _stems[stem] ?? const <String, double>{}
          : {for (final e in seen.entries) e.key: e.value.times / all};
      for (final MapEntry(key: reading, value: share) in alone.entries) {
        final (first, rest) = _cut(reading);
        for (final (joined, likely) in _likely(_joining, prefix, stem[0], first)) {
          final whole = '$joined,$rest';
          out[whole] = (out[whole] ?? 0) + share * likely;
        }
      }
    }
    return out;
  }
}
