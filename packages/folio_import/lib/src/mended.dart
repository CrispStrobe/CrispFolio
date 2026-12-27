import 'dart:math';

import 'package:folio_core/folio_core.dart';

import 'report.dart';

/// A page of a wiki whose words we have mended, and the list of what we changed.
///
/// [changes] has a line for each place: the number of the word on the page as it was, the words before
/// it, what the page had, and what [text] has. [version] is the number of the page as it was.
typedef MendedPage = ({String version, String text, String changes});

/// Adds to the text of [result], which was made of [pages], what they had before they were mended.
///
/// So [witness] becomes a state of the text, which can be read beside ours, and every change can be judged.
/// Nothing here depends on how the importer has divided the pages: the words of the text are looked up
/// in those of the pages. What it has left out, such as the head of a page, has no place in the text; the number of these
/// changes is returned.
int addDamage(ImportResult result, List<MendedPage> pages, {required String witness}) {
  final pack = result.pack;
  final written = pack.words;
  // A sign such as an apostrophe can join two words in a token.
  final spans = <({int token, int from, int to})>[], words = <String>[];
  for (final (t, token) in written.indexed) {
    for (final m in _word.allMatches(token)) {
      spans.add((token: t, from: m.start, to: m.end));
      words.add(m[0]!);
    }
  }
  final starts = _rowsOf(words);
  var left = 0;
  for (final page in pages) {
    final own = _wordsOf(page.text);
    final at = _placesOf(own, words, starts);
    // How many words more the mended page has up to here.
    var more = 0;
    for (final line in page.changes.split('\n').skip(1)) {
      if (line.isEmpty) continue;
      final [number, _, before, now] = line.split('\t');
      final old = _count(before), here = _count(now);
      final first = int.parse(number) + more;
      more += here - old;
      if (first + here > own.length || own.sublist(first, first + here).join(' ') != now) {
        throw FormatException('The changes of ${page.version} do not fit its text', line);
      }
      final place = _placeOf(at, first, first + here);
      if (place == null) {
        left++;
        continue;
      }
      final (a, z) = place;
      final from = spans[a].token, to = spans[z].token;
      final data = {'text': before, 'wit': witness, 'kind': damaged};
      if (here == 0) {
        // Words that were too many stood after the one before.
        pack.annotations.add(Annotation('reading', from, from, {...data, 'at': '${spans[a].to}'}));
        continue;
      }
      // Characters from the beginning of the first word, up to that of the last.
      final last = [for (var t = from; t < to; t++) '${written[t]}${pack.after(t)}'].join().length;
      pack.annotations.add(
        Annotation('reading', from, to + 1, {
          ...data,
          if (spans[a].from > 0) 'from': '${spans[a].from}',
          if (z + 1 < spans.length && spans[z + 1].token == to) 'to': '${last + spans[z].to}',
        }),
      );
    }
  }
  pack.states.add(
    TextState(
      witness,
      name:
          '$witness before it was mended, version ${[for (final p in pages) p.version].join(' and ')}',
    ),
  );
  return left;
}

int _count(String words) => words.isEmpty ? 0 : words.split(' ').length;

final _word = RegExp(r'\p{L}+', unicode: true);

/// Templates, comments, tags and the numbers of columns are not words of the page.
final _noWords = RegExp(
  r'<!--[^]*?-->|\{\{[^]*?\}\}|<[^>]*>|\(?\d+\.?\d*[A-D]\)?\|?|\[\[[^|\]]*\|',
);

List<String> _wordsOf(String page) => [
  for (final m in _word.allMatches(page.replaceAll(_noWords, ' '))) m[0]!,
];

/// How many words in a row show where in the text we are.
const _row = 4;

/// Where each row of words begins that is there only once.
Map<String, int> _rowsOf(List<String> words) {
  final out = <String, int>{};
  for (var i = 0; i + _row <= words.length; i++) {
    out.update(words.sublist(i, i + _row).join(' '), (_) => -1, ifAbsent: () => i);
  }
  return out..removeWhere((_, i) => i < 0);
}

/// Where the words of a page are in the text, or -1.
List<int> _placesOf(List<String> page, List<String> words, Map<String, int> rows) {
  final at = List.filled(page.length, -1);
  final own = _rowsOf(page);
  for (final MapEntry(key: row, value: i) in own.entries) {
    final j = rows[row];
    if (j == null || at[i] >= 0) continue;
    // From here on, both have the same for as long as nothing is left out.
    for (var k = 0; i + k < page.length && j + k < words.length; k++) {
      if (page[i + k] != words[j + k] || at[i + k] >= 0) break;
      at[i + k] = j + k;
    }
    for (var k = 1; i >= k && j >= k; k++) {
      if (page[i - k] != words[j - k] || at[i - k] >= 0) break;
      at[i - k] = j - k;
    }
  }
  // Between two such stretches the pieces may be shorter, as in a list of chapters without its numbers.
  var last = -1;
  for (var i = 0; i < page.length; i++) {
    if (at[i] < 0) continue;
    if (last >= 0 && i > last + 1 && at[i] > at[last] + 1) {
      _fill(page, last + 1, i, words, at[last] + 1, at[i], at);
    }
    last = i;
  }
  return at;
}

/// Finds the words of a page from [a] to [b] among those of the text from [c] to [d], in the same order and
/// as many as possible.
void _fill(List<String> page, int a, int b, List<String> words, int c, int d, List<int> at) {
  final n = b - a, m = d - c;
  if (n * m > 1000000) return;
  // How many the rest of both have in common.
  final common = [for (var i = 0; i <= n; i++) List.filled(m + 1, 0)];
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      common[i][j] = page[a + i] == words[c + j]
          ? common[i + 1][j + 1] + 1
          : max(common[i + 1][j], common[i][j + 1]);
    }
  }
  for (var i = 0, j = 0; i < n && j < m;) {
    if (page[a + i] == words[c + j]) {
      at[a + i++] = c + j++;
    } else if (common[i + 1][j] >= common[i][j + 1]) {
      i++;
    } else {
      j++;
    }
  }
}

/// The first and the last word in the text of those from [from] up to [to] of a page, or the one before if
/// that is none. Something may be left out among them, such as the number of a paragraph, but nothing else may
/// stand between.
(int, int)? _placeOf(List<int> at, int from, int to) {
  if (from == to) {
    return from > 0 && from <= at.length && at[from - 1] >= 0 ? (at[from - 1], at[from - 1]) : null;
  }
  final found = [
    for (var i = from; i < min(to, at.length); i++)
      if (at[i] >= 0) at[i],
  ];
  if (found.isEmpty || found.last - found.first + 1 != found.length) return null;
  return (found.first, found.last);
}
