import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_translate/kernel.dart';

import 'model.dart';
import 'msgpack.dart';

/// Heads and relations of the words of a text.
class Tree {
  Tree(this.heads, this.labels) : left = Int32List(heads.length), right = Int32List(heads.length) {
    measure();
  }

  /// The head of each word. The root of a sentence is its own head.
  final List<int> heads;
  final List<String> labels;

  /// The first and the last word below each word.
  final Int32List left, right;

  /// Whether each word begins a sentence.
  late List<bool> starts;

  int get length => heads.length;

  /// Finds the reach of each word, and the sentences. Has the same limits as
  /// spaCy for trees whose branches cross.
  void measure() {
    for (var i = 0; i < length; i++) {
      left[i] = right[i] = i;
    }
    for (var round = 0; round <= 11; round++) {
      for (var i = 0; i < length; i++) {
        _widen(i);
      }
      for (var i = length - 1; i >= 0; i--) {
        _widen(i);
      }
      if (_isClosed()) break;
    }
    starts = List.filled(length, false);
    for (var i = 0; i < length; i++) {
      if (heads[i] == i) starts[left[i]] = true;
    }
  }

  void _widen(int child) {
    final head = heads[child];
    if (left[child] < left[head]) left[head] = left[child];
    if (right[child] > right[head]) right[head] = right[child];
  }

  bool _isClosed() {
    final starts = {
      for (var i = 0; i < length; i++)
        if (heads[i] == i) left[i],
    };
    var start = 0;
    for (var i = 0; i < length; i++) {
      if (!(i > 0 && starts.contains(i) || i == length - 1)) continue;
      for (var j = start; j < i; j++) {
        if (heads[j] < start || heads[j] > i) return false;
      }
      start = i;
    }
    return true;
  }

  Iterable<int> _children(int head) sync* {
    for (var i = left[head]; i <= right[head]; i++) {
      if (i != head && heads[i] == head) yield i;
    }
  }

  /// Puts branches that cross others where they belong. The parser marks them
  /// with the relation of their true head: `obl||xcomp` (Nivre and Nilsson
  /// 2005).
  void uncross(bool Function(int) isSpace) {
    for (var i = 0; i < length; i++) {
      final cut = labels[i].indexOf('||');
      if (cut < 0) continue;
      heads[i] = _headBelow(i, labels[i].substring(cut + 2), isSpace);
      labels[i] = labels[i].substring(0, cut);
    }
    measure();
  }

  int _headBelow(int word, String label, bool Function(int) isSpace) {
    final seen = <int>{};
    for (var queue = [heads[word]]; queue.isNotEmpty;) {
      final next = <int>[];
      for (final head in queue) {
        for (final child in _children(head)) {
          if (child == word || isSpace(child) || !seen.add(child)) continue;
          if (labels[child] == label) return child;
          next.add(child);
        }
      }
      queue = next;
    }
    return heads[word];
  }
}

enum Move { shift, reduce, left, right, stop }

/// The words that are being joined to a tree: a stack of those that wait for
/// more, and a buffer of those to come.
class ParserState {
  /// [starts] says of each word whether it begins a sentence, if that is known.
  ParserState(this.length, [this._starts])
    : _heads = Int32List(length)..fillRange(0, length, -1),
      _labels = List.filled(length, ''),
      _fixed = Uint8List(length),
      _opened = Uint8List(length),
      _lastLeft = Int32List(length)..fillRange(0, length, -1),
      _lastRight = Int32List(length)..fillRange(0, length, -1),
      _before = Int32List(length)..fillRange(0, length, -1);

  final int length;
  final List<bool?>? _starts;
  final Int32List _heads;
  final List<String> _labels;

  /// Words that must not leave the stack for the buffer again, and words found
  /// to begin a sentence.
  final Uint8List _fixed, _opened;

  /// The latest child on either side, and before each child the one before.
  final Int32List _lastLeft, _lastRight, _before;
  final List<int> _stack = [], _returned = [];
  int _next = 0;

