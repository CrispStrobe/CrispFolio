import 'dart:typed_data';

import 'package:folio_translate/kernel.dart';

import 'edit_trees.dart';
import 'model.dart';
import 'names.dart';
import 'parser.dart';
import 'text.dart';
import 'word.dart';

/// Computes the vectors that several parts share.
class SharedVectors implements Component {
  SharedVectors(this.encoder);

  final Tok2Vec encoder;

  @override
  Iterable<void> run(Document document) =>
      encoder.vectors(document.features, (vectors) => document.shared = vectors);
}

/// Gives [done] the vectors of the words, from an encoder of this part or the
/// shared one.
Iterable<void> _vectors(
  Document document,
  Tok2Vec? own,
  int width,
  void Function(Float32List) done,
) {
  if (own != null) return own.vectors(document.features, done);
  final shared = document.shared;
  if (shared == null || shared.length != document.words.length * width) {
    throw const FormatException('The vectors that this pipeline shares are missing');
  }
  done(shared);
  return const [];
}

/// A layer that scores labels.
class Scorer {
  Scorer(Kernel kernel, ModelFile file, this._encoder)
    : _affine = Affine.of(kernel, file.named('softmax').single),
      _width = file.named('softmax').single.matrix('W').shape[1];

  final Tok2Vec? _encoder;
  final Affine _affine;
  final int _width;

  int get labels => _affine.rows;

  /// Computes scores for a few words at a time, and gives [see] the first word,
  /// the end, the scores, and how far those of two words are apart.
  Iterable<void> run(
    Document document,
    void Function(int from, int end, Float32List scores, int stride) see,
  ) sync* {
    late Float32List vectors;
    yield* _vectors(document, _encoder, _width, (found) => vectors = found);
    final n = document.words.length, chunk = labels > 5000 ? 12 : 60;
    for (var from = 0; from < n; from += chunk) {
      final end = from + chunk < n ? from + chunk : n;
      final x = Float32List((end - from) * _affine.columns);
      for (var i = from; i < end; i++) {
        final to = (i - from) * _affine.columns;
        x.setRange(to, to + _width, vectors, i * _width);
      }
      see(from, end, _affine.apply(x, end - from), _affine.stride);
      yield null;
    }
  }
}

int _best(Float32List scores, int from, int count) {
  var best = 0, most = scores[from];
  for (var i = 1; i < count; i++) {
    final score = scores[from + i];
    if (score > most) {
      most = score;
      best = i;
    }
  }
  return best;
}

/// Gives each word the label with the highest score.
class Tagger implements Component {
  Tagger(this._scorer, this._labels, this._set) {
    if (_scorer.labels < _labels) {
      throw const FormatException('A tagger of the pipeline does not fit its labels');
    }
  }

  final Scorer _scorer;
  final int _labels;
  final void Function(Word word, int label) _set;

  @override
  Iterable<void> run(Document document) => _scorer.run(document, (from, end, scores, stride) {
    for (var i = from; i < end; i++) {
      _set(document.words[i], _best(scores, (i - from) * stride, _scorer.labels));
    }
  });
}

/// Finds lemmas with the rules of [EditTrees].
class TreeLemmatizer implements Component {
  TreeLemmatizer(
    this._scorer,
    this._trees,
    this._labels, {
    required this.tries,
    required this.backoff,
    required this.overwrite,
  });

  final Scorer _scorer;
  final EditTrees _trees;
  final List<int> _labels;

  /// How many of the best rules are tried.
  final int tries;

  /// The lemma if no rule fits.
  final String Function(Word word)? backoff;
  final bool overwrite;

  @override
  Iterable<void> run(Document document) => _scorer.run(document, (from, end, scores, stride) {
    for (var i = from; i < end; i++) {
      final word = document.words[i];
      if (word.lemma.isNotEmpty && !overwrite) continue;
      final at = (i - from) * stride;
      String? lemma;
      for (var t = 0; t < tries && t < _labels.length && lemma == null; t++) {
        final best = _best(scores, at, _labels.length);
        lemma = _trees.apply(_labels[best], word.text);
        scores[at + best] = double.negativeInfinity;
      }
      lemma ??= backoff?.call(word);
      if (lemma != null) word.lemma = lemma;
    }
  });
}

/// Builds something move by move, from vectors of the words.
class _Moves {
  _Moves(this._scorer, this._encoder, this._width);

  final MoveScorer _scorer;
  final Tok2Vec? _encoder;
  final int _width;

  Iterable<void> run(Document document, Building building) sync* {
    final n = document.words.length;
    late Float32List vectors;
    yield* _vectors(document, _encoder, _width, (found) => vectors = found);
    final parts = <Float32List>[];
    for (var from = 0; from < n; from += _chunk) {
      final end = from + _chunk < n ? from + _chunk : n;
      final part = Float32List.sublistView(vectors, from * _width, end * _width);
      parts.add(_scorer.prepare(part, end - from, _width));
      yield null;
    }
    yield* _scorer.run(building, (word) {
      final part = parts[word ~/ _chunk];
      return (part, word % _chunk * _scorer.stride);
    });
  }

  static const _chunk = 60;
}

/// Finds the heads of the words, and with them the sentences.
class ParserComponent implements Component {
  /// [width] is that of the shared vectors, or of its own [encoder].
  ParserComponent(MoveScorer scorer, this._list, Tok2Vec? encoder, int width)
    : _moves = _Moves(scorer, encoder, encoder?.width ?? width);

  final List<(Move, String)> _list;
  final _Moves _moves;

  @override
  Iterable<void> run(Document document) sync* {
    final words = document.words, n = words.length;
    final state = ParserState(n, [for (final word in words) word.starts]);
    yield* _moves.run(document, TreeBuilding(state, _list));
    final tree = state.tree;
    for (var i = 0; i < n; i++) {
      // A part of a word that got no head stays with that word.
      if (words[i].isEnclitic && tree.heads[i] == i) tree.heads[i] = i - 1;
    }
    tree.measure();
    tree.uncross((i) => isSpace(words[i].text));
    for (final (i, word) in words.indexed) {
      word
        ..head = tree.heads[i]
        ..dep = tree.labels[i]
        ..starts = tree.starts[i];
    }
  }
}

/// Finds the names of persons, places and other things.
class NameFinder implements Component {
  NameFinder(MoveScorer scorer, this._list, Tok2Vec? encoder, int width)
    : _moves = _Moves(scorer, encoder, encoder?.width ?? width);

  final List<(NameMove, String)> _list;
  final _Moves _moves;

  @override
  Iterable<void> run(Document document) sync* {
    final words = document.words;
    final names = NameBuilding(
      words.length,
      _list,
      starts: (i) => words[i].starts == true,
      isSpace: (i) => isSpace(words[i].text),
    );
    yield* _moves.run(document, names);
    for (final (i, word) in words.indexed) {
      word.name = names.labels[i];
    }
  }
}
