part of 'marks.dart';

/// Hebrew writes "and", "the", "in", "as", "to", "from" and "that" as one
/// letter before the word. Which vowel that letter has, and what becomes of the
/// letter after it, follows rules. So a word that was seen only without such a
/// letter can be marked with it, and the other way round.
///
/// The rules give one or two ways to write each. How often each was
/// used in the texts that were learnt from decides between them.
class _Prefixes {
  _Prefixes(this._ids, this._readings) {
    for (final MapEntry(key: word, value: id) in _ids.entries) {
      final readings = _readings[id];
      if (readings == null || word.length < 3 || !_all.contains(word[0])) continue;
      for (final MapEntry(key: reading, value: count) in readings.entries) {
        final marks = reading.split(',');
        if (marks.length == word.length) _learn(word, marks, count.times);
      }
    }
    _test();
  }

  /// How often a guess is right, for each prefix, and under '' for words that
  /// were seen only with one: tried on rare words whose marks are known. In the
  /// Bible, for instance, hardly any word begins with "that".
  final _right = <String, double>{};

  void _test() {
    final tried = <String, int>{}, right = <String, int>{};
    for (final MapEntry(key: word, value: id) in _ids.entries) {
      final readings = _readings[id];
      if (readings == null || word.length < 2) continue;
      var times = 0;
      for (final r in readings.values) {
        times += r.times;
      }
      if (times > 3) continue;
      void attempt(String kind, Map<String, double> guess) {
        if (guess.isEmpty) return;
        tried.update(kind, (n) => n + 1, ifAbsent: () => 1);
        if (readings.containsKey(_best(guess))) {
          right.update(kind, (n) => n + 1, ifAbsent: () => 1);
        }
      }

      attempt('', _even(_behind[word]));
      if (word.length > 2 && _all.contains(word[0]) && _readings[_ids[word.substring(1)]] != null) {
        attempt(word[0], _joined(word));
      }
    }
    for (final MapEntry(key: kind, value: n) in tried.entries) {
      _right[kind] = ((right[kind] ?? 0) + 1) / (n + 2);
    }
  }

  static String _best(Map<String, double> guess) =>
      guess.entries.reduce((a, b) => b.value > a.value ? b : a).key;

  final Map<String, int> _ids;
  final Map<int, Map<String, _Count>> _readings;

  static const _all = {'ו', 'ה', 'ב', 'כ', 'ל', 'מ', 'ש'};
  static const _hard = {'ב', 'ג', 'ד', 'כ', 'פ', 'ת'};
  static const _throat = {'א', 'ה', 'ח', 'ע', 'ר'};
  static const _dagesh = '\u05BC';
  static const _shewa = '\u05B0', _hiriq = '\u05B4', _tsere = '\u05B5', _segol = '\u05B6';
  static const _patah = '\u05B7', _qamats = '\u05B8';

  /// The full vowel for each of the very short ones.
  static const _short = {'\u05B1': _segol, '\u05B2': _patah, '\u05B3': _qamats};

  /// Words without their prefix, as far as they were seen with one.
  final _behind = <String, Map<String, int>>{};

  /// How often each way to write a prefix was used before a letter.
  final _used = <String, int>{};

  void _learn(String word, List<String> marks, int times) {
    final prefix = word[0], stem = word.substring(1);
    for (final bare in _without(prefix, stem, marks)) {
      for (final (way, first, second) in _with(prefix, stem, bare)) {
        // Whether these letters have a dagesh depends on the word before.
        final same = prefix == 'ו' ? first == marks[0] : _less(first) == _less(marks[0]);
        if (!same || second != marks[1]) continue;
        final known = _readings[_ids[stem]]?.containsKey([bare, ...marks.skip(2)].join(','));
        if (known ?? false) {
          _used.update('$prefix${stem[0]}$way', (n) => n + times, ifAbsent: () => times);
        }
        final reading = [bare, ...marks.skip(2)].join(',');
        (_behind[stem] ??= {}).update(reading, (n) => n + times, ifAbsent: () => times);
        if (prefix == 'ו' && stem.length > 2 && _all.contains(stem[0])) {
          _learn(stem, reading.split(','), times);
        }
      }
    }
  }

  static String _less(String marks) => marks.replaceAll(_dagesh, '');
  static String _more(String marks) =>
      marks.contains(_dagesh) ? marks : String.fromCharCodes(_ordered([...marks.runes, 0x5BC]));

