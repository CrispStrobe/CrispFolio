import 'dart:math';
import 'dart:typed_data';

/// Align an independent page reading to existing physical lines. The returned
/// slices are review evidence only. They never assign coordinates to page text.
/// Reject unrelated pages and bound traceback memory on large imports.
List<String>? projectOcrPage(List<String> lines, String page) {
  final a = <int>[], ends = <int>[];
  final space = RegExp(r'\s+', unicode: true);
  int fold(int c) => c == 0x17f ? 115 : c;
  for (final line in lines) {
    a.addAll(line.replaceAll(space, '').runes.map(fold));
    ends.add(a.length);
  }
  final text = page.replaceAll(space, ' ').trim();
  final b = <int>[], offsets = <int>[];
  var offset = 0;
  for (final c in text.runes) {
    if (c != 32) {
      offsets.add(offset);
      b.add(fold(c));
    }
    offset += c > 0xffff ? 2 : 1;
  }
  offsets.add(offset);
  final n = a.length, m = b.length;
  final radius = max(96, (m - n).abs() + 32);
  final width = 2 * radius + 1;
  if (n == 0 || m == 0 || (n + 1) * width > 4000000) return null;

  // Banded edit distance. A column k represents j - i + radius. Store
  // directions only, keeping two rows of costs for the active band.
  final trace = Uint8List((n + 1) * width);
  const inf = 1 << 28;
  var prev = List.filled(width, inf), next = List.filled(width, inf);
  for (var j = 0; j <= min(radius, m); j++) {
    prev[j + radius] = j;
  }
  for (var i = 1; i <= n; i++) {
    next.fillRange(0, width, inf);
    for (var j = max(0, i - radius); j <= min(m, i + radius); j++) {
      final k = j - i + radius;
      final sub = j == 0 ? inf : prev[k] + (a[i - 1] == b[j - 1] ? 0 : 1);
      final del = k + 1 < width ? prev[k + 1] + 1 : inf;
      final add = k > 0 ? next[k - 1] + 1 : inf;
      final best = min(sub, min(del, add));
      next[k] = best;
      trace[i * width + k] = best == sub
          ? 0
          : best == del
          ? 1
          : 2;
    }
    final swap = prev;
    prev = next;
    next = swap;
  }
  if (prev[m - n + radius] * 4 > max(n, m)) return null;
  final cuts = List.filled(n + 1, 0);
  var i = n, j = m;
  while (i > 0) {
    if (cuts[i] == 0) cuts[i] = j;
    final step = trace[i * width + j - i + radius];
    if (step == 2) {
      j--;
    } else {
      i--;
      if (step == 0) j--;
    }
  }
  var start = 0;
  final slices = <String>[];
  for (final end in ends) {
    final stop = offsets[cuts[end]];
    slices.add(text.substring(start, stop).trim());
    start = stop;
  }
  return slices;
}

/// A reflowed comparison may suggest punctuation only when every other
/// character agrees, including spaces, case, combining marks and hyphens.
String? ocrPunctuationDraft(String original, String other) {
  final punctuation = RegExp(r'[,.;:!?،؛؟]');
  final base = original.replaceAll(punctuation, '');
  if (base.trim().isEmpty ||
      base.replaceAll('ſ', 's') != other.replaceAll(punctuation, '').replaceAll('ſ', 's')) {
    return null;
  }
  var index = 0;
  final result = other.replaceAllMapped(RegExp(r'[^,.;:!?،؛؟]'), (_) => base[index++]);
  return result == original ? null : result;
}
