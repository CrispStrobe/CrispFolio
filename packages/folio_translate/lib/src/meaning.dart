import 'dart:math';
import 'dart:typed_data';

import 'bert.dart';
import 'gguf.dart';
import 'tokenizer.dart';
import 'wordpiece.dart';

/// Turns texts into vectors that point the same way if the texts mean the same:
/// an encoder of the kind XLM-RoBERTa, such as multilingual-e5, or of the kind
/// BERT, such as MiqraBERT.
class MeaningModel {
  MeaningModel(GgufFile file) : _encoder = BertEncoder(file) {
    if (file.values['tokenizer.ggml.model'] == 'bert') {
      _wordPieces = WordPieces(file);
      return;
    }
    int token(String name) => file.values['tokenizer.ggml.${name}_token_id'] as int;
    _start = token('bos');
    _end = token('eos');
    _unknown = token('unknown');
    final tokens = (file.values['tokenizer.ggml.tokens'] as List).cast<String>();
    _pieces = Pieces(
      tokens,
      file.values['tokenizer.ggml.scores'] as List,
      file.values['tokenizer.ggml.token_type'] as List,
    );
    for (final (i, t) in tokens.indexed) {
      _ids[t] = i;
    }
  }

  static final _spaces = RegExp(r'\s+');

  final BertEncoder _encoder;
  WordPieces? _wordPieces;
  late final int _start, _end, _unknown;
  late final Pieces _pieces;
  final _ids = <String, int>{};

  /// How many numbers a vector has.
  int get size => _encoder.size;

  /// The numbers of the pieces of [text]. What goes beyond [longest] is left out.
  List<int> encode(String text, {int longest = 256}) {
    if (_wordPieces case final pieces?) return pieces.encode(text, longest: longest);
    final words = text.split(_spaces).where((w) => w.isNotEmpty);
    if (words.isEmpty) return [_start, _end];
    return [
      _start,
      for (final p in _pieces.divide('\u2581${words.join('\u2581')}').take(longest - 2))
        _ids[p] ?? _unknown,
      _end,
    ];
  }

  /// The direction of [text], of length 1.
  Float32List vector(String text) => steps(text).last!;

  /// The same in small steps, so that a page can stay responsive. The last one
  /// gives the direction, the others null.
  Iterable<Float32List?> steps(String text) sync* {
    for (final x in _encoder.steps(encode(text))) {
      if (x == null) {
        yield null;
        continue;
      }
      final out = Float32List(size);
      for (var off = 0; off < x.length; off += size) {
        for (var j = 0; j < size; j++) {
          out[j] += x[off + j];
        }
      }
      yield toLength1(out);
    }
  }
}

/// Changes [v] to length 1 and gives it back.
Float32List toLength1(Float32List v) {
  var sum = 0.0;
  for (final x in v) {
    sum += x * x;
  }
  if (sum == 0) return v;
  final by = 1 / sqrt(sum);
  for (var i = 0; i < v.length; i++) {
    v[i] *= by;
  }
  return v;
}
