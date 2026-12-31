import 'dart:math';

import 'package:folio_core/folio_core.dart';

import 'ocr.dart' show joinLines;
import 'report.dart';
import 'tokenise.dart';

/// Imports a printed book in two numbered columns from the DjVu XML of the
/// Internet Archive, which has the place of every word on its page.
///
/// The plain text that the Archive makes of such a scan runs across the columns
/// where they stand close, and has the heads of the pages, the letters A to D
/// between the columns and slivers of the next page among the words. Here each
/// column is read by itself. The numbers of the columns become marks as in
/// [importMigne], with the volume before them: `199.823`. Many are misread, but
/// they count up by two from page to page, which tells what was printed.
///
/// [volumes] are those that the scan has. Each counts from 1, so where the numbers
/// begin again, the next one begins. A shorter part that is none of them, as a preface
/// with numbers of its own, has no marks.
///
/// With [legible] it is a volume of the Patrologia Graeca, and that is the only one of its
/// languages, `la` or `grc`, whose letters the program knew. It read the other column with
/// them, too (`rov Kvplov` for τοῦ Κυρίου, `ἰπ` for in). Nobody can read that, and it stands
/// between the parts of the text beside it, so it is left out.
ImportResult importColumns(
  String xml,
  PackInfo info, {
  required List<String> volumes,
  String? legible,
}) {
  final result = ImportResult(PackBuilder(info));
  final pages = _allPages(xml);
  if (legible != null) {
    for (final page in pages) {
      page.parts = [
        for (final p in page.parts)
          (side: p.side, rows: legibleRows(p.rows, legible), notes: p.notes, across: p.across),
      ];
    }
  }
  _findAllLetters(pages);
  final places = _places([for (final p in pages) p.numbers], volumes.length);
  final numbers = [for (final p in places) p?.number];
  final volume = [for (final p in places) p == null ? null : volumes[p.volume]];

  // Paragraphs run on over columns and pages.
  final paragraphs = <({StringBuffer text, List<({int at, String n})> marks})>[];
  // Notes wait for the end of the paragraph that they stand below.
  final waiting = <String>[];
  void add() {
    for (final n in waiting) {
      paragraphs.add((text: StringBuffer(n), marks: []));
    }
    waiting.clear();
    paragraphs.add((text: StringBuffer(), marks: []));
  }

  for (final (i, page) in pages.indexed) {
    int? marked;
    var letter = 0, isAlone = false;
    for (final (p, part) in page.parts.indexed) {
      if (part.notes) {
        final notes = <StringBuffer>[];
        for (final row in part.rows) {
          if (row.starts || notes.isEmpty) notes.add(StringBuffer());
          if (notes.last.isNotEmpty) notes.last.write('\n');
          notes.last.write(row.text);
        }
        waiting.addAll([for (final n in notes) '$n']);
        continue;
      }
      var isNew = part.side != marked;
      for (final (r, row) in part.rows.indexed) {
        if (row.starts || paragraphs.isEmpty || r == 0 && p > 0 && part.side == 0) {
          add();
        }
        final (:text, :marks) = paragraphs.last;
        if (text.isNotEmpty) text.write('\n');
        if (isNew && volume[i] != null) {
          // Who looks for a column that is left out finds the one beside it.
          final only =
              legible != null &&
              page.isDouble &&
              page.parts.every((o) => o.side == part.side || o.rows.isEmpty);
          isAlone = only;
          final column = numbers[i]! + part.side;
          if (only && marked == null) {
            marks.add((at: text.length, n: '|${volume[i]}.${numbers[i]! + 1 - part.side}'));
          }
          marks.add((at: text.length, n: '${volume[i]}.$column'));
          marked = part.side;
          letter = 0;
        }
        final now = part.across ? letter : page.partAt(row.y);
        if (now > letter && volume[i] != null && page.isDouble) {
          letter = now;
          for (final (sign, side) in [if (isAlone) ('|', 1 - part.side), ('', part.side)]) {
            marks.add((
              at: text.length,
              n: '$sign${volume[i]}.${numbers[i]! + side}${'ABCD'[letter]}',
            ));
          }
        }
        isNew = false;
        text.write(row.text);
      }
    }
  }
  if (waiting.isNotEmpty) add();

  // Words are joined over the whole book, since the rest of it tells which are words. A mark must
  // not stand between their parts, so it takes the place of nothing that the joining looks at.
  final whole = joinLines(
    [for (final p in paragraphs) _marked(p.text.toString(), p.marks)].join('\n\n'),
    language: info.language,
  );
  var n = 0;
  for (final block in whole.split('\n\n')) {
    final text = StringBuffer(), marks = <({int at, String n})>[];
    for (final part in _sign.allMatches(block)) {
      if (part[1] case final number?) {
        marks.add((at: text.length, n: number));
      } else {
        text.write(part[0]!.replaceAll('\n', ' '));
      }
    }
    if (text.toString().trim().isEmpty) continue;
    final pack = result.pack, first = pack.tokenCount;
    final at = addPassage(pack, '${++n}', '$text', marks: [for (final m in marks) m.at]);
    for (final (i, m) in marks.indexed) {
      final token = max(at[i], first);
      pack.annotations.add(
        Annotation('milestone', token, token, {
          'unit': legible == null
              ? 'PL'
              : m.n.startsWith('|')
              ? besideUnit
              : 'PG',
          'n': m.n.replaceFirst('|', ''),
        }),
      );
    }
  }
  final without = [
    for (final (i, p) in pages.indexed)
      if (p.isDouble && numbers[i] == null) i,
  ];
  for (var i = 0; i < without.length; i++) {
    result.warn('page without column numbers');
  }
  return result;
}

/// The pages of the word file [xml]. Of one that has columns in a few lines only, the others tell where to look for them.
List<_Page> _allPages(String xml) {
  final all = _pages(xml).toList();
  final pages = [for (final (i, p) in all.indexed) _Page(i, p.width, p.height, p.lines)];
  final middles = [for (final p in pages) p.middle];
  for (final (i, p) in all.indexed) {
    if (middles[i] != null) continue;
    // Left and right pages of a book lie differently on the glass.
    final near = [
      for (final k in const [-2, 2, -4, 4, -6, 6])
        if (i + k >= 0 && i + k < all.length) ?middles[i + k],
    ]..sort();
    if (near.length < 2) continue;
    pages[i] = _Page(i, p.width, p.height, p.lines, usual: near[near.length ~/ 2]);
  }
  return pages;
}

