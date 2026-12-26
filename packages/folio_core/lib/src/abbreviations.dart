import 'dart:math' as math;
import 'dart:typed_data';

import 'pack.dart';
import 'unicode.dart';

/// What a letter with a sign over it can stand for, beside itself and, if it is a vowel,
/// itself and `m` or `n`. Some are other signs that a program took for this one: the old
/// `ct` and `cū` look like `ã` to it, and `ẽ` like `č`.
const _meanings = {
  'a': ['ct', 'cta', 'um', 'un'],
  'c': ['e', 'em', 'en', 't'],
  'd': ['ct', 'c'],
  'o': ['u', 'un'],
  't': ['tur', 'ter', 'ti'],
  'u': ['o', 'on'],
};

/// Words that are a `q` with a sign, often read as `g`. Longer ones begin or end so.
const _ofQ = ['quam', 'que', 'quod', 'quae', 'qui', 'quia', 'qua', 'quo', 'quem', 'quan', 'quid'];

/// What two letters with a sign over one of them can be at the beginning: `õe` is `omne`,
/// `oẽs` is `omnes` and `eẽ` is `esse`.
const _short = {
  'oe': ['omne', 'omnem'],
  'oc': ['omne'],
  'ee': ['esse'],
};

const _vowels = 'aeiou';

/// What a sign stands for in a word, and how [usual] that is before anything is known.
typedef _Way = ({String sign, String meaning, double usual});

class _Reading {
  _Reading(this.word, this.ways);

  final String word;
  final List<_Way> ways;
}

/// The letters of a word as they are compared: small, `u` for `v` and `i` for `j`, without
/// signs. [signs] has the letter as printed where it has one.
typedef _Letters = ({List<String> letters, List<String> signs});

_Letters? _lettersOf(String word) {
  final letters = <String>[], signs = <String>[];
  for (final rune in compose(word).toLowerCase().runes) {
    final printed = String.fromCharCode(rune);
    switch (printed) {
      case 'æ' || 'œ':
        letters.addAll([printed == 'æ' ? 'a' : 'o', 'e']);
        signs.addAll(['', '']);
        continue;
      case 'ß':
        letters.addAll(['s', 's']);
        signs.addAll(['', '']);
        continue;
    }
    if (_plain(rune) case final letter?) {
      letters.add(letter);
      signs.add(rune > 127 ? printed : '');
    } else if (_letter.hasMatch(printed)) {
      return null;
    }
  }
  return letters.isEmpty ? null : (letters: letters, signs: signs);
}

/// The letter without its sign, or null if that is none of the Latin ones.
String? _plain(int rune) {
  final first = decompose(String.fromCharCode(rune)).first;
  final letter = switch (first) {
    0x111 || 0xf0 => 'd',
    0x131 || 0x6a => 'i',
    0x142 => 'l',
    0xf8 => 'o',
    0x76 => 'u',
    _ => String.fromCharCode(first),
  };
  final code = letter.codeUnitAt(0);
  return code >= 0x61 && code <= 0x7a ? letter : null;
}

String _compared(String word) => _lettersOf(word)?.letters.join() ?? '';

/// Whether [word] has a letter with a sign, which can stand for others left out.
bool _hasSign(String word) => _signed.hasMatch(compose(word));

final _letter = RegExp(r'\p{L}', unicode: true);
final _signed = RegExp(r'(?![æœÆŒßſ\x00-\x7f])[\p{L}\p{M}]', unicode: true);

/// Finds the words that old Latin prints abbreviate: `cōtractū` is `contractum`.
///
/// It looks for all the words that a sign can stand for, and takes the one that other
/// Latin texts have most often between the words next to it. How often a sign stands for
/// what, it learns from the print itself: in one that a program has read, the same sign
/// comes out as `ã`, `å` or `ä`.
class _Expander {
  _Expander(Iterable<Pack> reference, this.printed) {
    for (final pack in reference) {
      final text = pack.layer('text')!;
      var before = -1;
      for (var t = 0; t < pack.tokenCount; t++) {
        final word = _known.putIfAbsent(text.value(t), () => _compared(text.value(t)));
        if (word.isEmpty) continue;
        final number = _number(word);
        _times[number]++;
        _size++;
        if (before >= 0) {
          _pairs.update(before * _pairing + number, (n) => n + 1, ifAbsent: () => 1);
        }
        before = number;
      }
    }
    // A pair that was there only once says nothing.
    _pairs
      ..removeWhere((_, n) => n < 2)
      ..forEach((pair, n) => _before.update(pair ~/ _pairing, (v) => v + n, ifAbsent: () => n));
    // Words of its own, too: `contractum` and `maximitas` are hardly anywhere else.
    final own = <String, int>{};
    for (final word in printed) {
      if (_hasSign(word)) continue;
      own.update(_compared(word), (n) => n + 1, ifAbsent: () => 1);
    }
    own.forEach((word, n) {
      if (n >= 2 && word.isNotEmpty) _times[_number(word)] += n;
    });
    final often = math.max(3, _size ~/ 300000);
    _numbers.forEach((word, number) {
      if (_times[number] < 2) return;
      for (var end = word.length; end > 0 && _beginnings.add(word.substring(0, end)); end--) {}
      if (_times[number] >= often) (_frequent[word[0]] ??= []).add(word);
    });
  }

