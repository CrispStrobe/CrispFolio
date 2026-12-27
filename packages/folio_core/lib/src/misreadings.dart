import 'dart:math' as math;
import 'dart:typed_data';

import 'pack.dart';

/// What programs that read print take for one another: what they read, and what is
/// printed. No letter is only added or left out, as that makes one form of a word
/// from another, and those are not mistakes.
const _alike = '''
ı:i ı:t ı:r ı:l u:n n:u c:e e:c o:e e:o i:l l:i l:t t:l f:s s:f f:l l:f f:t t:f f:i i:f l:s i:t t:i
i:r r:i r:t t:r r:n n:r b:h h:b k:h h:k b:l h:l r:v v:r v:y y:v w:v g:z z:g x:k a:u u:a j:i é:e ë:e
è:e à:a ä:a a:ä ö:o o:ö ü:u u:ü ä:ü ü:ä fs:ß ls:ß lf:ß lß:ß ils:ß fs:ss li:h lı:h ii:h il:h ii:ü il:ü
ıı:ü u:ti ü:ti u:ii n:ii uı:m av:w vv:w ni:m in:m nı:m ın:m rn:m iu:m ui:m nn:m im:un m:in m:ni m:rn
lı:b li:b lc:k ic:k lı:k li:k lk:k cl:d d:cl fl:s fl:ß sl:st ft:st fi:si fc:sc lt:st gc:ge cn:en cr:er
ıi:i iı:i ch:eh eh:ch cb:ch oh:ch uf:n tı:n rı:n rı:u il:n iı:u iı:n ıı:u ıı:n ıi:n li:n ln:in lu:in lm:im jn:in
jm:im ij:y hi:lu tz:z ll:il hh:bh ﬁ:fi ﬂ:fl fch:sch lch:sch cli:ch clı:ch fl:fi s:l
8:s 5:s 0:o 1:i 1:l 1:t 2:æ x:æ z:s z:x x:s g:s s:g c:g g:c o:c c:o o:q w:tu w:ti w:m ll:tt in:tu a:n
n:a s:a a:s d:t t:s a:o o:a o:u u:o y:u ſ:i g:a e:s s:e b:d d:b m:w j:z ro:w fd:sch h:ch
ii:u ii:n iii:m u:ll mn:um it:n tt:n ti:n li:u
í:i ì:i î:i z:æ e:æ s:æ a:æ œ:æ æ:œ e:œ ſ:f ſ:s ſ:fi ſi:ffi ſl:ffi ſſ:ff ſf:ff fſ:ff ſſ:ss''';

/// The same for Greek print, breathings and accents among them. `ῤῥ` for `ρρ` is a spelling
/// and no mistake, nor is a grave accent for an acute one.
const _alikeInGreek = '''
χ:κ κ:χ δ:β β:δ θ:β β:θ θ:δ δ:θ δδ:ββ θδ:β γ:ν ν:γ ν:υ υ:ν π:τ τ:π ξ:ζ ζ:ξ τ:σ σ:τ κ:τ τ:κ ϑ:θ
γ:τ τ:γ ρ:φ φ:ρ ψ:φ φ:ψ α:σ σ:α σ:ο ο:σ σ:δ δ:σ ς:ε ι:λ ϊ:λ λ:γ γ:κ κ:γ ξ:ε ξ:δ α:ο ο:α μ:ν ὃ:δ ό:β
6:θ 6:β 8:θ 0:θ 1:ι
α:ἀ α:ἄ ε:ἐ ε:ἔ ι:ἰ ἀ:ἁ ἁ:ἀ ἄ:ἅ ἅ:ἄ ἂ:ἄ ἃ:ἂ ἃ:ἅ ἅ:ἃ ἃ:ἄ ἆ:ἄ ἐ:ἑ ἑ:ἐ ἔ:ἐ ἐ:ἔ ἔ:ἕ ἕ:ἔ ἕ:ἓ ἕ:ἐ
ἡ:ἠ ἠ:ἡ ἢ:ἡ ἣ:ἢ ἣ:ἡ ἣ:ἥ ἣ:ἤ ἣ:ἦ ἦ:ἠ ἧ:ἦ ἦ:ἧ ἧ:ἡ ἥ:ἤ ἤ:ἥ
ἰ:ἱ ἱ:ἰ ἴ:ἵ ἵ:ἴ ἶ:ἰ ἷ:ἶ ἷ:ἱ ἷ:ἰ ἴ:ἶ ἱ:ἶ ὁ:ὀ ὀ:ὁ ὃ:ὅ ὃ:ὁ ὅ:ὄ ὄ:ὅ ὅ:ὃ
ὑ:ὐ ὐ:ὑ ὗ:ὑ ὗ:ὐ ὗ:ὖ ὖ:ὐ ὖ:ὗ ὖ:ὑ ὔ:ὕ ὕ:ὔ ὓ:ὔ ὦ:ὠ ὧ:ὡ ὧ:ὤ ὧ:ὢ ὧ:ὦ ὦ:ὧ ὥ:ὤ ὤ:ὥ ὡ:ὠ ὠ:ὡ
ῇ:ῆ ῆ:ῇ ᾷ:ᾶ ᾶ:ᾷ ῷ:ῶ ῶ:ῷ ᾳ:α ῳ:ω ῥ:ρ''';

