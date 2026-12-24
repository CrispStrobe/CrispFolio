import 'dart:typed_data';

import 'fold.dart';
import 'pack.dart';
import 'similar.dart';
import 'unicode.dart';
import 'words.dart';

part 'marks_quoted.dart';

/// The marks that a script can leave out and a reader would add: vowel points
/// in Hebrew, vowel signs in Arabic, accents and breathings in Greek.
///
/// Hebrew accents, meteg and the Quranic signs of recitation are not among
/// them. They follow a tradition, not the word, so only an edition can give
/// them.
const _addable = {
  'hebrew': {
    0x5B0, 0x5B1, 0x5B2, 0x5B3, 0x5B4, 0x5B5, 0x5B6, 0x5B7, 0x5B8, 0x5B9, 0x5BA, 0x5BB, 0x5BC, //
    0x5C1, 0x5C2, 0x5C7,
  },
  'arabic': {0x64B, 0x64C, 0x64D, 0x64E, 0x64F, 0x650, 0x651, 0x652, 0x670},
  'greek': {0x300, 0x301, 0x308, 0x313, 0x314, 0x342, 0x345},
};

/// Marks that are part of a letter: the hamza and madda of Arabic.
const _spelling = {0x653, 0x654, 0x655};

/// Signs inside words that are not letters: tatweel, joiners.
const _silent = {0x640, 0x200C, 0x200D};

/// Two ways to write the same point, one of them rare.
const _same = {0x5BA: 0x5B9, 0x5C7: 0x5B8};

/// Whether [Marker] can add marks to texts in [language].
bool hasOptionalMarks(String language) =>
    language.split('-').first != 'el' &&
    _addable.containsKey(familyOf(language)) &&
    language != 'cop';

/// A letter with its marks.
class _Letter {
  _Letter(this.written, this.key, this.marks, this.others);

  /// As it stands in the text.
  String written;

  /// The bare letter, or empty for signs that are not letters.
  final String key;

  /// The marks that could have been left out, in canonical order.
  final List<int> marks;

  /// Accents and signs of recitation, which only an edition can give.
  final List<int> others;
}

String _keyOf(List<_Letter> word) => [for (final l in word) l.key].join();

List<_Letter> _letters(String word, String family) {
  final clusters = <List<int>>[];
  for (final rune in word.runes) {
    if (isMark(rune) && clusters.isNotEmpty) {
      clusters.last.add(rune);
    } else {
      clusters.add([rune]);
    }
  }
  final addable = _addable[family]!;
  return [
    for (final cluster in clusters)
      () {
        final written = String.fromCharCodes(cluster), marks = <int>[], others = <int>[];
        final bare = <int>[];
        for (final (i, rune) in decompose(written).indexed) {
          if (addable.contains(rune)) {
            marks.add(_same[rune] ?? rune);
          } else if (i == 0 || _spelling.contains(rune)) {
            bare.add(rune == 0x671 ? 0x627 : rune);
          } else {
            others.add(rune);
          }
        }
        final silent = _silent.contains(cluster.first);
        return _Letter(
          written,
          silent ? '' : compose(String.fromCharCodes(bare)).toLowerCase(),
          _ordered(marks),
          others,
        );
      }(),
  ];
}

/// Unicode puts most marks in order by itself. Only between a Greek breathing
/// and an accent the order counts: the accent comes last.
List<int> _ordered(List<int> marks) {
  int rank(int m) => m == 0x300 || m == 0x301 || m == 0x342 ? m + 0x100 : m;
  return marks..sort((a, b) => rank(a).compareTo(rank(b)));
}

/// [text] without the marks that can be left out, everything else as it is.
String withoutMarks(String text, String language) {
  final addable = _addable[familyOf(language)];
  if (addable == null) return text;
  final out = <int>[];
  for (final rune in text.runes) {
    if (addable.contains(rune)) continue;
    // Greek letters come with their marks in one character.
    final parts = decompose(String.fromCharCode(rune));
    if (parts.any(addable.contains)) {
      out.addAll(compose(String.fromCharCodes(parts.where((p) => !addable.contains(p)))).runes);
    } else {
      out.add(rune);
    }
  }
  return String.fromCharCodes(out);
}

/// One way to mark a word.
class Reading {
  Reading(this.text, this.share);

  final String text;

  /// How likely it is, from 0 to 1. What is missing from 1 over all readings
  /// is for one that was never seen: the rarer the word, the more.
  final double share;
}

enum Marking {
  /// The marks of an edition that has the same words.
  quoted,

  /// The likeliest reading.
  added,

  /// The marks that were there are all that the word gets.
  kept,