  int get _waiting => length - _next + _returned.length;

  bool get isFinal => _stack.isEmpty && _waiting == 0;

  int buffer(int i) {
    if (i < _returned.length) return _returned[_returned.length - 1 - i];
    final word = _next + i - _returned.length;
    return word < length ? word : -1;
  }

  int stack(int i) => i < _stack.length ? _stack[_stack.length - 1 - i] : -1;

  bool _begins(int word) => word >= 0 && (_opened[word] == 1 || (_starts?[word] ?? false));

  bool _continues(int word) => word >= 0 && _starts?[word] == false;

  bool allows(Move move, [String label = '']) {
    final waiting = _waiting;
    switch (move) {
      case Move.shift:
        if (_stack.isEmpty) return waiting > 0;
        return waiting >= 2 && !_begins(buffer(0)) && _fixed[buffer(0)] == 0;
      case Move.reduce:
        if (_stack.isEmpty) return false;
        return waiting == 0 || !(_stack.length == 1 && _continues(buffer(0)));
      case Move.left || Move.right:
        if (_stack.isEmpty || waiting == 0 || _begins(buffer(0))) return false;
        return label != 'subtok' || stack(0) == buffer(0) - 1;
      case Move.stop:
        if (waiting < 2) return false;
        final next = buffer(1);
        return next == buffer(0) + 1 && !_begins(next) && !_continues(next);
    }
  }

  void apply(Move move, String label) {
    switch (move) {
      case Move.shift:
        _push();
      case Move.reduce:
        final word = _stack.removeLast();
        if (_heads[word] < 0 && _stack.isNotEmpty) {
          _fixed[word] = 1;
          _returned.add(word);
        }
      case Move.left:
        final head = buffer(0);
        _join(head, stack(0), label);
        _fixed[head] = 0;
        _stack.removeLast();
      case Move.right:
        _join(stack(0), buffer(0), label);
        _push();
      case Move.stop:
        _opened[buffer(1)] = 1;
    }
  }

  void _push() => _stack.add(_returned.isEmpty ? _next++ : _returned.removeLast());

  void _join(int head, int child, String label) {
    final old = _heads[child];
    if (old >= 0) {
      final last = old > child ? _lastLeft : _lastRight;
      if (last[old] == child) last[old] = _before[child];
    }
    final last = head > child ? _lastLeft : _lastRight;
    _before[child] = last[head];
    last[head] = child;
    _heads[child] = head;
    _labels[child] = label;
  }

  /// Ends at once. Only for the case that no move is allowed.
  void give() {
    _stack.clear();
    _returned.clear();
    _next = length;
  }

  /// The words that the model looks at, -1 where there is none.
  void look(Int32List out) {
    final b = buffer(0), s = stack(0);
    out[0] = b;
    out[1] = buffer(1);
    out[2] = s;
    out[3] = stack(1);
    out[4] = stack(2);
    out[5] = b < 0 ? -1 : _lastLeft[b];
    out[6] = s < 0 ? -1 : _lastLeft[s];
    out[7] = s < 0 ? -1 : _lastRight[s];
  }

  Tree get tree => Tree(
    [for (var i = 0; i < length; i++) _heads[i] < 0 ? i : _heads[i]],
    [for (var i = 0; i < length; i++) _heads[i] < 0 ? 'ROOT' : _labels[i]],
  );
}

/// The moves of a parser in the order in which it scores them, from the file
/// `moves`.
List<(Move, String)> readMoves(Uint8List file) => readMovesOf(file, Move.values);