/// Latin letters that a program read in Greek print: `xal` and `xaX` are `καὶ`. As no Greek word has any, they are misread
/// more often than the others to begin with.
const _latinInGreek = '''
x:κ x:χ x:ὶ a:α a:ά a:ὰ a:ᾶ a:ἀ l:ι l:ὶ l:ί l:ἰ l:ἱ l:ἶ l:ἴ l:ἵ i:ι i:ὶ i:ί i:ἰ t:τ t:ι t:ὶ t:ί t:ἰ t:ἵ y:γ y:ν y:ὶ y:υ v:ν v:ὶ v:υ
o:ο o:ό o:ὸ o:ὁ o:ὀ o:σ o:α a:αὶ u:υ u:ῦ u:ὺ u:ύ c:ς c:σ e:ε e:έ e:ὲ e:ἐ k:κ p:ρ p:μ s:ς n:η n:π w:ω fj:ἢ fj:ἡ fj:ἦ q:φ g:ς j:ὶ d:ἀ d:ἄ''';

/// In Latin prints `v` and `u` are one letter, and `svum` is `suum`.
const _alikeInLatin = 'v:u u:v';

/// Good words that the texts of the fathers have far less often than a look-alike:
/// `quum` for `cum`, and `ib.` for `ibidem`.
const _genuine = {'quum', 'ib'};

/// In Latin such a letter mostly stands for one with a stroke, as in `veritatē`, which is
/// short for `veritatem` and not `veritate`.
final _strokes = RegExp('^[éëèàäöü]:.\$');

final _digit = RegExp('[0-9]');
final _vowel = RegExp('^[αεηιουω]\$');
final _latin = RegExp('[a-z]'), _greekLetter = RegExp('[\u0370-\u03ff\u1f00-\u1fff]');

/// Changes that also make another good word of one, as `druckt` and `drückt` are both.
const _delicate = {
  'a:ä', 'o:ö', 'u:ü', 'r:n', 'n:r', 'e:o', 'z:g', 'g:z', 'm:n', 'e:æ', //
  'a:o', 'o:a', 'o:u', 'u:o', 's:e', 'e:s', 'd:t', 't:s', 'a:s', 's:a', 'n:a', 'a:n', //
};

typedef _Change = ({String read, String printed});
typedef _Best = ({String word, double expected, double chance, double lead, List<_Change> changes});

