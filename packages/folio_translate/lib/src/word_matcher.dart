import 'dart:math';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart' show Sentence, compose;

import 'bert.dart';
import 'gguf.dart';
import 'kernel.dart';
import 'word_cutter.dart';

/// Extraction methods shared with the desktop word alignment library.
enum WordMatching { softmax, entmax15, inter, itermax, mwmf, fwd, rev }

/// A sentence as a model has read it: the vectors of its pieces, one after the
/// other, the word that each piece belongs to or -1 for marks, how many words
/// found a place, and how many there are.
typedef ReadSentence = ({Float32List vectors, List<int> words, int done, int count});

/// Tells which words of a sentence and its translation mean the same, by a
/// model that was trained for this, such as PhilBerta-WordAlignment or the
/// aligner of Ugarit.
///
/// Each word is likened to all words of the other sentence, as awesome-align
/// does it (Dou and Neubig 2021). Two words belong together if each is the best
/// for the other.
class WordMatcher {
  WordMatcher(GgufFile file)
    : _encoder = BertEncoder(file),
      _cut = wordCutter(file),
      _start =
          (file.values['tokenizer.ggml.bos_token_id'] ?? file.values['tokenizer.ggml.cls_token_id'])
              as int,
      _end =
          (file.values['tokenizer.ggml.eos_token_id'] ?? file.values['tokenizer.ggml.sep_token_id'])
              as int;

  factory WordMatcher.ofFile(Uint8List bytes) => WordMatcher(GgufFile(bytes));

  final BertEncoder _encoder;
  final List<int> Function(String text) _cut;
  final int _start, _end;

  /// How surely each word of [target] renders each of [source], from 0 to 1:
  /// `[i * target + j]`, or not a number for words beyond what the model can
  /// read. That is the last thing given. The others are null, so that a page can
  /// stay responsive.
  Iterable<Float32List?> judge(
    Sentence source,
    Sentence target, {
    WordMatching matching = WordMatching.softmax,
  }) sync* {
    for (final step in judgeMethods(source, target, {matching})) {
      yield step?[matching];
    }
  }

  /// Evaluate different word-link extraction rules against the same encoded
  /// sentence pair. This avoids repeating the expensive encoder computation,
  /// while preserving the original [judge] results and progress yields.
  Iterable<Map<WordMatching, Float32List>?> judgeMethods(
    Sentence source,
    Sentence target,
    Set<WordMatching> methods,
  ) sync* {
    if (methods.isEmpty) throw ArgumentError('Need at least one matching method');
    final requested = methods.toList(growable: false);
    final a = _divide(source), b = _divide(target);
    if (a.ids.isEmpty || b.ids.isEmpty) {
      yield {
        for (final method in requested)
          method: Float32List(source.words.length * target.words.length),
      };
      return;
    }
    final vectors = <Float32List>[];
    for (final ids in [a.ids, b.ids]) {
      for (final step in _encoder.steps([_start, ...ids, _end])) {
        if (step == null) {
          yield null;
        } else {
          vectors.add(step);
        }
      }
    }
    // The marks at the ends of both do not count.
    ReadSentence read(Float32List all, ({List<int> ids, List<int> words, int done}) s, int count) =>
        (
          vectors: Float32List.sublistView(all, _encoder.size, (s.ids.length + 1) * _encoder.size),
          words: s.words,
          done: s.done,
          count: count,
        );
    final first = read(vectors.first, a, source.words.length);
    final second = read(vectors.last, b, target.words.length);
    yield {for (final method in requested) method: compareWords(first, second, matching: method)};
  }

  /// The words of a sentence and the marks between them, which are words of
  /// their own, as in the training of the model. Each comes with its number, or
  /// -1 for marks.
  static List<(String, int)> wordsAndMarks(Sentence sentence) => [
    for (final (i, word) in sentence.words.indexed) ...[
      (compose(word), i),
      if (sentence.gaps[i].replaceAll(_spaces, '') case final marks when marks.isNotEmpty)
        (marks, -1),
    ],
  ];