void _findAllLetters(List<_Page> pages) {
  final distances = [for (final p in pages) ...p.distances]..sort();
  if (distances.length <= 20) return;
  for (final p in pages) {
    p.findLetters(distances[distances.length ~/ 2]);
  }
}

/// The [rows] of a column that are in [language], `la` or `grc`, and not in the other one of
/// the two, read with the letters of this one.
///
/// A line alone can deceive, so the ones around it count as well.
List<ScannedRow> legibleRows(List<ScannedRow> rows, String language) {
  const change = 2.5;
  final looks = language == 'la' ? _looksLatin : _looksGreek;
  var good = 0.0, bad = 0.0;
  final before = <(bool, bool)>[];
  for (final r in rows) {
    final here = looks(r.text).clamp(-2.0, 2.0);
    final toGood = bad - change > good, toBad = good - change > bad;
    before.add((toGood, toBad));
    (good, bad) = (max(good, bad - change) + here, max(bad, good - change) - here);
  }
  var isBad = bad > good;
  final out = <ScannedRow>[];
  for (var i = rows.length - 1; i >= 0; i--) {
    final was = isBad ? !before[i].$2 : before[i].$1;
    if (!isBad) out.add(rows[i]);
    isBad = was;
  }
  return out.reversed.toList();
}

/// How much more words of [line] look Greek than Latin that was read with Greek letters.
///
/// A Greek word of some length has one accent, a breathing only where it begins, and few
/// letters that it can end in.
double _looksGreek(String line) {
  var sum = 0.0;
  final words = line.split(RegExp(r'\s+'));
  for (final (i, w) in words.indexed) {
    final word = String.fromCharCodes(decompose(w)).replaceAll(_outside, '');
    final plain = fold(word, 'grc');
    if (_digits.hasMatch(word) || plain.isEmpty) continue;
    final isPart = i == 0 || i == words.length - 1 && w.endsWith('-');
    if (_smallGreek.contains(plain)) {
      sum += 1;
    } else if (!_allGreek.hasMatch(word) ||
        _breathingWithin.hasMatch(word) ||
        _neverGreek.hasMatch(plain)) {
      sum -= 1;
    } else if (plain.length > 2 && !isPart) {
      final accents = _accent.allMatches(word).length;
      // `ἀλλ᾽` has lost its last vowel, and perhaps its accent.
      final isCut = RegExp("[᾽'’\u0313]\\W*\$").hasMatch(w);
      sum += isCut ? 0 : (accents == 1 && _greekEnd.hasMatch(plain) ? 1 : -1);
    }
  }
  return sum;
}

final _outside = RegExp(
  r"^[^\p{L}\p{N}]+|[^\p{L}\p{N}\p{M}]+$|(?<=^\p{L})[᾽'’](?=\p{L})",
  unicode: true,
);
final _digits = RegExp(r'^\d+$');
final _allGreek = RegExp(r'^[\u0370-\u03ff\u0300-\u0345]+$');
final _accent = RegExp('[\u0300\u0301\u0342]');
final _breathingWithin = RegExp(
  r'(?:[βγδζθκλμνξπστφχψς]|\p{L}\p{M}*\p{L})\p{M}*\p{L}\p{M}*[\u0313\u0314]',
  unicode: true,
);

/// Letters that do not stand side by side in Greek.
final _neverGreek = RegExp(
  'ιι|υυ|ηη|ωω|ααα|μ[τκγδθσχ]|ν[βπμκγχλρ]|δ[βγπτκσθ]|π[βδγμκχ]|κ[βγδπ]|β[πκτγμ]|γ[βτπ]|θ[πβδτκ]',
);
final _greekEnd = RegExp(r'[αεηιουωνρσςξψ]$');
const _smallGreek = {
  'και', 'χαι', 'δε', 'το', 'του', 'τη', 'την', 'τησ', 'τον', 'των', 'τα', 'τουσ', 'τασ', 'τω', //
  'τοισ',
  'ταισ',
  'εν',
  'εισ',
  'εκ',
  'εξ',
  'ου',
  'ουκ',
  'ουχ',
  'μη',
  'γαρ',
  'μεν',
  'ωσ',
  'οτι',
  'προσ',
  'επι', 'κατα', 'χατα', 'απο', 'υπο', 'δια', 'περι', 'τε', 'αλλα', 'αυτου', 'αυτον', 'ην', 'εστι',
};

/// How much more words of [line] look Latin than Greek that was read with Latin letters.
double _looksLatin(String line) {
  var sum = 0.0;
  for (final m in _run.allMatches(line)) {
    final word = m[0]!.replaceAll(RegExp(r'[ſ$]'), 's');
    final small = word.toLowerCase();
    if (_smallLatin.contains(small)) {
      sum += 1;
    } else if (RegExp(r'^\d+$').hasMatch(word) || _number.hasMatch(word)) {
      continue;
    } else if (_notLatin.hasMatch(word) || _greekWords.contains(small)) {
      sum -= 1;
    } else if (small.length > 3 && _latinEnd.hasMatch(small)) {
      sum += 1;
    }
  }
  return sum;
}

final _run = RegExp(r"[\p{L}\p{N}$&;:']*[\p{L}\p{N}$]", unicode: true);
final _number = RegExp(r'^[IVXLCDM]+$');