/// Finds the printed word for one that a program misread.
///
/// It takes a word for misread if none of the [reference] texts has it, and if a word
/// that they or the text itself have often looks like it to a program. How often a letter
/// is misread, it learns from the text: an 1804 print and one of 1870 differ in that. A
/// word stays as it is if several others would fit, or if the text has it more often than
/// it can have been misread, as with an old spelling. Words are compared without regard
/// to capitals.
class Misreadings {
  /// How often each word is in texts without such mistakes, and in the text itself.
  Misreadings({
    required Map<String, int> reference,
    required Map<String, int> text,
    String language = '',
  }) : _greek = language == 'grc' || language == 'el',
       _reference = _lower(reference),
       _text = _lower(text) {
    final letters = <int, int>{};
    var most = 0;
    _reference.forEach((word, n) {
      for (final letter in word.codeUnits) {
        letters.update(letter, (c) => c + n, ifAbsent: () => n);
      }
      _threes.addAll(_threesOf(word));
      most += word.length * n;
    });
    letters.forEach((letter, n) {
      if (n * 100000 >= most) _letters.add(letter);
    });
    int sum(Map<String, int> counts) => counts.values.fold(0, (a, b) => a + b);
    final size = _size = sum(_reference), share = _share = sum(_text) / math.max(1, size);
    // Such a word can be a misprint there, too, as `hoe` for `hoc`, if the text has it
    // time and again.
    _reference.forEach((word, n) {
      final here = _text[word] ?? 0;
      if (n * 100000 <= size && here >= 5 && here > 20 * n * share) _doubtful.add(word);
    });
    _others.addAll(_reference);
    // A word that the text has fifty times as often as others is another one there:
    // `weils` is a word, but hardly one that a dialogue has at every turn.
    _reference.removeWhere((word, n) => (_text[word] ?? 0) > 50 * math.max(1, n * share));
    _reference.forEach((word, n) {
      if (n >= 3) _expected[word] = n * share;
    });
    _text.forEach((word, n) {
      if (_isKnown(word) || n >= 4 && !_isStrange(word)) {
        _expected.update(word, (e) => e + n, ifAbsent: () => n.toDouble());
      }
      for (var i = 0; i < word.length; i++) {
        for (var end = i + 1; end <= math.min(i + 3, word.length); end++) {
          _pieces.update(word.substring(i, end), (c) => c + n, ifAbsent: () => n);
        }
      }
    });
    _most = _expected.values.fold(1, math.max);
    for (final word in _expected.keys) {
      for (var end = word.length; end > 0 && _beginnings.add(word.substring(0, end)); end--) {}
    }
    final latin = language == 'la';
    final alike = switch (language) {
      'la' => '$_alike $_alikeInLatin',
      'grc' || 'el' => _alikeInGreek,
      _ => _alike,
    };
    for (final pair in alike.split(RegExp(r'\s+'))) {
      if (latin && _strokes.hasMatch(pair)) continue;
      final [read, printed] = pair.split(':');
      final change = (read: read, printed: printed);
      (_changes[read] ??= []).add(change);
      _chance[change] = .002;
    }
    if (alike == _alikeInGreek) {
      for (final pair in _latinInGreek.split(RegExp(r'\s+'))) {
        final [read, printed] = pair.split(':');
        final change = (read: read, printed: printed);
        (_changes[read] ??= []).add(change);
        _chance[change] = .05;
      }
    }
    final odd = [
      for (final word in _text.keys)
        if (!_isKnown(word)) word,
    ]..sort((a, b) => _text[b]! - _text[a]!);
    // To learn, the most frequent ones and some of the others are enough.
    const all = 1500;
    final step = math.max(1, (odd.length - all) ~/ all);
    for (var round = 0; round < 4; round++) {
      _learn([
        for (final word in odd.take(all)) (word, 1),
        for (var i = all + round % step; i < odd.length; i += step) (odd[i], step),
      ]);
    }
    // What is a mistake itself is no word that others could be.
    [
      for (final word in odd)
        if (_expected.containsKey(word) && _accepted(word, _best(word)) != null) word,
    ].forEach(_expected.remove);
  }

  /// [word] in small letters. A sigma has another form at the end of a word, which its
  /// capital does not tell.
  static String _small(String word) {
    final small = word.toLowerCase();
    return small.length > 1 && small.endsWith('σ')
        ? '${small.substring(0, small.length - 1)}ς'
        : small;
  }

