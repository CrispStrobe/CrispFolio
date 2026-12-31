import 'dart:math' as math;

import 'greek_latin.g.dart' deferred as greek_latin;
import 'word_stem.dart';

/// Which words of one language render which of another, and how often: learned from the volumes in which Migne
/// printed both side by side (`tool/word_pairs.dart` in `folio_tools`). Words are known by their beginning, see
/// [wordStem].
class WordPairs {
  /// Reads lines such as `λογοσ verbum4238 ratio0611`: the word is `verbum` in 42 of 99 cases, and `verbum` is this
  /// word in 38.
  WordPairs.parse(String text) {
    for (final line in text.split('\n')) {
      if (line.isEmpty) continue;
      final words = line.split(' ');
      final one = _number(_first, _ofFirst, words[0]);
      for (final w in words.skip(1)) {
        final end = w.length - 4;
        final other = _number(_second, _ofSecond, w.substring(0, end));
        final share = int.parse(w.substring(end));
        _ofFirst[one][other] = share;
        _ofSecond[other][one] = share % 100 * 100 + share ~/ 100;
      }
    }
  }

  /// Reads what [compact] has made of such lines.
  WordPairs.compacted(String text) {
    final lines = text.split('\n');
    var before = '';
    String word(String line, int end) =>
        before = before.substring(0, line.codeUnitAt(0) - _zero) + line.substring(1, end);
    for (final w in lines.first.split(' ')) {
      _number(_second, _ofSecond, word(w, w.length));
    }
    before = '';
    for (final line in lines.skip(1)) {
      if (line.isEmpty) continue;
      var at = line.indexOf(' '), other = 0;
      final one = _number(_first, _ofFirst, word(line, at));
      int digit() => line.codeUnitAt(++at) - _zero;
      int share() => (digit() * 99 / (_base - 1)).round();
      while (at < line.length - 1) {
        final high = digit(), low = digit();
        other += high < _short
            ? high * _base + low
            : ((high - _short) * _base + low) * _base + digit();
        final by = share(), of = share();
        _ofFirst[one][other] = by * 100 + of;
        _ofSecond[other][one] = of * 100 + by;
      }
    }
  }

  /// The [lines] that [WordPairs.parse] reads in half the room. First come all words of the second language, then a line
  /// for each of the first with its pairs. A word is what it has in common with the one before, as a digit, and
  /// the rest. A pair is how many words the second one is after that of the pair before, in two or three digits, and one digit
  /// for each share. The digits are the [_base] signs of ASCII from [_zero] on.
  static String compact(Iterable<String> lines) {
    final pairs = [
      for (final line in lines)
        if (line.isNotEmpty) line.split(' '),
    ]..sort((a, b) => a.first.compareTo(b.first));
    String word(String pair) => pair.substring(0, pair.length - 4);
    final second = {for (final p in pairs) ...p.skip(1).map(word)}.toList()..sort();
    final numbers = {for (final (i, w) in second.indexed) w: i};
    String digit(int n) => String.fromCharCode(_zero + n);
    var before = '';
    String rest(String word) {
      var same = 0;
      while (same < math.min(word.length, before.length) && word[same] == before[same]) {
        same++;
      }
      before = word;
      return digit(same) + word.substring(same);
    }

    final out = StringBuffer(second.map(rest).join(' '));
    before = '';
    for (final p in pairs) {
      out.write('\n${rest(p.first)} ');
      var last = 0;
      for (final pair in p.skip(1).toList()..sort((a, b) => word(a).compareTo(word(b)))) {
        final number = numbers[word(pair)]!, on = number - last;
        last = number;
        if (on >= _short * _base) out.write(digit(_short + on ~/ (_base * _base)));
        out.write(digit(on ~/ _base % _base) + digit(on % _base));
        for (final end in [4, 2]) {
          final share = int.parse(pair.substring(pair.length - end, pair.length - end + 2));
          out.write(digit((share * (_base - 1) / 99).round()));
        }
      }
    }
    return '$out';
  }

  /// From `(` to `~`, without the quotation mark that ends a text in the code.
  static const _zero = 0x28, _base = 87;

  /// The first digit of a number with two digits is less than this.
  static const _short = 80;

  static int _number(Map<String, int> numbers, List<Map<int, int>> partners, String word) =>
      numbers.putIfAbsent(word, () {
        partners.add({});
        return numbers.length;
      });

  final _first = <String, int>{}, _second = <String, int>{};
  final _ofFirst = <Map<int, int>>[], _ofSecond = <Map<int, int>>[];

  /// The number of a word in its folded [form], or -1 if nothing is known about it. [first] is the language that the
  /// lines begin with.
  int number(String form, {required bool first}) =>
      (first ? _first : _second)[pairStem(form, first ? 'grc' : 'la')] ?? -1;

  /// The words of the other language that belong to the word with [number]. The hundreds tell how often it is rendered
  /// by them, the ones how often it renders them: `4238` for 42 and 38 of 99 cases.
  Map<int, int> partners(int number, {required bool first}) =>
      number < 0 ? const {} : (first ? _ofFirst : _ofSecond)[number];

  /// Those of Greek and Latin, once [load] is through.
  static WordPairs? greekLatin;

  /// Reads the words of Greek and Latin. On the web they are a file of their own, which only those need who read the
  /// two side by side.
  static Future<void> load() => _loading ??= () async {
    try {
      await greek_latin.loadLibrary();
      greekLatin = WordPairs.compacted(greek_latin.greekLatinWords);
    } on Object {
      // Without a connection the columns stand side by side as before. Next time it may work.
      _loading = null;
    }
  }();

  static Future<void>? _loading;
}
