import 'dart:math';

/// The lines of a tractate of the Talmud that comments explain. Each begins with words of the
/// Talmud, and they follow its order. See docs/DESIGN.md for how often this is right.
class TalmudLines {
  /// [pages] are those of the whole tractate, as rare words tell more than common ones.
  TalmudLines(List<List<String>> pages)
    : _pages = [
        for (final page in pages) [for (final line in page) _Line(_words(line).map(_key).toList())],
      ] {
    for (final page in _pages) {
      for (final line in page) {
        _lines++;
        for (final word in line.places.keys) {
          _within[word] = (_within[word] ?? 0) + 1;
        }
      }
    }
  }

  final List<List<_Line>> _pages;
  final Map<String, int> _within = {};
  var _lines = 0;

  /// The line of [page] for each of the [comments] on it, counted from 0, and whether its words were
  /// found there. If not, it is the line of the comment before.
  List<({int line, bool found})> of(int page, List<String> comments) {
    final lines = page < _pages.length ? _pages[page] : const <_Line>[];
    if (lines.isEmpty) return [for (final _ in comments) (line: 0, found: false)];
    final fits = <List<double>>[], from = <List<int>>[];
    var best = List<double>.filled(lines.length, 0);
    for (final comment in comments) {
      final quoted = [for (final words in _openings(comment)) words.map(_key).toList()];
      final fit = [
        for (final line in lines)
          quoted.fold<double>(0, (most, words) => max(most, _fit(words, line))),
      ];
      // The best line up to each one for the comments before. The first of equals, so that a
      // comment without a line of its own stays with the one before it.
      final next = <double>[], at = <int>[];
      var before = 0;
      for (var j = 0; j < lines.length; j++) {
        if (best[j] > best[before]) before = j;
        next.add(best[before] + fit[j]);
        at.add(before);
      }
      best = next;
      fits.add(fit);
      from.add(at);
    }
    final out = <({int line, bool found})>[];
    var j = 0;
    for (var k = 1; k < best.length; k++) {
      if (best[k] > best[j]) j = k;
    }
    for (var i = comments.length - 1; i >= 0; i--) {
      out.add((line: j, found: fits[i][j] >= _enough));
      j = from[i][j];
    }
    return out.reversed.toList();
  }

  /// By chance, 2 to 4 % of the comments reach this.
  static const _enough = 0.3;

  double _weight(String word) => switch (_within[word]) {
    null => 2.5,
    final n => log((_lines + 1) / (n + 0.5)),
  };

  /// How much of [words] stands in [line] in one place, from 0 to 1. Little for a single common word.
  double _fit(List<String> words, _Line line) {
    if (words.isEmpty) return 0;
    final starts = {
      for (final (k, word) in words.indexed)
        for (final i in line.places[word] ?? const <int>[]) i - k,
    };
    var most = 0.0;
    for (final start in starts) {
      var sum = 0.0;
      for (final (k, word) in words.indexed) {
        // One word more or less is another reading.
        if (line.places[word]?.any((i) => (i - k - start).abs() <= 1) ?? false) {
          sum += _weight(word);
        }
      }
      most = max(most, sum);
    }
    return most / words.fold<double>(0, (sum, w) => sum + _weight(w)) * min(1, most / 6);
  }
}

class _Line {
  _Line(List<String> words) {
    for (final (i, word) in words.indexed) {
      (places[word] ??= []).add(i);
    }
  }

  final Map<String, List<int>> places = {};
}

final _marks = RegExp('[\u0591-\u05BD\u05BF-\u05C7]');
final _tag = RegExp('<[^>]+>');
final _word = RegExp('[\u05D0-\u05EA][\u05D0-\u05EA"\'\u05F3\u05F4]*');
final _signs = RegExp('["\'\u05F3\u05F4]');

List<String> _words(String text) => [
  for (final m in _word.allMatches(text.replaceAll(_tag, '').replaceAll(_marks, '')))
    m[0]!.replaceAll(_signs, ''),
];

/// Yod and waw are written or not.
String _key(String word) => switch (word.replaceAll(RegExp('[וי]'), '')) {
  '' => word,
  final key => key,
};

/// What ends the words of the Talmud: a dash, a stop, "etc.", or "that is".
final _end = RegExp("\\s[-–—]\\s|[.:]|וכו|כו'|פי'|פירש");
final _endOrMark = RegExp("\\s[-–—]\\s|[.:]|\\sוכו|\\sכו['׳]|\\sפי['׳]|\\sפירש|\\sפרש|</b>");

/// "It begins with", where another commentary is explained.
final _beginning = RegExp('ד["״]ה');

/// What stands before the words of the Talmud: Gemara, Mishnah, Tosafot, Rashi and the like.
const _headings = {
  ...{'גמרא', 'גמ', 'בגמ', 'מתניתין', 'מתני', 'משנה', 'במשנה', 'פיסקא'},
  ...{'תוס', 'תוספות', 'בתוס', 'רשי', 'ברשי', 'פי', 'שם', 'הג', 'הא', 'דאמרינן'},
};

/// What [comment] may quote at its beginning, read in two ways.
List<List<String>> _openings(String comment) {
  final first = _words(comment.replaceAll(_tag, ' ').split(_end).first);
  var rest = comment;
  if (_beginning.firstMatch(comment) case final m?
      when _words(comment.substring(0, m.start)).length <= 5) {
    rest = comment.substring(m.end);
  }
  List<String> below(String text) => _words(text).skipWhile(_headings.contains).toList();
  final parts = rest.split(_endOrMark).take(3).map(below).where((words) => words.isNotEmpty);
  final second = parts.firstOrNull ?? const [];
  return [
    (first.isNotEmpty && first.length <= 14 ? first : _words(comment)).take(7).toList(),
    (second.length > 1 ? second : below(rest)).take(8).toList(),
  ];
}