  static Map<String, int> _lower(Map<String, int> counts) {
    final out = <String, int>{};
    counts.forEach((word, n) => out.update(_small(word), (v) => v + n, ifAbsent: () => n));
    return out;
  }

  final Map<String, int> _reference, _text;

  /// How many words the reference texts have.
  late final int _size;

  /// How many words the text has for each of the reference texts.
  late final double _share;

  /// How often the reference texts have each word, even one that is not taken for known.
  final _others = <String, int>{};

  /// Words that the reference texts have, but perhaps by mistake.
  final _doubtful = <String>{};

  final bool _greek;

  bool _isKnown(String word) => _reference.containsKey(word) && !_doubtful.contains(word);

  /// The letters that the reference texts have more than now and then.
  final _letters = <int>{};

  /// Three letters that the reference texts have one after the other.
  final _threes = <String>{};

  /// How often the text should have each word.
  final _expected = <String, double>{};

  /// How often the text has each piece of up to three letters.
  final _pieces = <String, int>{};
  final _changes = <String, List<_Change>>{};

  /// What the words begin with that can be printed.
  final _beginnings = <String>{};
  final _chance = <_Change, double>{};
  final _known = <String, String?>{};

  /// In how many words each change was found.
  final _words = <_Change, int>{};

  /// How often the text should have its most frequent word.
  late final double _most;

  /// Learns how often each letter is misread, from words that each stand for some others.
  void _learn(Iterable<(String, int)> words) {
    final seen = <_Change, double>{};
    _words.clear();
    for (final (word, others) in words) {
      final best = _best(word);
      if (best == null || best.lead < 4) continue;
      for (final change in best.changes) {
        _words.update(change, (n) => n + others, ifAbsent: () => others);
        seen.update(
          change,
          (v) => v + _text[word]! * others,
          ifAbsent: () => 1.0 * _text[word]! * others,
        );
      }
    }
    for (final change in _chance.keys.toList()) {
      final n = seen[change] ?? 0;
      _chance[change] = math.min(.9, (n + .02) / ((_pieces[change.printed] ?? 0) + n + 20));
    }
  }

  _Best? _best(String word) {
    if (word.length < 2 || _isKnown(word)) return null;
    // `8ic` is `sic`, but `14` and `8o` are numbers.
    if (_digit.hasMatch(word) && word.replaceAll(_digit, '').length < 2) return null;
    // What is less likely cannot be frequent enough even for the most frequent word.
    final least = _least(word) / _most;
    final found = <String, ({double chance, List<_Change> changes})>{};
    final changes = <_Change>[];
    final most = _isStrange(word) ? 4 : 3;
    // Reads on from [at], where [made] is what is printed before.
    void read(String made, int at, double chance) {
      if (at == word.length) {
        if (changes.isNotEmpty &&
            _expected.containsKey(made) &&
            chance > (found[made]?.chance ?? 0)) {
          found[made] = (chance: chance, changes: [...changes]);
        }
        return;
      }
      final same = made + word[at];
      if (_beginnings.contains(same)) read(same, at + 1, chance);
      if (changes.length == most) return;
      for (var end = at + 1; end <= math.min(at + 3, word.length); end++) {
        for (final change in _changes[word.substring(at, end)] ?? const <_Change>[]) {
          final less = chance * _chance[change]!;
          if (less < least) continue;
          // `papa` and `papæ` are both good.
          if (end == word.length && change.read == 'a' && change.printed == 'æ') continue;
          final other = made + change.printed;
          if (!_beginnings.contains(other)) continue;
          changes.add(change);
          read(other, end, less);
          changes.removeLast();
        }
      }
    }

    read('', 0, 1);
    String? best;
    var first = 0.0, second = 0.0;
    found.forEach((made, f) {
      final n = f.chance * _expected[made]!;
      if (n > first) {
        second = first;
        (best, first) = (made, n);
      } else if (n > second) {
        second = n;
      }
    });
    if (best case final made?) {
      return (
        word: made,
        expected: first,
        chance: found[made]!.chance,
        lead: second == 0 ? double.infinity : first / second,
        changes: found[made]!.changes,
      );
    }
    return null;
  }