  /// The word is not in the texts that were learnt from.
  unknown,
}

/// A word of a text that was marked, or the text between two words.
class MarkedWord {
  MarkedWord(this.original, this.text, this.marking, this.readings, {this.quoted});

  final String original, text;

  /// Null between words.
  final Marking? marking;

  /// The likeliest first. Empty unless [marking] is [Marking.added].
  final List<Reading> readings;

  /// Where the marks come from, if [marking] is [Marking.quoted].
  final Quoted? quoted;

  double get share => readings.isEmpty ? 0 : readings.first.share;
}

/// Adds marks to words by what stands in texts that have them. It knows only
/// words it has seen, and chooses between their readings by the words before
/// and after.
class Marker {
  Marker(this.language) : _family = familyOf(language) {
    if (!hasOptionalMarks(language)) throw ArgumentError.value(language, 'language');
  }

  final String language;
  final String _family;

  /// Numbers of the bare words.
  final _ids = <String, int>{};

  /// For each word its readings, and for each reading its number and how often
  /// it stands there. A reading is the marks of the letters, with commas.
  final _readings = <int, Map<String, _Count>>{};
  int _readingCount = 0;

  /// How often a reading stands after and before a word: number of the
  /// reading and of the word in one key.
  final _after = <int, int>{}, _before = <int, int>{};

  /// How often a last syllable has a grave (first) or an acute accent before
  /// each word, and in each word, where no pause follows. Before enclitics,
  /// and in question words, it stays acute.
  final _toneBefore = <int, (int, int)>{}, _toneIn = <int, (int, int)>{};

  /// For Hebrew: learnt marks on inseparable prefixes (`ו ה ב כ ל מ ש`) before
  /// a following letter, and stems observed behind a prefix.
  final _prefixMarks = <String, Map<String, int>>{};
  final _stripped = <String, Map<String, int>>{};

  /// Words learnt.
  int get words => _words;
  int _words = 0;

  int get differentWords => _readings.length;

  static const _none = -1;

  /// Below 2^53, so that browsers count alike.
  static int _pair(int reading, int word) => reading * 0x4000000 + word + 2;

  /// What learning needs to know of each form as it is written.
  final _seen = <String, _Form>{};

  _Form _form(String written) => _seen[written] ??= () {
    final word = _letters(written, _family), tone = _lastTone(word);
    final accents = tone < 0 ? const <int>[] : word[tone].marks;
    return _Form(
      _ids.putIfAbsent(_keyOf(word), () => _ids.length),
      _reading(word),
      letters: word.where((l) => l.key.isNotEmpty).length,
      marked: word.where((l) => l.marks.isNotEmpty).length,
      grave: accents.contains(_grave) ? 1 : 0,
      acute: accents.contains(_acute) ? 1 : 0,
      key: _keyOf(word),
    );
  }();

  /// Learns from a passage, if it is marked throughout. Returns whether it is.
  bool learn(String passage) {
    final matches = wordPattern.allMatches(passage).toList();
    final words = [for (final m in matches) _form(m[0]!)];
    var letters = 0, marked = 0, wordsMarked = 0;
    for (final word in words) {
      letters += word.letters;
      marked += word.marked;
      if (word.marked > 0) wordsMarked++;
    }
    final greek = _family == 'greek';
    if (words.isEmpty || (greek ? wordsMarked < words.length * 0.6 : marked < letters * 0.4)) {
      return false;
    }
    for (final (i, word) in words.indexed) {
      // In a pointed text, a word without points is one that the edition left
      // so on purpose, such as a Hebrew word that is not read as written.
      if (!greek && word.letters > 1 && word.marked == 0) continue;
      _words++;
      final count = word.count ??= (_readings[word.id] ??= {}).putIfAbsent(
        word.reading,
        () => _Count(_readingCount++),
      );
      count.times++;
      if (_family == 'hebrew' && word.letters >= 3) _learnHebrewPrefix(word.key, word.reading);
      final last = i + 1 == words.length;
      _increase(_after, _pair(count.number, i == 0 ? _none : words[i - 1].id));
      _increase(_before, _pair(count.number, last ? _none : words[i + 1].id));
      if (greek && !last && word.grave + word.acute > 0) {
        if (!_noPause(passage, matches[i], matches[i + 1])) continue;
        for (final (map, id) in [(_toneBefore, words[i + 1].id), (_toneIn, word.id)]) {
          final (grave, acute) = map[id] ?? (0, 0);
          map[id] = (grave + word.grave, acute + word.acute);
        }
      }
    }
    return true;
  }

  static void _increase(Map<int, int> map, int key) => map[key] = (map[key] ?? 0) + 1;