  /// How surely each word of [b] renders each of [a]: see [judge]. For engines
  /// that find the vectors of the pieces themselves.
  static Float32List compareWords(
    ReadSentence a,
    ReadSentence b, {
    WordMatching matching = WordMatching.softmax,
  }) {
    final rows = a.words.length, columns = b.words.length, n = b.count;
    final out = Float32List(a.count * n);
    if (rows == 0 || columns == 0) return out;
    final alike = _products(a.vectors, b.vectors, rows, columns);
    if (matching == WordMatching.softmax || matching == WordMatching.entmax15) {
      final byRow = Float64List(rows * columns), byColumn = Float64List(rows * columns);
      final normalize = matching == WordMatching.softmax ? _shares : _entmax;
      for (var i = 0; i < rows; i++) {
        normalize(alike, byRow, i * columns, 1, columns);
      }
      for (var j = 0; j < columns; j++) {
        normalize(alike, byColumn, j, columns, rows);
      }
      for (var i = 0; i < alike.length; i++) {
        final prob = min(byRow[i], byColumn[i]);
        alike[i] = matching == WordMatching.entmax15 && prob > 0 ? max(0.00101, prob) : prob;
      }
    } else {
      _simAlign(a.vectors, b.vectors, alike, rows, columns, matching);
    }
    // A word is as sure as its best piece.
    for (var i = 0; i < rows; i++) {
      final word = a.words[i];
      if (word < 0) continue;
      for (var j = 0; j < columns; j++) {
        if (b.words[j] < 0) continue;
        final at = word * n + b.words[j], both = alike[i * columns + j];
        if (both > out[at]) out[at] = both;
      }
    }
    // Nothing is known of words that found no place.
    for (var i = a.done; i < a.count; i++) {
      out.fillRange(i * n, (i + 1) * n, double.nan);
    }
    for (var i = 0; i < a.count; i++) {
      out.fillRange(i * n + b.done, (i + 1) * n, double.nan);
    }
    return out;
  }

  /// The pieces of a sentence, the word that each belongs to or -1 for marks,
  /// and how many words found a place.
  ({List<int> ids, List<int> words, int done}) _divide(Sentence sentence) {
    final ids = <int>[], words = <int>[], most = _encoder.longest - 2;
    for (final (word, i) in wordsAndMarks(sentence)) {
      var pieces = _cut(word);
      if (ids.length + pieces.length > most) {
        if (i >= 0) return (ids: ids, words: words, done: i);
        pieces = pieces.sublist(0, most - ids.length);
      }
      ids.addAll(pieces);
      words.addAll(List.filled(pieces.length, i));
    }
    return (ids: ids, words: words, done: sentence.words.length);
  }

  static final _spaces = RegExp(r'\s+');

  /// How alike each piece of one sentence is to each of the other.
  static Float64List _products(Float32List x, Float32List y, int rows, int columns) {
    final size = x.length ~/ rows, out = Float64List(rows * columns);
    if (size & 3 == 0 &&
        x.offsetInBytes & 15 == 0 &&
        y.offsetInBytes & 15 == 0 &&
        x.length & 3 == 0 &&
        y.length & 3 == 0) {
      final x4 = quadsOf(x), y4 = quadsOf(y), quads = size >> 2;
      for (var i = 0; i < rows; i++) {
        final qi = i * quads, rowOff = i * columns;
        for (var j = 0; j < columns; j++) {
          out[rowOff + j] = dot(x4, qi, y4, j * quads, quads);
        }
      }
      return out;
    }
    for (var i = 0; i < rows; i++) {
      final from = i * size, rowOff = i * columns;
      for (var j = 0; j < columns; j++) {
        var sum = 0.0;
        final b = j * size;
        for (var k = 0; k < size; k++) {
          sum += x[from + k] * y[b + k];
        }
        out[rowOff + j] = sum;
      }
    }
    return out;
  }

  static void _entmax(Float64List from, Float64List to, int start, int step, int count) {
    final ordered = [for (var i = 0; i < count; i++) from[start + i * step] / 2]
      ..sort((a, b) => b.compareTo(a));
    var sum = 0.0, squares = 0.0, threshold = ordered.first - 1;
    for (final (i, value) in ordered.indexed) {
      final n = i + 1, x = value - ordered.first;
      sum += x;
      squares += x * x;
      final t = sum / n - sqrt(max(0, (1 - squares + sum * sum / n) / n));
      if (x < t) break;
      threshold = t + ordered.first;
    }
    for (var i = 0; i < count; i++) {
      final at = start + i * step;
      final d = max(0.0, from[at] / 2 - threshold);
      to[at] = d * d;
    }
  }