  /// Whether [word] has a letter that the language does not: no German, Latin or Greek
  /// word has an i without its dot, so such a one is misread in any case.
  bool _isStrange(String word) {
    if (_greek && _latin.hasMatch(word)) return true;
    for (var i = 0; i < word.length; i++) {
      if (!_letters.contains(word.codeUnitAt(i))) return true;
    }
    return _digit.hasMatch(word);
  }

  /// Whether [word] has three letters one after the other that no word of the reference
  /// texts has, as `fln` in `flnis`. Then it is misread even if the text has it often.
  bool _isUnheard(String word) => !_threesOf(word).every(_threes.contains);

  /// Beginning and end count as letters, too: no word begins with `lr`.
  static Iterable<String> _threesOf(String word) sync* {
    final whole = ' $word ';
    for (var end = 3; end <= whole.length; end++) {
      yield whole.substring(end - 3, end);
    }
  }

  /// How often the text should have the printed word misread as [word].
  double _least(String word) => _isStrange(word)
      ? .0002
      : _isUnheard(word)
      ? .01
      : word.length > 4
      ? .1
      : .5;

  String? _accepted(String word, _Best? best) {
    if (best == null || _genuine.contains(word)) return null;
    if (_isEverywhere(word, best)) return best.word;
    // A volume on the popes has `papa` far more often than others do, but it is no
    // misprint of theirs, as `hoe` can be, which they have once for 40,000 `hoc`.
    if (_others[word] case final n?) {
      if ((_others[best.word] ?? 0) < (n < 3 ? 20 : 100) * n) return null;
    }
    // Only names have a `w` in Latin: `Willelmus` is not misread, but `wobis` is.
    if (best.changes.every((c) => c.read == 'w' && c.printed == 'v') &&
        (_others[best.word] ?? 0) * 100000 < _size) {
      return null;
    }
    if (_reference[word] case final n?) {
      if (n * 1000000 > _size) {
        return _mostly(best) && !_isDelicate(best) || _fillsGap(word, best) ? best.word : null;
      }
      if (best.expected < 1 || (_reference[best.word] ?? 0) < 500 * n) return null;
    }
    final sure = _isStrange(word);
    // Two words that only the text has can both be misread ones of a third.
    if (!sure && !_reference.containsKey(best.word) && _text[best.word]! < 4 * (_text[word] ?? 0)) {
      return null;
    }
    if (!sure && best.expected < 1 && _isDelicate(best)) {
      return null;
    }
    if (_fillsGap(word, best)) return best.word;
    // Of two letters one is only taken for misread if it often is.
    final short =
        sure ||
        _mostly(best) ||
        // `ὃὲ` is no word, and only `δὲ` is like it.
        _greek && best.lead >= 1000 && !_others.containsKey(word) && _isUnheard(word);
    return best.word.length >= (short ? 2 : 3) &&
            best.lead >=
                (sure
                    ? 3
                    : _isUnheard(word)
                    ? 5
                    : 8) &&
            // Letters that are misread more often than not leave few of the words as printed.
            (best.chance > .2 ||
                best.expected * (_isPlain(word, best) ? 4 : 1) >=
                    _least(word) * math.max(1, _text[word] ?? 0))
        ? best.word
        : null;
  }

  /// Whether others do not have [word], nothing else comes near [best], and the same letters
  /// are misread in many other words: 79 `vidc` are `vide`, even if 24 would be usual.
  bool _isPlain(String word, _Best best) =>
      _size >= 1000000 &&
      !_reference.containsKey(word) &&
      best.lead >= 50 &&
      !_isDelicate(best) &&
      best.changes.every(_isUsual);

  bool _isUsual(_Change change) => (_words[change] ?? 0) >= 12;

  bool _isDelicate(_Best best) =>
      best.changes.any((c) => _delicate.contains('${c.read}:${c.printed}'));