  final List<String> printed;

  static const _pairing = 1 << 24;
  final _known = <String, String>{};
  final _numbers = <String, int>{};
  final _times = <int>[];
  final _pairs = <int, int>{};

  /// How many pairs begin with each word.
  final _before = <int, int>{};
  final _beginnings = <String>{};

  /// Frequent words by their first letter.
  final _frequent = <String, List<String>>{};
  var _size = 0;

  /// How often each sign was found to stand for each of its meanings.
  var _found = <String, Map<String, int>>{};
  var _all = <String, int>{};

  int _number(String word) => _numbers.putIfAbsent(word, () {
    _times.add(0);
    return _times.length - 1;
  });

  bool _isWord(String word) => switch (_numbers[word]) {
    final number? => _times[number] >= 2,
    _ => false,
  };

  /// What [word] can be.
  List<_Reading> _readings(String word) {
    final parts = _lettersOf(word);
    if (parts == null || parts.letters.length > 24) return const [];
    final (:letters, :signs) = parts;
    final length = letters.length, found = <String, List<_Way>>{}, ways = <_Way>[];

    void read(String made, int at) {
      if (at == length) {
        if (_isWord(made) && ways.length < (found[made]?.length ?? 99)) found[made] = [...ways];
        return;
      }
      void take(String next, {_Way? way, int letters = 1}) {
        if (!_beginnings.contains(made + next)) return;
        if (way != null) ways.add(way);
        read(made + next, at + letters);
        if (way != null) ways.removeLast();
      }

      final letter = letters[at], sign = signs[at];
      void mean(String meaning, {double usual = .03}) {
        final way = sign.isEmpty ? null : (sign: sign, meaning: meaning, usual: usual);
        take(meaning, way: way);
        // A long s is read as f, and v as y.
        if (letter == 'f') take('s${meaning.substring(1)}', way: way);
        if (letter == 'y') take('u${meaning.substring(1)}', way: way);
      }

      mean(letter, usual: .3);
      if (sign.isNotEmpty) {
        if (_vowels.contains(letter)) {
          mean('${letter}m', usual: .3);
          mean('${letter}n', usual: .3);
        }
        for (final meaning in _meanings[letter] ?? const <String>[]) {
          mean(meaning);
        }
        if (letter == 'a' && at + 1 < length && letters[at + 1] == 't') mean('c');
      }
      if (at == 0 && length > 1 && (sign + signs[1]).isNotEmpty) {
        final both = letter + letters[1];
        for (final whole in _short[both] ?? const <String>[]) {
          take(whole, way: (sign: '$both~', meaning: whole, usual: .03), letters: 2);
        }
      }
      if (letter == 'q' || letter == 'g') {
        if (sign.isNotEmpty) {
          for (final meaning in _ofQ) {
            take(meaning, way: (sign: '$letter~', meaning: meaning, usual: .03));
          }
        } else if (at + 1 < length && signs[at + 1].isNotEmpty) {
          final vowel = letters[at + 1];
          if (_vowels.contains(vowel)) {
            for (final meaning in _ofQ) {
              take(meaning, way: (sign: 'q~', meaning: '$vowel $meaning', usual: .03), letters: 2);
            }
          }
        } else if (at > 0 && at + 1 == length) {
          for (final meaning in const ['que', 'quam']) {
            take(meaning, way: (sign: 'q;', meaning: meaning, usual: .03));
          }
        }
        if (at == 0 && letter == 'g' && sign.isEmpty) {
          take('q', way: (sign: 'g', meaning: 'q', usual: .03));
        }
      }
    }

    read('', 0);
    // An `i` with a stroke for its dot needs no word to be known.
    if (found.isEmpty &&
        length > 3 &&
        !letters.contains('f') &&
        [for (var i = 0; i < length; i++) signs[i].isEmpty || letters[i] == 'i'].every((s) => s)) {
      found[letters.join()] = [
        for (final sign in signs)
          if (sign.isNotEmpty) (sign: sign, meaning: 'i', usual: .3),
      ];
    }
    if (length <= 9) _leftOut(parts, found);
    return [for (final MapEntry(:key, :value) in found.entries) _Reading(key, value)];
  }

