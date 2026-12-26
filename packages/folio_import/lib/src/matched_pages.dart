import 'dart:math';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';

import 'scanned_columns.dart';

/// Where Migne's columns begin in a volume of the Patrologia Graeca as Calfa and GREgORI read it, which they cite by
/// page and line of another scan. [lines] is their text as [importCalfa] takes it, [xml] the word file of a scan of
/// the same [volume] in the Internet Archive that was read with Latin letters.
///
/// Its Greek is illegible there, but each word is as long as the printed one: `xal rov Kvplov` is τοῦ Κυρίου after
/// καί. Five such lengths in a row are rare, so they tell which page is which, although each of the scans lacks pages
/// or has some twice. The same lengths tell the line.
Map<int, List<({int at, String n})>> calfaColumns(
  Iterable<String> lines,
  String xml,
  String volume,
) {
  final theirs = _calfaRows(lines);
  final ours = greekPlaces(xml, volume);
  final lengths = [
    for (final p in ours) [for (final r in p.rows) _lengths(r.split(' '))],
  ];
  final pages = matchPages(
    {
      for (final MapEntry(:key, :value) in theirs.entries) key: [...value.values.expand((r) => r)],
    },
    [
      for (final p in lengths) [...p.expand((r) => r)],
    ],
  );
  return {
    for (final MapEntry(key: page, value: other) in pages.entries)
      page: _marks(ours[other].marks, lengths[other], theirs[page]!),
  };
}

/// The lengths of the words in each line of each page.
Map<int, Map<int, List<int>>> _calfaRows(Iterable<String> lines) {
  final place = RegExp(r'Page (\d+), Line (\d+)');
  final out = <int, Map<int, List<int>>>{};
  List<int>? row;
  for (final l in lines) {
    if (l.startsWith('<')) {
      if (!l.startsWith('<w')) continue;
      final m = place.firstMatch(l);
      if (m == null) continue;
      row = out.putIfAbsent(int.parse(m[1]!), () => {}).putIfAbsent(int.parse(m[2]!), () => []);
    } else if (l.contains('\t')) {
      row?.addAll(_lengths([l.split('\t').first]));
    }
  }
  return out;
}

final _noWord = RegExp(r'[^\p{L}\p{N}]', unicode: true);

List<int> _lengths(Iterable<String> words) => [
  for (final w in words)
    if (compose(w).replaceAll(_noWord, '').length case final n when n > 0) n,
];

/// Which of the pages in [ours] is each of [theirs], by the lengths of their words. One that cannot be told is left out.
Map<int, int> matchPages(Map<int, List<int>> theirs, List<List<int>> ours) {
  const run = 5;
  Set<String> runs(List<int> l) => {
    for (var i = 0; i + run <= l.length; i++) l.sublist(i, i + run).join(' '),
  };
  final where = <String, List<int>>{};
  for (final (i, p) in ours.indexed) {
    for (final r in runs(p)) {
      where.putIfAbsent(r, () => []).add(i);
    }
  }
  // How much speaks for each pair; what stands on few pages counts more.
  final votes = <int, Map<int, double>>{};
  final shift = <int, int>{};
  for (final MapEntry(key: page, value: words) in theirs.entries) {
    final here = votes[page] = {};
    for (final r in runs(words)) {
      final on = where[r];
      if (on == null || on.length > 12) continue;
      for (final i in on) {
        here[i] = (here[i] ?? 0) + 1 / on.length;
      }
    }
    final best = here.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    if (best.isEmpty || best.first.value < 1.5) continue;
    if (best.length > 1 && best.first.value < 2 * best[1].value) continue;
    shift[page] = best.first.key - page;
  }

  // The scans run side by side, so a page alone that lies elsewhere than those around it is chance.
  final sure = shift.keys.toList()..sort();
  bool fits(int i) => [
    for (var k = max(0, i - 3); k < min(sure.length, i + 4); k++)
      if (k != i) sure[k],
  ].any((o) => shift[o] == shift[sure[i]]);
  final steady = [
    for (var i = 0; i < sure.length; i++)
      if (fits(i)) sure[i],
  ];
  if (steady.isEmpty) return const {};

  final out = <int, int>{};
  var next = 0;
  for (final page in theirs.keys.toList()..sort()) {
    while (next < steady.length && steady[next] < page) {
      next++;
    }
    final after = next < steady.length ? shift[steady[next]]! : null;
    final before = next < steady.length && steady[next] == page
        ? after
        : (next > 0 ? shift[steady[next - 1]] : null);
    final int by;
    if (before == after || before == null || after == null) {
      by = (before ?? after)!;
    } else {
      // Somewhere between two pages the shift changes.
      final (a, b) = (votes[page]![page + before] ?? 0, votes[page]![page + after] ?? 0);
      if (a == b) continue;
      by = a > b ? before : after;
    }
    if (page + by >= 0 && page + by < ours.length) out[page] = page + by;
  }
  return out;
}

/// The [marks] of a page with [rows], at the lines that [theirs] has for them. The page is laid beside the other one
/// as a whole, word by word, since the words of a few lines alone could stand elsewhere, too.
List<({int at, String n})> _marks(
  List<({int at, String n})> marks,
  List<List<int>> rows,
  Map<int, List<int>> theirs,
) {
  final lines = theirs.keys.toList()..sort();
  final there = [for (final l in lines) ...theirs[l]!];
  final lineOf = [for (final l in lines) ...List.filled(theirs[l]!.length, l)];
  final beside = _beside([...rows.expand((r) => r)], there);
  final out = <({int at, String n})>[];
  for (final (:at, :n) in marks) {
    // The first line is the first, whatever they made of it.
    var line = 1;
    if (at > 0) {
      var word = rows.take(at).fold(0, (n, r) => n + r.length);
      while (word < beside.length && beside[word] == null) {
        word++;
      }
      line = word < beside.length ? lineOf[beside[word]!] : (lines.lastOrNull ?? 0) + 1;
    }
    out.add((at: out.isEmpty ? line : max(line, out.last.at), n: n));
  }
  return out;
}

/// Which of the words in [b] stands for each of those in [a], both by their lengths alone, in the same order.
List<int?> _beside(List<int> a, List<int> b) {
  const gap = 2;
  final width = b.length + 1;
  final from = Uint8List((a.length + 1) * width);
  var above = Int32List.fromList([for (var j = 0; j < width; j++) -gap * j]);
  for (var i = 1; i <= a.length; i++) {
    final here = Int32List(width)..[0] = -gap * i;
    from[i * width] = 1;
    for (var j = 1; j < width; j++) {
      final off = (a[i - 1] - b[j - 1]).abs();
      final pair = above[j - 1] + (off == 0 ? 4 : (off == 1 ? 1 : -3));
      final (up, left) = (above[j] - gap, here[j - 1] - gap);
      if (pair >= up && pair >= left) {
        here[j] = pair;
      } else {
        here[j] = max(up, left);
        from[i * width + j] = up >= left ? 1 : 2;
      }
    }
    above = here;
  }
  final out = List<int?>.filled(a.length, null);
  var (i, j) = (a.length, b.length);
  while (i > 0 && j > 0) {
    switch (from[i * width + j]) {
      case 0:
        out[--i] = --j;
      case 1:
        i--;
      default:
        j--;
    }
  }
  return out;
}