  /// Whether the one letter that differs is misread in a hundred other words, too, and the texts hardly have [word], but
  /// often [best]. Some programs take nearly every `κ` of a Greek print for a `χ` in some words and never in others.
  bool _isEverywhere(String word, _Best best) =>
      _greek &&
      best.changes.length == 1 &&
      word.length > 3 &&
      // `τούτον` lacks only an accent; another ending would make another form of it.
      word[word.length - 1] == best.word[best.word.length - 1] &&
      // `Σαλομῶνος` is a spelling of its own.
      !_vowel.hasMatch(best.changes.single.read) &&
      best.lead >= 50 &&
      (_words[best.changes.single] ?? 0) >= 100 &&
      (_others[best.word] ?? 0) >= 30 * math.max(1, _others[word] ?? 0);

  /// Whether the letters are misread so often that even a short word is one.
  bool _mostly(_Best best) =>
      best.chance > .2 && best.lead >= 20 || best.chance > .5 && best.lead >= 10;

  /// Whether [word] stands where [best] is missing. If a text has `hoe` 800 times, and
  /// `hoc` less often than others do by as many, then `hoe` is no spelling of its own.
  bool _fillsGap(String word, _Best best) {
    // That fewer texts do not have a word says little.
    if (_size < 1000000 || best.changes.length > 1) return false;
    final change = best.changes.single;
    if (best.lead < (word.length > 2 ? 8 : 20) || _isDelicate(best)) {
      return false;
    }
    final others = _reference[best.word] ?? 0, usual = others * _share;
    final here = _text[word] ?? 0;
    return others >= 200 * math.max(1, _reference[word] ?? 0) &&
        here <= usual &&
        here <= 8 * best.expected &&
        // The same letters have to be misread in many other words, too: `sieh` is no `sich`.
        _isUsual(change) &&
        here + (_text[best.word] ?? 0) <= 2 * usual;
  }

  /// The word that is printed where the text has [word], or null if that is not
  /// misread or it is not clear what else it could be.
  String? printed(String word) {
    final lower = _small(word);
    final made = _known.putIfAbsent(lower, () => _accepted(lower, _best(lower)));
    if (made == null) return null;
    if (word.length > 1 && word == word.toUpperCase() && word != lower) {
      final large = made.toUpperCase();
      // Among capitals `CHRISTVM` is printed so.
      final kept = word.contains('V') && !word.contains('U') ? large.replaceAll('U', 'V') : large;
      return kept == word ? null : kept;
    }
    return word[0] == lower[0] ? made : made[0].toUpperCase() + made.substring(1);
  }
}

/// Stands in the notes of a text that [correctMisreadings] has changed.
const misreadNote =
    'A program corrected words that had been misread; what was read is kept beside them.';

/// Spells words as a print with these [words] does: `æ` for `ae`, and in old ones `vnum`,
/// `siue` and `eius` for `unum`, `sive` and `ejus`.
String Function(String word) _spelledAsIn(Map<String, int> words) {
  int having(String pattern) {
    final matcher = RegExp(pattern, caseSensitive: false);
    return [
      for (final MapEntry(:key, :value) in words.entries)
        if (matcher.hasMatch(key)) value,
    ].fold(0, (a, b) => a + b);
  }

  // Some programs do not know `æ` and read `quz` and `hzc`.
  final joined =
      having('æ') > having('ae') || having(r'^(qu|su|h)[zx]c?$') > having(r'^(quae|suae|haec)$');
  final oneU = having('^v[bcdfglmnprstxz]') > having('^u[bcdfglmnprstxz]');
  final oneI = having('(^|[aeou])i[aeou]') > 5 * having('j');
  final initial = RegExp('^[uU]'), within = RegExp('(?<=.)v');
  return (word) {
    var made = word;
    if (joined) made = made.replaceAll('ae', 'æ').replaceAll('oe', 'œ');
    if (oneU) {
      made = made
          .replaceFirstMapped(initial, (m) => m[0] == 'u' ? 'v' : 'V')
          .replaceAll(within, 'u');
    }
    if (oneI) made = made.replaceAll('j', 'i').replaceAll('J', 'I');
    return made;
  };
}

