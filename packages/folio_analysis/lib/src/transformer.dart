import 'dart:math';
import 'dart:typed_data';

import 'package:folio_translate/bert.dart';

import 'word.dart';

/// Computes the vectors that the other parts share, with a BERT model. This is
/// what spacy-transformers does: the model reads [window] words at a time and
/// goes on by [stride] words. The vector of a word is the mean of its pieces in
/// all the windows that have it.
class Transformer implements Component {
  Transformer(GgufFile file, {required this.window, required this.stride})
    : _encoder = BertEncoder(file),
      _pieces = WordPieces(file);

  final BertEncoder _encoder;
  final WordPieces _pieces;
  final int window, stride;

  /// Numbers in the vector of a word.
  int get width => _encoder.size;

  @override
  Iterable<void> run(Document document) sync* {
    final words = document.words, n = words.length;
    final out = Float32List(n * width), counts = Int32List(n);
    for (var from = 0; ; from += stride) {
      final end = min(from + window, n);
      final (ids, owners) = _divide(words, from, end);
      late Float32List vectors;
      for (final step in _encoder.steps(ids)) {
        yield null;
        if (step != null) vectors = step;
      }
      for (final (i, (first, last)) in owners.indexed) {
        for (var word = first; word <= last; word++) {
          counts[word]++;
          for (var j = 0; j < width; j++) {
            out[word * width + j] += vectors[i * width + j];
          }
        }
      }
      if (end == n) break;
    }
    for (final (word, count) in counts.indexed) {
      for (var j = word * width; count > 1 && j < (word + 1) * width; j++) {
        out[j] /= count;
      }
    }
    document.shared = out;
  }

  /// The pieces of the words [from] to [end], and of each piece the first and
  /// the last word it belongs to. The marks at the ends belong to none.
  (List<int>, List<(int, int)>) _divide(List<Word> words, int from, int end) {
    const none = (0, -1);
    // Words that are written together are cut as one, so the text is needed.
    final text = StringBuffer(), owner = <int>[];
    for (var i = from; i < end; i++) {
      final word = _pieces.normalise(words[i].text);
      text.write(word);
      owner.addAll(Iterable.generate(word.length, (_) => i));
      if (words[i].space) {
        text.write(' ');
        owner.add(i);
      }
    }
    final ids = [_pieces.start], owners = [none];
    for (final unit in _pieces.units('$text')) {
      var at = unit.start;
      for (final id in _pieces.pieces(unit[0]!)) {
        final to = id == _pieces.unknown
            ? unit.end
            : at + _pieces.tokens[id].length - (at == unit.start ? 0 : 2);
        ids.add(id);
        owners.add((owner[at], owner[to - 1]));
        at = to;
      }
    }
    ids.add(_pieces.end);
    owners.add(none);
    final most = min(ids.length, _encoder.longest);
    return (ids.sublist(0, most), owners.sublist(0, most));
  }
}