  /// Cosine similarity on subwords. Convert to word positions only after
  /// choosing the links, so one word can have more than one rendering.
  static void _simAlign(
    Float32List x,
    Float32List y,
    Float64List scores,
    int rows,
    int cols,
    WordMatching method,
  ) {
    Float64List norms(Float32List vectors, int count) {
      final size = vectors.length ~/ count;
      final out = Float64List(count);
      for (var i = 0; i < count; i++) {
        var sum = 0.0;
        final end = (i + 1) * size;
        for (var k = i * size; k < end; k++) {
          final v = vectors[k];
          sum += v * v;
        }
        out[i] = sqrt(sum);
      }
      return out;
    }

    final nx = norms(x, rows), ny = norms(y, cols);
    for (var i = 0, at = 0; i < rows; i++) {
      final nxi = nx[i];
      for (var j = 0; j < cols; j++, at++) {
        final scale = nxi * ny[j];
        scores[at] = scale == 0 ? 0 : ((scores[at] / scale + 1) / 2).clamp(0.0, 1.0);
      }
    }
    Set<int> best(Float64List values) {
      final forward = Int32List(rows), reverse = Int32List(cols);
      for (var i = 0; i < rows; i++) {
        forward[i] = i * cols;
      }
      for (var j = 0; j < cols; j++) {
        reverse[j] = j;
      }
      for (var i = 0, at = 0; i < rows; i++) {
        var bestRow = forward[i];
        var bestRowVal = values[bestRow];
        for (var j = 0; j < cols; j++, at++) {
          final v = values[at];
          if (v > bestRowVal) {
            bestRow = at;
            bestRowVal = v;
          }
          if (v > values[reverse[j]]) reverse[j] = at;
        }
        forward[i] = bestRow;
      }
      return switch (method) {
        WordMatching.fwd => forward.toSet(),
        WordMatching.rev => reverse.toSet(),
        _ => forward.toSet().intersection(reverse.toSet()),
      };
    }

    final chosen = method == WordMatching.mwmf ? _assignment(scores, rows, cols) : best(scores);
    if (method == WordMatching.itermax && min(rows, cols) > 2 && chosen.length < min(rows, cols)) {
      final takenRows = Uint8List(rows), takenCols = Uint8List(cols);
      for (final at in chosen) {
        takenRows[at ~/ cols] = 1;
        takenCols[at % cols] = 1;
      }
      final adjusted = Float64List(scores.length);
      for (var i = 0, at = 0; i < rows; i++) {
        final r = takenRows[i] != 0;
        for (var j = 0; j < cols; j++, at++) {
          final c = takenCols[j] != 0;
          adjusted[at] =
              scores[at] *
              (r && c
                  ? 0
                  : r || c
                  ? 0.9
                  : 1);
        }
      }
      chosen.addAll(best(adjusted).where((at) => adjusted[at] > 0));
    }
    for (var at = 0; at < scores.length; at++) {
      if (!chosen.contains(at)) scores[at] = 0;
    }
  }

  /// Rectangular Hungarian assignment, with the smaller side as rows.
  static Set<int> _assignment(Float64List scores, int rows, int cols) {
    final n = min(rows, cols), m = max(rows, cols);
    int index(int i, int j) => rows <= cols ? (i - 1) * cols + j - 1 : (j - 1) * cols + i - 1;
    final u = Float64List(n + 1),
        v = Float64List(m + 1),
        pair = Int32List(m + 1),
        back = Int32List(m + 1),
        used = Uint8List(m + 1),
        gap = Float64List(m + 1);
    for (var i = 1; i <= n; i++) {
      pair[0] = i;
      var j = 0;
      used.fillRange(0, m + 1, 0);
      gap.fillRange(0, m + 1, double.infinity);
      do {
        used[j] = 1;
        final row = pair[j];
        var step = double.infinity, next = 0;
        for (var k = 1; k <= m; k++) {
          if (used[k] != 0) continue;
          final value = scores[index(row, k)];
          final cost = (value == 0 ? n + 1.0 : 1 - value) - u[row] - v[k];
          if (cost < gap[k]) {
            gap[k] = cost;
            back[k] = j;
          }
          if (gap[k] < step) {
            step = gap[k];
            next = k;
          }
        }
        for (var k = 0; k <= m; k++) {
          if (used[k] != 0) {
            u[pair[k]] += step;
            v[k] -= step;
          } else {
            gap[k] -= step;
          }
        }
        j = next;
      } while (pair[j] != 0);
      do {
        pair[j] = pair[back[j]];
        j = back[j];
      } while (j != 0);
    }
    return {
      for (var j = 1; j <= m; j++)
        if (pair[j] != 0) index(pair[j], j),
    };
  }

  /// Turns [count] numbers into shares of 1, larger ones much more.
  static void _shares(Float64List from, Float64List to, int start, int step, int count) {
    var top = double.negativeInfinity;
    for (var k = 0, at = start; k < count; k++, at += step) {
      top = max(top, from[at]);
    }
    var sum = 0.0;
    for (var k = 0, at = start; k < count; k++, at += step) {
      sum += to[at] = exp(from[at] - top);
    }
    final invSum = 1.0 / sum;
    for (var k = 0, at = start; k < count; k++, at += step) {
      to[at] *= invSum;
    }
  }
}