/// Letters that Latin has not, digits or signs amid letters, capitals after small letters,
/// no vowel at all.
final _notLatin = RegExp(
  r"\p{L}[\d&;:']+\p{L}|\d\p{L}|\p{L}\d|\p{Ll}\p{Lu}|[kwKWßöüäðþ£Ͱ-Ͽ]|^[^aeiouyæœAEIOUYÆŒ]{2,}$|"
  r'[aeiou]v$|x[bcdfgklmnrsvwxz]|v[bcdfgklmnprstvwxz]|y[aeiou]|ov|^[tr][oh]|yy|vv|xx',
  unicode: true,
);
const _greekWords = {
  'xal',
  'xat',
  'xai',
  'rov',
  'tov',
  'rob',
  'tob',
  'tod',
  'rod',
  'thy',
  'rhv',
  'tig',
  'rig',
  'tag', //
  'ele', 'elg', 'dd', 'ydp', 'yap', 'wv', 'ov', 'el', 'dv', 'odv', 'oby', 'obx', 'obv', 'dta', 'rd',
  'td', 'rv', 'tv', 'tw', 'rw', 'rot', 'roi', 'tol', 'ta', 'ra', 'th', 'rh', 'ty', 'ry', 'os', 'ws',
};
const _smallLatin = {
  'et', 'in', 'ad', 'non', 'est', 'ut', 'cum', 'ex', 'de', 'ab', 'quod', 'qui', 'quae', 'quæ', //
  'que',
  'quam',
  'quem',
  'quid',
  'quo',
  'qua',
  'per',
  'sed',
  'si',
  'se',
  'hoc',
  'hic',
  'haec',
  'hæc',
  'enim', 'autem', 'ac', 'aut', 'nec', 'vel', 'ejus', 'pro', 'esse', 'sunt', 'ipse', 'ita', 'jam',
  'nam', 'sic', 'sub', 'tum', 'ante', 'post', 'atque', 'dei', 'deo', 'fuit', 'erat', 'ille', 'sine',
  'nos', 'vos', 'suo', 'sua', 'eo', 'ea', 'id', 'is', 'cui', 'cujus', 'inter', 'nihil', 'ipso',
};
final _latinEnd = RegExp(
  r'(us|um|is|it|at|et|am|em|im|ae|æ|que|tur|nt|os|as|es|re|ter|ne|ens|tio|tia|io|ia|ta|to|ti|do|di|'
  r'ni|no|na|ri|ro|ra|si|se|te|de|bo|xit|men|or|er|ur|sti|la|lo|li|le|al|ma|mo|mi|bi)$',
);

final _sign = RegExp('\u0001([^\u0002]*)\u0002|[^\u0001]+');

/// A mark goes before the first whole word of its column: after a broken one's second part.
String _marked(String text, List<({int at, String n})> marks) {
  final out = StringBuffer();
  var from = 0;
  for (final m in marks) {
    var at = m.at;
    final broken =
        at > 1 && text.startsWith(RegExp(r'\p{L}[-¬]\n', unicode: true), at - 3 < 0 ? 0 : at - 3);
    if (broken) {
      final space = text.indexOf(RegExp(r'\s'), at);
      at = space < 0 ? text.length : space + 1;
    }
    out
      ..write(text.substring(from, at))
      ..write('\u0001${m.n}\u0002');
    from = at;
  }
  out.write(text.substring(from));
  return '$out';
}

/// The number of the left column of each page, from what was [read] in the
/// heads of the pages: any numbers, misread ones among them.
///
/// Two columns to a page, the numbers go up by two, or by two with every other page. Where a book leaves out
/// numbers or has a page without them, they go on from another one.
///
/// In a scan of several [volumes] they begin again in each, and nowhere else.
List<int?> columnNumbers(List<List<int>> read, {int volumes = 1}) => [
  for (final p in _places(read, volumes)) p?.number,
];

/// How the numbers of the columns go on from page to page: by two on each, or, in most volumes of Chrysostom, where a
/// page of Latin faces one of Greek that has the same numbers, by two on every other one. That can begin on a page
/// with an even or an odd place in the book.
enum _Pace {
  each,
  even,
  odd;

  /// How far the numbers have come at the [page].
  int at(int page) => switch (this) {
    each => 2 * page,
    even => page ~/ 2 * 2,
    odd => (page + 1) ~/ 2 * 2,
  };

  /// How many pages a hundred columns have.
  int get hundred => this == each ? 50 : 100;
}

