/// Nonoverlapping token-budget windows, word-weighted vector pooling.
/// Diagnostic only: does not alter the production reader's encoder.
library;

import 'dart:math' as math;
import 'dart:typed_data';

typedef TextWindow = ({String text, int words});

/// Greedily take the largest prefix that fits the encoder's actual token
/// budget, including its prompt and special tokens. The count function may
/// saturate at limit + 1; it must not saturate below that.
List<TextWindow> tokenWindows(String text, int Function(String) count, {int budget = 256}) {
  final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (budget < 1 || words.isEmpty) throw ArgumentError('Empty text or invalid budget');
  final out = <TextWindow>[];
  for (var start = 0; start < words.length;) {
    String part(int end) => words.sublist(start, end).join(' ');
    if (count(part(start + 1)) > budget) {
      throw ArgumentError('A single whitespace word exceeds the encoder budget');
    }
    var lo = start + 1, hi = words.length;
    while (lo < hi) {
      final mid = (lo + hi + 1) ~/ 2;
      if (count(part(mid)) <= budget) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    final window = part(lo);
    if (count(window) > budget) throw StateError('Window exceeds budget');
    out.add((text: window, words: lo - start));
    start = lo;
  }
  return out;
}

/// Word-weighted mean of unit embedding directions, normalized once.
/// A one-window input uses the exact original encoder result.
Float32List poolWindows(List<TextWindow> windows, Float32List Function(String) encode) {
  if (windows.isEmpty) throw ArgumentError('No windows');
  Float32List? sum;
  for (final w in windows) {
    final row = encode(w.text);
    if (w.words < 1 || row.isEmpty || row.any((v) => !v.isFinite) || row.every((v) => v == 0)) {
      throw ArgumentError('Invalid window or vector');
    }
    if (windows.length == 1) return row;
    sum ??= Float32List(row.length);
    if (row.length != sum.length) throw ArgumentError('Vector dimension mismatch');
    for (var i = 0; i < row.length; i++) {
      sum[i] += row[i] * w.words;
    }
  }
  final norm = math.sqrt(sum!.fold(0.0, (a, v) => a + v * v));
  if (norm == 0 || !norm.isFinite) throw ArgumentError('Invalid pooled norm');
  for (var i = 0; i < sum.length; i++) {
    sum[i] /= norm;
  }
  return sum;
}
