import 'dart:math';
import 'dart:typed_data';

/// Finds the words that two editions of a work share, in their order. Gives
/// for each word of [a] the place in [b] where it begins and how many words it
/// is there, or null. A word such as οὔτε may be two in one of the editions.
///
/// Rows of words that occur once in both are fixed points; between them, as
/// many words as possible are matched.
List<(int, int)?> sameWords(List<String> a, List<String> b) {
  final out = List<(int, int)?>.filled(a.length, null);
  void match(int aFrom, int aTo, int bFrom, int bTo) {
    while (aFrom < aTo && bFrom < bTo && a[aFrom] == b[bFrom]) {
      out[aFrom++] = (bFrom++, 1);
    }
    while (aFrom < aTo && bFrom < bTo && a[aTo - 1] == b[bTo - 1]) {
      out[--aTo] = (--bTo, 1);
    }
    if (aFrom == aTo || bFrom == bTo) return;
    if ((aTo - aFrom) * (bTo - bFrom) <= 100000) {
      _most(a, aFrom, aTo, b, bFrom, bTo, out);
      return;
    }
    for (final length in [4, 2, 1]) {
      final fixed = _fixed(a, aFrom, aTo, b, bFrom, bTo, length);
      if (fixed.isEmpty) continue;
      var (x, y) = (aFrom, bFrom);
      for (final (p, q) in fixed) {
        match(x, p, y, q);
        out[p] = (q, 1);
        (x, y) = (p + 1, q + 1);
      }
      match(x, aTo, y, bTo);
      return;
    }
  }

  match(0, a.length, 0, b.length);
  return out;
}

/// Where a row of [length] words begins that occurs once in both parts, as
/// many as stand in the same order.
List<(int, int)> _fixed(
  List<String> a,
  int aFrom,
  int aTo,
  List<String> b,
  int bFrom,
  int bTo,
  int length,
) {
  Map<String, int> rows(List<String> words, int from, int to) {
    final out = <String, int>{};
    for (var i = from; i + length <= to; i++) {
      out.update(words.getRange(i, i + length).join(' '), (_) => -1, ifAbsent: () => i);
    }
    return out..removeWhere((_, at) => at < 0);
  }

  final there = rows(b, bFrom, bTo);
  final pairs = [
    for (final MapEntry(:key, :value) in rows(a, aFrom, aTo).entries)
      if (there[key] case final other?) (value, other),
  ];
  // The longest row of places that rise in both.
  final ends = <int>[], before = List.filled(pairs.length, -1);
  for (final (i, (_, q)) in pairs.indexed) {
    var low = 0, high = ends.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      pairs[ends[middle]].$2 < q ? low = middle + 1 : high = middle;
    }
    if (low > 0) before[i] = ends[low - 1];
    low == ends.length ? ends.add(i) : ends[low] = i;
  }
  final out = <(int, int)>[];
  for (var i = ends.lastOrNull ?? -1; i >= 0; i = before[i]) {
    out.add(pairs[i]);
  }
  return out.reversed.toList();
}

/// Matches as many words as possible, by trying all ways.
void _most(
  List<String> a,
  int aFrom,
  int aTo,
  List<String> b,
  int bFrom,
  int bTo,
  List<(int, int)?> out,
) {
  final n = aTo - aFrom, m = bTo - bFrom, width = m + 1;
  final best = Int32List((n + 1) * width);
  // One word here that is two there counts like the two that it is.
  bool same(int i, int j) => a[aFrom + i] == b[bFrom + j];
  bool isConcat(String whole, String first, String second) =>
      whole.length == first.length + second.length &&
      whole.startsWith(first) &&
      whole.endsWith(second);
  bool twoThere(int i, int j) =>
      j + 1 < m &&
      a[aFrom + i].length > 2 &&
      isConcat(a[aFrom + i], b[bFrom + j], b[bFrom + j + 1]);
  bool twoHere(int i, int j) =>
      i + 1 < n &&
      b[bFrom + j].length > 2 &&
      isConcat(b[bFrom + j], a[aFrom + i], a[aFrom + i + 1]);
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      final at = i * width + j;
      var value = max(best[at + width], best[at + 1]);
      if (same(i, j)) value = max(value, best[at + width + 1] + 1);
      if (twoThere(i, j)) value = max(value, best[at + width + 2] + 1);
      if (twoHere(i, j)) value = max(value, best[at + 2 * width + 1] + 1);
      best[at] = value;
    }
  }
  var i = 0, j = 0;
  while (i < n && j < m) {
    final at = i * width + j, value = best[at];
    if (same(i, j) && value == best[at + width + 1] + 1) {
      out[aFrom + i++] = (bFrom + j++, 1);
    } else if (twoThere(i, j) && value == best[at + width + 2] + 1) {
      out[aFrom + i++] = (bFrom + j, 2);
      j += 2;
    } else if (twoHere(i, j) && value == best[at + 2 * width + 1] + 1) {
      out[aFrom + i] = out[aFrom + i + 1] = (bFrom + j++, 1);
      i += 2;
    } else {
      value == best[at + width] ? i++ : j++;
    }
  }
}