/// The number of the left column of each page as [columnNumbers] has it, and in the how many
/// of the [volumes] it is.
List<({int number, int volume})?> _places(List<List<int>> read, int volumes) {
  // What the number of a page is ahead of its place in the book.
  Iterable<(_Pace, int)> ahead(int page) => {
    for (final n in read[page])
      for (final pace in _Pace.values) (pace, (n.isOdd ? n : n - 1) - pace.at(page)),
  };
  final votes = <(_Pace, int), int>{};
  for (var i = 0; i < read.length; i++) {
    for (final a in ahead(i)) {
      votes[a] = (votes[a] ?? 0) + 1;
    }
  }
  final starts = [
    for (final MapEntry(:key, :value) in votes.entries)
      if (value >= 3) key,
  ];
  final out = List<({int number, int volume})?>.filled(read.length, null);
  if (starts.isEmpty) return out;
  int numberAt(int start, int page) => starts[start].$2 + starts[start].$1.at(page);

  // The way through the book with the most numbers that fit and the fewest changes. Each
  // state is one of the starts in one of the volumes.
  const change = 4.0;
  final count = starts.length;
  var score = [for (var s = 0; s < count * volumes; s++) s < count ? 0.0 : double.negativeInfinity];
  final before = <List<int>>[], order = [for (var s = 0; s < count; s++) s];
  for (var i = 0; i < read.length; i++) {
    final here = ahead(i).toSet();
    final next = List.filled(score.length, 0.0), from = List.filled(score.length, 0);
    final numbers = [for (var s = 0; s < count; s++) numberAt(s, i)];
    order.sort((a, b) => numbers[a] != numbers[b] ? numbers[a] - numbers[b] : a - b);
    for (var v = 0; v < volumes; v++) {
      final first = v * count;
      // The best one from which the numbers go on. A page may be scanned twice, so that they
      // go back a little.
      var on = first + order.first, behind = 0;
      // The best one of the volume before from which they begin again.
      int? again;
      if (v > 0) {
        for (var s = first - count; s < first; s++) {
          if (again == null || score[s] > score[again]) again = s;
        }
      }
      for (final s in order) {
        while (behind < count && numbers[order[behind]] <= numbers[s] + 100) {
          if (score[first + order[behind]] > score[on]) on = first + order[behind];
          behind++;
        }
        final state = first + s;
        var (best, by) = (score[state], state);
        for (final other in [on, ?again]) {
          if (score[other] - change > best) (best, by) = (score[other] - change, other);
        }
        from[state] = by;
        next[state] = best + (here.contains(starts[s]) ? 1 : 0);
      }
    }
    score = next;
    before.add(from);
  }
  var state = 0;
  for (var s = 1; s < score.length; s++) {
    if (score[s] > score[state]) state = s;
  }
  final states = List.filled(read.length, 0);
  for (var i = read.length - 1; i >= 0; i--) {
    states[i] = state;
    state = before[i][state];
  }
  // Where a type is read wrongly on every page, as the 3 of old print as a 5, a whole hundred seems to be another one:
  // the numbers are off by just so many hundreds, for no more than the pages of one.
  final right = [...states];
  final runs = <(int, int)>[];
  for (var from = 0, to = 0; from < states.length; from = to) {
    while (to < states.length && states[to] == states[from]) {
      to++;
    }
    runs.add((from, to));
  }
  void compare((int, int) run, int beside) {
    final (from, to) = run;
    final (pace, start) = starts[right[from] % count];
    // The pages after the last number say nothing.
    var end = to;
    while (end > from && !ahead(end - 1).contains((pace, start))) {
      end--;
    }
    bool isOff(int page) =>
        (numberAt(right[from] % count, page) - numberAt(beside % count, page)) % 100 == 0;
    if (end - from <= pace.hundred + 5 &&
        isOff(from) &&
        isOff(to - 1) &&
        beside ~/ count == right[from] ~/ count) {
      right.fillRange(from, to, beside);
    }
  }

  // Where the numbers go on afterwards as before, what is between is wrong.
  for (var i = 0; i < runs.length; i++) {
    final own = right[runs[i].$1];
    final again = runs.indexWhere((r) => right[r.$1] == own, i + 2);
    if (again < 0) continue;
    for (final run in runs.sublist(i + 1, again)) {
      compare(run, own);
    }
  }
  for (final run in runs.reversed.skip(1)) {
    // Numbers that go up to those after them can be right: the book leaves some out before.
    final (_, to) = run;
    if (numberAt(right[to - 1] % count, to - 1) > numberAt(right[to] % count, to)) {
      compare(run, right[to]);
    }
  }
  for (final run in runs.skip(1)) {
    compare(run, right[run.$1 - 1]);
  }
  for (final (i, s) in right.indexed) {
    final number = numberAt(s % count, i);
    out[i] = number > 0 ? (number: number, volume: s ~/ count) : null;
  }
  // Title pages and plates before the first and after the last number that fits have none.
  bool fits(int i) => ahead(i).contains(starts[states[i] % count]);
  for (var v = 0; v < volumes; v++) {
    final pages = [
      for (var i = 0; i < out.length; i++)
        if (out[i]?.volume == v) i,
    ];
    for (final way in [pages, pages.reversed]) {
      for (final i in way.takeWhile((i) => out[i] != null && !fits(i)).toList()) {
        out[i] = null;
      }
    }
  }
  return out;
}

/// The number that a word in the head of a page is. A 5 of old type is often read as `$`.
int? _numeral(String word) {
  final digits = RegExp(r'^[^\w$£]*([\d$£]{1,4})[^\w$£]*$').firstMatch(word)?[1];
  if (digits == null) return null;
  final number = int.tryParse(digits.replaceAll(RegExp(r'[$£]'), '5'));
  // No volume has nine thousand columns, but some have three thousand, and the 3 is read as a 9.
  return number != null && number >= 9000 && number < 10000 ? number - 6000 : number;
}

final _noLetter = RegExp(r'\P{L}', unicode: true), _noCapital = RegExp(r'\P{Lu}', unicode: true);

typedef _Word = ({String text, int left, int top, int right, int bottom});

/// A line of a column, and whether it begins a paragraph.
typedef ScannedRow = ({String text, bool starts, double y, ScannedBox box});

/// A place on the picture of a page.
typedef ScannedBox = ({int left, int top, int right, int bottom});

final _object = RegExp(r'<OBJECT [^>]*?width="(\d+)" height="(\d+)"');
final _piece = RegExp(
  r'<LINE[^>]*>|<WORD coords="(-?\d+),(-?\d+),(-?\d+),(-?\d+)[^>]*>([^<]*)</WORD>',
);

Iterable<({int width, int height, List<List<_Word>> lines})> _pages(String xml) sync* {
  final starts = _object.allMatches(xml).toList();
  for (final (i, m) in starts.indexed) {
    final end = i + 1 < starts.length ? starts[i + 1].start : xml.length;
    final lines = <List<_Word>>[];
    for (final p in _piece.allMatches(xml.substring(m.end, end))) {
      if (p[1] == null) {
        lines.add([]);
        continue;
      }
      final text = _plain(p[5]!).trim();
      if (text.isEmpty) continue;
      if (lines.isEmpty) lines.add([]);
      lines.last.add((
        text: text,
        left: int.parse(p[1]!),
        bottom: int.parse(p[2]!),
        right: int.parse(p[3]!),
        top: int.parse(p[4]!),
      ));
    }
    yield (width: int.parse(m[1]!), height: int.parse(m[2]!), lines: lines);
  }
}

/// The lines in Greek of a volume of the Patrologia Graeca whose scan was read with Latin letters: what stands in
/// them is illegible, but their places are known, so that a program that knows Greek can read them on the picture.
///
/// Of a volume that was read with Greek letters, these are the lines that look Greek.
Iterable<({int width, int height, List<ScannedBox> lines})> illegibleLines(String xml) sync* {
  final pages = _allPages(xml), greek = _knewGreek(xml, pages.length);
  for (final p in pages) {
    final lines = <ScannedBox>[];
    for (final part in p.parts) {
      final read = {for (final r in legibleRows(part.rows, greek ? 'grc' : 'la')) r.y};
      lines.addAll([
        for (final r in part.rows)
          if (read.contains(r.y) == greek) r.box,
      ]);
    }
    yield (width: p.width, height: p.height, lines: lines);
  }
}