  static void _bump(Map<String, Map<String, int>> table, String key, String value) {
    final inner = table[key] ??= {};
    inner[value] = (inner[value] ?? 0) + 1;
  }

  static const _hebrewPrefixes = {'ו', 'ה', 'ב', 'כ', 'ל', 'מ', 'ש'};
  static const _begadkefat = {'ב', 'ג', 'ד', 'כ', 'פ', 'ת'};
  static const _dageshPrefixes = {'ה', 'מ', 'ש'};
  static const _defaultHebrewPrefix = {
    'ו': '\u05B0',
    'ה': '\u05B7',
    'ב': '\u05B0',
    'כ': '\u05B0',
    'ל': '\u05B0',
    'מ': '\u05B4',
    'ש': '\u05B6',
  };

  /// Records prefix pointing and the stem beneath an inseparable Hebrew prefix
  /// so words seen only with or only without a prefix can still be pointed.
  void _learnHebrewPrefix(String key, String reading) {
    final marks = reading.split(',');
    if (key.length != marks.length) return;
    void record(String wordKey, List<String> wordMarks) {
      if (wordKey.length < 3) return;
      final prefix = wordKey[0];
      if (!_hebrewPrefixes.contains(prefix)) return;
      final next = wordKey[1];
      _bump(_prefixMarks, '$prefix:$next', wordMarks[0]);
      _bump(_prefixMarks, '$prefix:', wordMarks[0]);
      final stemKey = wordKey.substring(1);
      final stemMarks = wordMarks.sublist(1);
      // Remove dagesh forte induced by ה/מ/ש on non-begadkefat letters.
      if (_dageshPrefixes.contains(prefix) && !_begadkefat.contains(next)) {
        stemMarks[0] = stemMarks[0].replaceAll('\u05BC', '');
      }
      _bump(_stripped, stemKey, stemMarks.join(','));
      if (prefix == 'ו' && stemKey.length >= 3 && _hebrewPrefixes.contains(stemKey[0])) {
        record(stemKey, stemMarks);
      }
    }

    record(key, marks);
  }