  /// Letters left out before or after a consonant with a sign, as in `oĩm` and `eñ`.
  void _leftOut(_Letters parts, Map<String, List<_Way>> found) {
    final (:letters, :signs) = parts;
    final at = [
      for (var i = 0; i < letters.length; i++)
        if (signs[i].isNotEmpty && 'nmprstbl'.contains(letters[i])) i,
    ].firstOrNull;
    if (at == null) return;
    String pattern(int from, int to) => [
      for (var i = from; i < to; i++)
        switch (letters[i]) {
          'f' => '[fs]',
          'y' => '[uy]',
          final l => '$l${signs[i].isNotEmpty && _vowels.contains(l) ? '[mn]?' : ''}',
        },
    ].join();
    final matcher = RegExp(
      '^${pattern(0, at)}([a-z]{0,4})${letters[at]}([a-z]{0,4})${pattern(at + 1, letters.length)}\$',
    );
    for (final first in {letters[0], if (letters[0] == 'f') 's'}) {
      for (final word in _frequent[first] ?? const <String>[]) {
        if (word.length < letters.length || word.length > letters.length + 5) continue;
        if (found.containsKey(word)) continue;
        final m = matcher.firstMatch(word);
        if (m == null || m[1]!.isNotEmpty && m[2]!.isNotEmpty) continue;
        found[word] = [(sign: signs[at], meaning: '${m[1]}_${m[2]}', usual: .002)];
      }
    }
  }

  /// How likely the signs have these meanings.
  double _likely(_Reading reading) {
    var sum = 0.0;
    for (final (:sign, :meaning, :usual) in reading.ways) {
      sum += math.log(((_found[sign]?[meaning] ?? 0) + 20 * usual) / ((_all[sign] ?? 0) + 20));
    }
    return sum;
  }

  /// How likely [word] follows [before].
  double _follows(int before, int word) {
    final alone = ((word < 0 ? 0 : _times[word]) + .1) / math.max(1, _size);
    final pairs = _before[before];
    if (pairs == null || word < 0) return math.log(alone);
    return math.log(.7 * (_pairs[before * _pairing + word] ?? 0) / pairs + .3 * alone);
  }

  /// The word for each of [printed] that has a sign and is clear, as [_compared] has it.
  List<String?> expand() {
    final readings = <String, List<_Reading>>{
      for (final word in {...printed})
        if (_hasSign(word)) word: _readings(word),
    };
    final plain = <String, _Reading>{};
    final choices = [
      for (final word in printed)
        switch (readings[word]) {
          final some? when some.isNotEmpty => some,
          _ => [plain[word] ??= _Reading(_compared(word), const [])],
        },
    ];
    var best = <_Reading>[];
    for (var round = 0; round < 3; round++) {
      best = _path(choices);
      _found = {};
      _all = {};
      for (final reading in best) {
        for (final (:sign, :meaning, usual: _) in reading.ways) {
          (_found[sign] ??= {}).update(meaning, (n) => n + 1, ifAbsent: () => 1);
          _all.update(sign, (n) => n + 1, ifAbsent: () => 1);
        }
      }
    }
    final out = List<String?>.filled(printed.length, null);
    for (final (i, chosen) in best.indexed) {
      final some = readings[printed[i]];
      if (some == null || some.isEmpty) continue;
      final before = i == 0 ? -1 : _numbers[best[i - 1].word] ?? -1;
      final next = i + 1 == best.length ? -1 : _numbers[best[i + 1].word] ?? -1;
      double value(_Reading r) {
        final word = _numbers[r.word] ?? -1;
        return _likely(r) + _follows(before, word) + (next < 0 ? 0 : _follows(word, next));
      }

      final other = [
        for (final r in some)
          if (r != chosen) value(r),
      ].fold(double.negativeInfinity, math.max);
      // Another word that comes as near leaves it open, as with `formā` and `forma`.
      if (value(chosen) - other >= 1) out[i] = chosen.word;
    }
    return out;
  }

  /// The likeliest way through all [choices].
  List<_Reading> _path(List<List<_Reading>> choices) {
    var now = {-1: 0.0};
    final from = <Map<int, (_Reading, int)>>[];
    for (final some in choices) {
      final next = <int, double>{}, back = <int, (_Reading, int)>{};
      var rated = [for (final r in some) (r, some.length == 1 ? 0.0 : _likely(r))];
      if (rated.length > 12) {
        double alone((_Reading, double) r) => r.$2 + _follows(-1, _numbers[r.$1.word] ?? -1);
        rated = (rated..sort((a, b) => alone(b).compareTo(alone(a)))).sublist(0, 12);
      }
      for (final (index, (reading, likely)) in rated.indexed) {
        // Two words that nobody has are told apart by their place.
        final word = _numbers[reading.word] ?? -1 - index;
        var top = double.negativeInfinity, by = -1;
        now.forEach((before, value) {
          final all = value + _follows(before, word);
          if (all > top) (top, by) = (all, before);
        });
        next[word] = top + likely;
        back[word] = (reading, by);
      }
      final most = next.values.fold(double.negativeInfinity, math.max);
      now = {
        for (final MapEntry(:key, :value) in next.entries)
          if (value > most - 14) key: value - most,
      };
      from.add(back);
    }
    final out = <_Reading>[];
    if (from.isEmpty) return out;
    var at = now.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    for (final back in from.reversed) {
      final (reading, before) = back[at]!;
      out.add(reading);
      at = before;
    }
    return out.reversed.toList();
  }
}