/// Where the columns of Migne and their letters begin among the Greek lines of each page of a volume of the Patrologia
/// Graeca: before the line [at], counted from 0 as they are read, one column after the other. [rows] are
/// these lines as the scan has them, mostly in Latin letters that say little.
///
/// For a text of the same volume that is cited by the page and the line of a scan.
List<({List<String> rows, List<({int at, String n})> marks})> greekPlaces(
  String xml,
  String volume,
) {
  final pages = _allPages(xml);
  _findAllLetters(pages);
  final places = _places([for (final p in pages) p.numbers], 1);
  final greek = _knewGreek(xml, pages.length);
  return [
    for (final (i, page) in pages.indexed)
      if (_greekMarks(page, places[i]?.number, volume, legible: greek) case final here) here,
  ];
}

/// Whether the program that read the scan knew Greek: in a few volumes it was the Greek that was read, and the Latin is
/// illegible.
bool _knewGreek(String xml, int pages) => RegExp('[α-ω]{4}').allMatches(xml).length > 10 * pages;

({List<String> rows, List<({int at, String n})> marks}) _greekMarks(
  _Page page,
  int? number,
  String volume, {
  required bool legible,
}) {
  final parts = [
    for (final part in page.parts)
      if (!part.notes)
        if ({for (final r in legibleRows(part.rows, legible ? 'grc' : 'la')) r.y} case final read)
          (
            part: part,
            rows: [
              for (final r in part.rows)
                if (read.contains(r.y) == legible) r,
            ],
          ),
  ];
  final perSide = <int, int>{};
  for (final (:part, :rows) in parts) {
    if (!part.across) perSide[part.side] = (perSide[part.side] ?? 0) + rows.length;
  }
  final all = perSide.values.fold(0, (a, b) => a + b);
  // Greek that runs across both columns goes on in the one that has the Greek of the page.
  final own = perSide.entries.fold((0, 0), (a, b) => b.value > a.$2 ? (b.key, b.value) : a).$1;
  // A few lines of the Latin column that could not be read are no Greek column.
  final beside = {
    for (final MapEntry(key: side, value: n) in perSide.entries)
      if (n < 8 && n * 4 < all) side,
  };

  final marks = <({int at, String n})>[], rows = <String>[];
  var letter = 0;
  int? side;
  for (final (:part, rows: here) in parts) {
    final at = part.across ? (side ?? own) : part.side;
    if (!part.across && beside.contains(at)) continue;
    for (final row in here) {
      if (number != null) {
        final column = '$volume.${number + at}';
        if (at != side) {
          marks.add((at: rows.length, n: column));
          (side, letter) = (at, 0);
        }
        final now = part.across || !page.isDouble ? letter : page.partAt(row.y);
        if (now > letter) marks.add((at: rows.length, n: '$column${'ABCD'[letter = now]}'));
      }
      rows.add(row.text);
    }
  }
  return (rows: rows, marks: marks);
}

/// The words of each page of a scan, as an import of its text has them.
List<List<String>> pageWords(String xml) => [
  for (final p in _pages(xml))
    [
      for (final l in p.lines)
        for (final m in wordPattern.allMatches(l.map((w) => w.text).join(' '))) m[0]!,
    ],
];

String _plain(String text) => !text.contains('&')
    ? text
    : text
          .replaceAll('&lt;', '<')
          .replaceAll('&gt;', '>')
          .replaceAll('&quot;', '"')
          .replaceAll('&apos;', "'")
          .replaceAllMapped(
            RegExp(r'&#(?:x([0-9a-fA-F]+)|(\d+));'),
            (m) => switch (int.tryParse(m[1] ?? m[2]!, radix: m[1] == null ? 10 : 16)) {
              final code? when code <= 0x10ffff => String.fromCharCode(code),
              _ => m[0]!,
            },
          )
          .replaceAll('&amp;', '&');

int _middle(List<int> values) => (values..sort())[values.length ~/ 2];

/// The rows of a page, column by column.
class _Page {
  _Page(this.index, this.width, this.height, List<List<_Word>> all, {double? usual}) {
    final lines = _withoutNeighbours(all);
    final words = [
      for (final l in lines)
        for (final w in l)
          if (w.right > w.left && w.bottom > w.top) w,
    ];
    final long = [
      for (final w in words)
        if (w.text.length > 2) w,
    ];
    if (long.isEmpty) return;
    letter = _middle([for (final w in long) w.bottom - w.top]);
    final gutter =
        _gutter(long) ??
        _gutterOfPart(long) ??
        (usual == null ? null : _gutterOfRows(long, usual * width));
    final cut = _head(words, gutter);
    final body = <List<_Word>>[];
    for (final l in lines) {
      final below = [
        for (final w in l)
          if ((w.top + w.bottom) / 2 > cut) w,
      ];
      if (below.isNotEmpty) body.add(below);
    }
    if (gutter == null) {
      parts = [(side: 0, rows: _rows(body), notes: false, across: true)];
      return;
    }
    isDouble = true;
    middle = gutter.at(height / 2) / width;
    _signs = [
      for (final l in body)
        for (final w in l)
          if (gutter.near(w)) w,
    ];
    _first = body.map(_centre).reduce(min);
    bool isLeft(_Word w) => (w.left + w.right) / 2 < gutter.at(w.top);
    final zones = _zones(body, gutter);
    parts = [
      for (final (i, z) in zones.indexed)
        if (z.across)
          (side: 0, rows: _rows(z.lines), notes: i > 0 && i == zones.length - 1, across: true)
        else
          for (final side in [0, 1])
            (
              side: side,
              rows: _rows([
                for (final l in z.lines)
                  [
                    for (final w in l)
                      if (isLeft(w) == (side == 0) && !gutter.between(w)) w,
                  ],
              ]),
              notes: false,
              across: false,
            ),
    ];
  }

  /// What stands between the columns, and the height of the first line.
  List<_Word> _signs = const [];
  double _first = 0;

  /// Where the parts B, C and D of the columns begin. Migne has the letters A to D between the columns, at
  /// the same distance on all pages, except where a heading comes between them.
  List<double> letters = const [];