  /// What the first letter of [stem] may have had before [prefix] came.
  static Set<String> _without(String prefix, String stem, List<String> marks) {
    final now = marks[1];
    return {
      // Alone, these letters have a dagesh at the beginning.
      if (_hard.contains(stem[0])) _more(now) else _less(now),
      if (stem[0] == 'י' && now.isEmpty) _shewa,
    };
  }

  /// The ways to write [prefix] before [stem], whose first letter has the marks
  /// [bare]: the name of the way, the marks of the prefix and those of the letter.
  static List<(String, String, String)> _with(String prefix, String stem, String bare) {
    final next = stem[0], throat = _throat.contains(next);
    final short = _short.entries.where((e) => bare.contains(e.key)).firstOrNull?.value;
    final shewa = bare.contains(_shewa), quiet = shewa && next == 'י';
    final soft = _hard.contains(next) ? _less(bare) : bare;
    final doubled = throat ? bare : _more(bare);
    (String, String, String) article(String way, String own) => (
      way,
      own +
          switch (next) {
            'א' || 'ר' => _qamats,
            'ע' => bare.contains(_qamats) ? _segol : _qamats,
            'ח' when bare.contains(_qamats) => _segol,
            _ => _patah,
          },
      // No doubling of a yod that has no vowel.
      quiet ? bare : doubled,
    );
    switch (prefix) {
      case 'ו':
        return [
          if (quiet)
            ('and', _hiriq, _less(bare).replaceAll(_shewa, ''))
          else if (shewa || const {'ב', 'מ', 'פ', 'ו'}.contains(next))
            ('and', _dagesh, soft)
          else
            ('and', short ?? _shewa, soft),
          // As in "and he said".
          if (const {'י', 'ת', 'נ', 'א'}.contains(next))
            ('then', next == 'א' ? _qamats : _patah, quiet ? bare : doubled),
        ];
      case 'ב' || 'כ' || 'ל':
        final own = prefix == 'ל' ? '' : _dagesh;
        String mark(String vowel) => own.isEmpty ? vowel : _more(vowel);
        final (way, first, second) = article('the', '');
        return [
          if (quiet)
            ('a', mark(_hiriq), _less(bare).replaceAll(_shewa, ''))
          else
            ('a', mark(shewa ? _hiriq : short ?? _shewa), soft),
          (way, mark(first), second),
        ];
      case 'ה':
        return [article('the', '')];
      case 'מ':
        return [
          if (quiet)
            ('from', _hiriq, _less(bare).replaceAll(_shewa, ''))
          else
            ('from', throat ? _tsere : _hiriq, doubled),
        ];
      case 'ש':
        return [('that', '$_segol\u05C1', doubled)];
    }
    return const [];
  }

  /// The readings that [word], which was never seen, may have, and how likely
  /// each is. Empty if a guess would mostly be wrong.
  Map<String, double> readings(String word) {
    if (word.length < 2) return const {};
    var kind = word[0];
    var found = word.length > 2 && _all.contains(kind) ? _joined(word) : const <String, double>{};
    if (found.isEmpty) (kind, found) = ('', _even(_behind[word]));
    final right = _right[kind] ?? 0.5;
    if (found.isEmpty || found[_best(found)]! * right < _least) return const {};
    return {for (final e in found.entries) e.key: e.value * right};
  }

  static const _least = 0.25;

  Map<String, double> _joined(String word) {
    final prefix = word[0], stem = word.substring(1);
    final seen = _readings[_ids[stem]];
    var stems = _even(
      seen == null ? _behind[stem] : {for (final e in seen.entries) e.key: e.value.times},
    );
    if (stems.isEmpty && prefix == 'ו' && word.length > 3 && _all.contains(stem[0])) {
      stems = _joined(stem);
    }
    final out = <String, double>{};
    for (final MapEntry(key: reading, value: share) in stems.entries) {
      final marks = reading.split(',');
      if (marks.length != stem.length) continue;
      final ways = _with(prefix, stem, marks[0]);
      int used(String way) => (_used['$prefix${stem[0]}$way'] ?? 0) + 1;
      final all = ways.fold(0, (n, w) => n + used(w.$1));
      for (final (way, first, second) in ways) {
        final whole = [first, second, ...marks.skip(1)].join(',');
        out[whole] = (out[whole] ?? 0) + share * used(way) / all;
      }
    }
    return out;
  }

  static Map<String, double> _even(Map<String, int>? counts) {
    if (counts == null) return const {};
    final all = counts.values.fold(0, (a, b) => a + b);
    return {for (final e in counts.entries) e.key: e.value / all};
  }
}
