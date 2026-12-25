import 'dart:math';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart' show Sentence, compose;

import 'bert.dart';
import 'gguf.dart';
import 'word_cutter.dart';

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
      _start = file.values['tokenizer.ggml.bos_token_id'] as int,
      _end = file.values['tokenizer.ggml.eos_token_id'] as int;

  factory WordMatcher.ofFile(Uint8List bytes) => WordMatcher(GgufFile(bytes));

  final BertEncoder _encoder;
  final List<int> Function(String text) _cut;
  final int _start, _end;

  /// How surely each word of [target] renders each of [source], from 0 to 1:
  /// `[i * target + j]`, or not a number for words beyond what the model can
  /// read. That is the last thing given. The others are null, so that a page can
  /// stay responsive.
  Iterable<Float32List?> judge(Sentence source, Sentence target) sync* {
    final a = _divide(source), b = _divide(target);
    if (a.ids.isEmpty || b.ids.isEmpty) {
      yield Float32List(source.words.length * target.words.length);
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
    yield compareWords(
      read(vectors.first, a, source.words.length),
      read(vectors.last, b, target.words.length),
    );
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
  static Float32List compareWords(ReadSentence a, ReadSentence b) {
    final rows = a.words.length, columns = b.words.length, n = b.count;
    final out = Float32List(a.count * n);
    if (rows == 0 || columns == 0) return out;
    final alike = _products(a.vectors, b.vectors, rows, columns);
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
    for (var i = 0; i < rows; i++) {
      final from = i * size;
      for (var j = 0; j < columns; j++) {
        var sum = 0.0;
        for (var k = 0, a = from, b = j * size; k < size; k += 4, a += 4, b += 4) {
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