  /// The distances between letters that were surely read, as part of the width of the page.
  Iterable<double> get distances sync* {
    final read = <int, double>{};
    for (final w in _signs) {
      if (_letters[w.text] case final k?) read.putIfAbsent(k, () => (w.top + w.bottom) / 2);
    }
    for (var k = 0; k < 3; k++) {
      if ((read[k], read[k + 1]) case (final a?, final b?) when b > a) yield (b - a) / width;
    }
  }

  /// Finds the [letters], which have [distance] between them. The program that read the scan has missed
  /// some of them or taken them for others; their places follow from the rest.
  void findLetters(double distance) {
    final step = distance * width;
    final read = [
      for (final w in _signs)
        if (_letters[w.text] ?? _likeLetters[w.text] case final k?)
          (letter: k, y: (w.top + w.bottom) / 2, sure: _letters.containsKey(w.text)),
    ];
    if (!read.any((r) => r.sure)) return;
    // How well [to] fits, if the letter stands [steps] below [from].
    double fit(double from, double to, int steps) {
      final r = (to - from) / (steps * step) - 1;
      return r < -.3 || r > .8 ? double.negativeInfinity : (r < 0 ? 8 * r : -4 * r);
    }

    // The A stands beside the first line, or below a heading.
    var best = (score: 0.0, at: <int, double>{});
    void choose(int k, double score, Map<int, double> at) {
      if (k > 3) {
        if (score > best.score) best = (score: score, at: at);
        return;
      }
      choose(k + 1, score, at);
      final last = at.keys.lastOrNull;
      for (final r in read) {
        if (r.letter != k) continue;
        final fits = last == null
            ? k == 0
                  ? r.y < _first + step * .5
                        ? 0.0
                        : double.negativeInfinity
                  : fit(_first, r.y, k)
            : fit(at[last]!, r.y, k - last);
        if (!r.sure && fits < -.6) continue;
        if (fits.isFinite) choose(k + 1, score + fits + (r.sure ? 3 : 1), {...at, k: r.y});
      }
    }

    choose(0, 0, const {});
    if (best.at.isEmpty) return;
    final at = {0: best.at[0] ?? _first, ...best.at};
    for (var k = 1; k < 4; k++) {
      if (at[k] != null) continue;
      final next = [
        for (var n = k + 1; n < 4; n++)
          if (at[n] != null) n,
      ].firstOrNull;
      at[k] = at[k - 1]! + (next == null ? step : (at[next]! - at[k - 1]!) / (next - k + 1));
    }
    letters = [for (var k = 1; k < 4; k++) at[k]!];
  }

  /// The part of the column at the height [y]: 0 for A.
  int partAt(double y) => letters.where((l) => l < y + letter * .55).length;

  /// Divides [lines] from top to bottom where a heading or notes run across both
  /// columns: what stands above in either column comes before what stands below.
  List<({bool across, List<List<_Word>> lines})> _zones(List<List<_Word>> lines, _Gutter gutter) {
    final sorted = [...lines]..sort((a, b) => _centre(a).compareTo(_centre(b)));
    final lefts = [
      for (final l in sorted)
        if (l.map((w) => w.left).reduce(min) case final left
            when left < gutter.at(l.first.top) - letter)
          left,
    ];
    if (lefts.isEmpty) return [(across: false, lines: sorted)];
    final edge = _middle(lefts);
    // How much each line speaks for running across, or against it.
    double across(List<_Word> line) {
      final left = line.map((w) => w.left).reduce(min),
          right = line.map((w) => w.right).reduce(max);
      final middle = gutter.at(line.first.top);
      if (left > middle - letter || right < middle + letter) return -.3;
      final row = [...line]..sort((a, b) => a.left - b.left);
      final isOver = row.any(
        (w) => w.left < middle - letter * .6 && w.right > middle + letter * .6,
      );
      var gap = 0;
      for (var i = 1; i < row.length; i++) {
        if (row[i].left > middle - letter && row[i - 1].right < middle + letter) {
          gap = max(gap, row[i].left - row[i - 1].right);
        }
      }
      final letters = row.map((w) => w.text).join().replaceAll(_noLetter, '');
      final isHeading =
          letters.length > 4 &&
          letters.replaceAll(_noCapital, '').length > letters.length * .6 &&
          ((left + right) / 2 - middle).abs() < (middle - edge) * .3 &&
          left > edge + (middle - edge) * .15 &&
          gap < letter * 2.2;
      if (isHeading) return 3;
      if (isOver) return 1;
      // Between columns the gap is wide, or has a letter in it. A narrow one is between two words.
      return gap < letter * .7 && !row.any(gutter.between) ? .5 : -1;
    }

    // The best way from top to bottom, on which each change costs as much as a line and a quarter.
    const change = 1.25;
    var columns = 0.0, whole = -change;
    final before = <(bool, bool)>[];
    for (final l in sorted) {
      final a = across(l);
      final toColumns = whole - change > columns, toWhole = columns - change > whole;
      before.add((toColumns, toWhole));
      (columns, whole) = (
        max(columns, whole - change) - min(a, 1),
        max(whole, columns - change) + a,
      );
    }
    var isWhole = whole > columns;
    final kinds = List.filled(sorted.length, false);
    for (var i = sorted.length - 1; i >= 0; i--) {
      kinds[i] = isWhole;
      isWhole = isWhole ? !before[i].$2 : before[i].$1;
    }
    final out = <({bool across, List<List<_Word>> lines})>[];
    for (final (i, l) in sorted.indexed) {
      if (out.isEmpty || out.last.across != kinds[i]) out.add((across: kinds[i], lines: []));
      out.last.lines.add(l);
    }
    return out;
  }

  final int index, width, height;

  /// The usual height of a word.
  int letter = 0;

  /// The numbers in the head.
  final numbers = <int>[];

  /// Whether the page has two columns.
  bool isDouble = false;

  /// Where the columns part at half the height, as part of the width.
  double? middle;

  /// What is read one after another. The [side] is 0 for the left column and what
  /// runs across both, 1 for the right. The [notes] stand below the text.
  List<({int side, List<ScannedRow> rows, bool notes, bool across})> parts = const [];