  String _bestPrefixMark(String prefix, String nextKey) {
    Map<String, int>? options = _prefixMarks['$prefix:$nextKey'] ?? _prefixMarks['$prefix:'];
    if (options == null || options.isEmpty) return _defaultHebrewPrefix[prefix] ?? '';
    return (options.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
  }

  /// Fallback for Hebrew words seen only without a leading prefix, or seen only
  /// behind one.
  MarkedWord? _restoreHebrewPrefix(String original, List<_Letter> word, bool marked) {
    final key = _keyOf(word);
    if (key.length < 2) return null;
    final candidates = <String, double>{};

    void addStem(List<String> prefixes, String stemKey) {
      final stemId = _ids[stemKey];
      final Map<String, int>? stemReadings = stemId != null && _readings[stemId] != null
          ? {for (final e in _readings[stemId]!.entries) e.key: e.value.times}
          : _stripped[stemKey];
      if (stemReadings == null || stemReadings.isEmpty) return;
      final prefixMarks = <String>[];
      var rest = stemKey;
      for (var i = prefixes.length - 1; i >= 0; i--) {
        prefixMarks.insert(0, _bestPrefixMark(prefixes[i], rest[0]));
        rest = '${prefixes[i]}$rest';
      }
      for (final MapEntry(key: stemReading, value: count) in stemReadings.entries) {
        final stemMarks = stemReading.split(',');
        // Begadkefat letters lose dagesh lene behind vocalic prefixes (ו/ב/כ/ל).
        if (!_dageshPrefixes.contains(prefixes.last) &&
            _begadkefat.contains(stemKey[0]) &&
            stemMarks.isNotEmpty) {
          stemMarks[0] = stemMarks[0].replaceAll('\u05BC', '');
        }
        final full = [...prefixMarks, ...stemMarks];
        if (!_agrees(word, full)) continue;
        final joined = full.join(',');
        candidates[joined] = (candidates[joined] ?? 0) + count;
      }
    }

    // 1. Word has a prefix whose stem was learnt bare (or under another prefix).
    if (key.length >= 3 && _hebrewPrefixes.contains(key[0])) {
      addStem([key[0]], key.substring(1));
      if (candidates.isEmpty &&
          key.length >= 4 &&
          key[0] == 'ו' &&
          _hebrewPrefixes.contains(key[1])) {
        addStem([key[0], key[1]], key.substring(2));
      }
    }

    // 2. Bare word seen only behind an inseparable prefix.
    if (candidates.isEmpty) {
      if (_stripped[key] case final fromPrefix?) {
        for (final MapEntry(key: reading, value: count) in fromPrefix.entries) {
          if (!_agrees(word, reading.split(','))) continue;
          candidates[reading] = (candidates[reading] ?? 0) + count;
        }
      }
    }

    if (candidates.isEmpty) return null;
    // Discount inferred readings so they stay clearly less certain than exact hits.
    final total = candidates.values.reduce((a, b) => a + b);
    final sum = total * 1.5 + 0.5;
    final sorted = candidates.entries.toList()
      ..sort((a, b) {
        final byScore = b.value.compareTo(a.value);
        return byScore != 0 ? byScore : a.key.compareTo(b.key);
      });
    final found = [
      for (final e in sorted) Reading(_write(word, e.key.split(','), grave: false), e.value / sum),
    ];
    final text = found.first.text;
    return MarkedWord(
      original,
      text,
      marked && text == original ? Marking.kept : Marking.added,
      found,
    );
  }

  static bool _noPause(String text, Match word, Match next) =>
      text.substring(word.end, next.start).trim().isEmpty;

  /// The letter that has the accent if the last syllable has one, or -1.
  /// An elided word has lost its last syllable.
  static int _lastTone(List<_Letter> word) => word.any((l) => _elision.contains(l.key))
      ? -1
      : word.lastIndexWhere((l) => _greekVowels.contains(l.key));

  /// A grave accent is an acute one that another word follows, so it is learnt
  /// as such.
  static String _reading(List<_Letter> word) => [
    for (final l in word)
      if (l.key.isNotEmpty)
        String.fromCharCodes(_ordered([for (final m in l.marks) m == _grave ? _acute : m])),
  ].join(',');

  /// The words of [text] with their marks, and what stands between them. The
  /// `original` parts joined are [text] itself.
  ///
  /// Words in [quoted], which [quotedIn] finds for the same text, take the
  /// marks of their edition, with [accents] also its Hebrew accents or signs of
  /// recitation.
  List<MarkedWord> restore(String text, {List<Quoted> quoted = const [], bool accents = false}) {
    final printed = <int, (Quoted, List<_Letter>)>{
      for (final q in quoted)
        for (final (i, word) in q._words.indexed)
          if (word != null) q.first + i: (q, word),
    };
    final out = <MarkedWord>[];
    final matches = wordPattern.allMatches(text).toList();
    final words = [for (final m in matches) _letters(m[0]!, _family)];
    const unseen = -2;
    final ids = [for (final w in words) _ids[_keyOf(w)] ?? unseen];
    var at = 0;
    for (final (i, m) in matches.indexed) {
      if (m.start > at) out.add(_between(text.substring(at, m.start)));
      at = m.end;
      final next = i + 1 < words.length ? matches[i + 1] : null;
      final noPause = next != null && _noPause(text, m, next);
      if (printed[i] case (final from, final edition)) {
        final marks = _reading(edition).split(',');
        if (_agrees(words[i], marks)) {
          // The end of a quotation may stand before a pause here and not there.
          final last = i + 1 == from.first + from.count;
          final grave = last
              ? _turnsGrave(ids[i], next == null ? _none : ids[i + 1], noPause: noPause)
              : _lastTone(edition) >= 0 && edition[_lastTone(edition)].marks.contains(_grave);
          final written = _write(
            words[i],
            marks,
            grave: grave,
            others: accents
                ? [
                    for (final l in edition)
                      if (l.key.isNotEmpty) l.others,
                  ]
                : null,
          );
          out.add(MarkedWord(m[0]!, written, Marking.quoted, const [], quoted: from));
          continue;
        }
      }
      out.add(
        _restore(
          m[0]!,
          words[i],
          ids[i],
          i == 0 ? _none : ids[i - 1],
          next == null ? _none : ids[i + 1],
          noPause: noPause,
        ),
      );
    }
    if (at < text.length) out.add(_between(text.substring(at)));
    return out;
  }

  MarkedWord _between(String text) => MarkedWord(text, text, null, const []);

  MarkedWord _restore(
    String original,
    List<_Letter> word,
    int id,
    int before,
    int after, {
    required bool noPause,
  }) {
    final marked = word.any((l) => l.marks.isNotEmpty);
    final readings = _readings[id];
    if (readings == null) {
      if (_family == 'hebrew') {
        if (_restoreHebrewPrefix(original, word, marked) case final inferred?) return inferred;
      }
      return MarkedWord(original, original, marked ? Marking.kept : Marking.unknown, const []);
    }
    int total(Iterable<int?> counts) => counts.fold(0, (sum, n) => sum + (n ?? 0));
    final all = total(readings.values.map((r) => r.times));
    final afterAll = total(readings.values.map((r) => _after[_pair(r.number, before)]));
    final beforeAll = total(readings.values.map((r) => _before[_pair(r.number, after)]));
    final scores = <String, double>{};
    for (final MapEntry(key: reading, value: count) in readings.entries) {
      if (!_agrees(word, reading.split(','))) continue;
      // The share of the reading, times how much likelier each neighbour makes
      // it, as if that neighbour had been seen once more with the usual share.
      final share = count.times / all;
      scores[reading] =
          ((_after[_pair(count.number, before)] ?? 0) + share) /
          (afterAll + 1) *
          ((_before[_pair(count.number, after)] ?? 0) + share) /
          (beforeAll + 1) /
          share;
    }
    if (scores.isEmpty) return MarkedWord(original, original, Marking.kept, const []);
    if (_family == 'arabic') _joinSukuns(scores);
    final sum = scores.values.reduce((a, b) => a + b) * (all + 0.5) / all;
    final sorted = scores.entries.toList()
      ..sort((a, b) {
        final byScore = b.value.compareTo(a.value);
        return byScore != 0 ? byScore : a.key.compareTo(b.key);
      });
    final grave = _turnsGrave(id, after, noPause: noPause);
    final found = [
      for (final e in sorted) Reading(_write(word, e.key.split(','), grave: grave), e.value / sum),
    ];
    final text = found.first.text;
    return MarkedWord(
      original,
      text,
      marked && text == original ? Marking.kept : Marking.added,
      found,
    );
  }

  /// Some Arabic editions leave out the sign for "no vowel" in places. That is
  /// no other reading: the one with the most signs stands for all of them.
  static void _joinSukuns(Map<String, double> scores) {
    final fullest = <String, String>{};
    for (final reading in scores.keys.toList()..sort((a, b) => b.length.compareTo(a.length))) {
      final first = fullest.putIfAbsent(reading.replaceAll('\u0652', ''), () => reading);
      if (first != reading) scores[first] = scores[first]! + scores.remove(reading)!;
    }
  }

  bool _turnsGrave(int word, int next, {required bool noPause}) =>
      noPause && !_staysAcute(_toneBefore[next]) && !_staysAcute(_toneIn[word]);

  static bool _staysAcute((int, int)? tones) => tones != null && tones.$2 > tones.$1;

  /// Whether [marks] has all that [word] has already.
  static bool _agrees(List<_Letter> word, List<String> marks) {
    var i = 0;
    for (final l in word) {
      if (l.key.isEmpty) continue;
      final there = marks[i++].runes;
      if (!l.marks.every((m) => there.contains(m == _grave ? _acute : m))) return false;
    }
    return true;
  }

  static String _write(
    List<_Letter> word,
    List<String> marks, {
    required bool grave,
    List<List<int>>? others,
  }) {
    final out = StringBuffer();
    final tone = grave ? _lastTone(word) : -1;
    var i = 0;
    for (final (at, l) in word.indexed) {
      final had = [for (final m in l.marks) m == _grave ? _acute : m];
      final added = [
        if (l.key.isNotEmpty)
          for (final m in marks[i].runes)
            if (!had.contains(m)) m == _acute && at == tone ? _grave : m,
        if (l.key.isNotEmpty && others != null && l.others.isEmpty) ...others[i],
      ];
      if (l.key.isNotEmpty) i++;
      out.write(added.isEmpty ? l.written : _add(l, added));
    }
    return out.toString();
  }

  /// The letter with all its marks in order.
  static String _add(_Letter l, List<int> added) => compose(
    String.fromCharCodes([
      for (final rune in decompose(l.written))
        if (!l.marks.contains(rune)) rune,
      ..._ordered([...l.marks, ...added]),
    ]),
  );

  static const _grave = 0x300, _acute = 0x301;
  static const _greekVowels = {'α', 'ε', 'η', 'ι', 'ο', 'υ', 'ω'};
  static const _elision = {'᾽', '’', 'ʼ', "'"};
}

/// A written form, marks included.
class _Form {
  _Form(
    this.id,
    this.reading, {
    required this.letters,
    required this.marked,
    required this.grave,
    required this.acute,
    required this.key,
  });

  /// Number of the bare word.
  final int id;
  final String reading;
  final String key;

  /// Letters, those with marks, and the accents on the last syllable.
  final int letters, marked, grave, acute;
  _Count? count;
}

/// How often a reading was seen, and its number.
class _Count {
  _Count(this.number);

  final int number;
  int times = 0;
}