/// The same for a model that knows other [kinds] of moves.
List<(M, String)> readMovesOf<M>(Uint8List file, List<M> kinds) {
  final moves = (MsgpackReader(file).read()! as Map<Object?, Object?>)['moves']! as String;
  final byAction = jsonDecode(moves) as Map<String, Object?>;
  final out = <(M, String)>[], late = <(int, String, M)>[];
  int down((int, String, M) a, (int, String, M) b) =>
      a.$1 != b.$1 ? b.$1 - a.$1 : b.$2.compareTo(a.$2);
  for (final action in byAction.keys.toList()..sort()) {
    final move = kinds[int.parse(action)];
    final labels = [
      for (final MapEntry(:key, :value) in (byAction[action]! as Map<String, Object?>).entries)
        (value! as int, key, move),
    ]..sort(down);
    for (final entry in labels) {
      entry.$1 < 0 ? late.add(entry) : out.add((move, entry.$2));
    }
  }
  // Labels that were added after the training come last, each with all its moves.
  for (final (_, label, _) in [...late]..sort(down)) {
    for (final (_, other, move) in late) {
      if (other == label && !out.contains((move, label))) out.add((move, label));
    }
  }
  return out;
}

/// Something that is built move by move, as a [MoveScorer] says.
abstract interface class Building {
  /// How many moves there are.
  int get moves;

  bool get isFinal;

  /// The words that the model looks at, -1 where there is none.
  void look(Int32List out);

  /// Puts 1 for each move that is allowed now, and 0 for the others.
  void mark(Uint8List allowed);

  void take(int move);

  /// Ends at once. Only for the case that no move is allowed.
  void give();
}

/// A tree that is built with [_moves].
class TreeBuilding implements Building {
  TreeBuilding(this.state, this._moves);

  final ParserState state;
  final List<(Move, String)> _moves;
  final _kinds = List.filled(Move.values.length, false);

  @override
  int get moves => _moves.length;

  @override
  bool get isFinal => state.isFinal;

  @override
  void look(Int32List out) => state.look(out);

  @override
  void mark(Uint8List allowed) {
    for (final move in Move.values) {
      _kinds[move.index] = state.allows(move);
    }
    for (var i = 0; i < _moves.length; i++) {
      final (move, label) = _moves[i];
      final may = _kinds[move.index] && (label != 'subtok' || state.allows(move, label));
      allowed[i] = may ? 1 : 0;
    }
  }

  @override
  void take(int move) => state.apply(_moves[move].$1, _moves[move].$2);

  @override
  void give() => state.give();
}

/// spaCy's TransitionBasedParser: it looks at a few words and scores each of
/// [_moves] moves.
class MoveScorer {
  MoveScorer(Kernel kernel, ModelFile file, this._moves, {required int looks}) : _looks = looks {
    final model = file.named('parser_model').single,
        lower = file.nodes[model.refs['lower']! as int];
    // Parsers for transformers score the moves without this layer.
    final upper = model.attribute('has_upper') == true
        ? file.nodes[model.refs['upper']! as int]
        : null;
    _reduce = Affine.of(kernel, file.named('linear').firstWhere((node) => !identical(node, upper)));
    _upper = upper == null ? null : Affine.of(kernel, upper);
    final weights = lower.matrix('W');
    final [seen, hidden, pieces, inner] = weights.shape;
    if (seen != looks || (_upper?.rows ?? hidden) < _moves) {
      throw const FormatException('The parser of the pipeline is of an unknown kind');
    }
    _pieces = pieces;
    _hidden = hidden;
    final size = looks * hidden * pieces;
    _lower = Affine(kernel, weights.numbers, null, size, inner);
    _bias = lower.matrix('b').numbers;
    _pad = lower.matrix('pad').numbers;
    if (model.attribute('unseen_classes') case final List<Object?> unseen) {
      _unseen.addAll(unseen.cast<int>());
    }
  }

  static const _useSimd = bool.fromEnvironment('dart.library.io');

  final int _looks, _moves;
  final Set<int> _unseen = {};
  late final Affine _reduce, _lower;
  late final Affine? _upper;
  late final int _pieces, _hidden;
  late final Float32List _bias, _pad;

  /// How far the numbers of two words from [prepare] are apart.
  int get stride => _lower.stride;