  /// The [lines] without the ends of lines of the page beside this one, which stand at the edge of
  /// the picture, with an empty margin before the text of this page.
  List<List<_Word>> _withoutNeighbours(List<List<_Word>> lines) {
    final words = [for (final l in lines) ...l.where((w) => w.right > w.left)];
    if (words.length < 100) return lines;
    final high = _middle([for (final w in words) w.bottom - w.top]);
    // From the edge inwards: how far the first words reach, and the margin after them.
    int? edge(int Function(_Word) near, int Function(_Word) far) {
      final from = [...words]..sort((a, b) => near(a) - near(b));
      var reach = 0;
      for (final (i, w) in from.indexed) {
        if (near(w) > width * .16) return null;
        if (i > 0 && near(w) > reach + high * .4) {
          final behind = from.skip(i).where((o) => near(o) < near(w) + high * 2).length;
          // Text begins there, all at the same place, and what stands before it is little and cut.
          final cut = from.take(i).where((o) => near(o) < width * .05).length;
          if (behind > 12 && i < words.length * .15 && cut > i * .6) return (reach + near(w)) ~/ 2;
          if (behind > 12) return null;
        }
        reach = max(reach, far(w));
      }
      return null;
    }

    final left = edge((w) => w.left, (w) => w.right);
    final right = edge((w) => width - w.right, (w) => width - w.left);
    if (left == null && right == null) return lines;
    return [
      for (final l in lines)
        [
          for (final w in l)
            if (w.right > (left ?? -1) && w.left < width - (right ?? -1)) w,
        ],
    ];
  }

  /// The strip between two columns that stand above or below text which runs across the page, and hides
  /// the strip if all is looked at together. Null if no stretch of the page has one that is quite empty.
  _Gutter? _gutterOfPart(List<_Word> words) {
    final sorted = [...words]..sort((a, b) => a.top - b.top);
    for (final share in const [.67, .5, .33]) {
      final count = (sorted.length * share).round();
      if (count < 60) break;
      for (var from = 0; ; from += count ~/ 4) {
        final start = min(from, sorted.length - count);
        final some = sorted.sublist(start, start + count);
        final gutter = some.last.top - some.first.top < letter * 9 ? null : _gutter(some);
        if (gutter != null) {
          // Chance does not leave a strip of some width between the words of eight lines and more.
          final strip = letter * .3;
          final over = some.where((w) {
            final x = gutter.at((w.top + w.bottom) / 2);
            return w.left < x + strip && w.right > x - strip && !gutter.between(w);
          }).length;
          final x = gutter.at(some[count ~/ 2].top);
          final left = some.where((w) => w.right < x).length;
          if (over <= count ~/ 100 && left > count * .3 && left < count * .7) return gutter;
        }
        if (start < from || start == sorted.length - count) break;
      }
    }
    return null;
  }

  /// The strip between a few lines in columns below or above a page of other text, such as the contents of a book
  /// before its beginning. They alone would not tell it from the gaps between words, but it stands near the [usual]
  /// place of the pages around. Null if there are not at least four such lines close together.
  _Gutter? _gutterOfRows(List<_Word> words, double usual) {
    final sorted = [...words]..sort((a, b) => (a.top + a.bottom).compareTo(b.top + b.bottom));
    final rows = <List<_Word>>[];
    for (final w in sorted) {
      final last = rows.lastOrNull?.first;
      if (last != null && (w.top + w.bottom - last.top - last.bottom).abs() < letter * 1.2) {
        rows.last.add(w);
      } else {
        rows.add([w]);
      }
    }
    // A wider gap than there is between words.
    final half = letter * .7;
    var best = (score: 0.0, x: 0.0);
    for (var x = usual - width * .03; x <= usual + width * .03; x += letter * .15) {
      final gutter = _Gutter(x, 0, letter);
      var score = 0.0;
      for (final row in rows) {
        final some = row.where((w) => !gutter.between(w));
        if (some.any((w) => w.left < x + half && w.right > x - half)) {
          score = max(0, score - 1.5);
        } else if (some.any((w) => w.right < x) && some.any((w) => w.left > x)) {
          score++;
          if (score > best.score) best = (score: score, x: x);
        }
      }
    }
    return best.score < 4 ? null : _Gutter(best.x, 0, letter);
  }

  /// The empty strip between two columns, which may lean. Null if there is none.
  _Gutter? _gutter(List<_Word> words) {
    if (words.length < 40) return null;
    const step = 200;
    // For each height, how many words lie over each place across the page.
    List<int> cover(Iterable<_Word> some) {
      final over = List.filled(step, 0);
      for (final w in some) {
        final a = (w.left * step ~/ width).clamp(0, step - 1);
        final b = (w.right * step ~/ width).clamp(0, step - 1);
        for (var x = a; x <= b; x++) {
          over[x]++;
        }
      }
      return over;
    }

    // The widest strip that is nearly as empty as the emptiest place between two others.
    ({int from, int to, int least}) strip(List<int> over, double near, double far) {
      final first = (near * step).round(), last = min(step - 1, (far * step).round());
      final least = over.sublist(first, last + 1).reduce(min);
      var best = (from: first, to: first - 1, least: least);
      for (var x = first; x <= last; x++) {
        if (over[x] > least + words.length ~/ 400) continue;
        var end = x;
        while (end < last && over[end + 1] <= least + words.length ~/ 400) {
          end++;
        }
        if (end - x > best.to - best.from) best = (from: x, to: end, least: least);
        x = end;
      }
      return best;
    }

    final covered = cover(words), all = strip(covered, .35, .65);
    // Where the page leans, some words lie over the strip, but far fewer than elsewhere.
    final usual = _middle([
      for (final (x, n) in covered.indexed)
        if (n > 0 && (x < all.from || x > all.to)) n,
    ]);
    if (all.least > usual * .4) return null;
    final centre = (all.from + all.to + 1) / 2 / step;
    final sorted = [...words]..sort((a, b) => a.top - b.top);
    // Words on both sides, or it is a margin.
    final left = words.where((w) => w.right < centre * width).length;
    if (left < words.length * .15 || left > words.length * .85) return null;
    final places = <({double y, double x})>[];
    for (var part = 0; part < 4; part++) {
      final some = sorted.sublist(sorted.length * part ~/ 4, sorted.length * (part + 1) ~/ 4);
      final s = strip(cover(some), centre - .05, centre + .05);
      if (s.least > 2) continue;
      places.add((
        y: (some.first.top + some.last.top) / 2,
        x: (s.from + s.to + 1) / 2 / step * width,
      ));
    }
    if (places.length < 2) return _Gutter(centre * width, 0, letter);
    final y = places.fold(0.0, (a, p) => a + p.y) / places.length;
    final x = places.fold(0.0, (a, p) => a + p.x) / places.length;
    var over = 0.0, under = 0.0;
    for (final p in places) {
      over += (p.y - y) * (p.x - x);
      under += (p.y - y) * (p.y - y);
    }
    final lean = under == 0 ? 0.0 : (over / under).clamp(-.03, .03);
    return _Gutter(x - lean * y, lean, letter);
  }