/// The layer that says what a program read where [correctMisreadings] changed a word.
const misreadLayer = 'misread';

/// [pack] with the words that are printed in place of misread ones, by what the texts
/// [reference] in the same language have. Words that a line broke and that ran into
/// each other are made whole, too. What was read stays in the layer [misreadLayer].
/// Notes and marks move with the words they belong to. Other layers are not taken over, as
/// the words are counted anew.
Uint8List correctMisreadings(Pack pack, Iterable<Pack> reference, {String? id}) {
  Map<String, int> count(Iterable<Pack> packs) {
    final counts = <String, int>{};
    for (final p in packs) {
      final text = p.layer('text')!;
      for (var t = 0; t < p.tokenCount; t++) {
        counts.update(text.value(t), (n) => n + 1, ifAbsent: () => 1);
      }
    }
    return counts;
  }

  final words = count([pack]);
  final spelled = _spelledAsIn(words), known = <String, int>{};
  count(reference).forEach((word, n) {
    known.update(spelled(word), (v) => v + n, ifAbsent: () => n);
  });
  final found = Misreadings(
    reference: known,
    text: words,
    language: pack.info.language.split('-').first,
  );
  int times(String word) =>
      (known[word] ?? 0) + (known[word.toLowerCase()] ?? 0) + (known[_capital(word)] ?? 0);
  bool isKnown(String word) => times(word) >= 3;
  final all = known.values.fold(0, (a, b) => a + b);

  /// Where one word ends and the next begins, if [word] is two that ran into each other.
  /// One of them has to be a small word that makes no other one longer.
  int? seam(String word) {
    if (_runTogether.firstMatch(word) case final m?) return m[1]!.length;
    if (all < 100000 || word.length < 5) return null;
    int? at;
    var small = false;
    for (var i = 2; i <= word.length - 2; i++) {
      final a = word.substring(0, i), b = word.substring(i);
      if (times(a) * 20000 < all || times(b) * 20000 < all) continue;
      // `fürsich` could be `fürs ich`, too.
      if (at != null) return null;
      at = i;
      small = _smallFirst.contains(a.toLowerCase()) || _smallLast.contains(b);
    }
    return small ? at : null;
  }

  /// The whole of a word that a line cut in two and whose hyphen the program did not see:
  /// `reperiun tur`. Neither part may be a word that is as frequent, and [made], what else
  /// the first part can be, only counts if the whole is not a word as it stands.
  String? cut(String word, String after, String rest, String? made) {
    if (all < 100000 || after.trim().isNotEmpty || after.isEmpty) return null;
    if (word.length < 2 || rest != rest.toLowerCase()) return null;
    if (!_onlyLetters.hasMatch(word) || !_onlyLetters.hasMatch(rest)) return null;
    final joined = word + rest;
    final whole = isKnown(joined) || made != null ? joined : found.printed(joined);
    if (whole == null || whole.length < 5 || !isKnown(whole)) return null;
    return times(whole) >= 5 * times(rest) ? whole : null;
  }

  final text = pack.layer('text')!, after = pack.layer('after')!;
  final out = PackBuilder(
    PackInfo.fromJson({
      ...pack.info.toJson(),
      if (id != null) ...{
        'id': id,
        'edition': [?pack.info.edition, 'misread words corrected'].join('; '),
      },
      'notes': [...pack.info.notes, misreadNote],
    }),
  );
  final greek = const {'grc', 'el'}.contains(pack.info.language.split('-').first);
  final read = <String>[];
  // Where the words of [pack] are now. The second part of a broken one has gone into the first.
  final now = Uint32List(pack.tokenCount + 1);
  void add(String word, String after, String was) {
    out.token(word, after: after);
    read.add(was == word ? '' : was);
  }

  // A word can also go on in the next passage, if that is the next page.
  var t = 0;
  for (var p = 0; p < pack.passageCount; p++) {
    out.passage(pack.refs[p], lead: pack.lead(p));
    for (; t < pack.end(p); t++) {
      now[t] = read.length;
      final word = text.value(t);
      final next = _withoutSpecks(after.value(t));
      if (t + 1 < pack.tokenCount && _broken.hasMatch(next)) {
        final rest = text.value(t + 1), whole = word + rest;
        final made = found.printed(whole) ?? whole;
        final small = math.min(times(word), times(rest));
        // Without a space, or between two words that hardly ever are one, the sign may
        // be printed there: `in-sich`, `ein- und ausgehen`.
        final open = next.trim() != next || t + 1 == pack.end(p);
        final joins = isKnown(made)
            ? times(made) * 200 >= small && (open || small < 3)
            : open &&
                  !isKnown(rest) &&
                  next.startsWith(RegExp('[-=]')) &&
                  _onlyLetters.hasMatch(whole);
        if (joins &&
            rest == rest.toLowerCase() &&
            !const {'und', 'oder', 'noch', 'bis', 'als'}.contains(rest)) {
          t++;
          now[t] = read.length + 1;
          add(made, _withoutSpecks(after.value(t)), '$word- $rest');
          continue;
        }
      }
      // A Greek text has Latin notes, too, in which `ex` is no misread `ἐκ`.
      final foreign =
          greek &&
          !_greekLetter.hasMatch(word) &&
          ![
            if (t > 0) text.value(t - 1),
            if (t + 1 < pack.tokenCount) text.value(t + 1),
          ].every(_greekLetter.hasMatch);
      final made = foreign ? null : found.printed(word);
      if (!isKnown(word) && t + 1 < pack.end(p)) {
        if (cut(word, next, text.value(t + 1), made) case final whole?) {
          final was = '$word ${text.value(++t)}';
          now[t] = read.length + 1;
          add(whole, _withoutSpecks(after.value(t)), was);
          continue;
        }
      }
      if (made == null && !isKnown(word) && !_broken.hasMatch(next)) {
        if (seam(word) case final at?) {
          final parts = [
            for (final part in [word.substring(0, at), word.substring(at)])
              found.printed(part) ?? part,
          ];
          if (parts.every(isKnown)) {
            add(parts[0], ' ', word);
            add(parts[1], next, '');
            continue;
          }
        }
      }
      add(made ?? word.replaceAll('ı', 'i'), next, word);
    }
  }
  now[pack.tokenCount] = read.length;
  out.layer(misreadLayer, read);
  for (final a in pack.annotations) {
    out.annotations.add(Annotation(a.type, now[a.start], now[a.end], a.data));
  }
  return out.build();
}