  /// What the parser needs to know of [n] words with the [vectors] of an
  /// encoder.
  Float32List prepare(Float32List vectors, int n, int width) {
    final x = Float32List(n * _reduce.columns);
    for (var i = 0; i < n; i++) {
      x.setRange(i * _reduce.columns, i * _reduce.columns + width, vectors, i * width);
    }
    final reduced = _reduce.apply(x, n);
    if (_reduce.stride == _lower.columns) return _lower.apply(reduced, n);
    final y = Float32List(n * _lower.columns);
    for (var i = 0; i < n; i++) {
      final to = i * _lower.columns;
      y.setRange(to, to + _reduce.rows, reduced, i * _reduce.stride);
    }
    return _lower.apply(y, n);
  }

  /// Builds step by step. [prepared] gives what [prepare] found for a word, and
  /// where that begins.
  Iterable<void> run(Building building, (Float32List, int) Function(int word) prepared) sync* {
    final size = _hidden * _pieces, sums = Float32List(size), words = Int32List(_looks);
    final upper = _upper, count = upper?.rows ?? _hidden;
    final x = Float32List(upper?.columns ?? _hidden), allowed = Uint8List(_moves);
    final upperOut = upper == null ? null : Float32List(upper.stride);
    final useSimd = _useSimd && size & 3 == 0;
    final quads = size >> 2;
    final sums4 = useSimd ? Float32x4List.sublistView(sums) : null;
    final pad4 = useSimd && _pad.offsetInBytes & 15 == 0 && _pad.length & 3 == 0
        ? Float32x4List.sublistView(_pad)
        : null;
    final quadViews = useSimd ? Map<Float32List, Float32x4List?>.identity() : null;
    Float32List? lastBuf;
    Float32x4List? lastBuf4;
    for (var step = 1; !building.isFinal; step++) {
      building.look(words);
      sums.setAll(0, _bias);
      for (var f = 0; f < _looks; f++) {
        final w = words[f];
        if (w < 0) {
          final from = f * size;
          if (sums4 != null && pad4 != null) {
            final base = from >> 2;
            for (var i = 0; i < quads; i++) {
              sums4[i] += pad4[base + i];
            }
          } else {
            for (var i = 0; i < size; i++) {
              sums[i] += _pad[from + i];
            }
          }
          continue;
        }
        final (numbers, start) = prepared(w);
        final from = start + f * size;
        if (sums4 != null && quadViews != null && from & 3 == 0) {
          Float32x4List? num4;
          if (identical(numbers, lastBuf)) {
            num4 = lastBuf4;
          } else {
            num4 = quadViews.containsKey(numbers)
                ? quadViews[numbers]
                : (quadViews[numbers] = numbers.offsetInBytes & 15 == 0 && numbers.length & 3 == 0
                      ? Float32x4List.sublistView(numbers)
                      : null);
            lastBuf = numbers;
            lastBuf4 = num4;
          }
          if (num4 != null) {
            final base = from >> 2;
            for (var i = 0; i < quads; i++) {
              sums4[i] += num4[base + i];
            }
            continue;
          }
        }
        for (var i = 0; i < size; i++) {
          sums[i] += numbers[from + i];
        }
      }
      for (var o = 0, at = 0; o < _hidden; o++) {
        var best = sums[at++];
        for (var p = 1; p < _pieces; p++) {
          final other = sums[at++];
          if (other > best) best = other;
        }
        x[o] = _pieces == 1 && best < 0 && upper != null ? 0 : best;
      }
      final Float32List scores;
      if (upper != null && upperOut != null) {
        upper.applyInto(x, 1, upperOut);
        scores = upperOut;
      } else {
        scores = x;
      }
      if (_unseen.isNotEmpty) {
        var least = scores[0];
        for (var i = 1; i < count; i++) {
          if (scores[i] < least) least = scores[i];
        }
        for (final i in _unseen) {
          scores[i] = least;
        }
      }
      building.mark(allowed);
      var best = -1;
      for (var i = 0; i < _moves; i++) {
        if (allowed[i] == 1 && (best < 0 || scores[i] > scores[best])) best = i;
      }
      best < 0 ? building.give() : building.take(best);
      if (step % 64 == 0) yield null;
    }
  }
}