  /// Takes the [numbers] from the head of the page and gives where it ends.
  double _head(List<_Word> words, _Gutter? gutter) {
    // The first row with words that are not from the edge of another page.
    final inside = [
      for (final w in words)
        if (w.left > width * .06 && w.right < width * .96 && w.bottom - w.top > letter * .5) w,
    ]..sort((a, b) => (a.top + a.bottom) - (b.top + b.bottom));
    for (var i = 0; i < inside.length && i < 12; i++) {
      final y = (inside[i].top + inside[i].bottom) / 2;
      final row = [
        for (final w in inside)
          if (((w.top + w.bottom) / 2 - y).abs() < letter * .8) w,
      ];
      final letters = row.map((w) => w.text).join().replaceAll(_noLetter, '');
      if (row.length < 2 && letters.length < 4) continue;
      final capitals = letters.replaceAll(_noCapital, '').length;
      final digits = [for (final w in row) ?_numeral(w.text)];
      final isHead = letters.isEmpty ? digits.isNotEmpty : capitals > letters.length * .6;
      if (!isHead) return 0;
      numbers.addAll(digits);
      return row.map((w) => w.bottom).reduce(max) - letter * .4;
    }
    return 0;
  }

  /// Puts the pieces of lines in a column into rows from top to bottom.
  List<ScannedRow> _rows(List<List<_Word>> pieces) {
    final rows = <List<_Word>>[];
    final parts = [
      for (final p in pieces)
        if (p.isNotEmpty) p,
    ]..sort((a, b) => _centre(a).compareTo(_centre(b)));
    for (final p in parts) {
      final y = _centre(p);
      final same = rows.reversed.take(3).where((r) {
        if ((_centre(r) - y).abs() > letter * .55) return false;
        // Two rows that lean may be as near, but they stand one above the other.
        final left = p.map((w) => w.left).reduce(min), right = p.map((w) => w.right).reduce(max);
        return r.every((w) => w.right <= left + letter * .5 || w.left >= right - letter * .5);
      }).firstOrNull;
      same == null ? rows.add([...p]) : same.addAll(p);
    }
    for (final r in rows) {
      r.sort((a, b) => a.left - b.left);
    }
    if (rows.isEmpty) return const [];

    // Where the rows of the column usually begin and end; slivers of another page lie outside.
    final full = [
      for (final r in rows)
        if (r.length > 3) r,
    ];
    if (full.isEmpty) {
      return [for (final r in rows) (text: _text(r), starts: true, y: _centre(r), box: _box(r))];
    }
    final left = _middle([for (final r in full) r.first.left]);
    final right = _middle([for (final r in full) r.last.right]);
    final slack = letter * 1.2;
    final out = <ScannedRow>[];
    var ended = true;
    for (final (i, r) in rows.indexed) {
      r.removeWhere((w) => w.right < left - slack * .3 || w.left > right + slack * .3);
      if (r.isEmpty) continue;
      // A leaning column: compare with the rows around.
      final near = _middle([
        for (final o in rows.sublist(max(0, i - 6), min(rows.length, i + 7)))
          if (o.length > 3) o.first.left,
        left,
      ]);
      final indent = r.first.left - near;
      out.add((
        text: _text(r),
        starts: ended && i > 0 || indent > letter * .55 && i >= 0,
        y: _centre(r),
        box: _box(r),
      ));
      ended = r.last.right < right - (right - left) * .12;
    }
    return out;
  }

  static double _centre(List<_Word> words) =>
      words.fold(0, (a, w) => a + w.top + w.bottom) / words.length / 2;

  static ScannedBox _box(List<_Word> row) => (
    left: row.map((w) => w.left).reduce(min),
    top: row.map((w) => w.top).reduce(min),
    right: row.map((w) => w.right).reduce(max),
    bottom: row.map((w) => w.bottom).reduce(max),
  );

  static String _text(List<_Word> row) => row.map((w) => w.text).join(' ');
}

/// The letters between the columns, also as a program that knew only Greek has read them.
const _letters = {'A': 0, 'B': 1, 'C': 2, 'D': 3, 'Α': 0, 'Β': 1};

/// What a letter was taken for.
const _likeLetters = {
  '8': 1, 'E': 1, 'R': 1, 'b': 1, 'Ε': 1, 'P': 1, 'Ρ': 1, //
  'c': 2, '(': 2, 'G': 2, '©': 2, '6': 2, 'e': 2, '€': 2, 'ς': 2, 'σ': 2, 'σ,': 2, '(,': 2, '0': 2,
  'O': 3, 'o': 3, 'Ο': 3, 'Ὁ': 3, 'Ὀ': 3, 'Ὦ': 3, 'n': 3, 'p': 3, 'd': 3, 'D.': 3, 'ὁ': 3,
};

class _Gutter {
  _Gutter(this._x, this._lean, this._letter);

  final double _x, _lean;
  final int _letter;

  double at(num y) => _x + _lean * y;

  /// Whether [w] may be one of the letters beside the columns.
  bool near(_Word w) =>
      w.text.length < 3 &&
      w.right - w.left < _letter * 1.8 &&
      ((w.left + w.right) / 2 - at(w.top)).abs() < _letter * 1.8;

  /// Whether [w] is a letter or a stain between the columns.
  bool between(_Word w) =>
      w.text.length < 3 &&
      w.right - w.left < _letter * 1.8 &&
      ((w.left + w.right) / 2 - at(w.top)).abs() < _letter * 1.1;
}
