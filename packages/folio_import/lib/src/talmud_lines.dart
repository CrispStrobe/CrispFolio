import 'dart:math';

/// The lines of a tractate of the Talmud that comments explain. Each begins with words of the
/// Talmud, and they follow its order. See docs/DESIGN.md for how often this is right.
class TalmudLines {
  /// [pages] are those of the whole tractate, as rare words tell more than common ones. [beside] has
  /// what Rashi, Rashbam and the Tosafists say on each of its lines, for comments that explain them.
  TalmudLines(List<List<String>> pages, {Map<Beside, List<List<List<String>>>> beside = const {}})
    : _beside = {
        for (final MapEntry(:key, :value) in beside.entries)
          key: [
            for (final page in value)
              [
                for (final line in page)
                  [
                    for (final comment in line)
                      if (_words(comment).map(_key).toList() case final words)
                        (opening: _Line(words.take(12).toList()), whole: _Line(words)),
                  ],
              ],
          ],
      },
      _pages = [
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
  final Map<Beside, List<List<List<({_Line opening, _Line whole})>>>> _beside;
  final Map<String, int> _within = {};
  var _lines = 0;

  /// The line of [page] for each of the [comments] on it, counted from 0, and whether its words were
  /// found there. If not, it is the line of the comment before.
  List<({int line, bool found})> of(int page, List<String> comments) {
    final lines = page < _pages.length ? _pages[page] : const <_Line>[];
    if (lines.isEmpty) return [for (final _ in comments) (line: 0, found: false)];
    final fits = <List<double>>[], from = <List<int>>[], same = <bool>[];
    var best = List<double>.filled(lines.length, 0);
    Beside? on;
    for (final (i, comment) in comments.indexed) {
      final said = _beside.isEmpty ? null : _headingOf(comment);
      final switched = i > 0 && said is _On && said.text != on;
      if (said is _On) on = said.text;
      same.add(i > 0 && said is _Same);
      final quoted = [for (final words in _openings(comment)) words.map(_key).toList()];
      final fit = [
        for (final (j, line) in lines.indexed)
          quoted.fold<double>(0, (most, words) => max(most, _fitOn(on, page, j, words, line))),
      ];
      // The best line up to each one for the comments before. The first of equals, so that a
      // comment without a line of its own stays with the one before it.
      final next = <double>[], at = <int>[];
      if (same.last) {
        for (var j = 0; j < lines.length; j++) {
          next.add(best[j] + fit[j] * _again);
          at.add(j);
        }
      } else {
        // What explains Rashi may be printed after all that explains the Talmud on this page.
        var first = 0, before = 0;
        if (switched) {
          for (var j = 1; j < lines.length; j++) {
            if (best[j] > best[first]) first = j;
          }
        }
        for (var j = 0; j < lines.length; j++) {
          if (best[j] > best[before]) before = j;
          final back = switched && best[first] - _back > best[before];
          next.add((back ? best[first] - _back : best[before]) + fit[j]);
          at.add(back ? first : before);
        }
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
    final found = out.reversed.toList();
    for (var i = 1; i < found.length; i++) {
      if (same[i] && found[i - 1].found) found[i] = (line: found[i].line, found: true);
    }
    return found;
  }

  /// The lines of [page] from [first] to [last] for each of [comments], which follow their order, or null
  /// where its words are not found or two lines have them alike.
  List<int?> between(int page, List<String> comments, int first, int last) {
    final lines = _pages[page].sublist(first, min(last + 1, _pages[page].length));
    final fits = [
      for (final comment in comments)
        if (_openings(comment) case final openings)
          [
            for (final line in lines)
              openings.fold<double>(
                0,
                (most, words) => max(most, _fit(words.map(_key).toList(), line)),
              ),
          ].map((fit) => fit < _enough ? 0.0 : fit).toList(),
    ];
    // The best sum for the comments up to each and the lines up to each, and from there on.
    List<List<double>> sums(
      Iterable<List<double>> fits,
      Iterable<double> Function(List<double>) order,
    ) {
      var best = List<double>.filled(lines.length, 0);
      return [
        for (final fit in fits)
          () {
            var most = 0.0;
            final (now, old) = (order(fit).toList(), best);
            return best = [for (final (j, f) in now.indexed) (most = max(most, old[j] + f))];
          }(),
      ];
    }

    final before = sums(fits, (fit) => fit);
    final after = sums(fits.reversed, (fit) => fit.reversed);
    return [
      for (final (i, fit) in fits.indexed)
        () {
          int? at;
          var most = 0.0, twice = false;
          for (var j = 0; j < lines.length; j++) {
            if (fit[j] == 0) continue;
            final sum =
                fit[j] +
                (i == 0 ? 0 : before[i - 1][j]) +
                (i == fits.length - 1 ? 0 : after[fits.length - 2 - i][lines.length - 1 - j]);
            if (sum > most + 1e-9) {
              (at, most, twice) = (j, sum, false);
            } else if (sum > most - 1e-9) {
              twice = true;
            }
          }
          // It may only stand where the others allow it.
          return at == null || twice || most + 1e-9 < before.last.last ? null : first + at;
        }(),
    ];
  }

  /// By chance, 2 to 4 % of the comments reach this.
  static const _enough = 0.3;

  /// What it costs to go back on the page, and what the words of a second comment on the same
  /// passage count.
  static const _back = 0.3, _again = 0.5;

  double _fitOn(Beside? on, int page, int j, List<String> words, _Line line) {
    final fit = _fit(words, line);
    if (on == null) return fit;
    // They begin with words of the Talmud themselves.
    var most = fit * 0.8;
    for (final (:opening, :whole)
        in _beside[on]?.elementAtOrNull(page)?.elementAtOrNull(j) ??
            const <({_Line opening, _Line whole})>[]) {
      most = max(most, max(_fit(words, opening), _fit(words, whole) * 0.9));
    }
    return most;
  }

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

/// The texts printed beside the Talmud that comments explain, too.
enum Beside { rashi, rashbam, tosafot }

/// What the first words of a comment say about its place.
sealed class _Heading {}

/// It explains this text, or the Talmud itself.
class _On implements _Heading {
  _On(this.text);
  final Beside? text;
}

/// It explains the same words as the comment before it.
class _Same implements _Heading {}

_Heading? _headingOf(String comment) {
  final head = comment.replaceAll(_tag, ' ').trim().split(RegExp(r'\s+')).take(4).join(' ');
  if (_onTosafot.hasMatch(head)) return _On(Beside.tosafot);
  if (_onRashbam.hasMatch(head)) return _On(Beside.rashbam);
  if (_onRashi.hasMatch(head)) return _On(Beside.rashi);
  if (_onTalmud.hasMatch(head)) return _On(null);
  return _inIt.hasMatch(head) ? _Same() : null;
}

final _onTosafot = RegExp("תוס|ת(?:ו)?ד[\"״]ה"),
    _onRashi = RegExp('רש["״]י'),
    _onRashbam = RegExp('רשב["״]ם');
final _onTalmud = RegExp("(?:^|\\s)ב?(?:גמ['׳]|גמרא|מתני|משנה)"), _inIt = RegExp("בא[\"״]ד");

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