/// [word] with the letters and capitals of [printed], as far as both have them:
/// `uniuersum` for `Vniuersũ` is `Vniuersum`.
String _spelled(String word, String printed) {
  final letters = [for (final r in compose(printed).runes) String.fromCharCode(r)];
  final out = StringBuffer();
  var at = 0;
  for (var i = 0; i < word.length;) {
    final next = at < letters.length ? letters[at] : '';
    final small = next.toLowerCase();
    if (small == 'æ' && word.startsWith('ae', i) || small == 'œ' && word.startsWith('oe', i)) {
      out.write(next);
      at++;
      i += 2;
      continue;
    }
    final plain = next.isEmpty ? null : _plain(small.runes.first);
    if (plain == word[i]) {
      final kept = small == 'v' || small == 'j' ? small : plain!;
      out.write(next == small ? kept : kept.toUpperCase());
      at++;
    } else {
      out.write(word[i]);
      // Another letter stands there, as with the long s, and not one left out.
      if (plain == 'f' && word[i] == 's' || plain == 'y' && word[i] == 'u') at++;
    }
    i++;
  }
  final made = '$out';
  final large = printed.length > 1 && printed == printed.toUpperCase();
  if (large) return made.toUpperCase();
  final first = letters.first;
  return first == first.toLowerCase() ? made : made[0].toUpperCase() + made.substring(1);
}

/// Whether [pack] is an old Latin print with abbreviations that [writeOutAbbreviations] has
/// not written out. Some strokes are in many texts, over foreign names above all.
bool hasAbbreviations(Pack pack) {
  if (pack.info.language.split('-').first != 'la') return false;
  if (pack.info.notes.contains(abbreviationNote)) return false;
  final text = pack.layer('text')!;
  final step = math.max(1, pack.tokenCount ~/ 20000);
  var words = 0, strokes = 0;
  for (var t = 0; t < pack.tokenCount; t += step) {
    words++;
    if (_stroke.hasMatch(compose(text.value(t)))) strokes++;
  }
  // Where nearly every other word has one, they are the long vowels of a schoolbook.
  return strokes * 50 > words && strokes * 5 < words * 2;
}

/// A vowel or `q` with a tilde, a line or what a program takes for one.
final _stroke = RegExp('[aeiouqAEIOUQ][\u0303\u0304\u0305]|[ãẽĩõũāēīōūűőå]', caseSensitive: false);

/// How many words [writeOutAbbreviations] has written out in [pack].
int wordsWrittenOut(Pack pack) {
  final text = pack.layer('text')!, edition = pack.layer(editionLayer);
  if (edition == null) return 0;
  var words = 0;
  for (var t = 0; t < pack.tokenCount; t++) {
    if (_hasSign(text.value(t)) && edition.value(t) != text.value(t)) words++;
  }
  return words;
}

/// Stands in the notes of a text whose abbreviations [writeOutAbbreviations] has written out.
const abbreviationNote =
    'A program wrote out the abbreviations of the print by other Latin texts. What is printed '
    'is kept beside them.';

/// [pack], an old Latin print, with an [editionLayer] in which abbreviations are written
/// out: `cōtractū` is `contractum` there. Which words there are, and which ones follow each
/// other, the texts [reference] tell. Where two words are as likely, what is printed stays.
Uint8List writeOutAbbreviations(Pack pack, Iterable<Pack> reference) {
  final text = pack.layer('text')!, edition = pack.layer(editionLayer);
  final printed = [for (var t = 0; t < pack.tokenCount; t++) text.value(t)];
  final words = _Expander(reference, printed).expand();
  final builder = PackBuilder.from(
    pack,
    info: pack.info.withNotes([
      for (final note in pack.info.notes)
        if (note != abbreviationNote) note,
      abbreviationNote,
    ]),
  );
  builder.layer(editionLayer, [
    for (final (t, word) in words.indexed)
      if (word != null)
        _spelled(word, printed[t])
      else if ((edition?.value(t) ?? '').isNotEmpty)
        edition!.value(t)
      else
        printed[t],
  ]);
  return builder.build();
}