final _onlyLetters = RegExp(r'^\p{L}+$', unicode: true);

/// A word goes on in the next line; its hyphen is often misread.
final _broken = RegExp(r'^[-=¬»«]\s*$');

/// Without space before a sign, and without specks of dirt that were read as signs.
String _withoutSpecks(String after) => after
    .replaceFirst(RegExp(r'^\s+(?=[,.;:?!])'), '')
    .replaceFirst(RegExp('(?<=\\s)[.,:;‚‘\'`´|·•*°^_~\\\\&%\\\$=]+\\s*\$'), '');

/// Small words that run into the next one, or into the one before. Those that also begin
/// or end other words, as `an` and `es` do, are not among them.
const _smallFirst = {
  'ich', 'du', 'wir', 'die', 'das', 'dem', 'den', 'der', 'daß', 'und', 'oder', 'aber', //
  'wenn', 'ist', 'sind', 'was', 'wie', 'also', 'auch',
};
const _smallLast = {
  'ich', 'du', 'wir', 'ihr', 'sie', 'die', 'das', 'daß', 'und', 'oder', 'aber', 'wenn', //
  'ist', 'sind', 'nicht', 'was', 'auch',
};

/// A capital amid small letters begins a word.
final _runTogether = RegExp(r'^(\p{L}*\p{Ll}{2,})(\p{Lu}\p{Ll}{2,})$', unicode: true);

String _capital(String word) => word.isEmpty ? word : word[0].toUpperCase() + word.substring(1);
