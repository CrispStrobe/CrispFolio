import 'dart:math';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart' show Sentence, compose;

import 'bert.dart';
import 'byte_pieces.dart';
import 'gguf.dart';
import 'tokenizer.dart';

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
      _cut = _cutterOf(file),
      _start = file.values['tokenizer.ggml.bos_token_id'] as int,
      _end = file.values['tokenizer.ggml.eos_token_id'] as int;

  factory WordMatcher.ofFile(Uint8List bytes) => WordMatcher(GgufFile(bytes));

  final BertEncoder _encoder;
  final List<int> Function(String text) _cut;
  final int _start, _end;

  static List<int> Function(String text) _cutterOf(GgufFile file) {
    if (file.values['tokenizer.ggml.model'] == 'gpt2') {
      final pieces = BytePieces(file);
      return (text) => pieces.encode(' $text');
    }
    final tokens = (file.values['tokenizer.ggml.tokens'] as List).cast<String>();
    final pieces = Pieces(
      tokens,
      file.values['tokenizer.ggml.scores'] as List,
      file.values['tokenizer.ggml.token_type'] as List,
    );
    final ids = {for (final (i, t) in tokens.indexed) t: i};
    final unknown = file.values['tokenizer.ggml.unknown_token_id'] as int;
    final normalise = Normaliser(file.values['tokenizer.ggml.precompiled_charsmap']);
    return (text) => [for (final p in pieces.divide(normalise(text))) ids[p] ?? unknown];
  }

  /// How surely each word of [target] renders each of [source], from 0 to 1:
  /// `[i * target + j]`, or not a number for words beyond what the model can
  /// read. That is the last thing given. The others are null, so that a page can
  /// stay responsive.
  Iterable<Float32List?> judge(Sentence source, Sentence target) sync* {
    final a = _divide(source), b = _divide(target);
    final n = target.words.length, out = Float32List(source.words.length * n);
    if (a.ids.isEmpty || b.ids.isEmpty) {
      yield out;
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
    final rows = a.ids.length, columns = b.ids.length;
    final alike = _products(vectors.first, vectors.last, rows, columns);
    final byRow = Float64List(rows * columns), byColumn = Float64List(rows * columns);
    for (var i = 0; i < rows; i++) {
      _shares(alike, byRow, i * columns, 1, columns);
    }
    for (var j = 0; j < columns; j++) {
      _shares(alike, byColumn, j, columns, rows);
    }
    // A word is as sure as its best piece.
    for (var i = 0; i < rows; i++) {
      final word = a.words[i];
      if (word < 0) continue;
      for (var j = 0; j < columns; j++) {
        if (b.words[j] < 0) continue;
        final at = word * n + b.words[j],
            both = min(byRow[i * columns + j], byColumn[i * columns + j]);
        if (both > out[at]) out[at] = both;
      }
    }
    // Nothing is known of words that found no place.
    for (var i = a.done; i < source.words.length; i++) {
      out.fillRange(i * n, (i + 1) * n, double.nan);
    }
    for (var i = 0; i < source.words.length; i++) {
      out.fillRange(i * n + b.done, (i + 1) * n, double.nan);
    }
    yield out;
  }

  /// The pieces of a sentence, the word that each belongs to or -1 for marks,
  /// and how many words found a place.
  ({List<int> ids, List<int> words, int done}) _divide(Sentence sentence) {
    final ids = <int>[], words = <int>[], most = _encoder.longest - 2;
    for (final (i, word) in sentence.words.indexed) {
      final pieces = _cut(compose(word));
      if (ids.length + pieces.length > most) return (ids: ids, words: words, done: i);
      ids.addAll(pieces);
      words.addAll(List.filled(pieces.length, i));
      // Marks are words of their own, as in the training of the model.
      final marks = sentence.gaps[i].replaceAll(_spaces, '');
      if (marks.isEmpty) continue;
      final more = _cut(marks).take(most - ids.length);
      ids.addAll(more);
      words.addAll(List.filled(more.length, -1));
    }
    return (ids: ids, words: words, done: sentence.words.length);
  }

  static final _spaces = RegExp(r'\s+');

  /// How alike each piece of one sentence is to each of the other. The marks at
  /// the ends of both do not count.
  Float64List _products(Float32List x, Float32List y, int rows, int columns) {
    final size = _encoder.size, out = Float64List(rows * columns);
    for (var i = 0; i < rows; i++) {
      final from = (i + 1) * size;
      for (var j = 0; j < columns; j++) {
        var sum = 0.0;
        for (var k = 0, a = from, b = (j + 1) * size; k < size; k += 4, a += 4, b += 4) {
          sum += x[a] * y[b] + x[a + 1] * y[b + 1] + x[a + 2] * y[b + 2] + x[a + 3] * y[b + 3];
        }
        out[i * columns + j] = sum;
      }
    }
    return out;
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
    for (var k = 0, at = start; k < count; k++, at += step) {
      to[at] /= sum;
    }
  }
}
