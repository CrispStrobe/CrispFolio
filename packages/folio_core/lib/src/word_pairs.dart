import 'greek_latin.g.dart' deferred as greek_latin;
import 'word_numbers.dart';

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
      (first ? _first : _second)[wordStem(form, first ? 'grc' : 'la')] ?? -1;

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
      greekLatin = WordPairs.parse(greek_latin.greekLatinWords);
    } on Object {
      // Without a connection the columns stand side by side as before. Next time it may work.
      _loading = null;
    }
  }();

  static Future<void>? _loading;
}
