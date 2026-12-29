import 'dart:typed_data';

import 'package:folio_translate/kernel.dart';

import 'features.dart';
import 'hash.dart';
import 'msgpack.dart';
import 'vectors.dart';

const _useSimd = bool.fromEnvironment('dart.library.io');

/// Numbers in rows and columns, in blocks if there are more dimensions.
class Matrix {
  const Matrix(this.shape, this.numbers);

  final List<int> shape;
  final Float32List numbers;
}

/// A layer in a file of thinc.
class ModelNode {
  ModelNode(this.name, this.refs, this._attributes, this._parameters);

  final String name;
  final Map<Object?, Object?> refs, _attributes, _parameters;

  Object? attribute(String name) => switch (_attributes[name]) {
    final Uint8List bytes => MsgpackReader(bytes).read(),
    final other => other,
  };

  Matrix matrix(String name) {
    final array = _parameters[name];
    if (array case {
      'type': '<f4',
      'shape': final List<Object?> rawShape,
      'data': final Uint8List data,
    }) {
      final shape = <int>[];
      var expected = 1;
      for (final dim in rawShape) {
        if (dim is! int || dim < 0) {
          throw FormatException('The layer ${this.name} has an invalid matrix shape for $name');
        }
        if (dim > 0 && expected > (data.length ~/ 4) ~/ dim + 1) {
          throw FormatException('The layer ${this.name} matrix $name does not match its data size');
        }
        shape.add(dim);
        expected *= dim;
      }
      final numbers = floats(data);
      if (shape.isNotEmpty && numbers.length != expected) {
        throw FormatException('The layer ${this.name} matrix $name does not match its data size');
      }
      return Matrix(shape, numbers);
    }
    throw FormatException('The layer ${this.name} has no matrix $name that can be read');
  }
}

/// Little-endian numbers of 32 bits, copied to where the processor wants them.
Float32List floats(Uint8List data) {
  if (data.length % 4 != 0) {
    throw FormatException('Matrix byte length ${data.length} is not a multiple of 4');
  }
  return Uint8List.fromList(data).buffer.asFloat32List();
}

/// The layers in the file of a model, in the order in which thinc visits them.
class ModelFile {
  ModelFile(Uint8List bytes) {
    if (MsgpackReader(bytes).read() case {
      'nodes': final List<Object?> nodes,
      'attrs': final List<Object?> attributes,
      'params': final List<Object?> parameters,
    } when attributes.length == nodes.length && parameters.length == nodes.length) {
      for (final (i, node) in nodes.indexed) {
        if (node case {'name': final String name, 'refs': final Map<Object?, Object?> refs}) {
          final attrs = attributes[i];
          final params = parameters[i];
          if (attrs is! Map<Object?, Object?> || params is! Map<Object?, Object?>) {
            throw const FormatException('The file is not a thinc model');
          }
          this.nodes.add(ModelNode(name, refs, attrs, params));
        }
      }
    } else {
      throw const FormatException('The file is not a thinc model');
    }
  }

  final List<ModelNode> nodes = [];

  Iterable<ModelNode> named(String name) => nodes.where((node) => node.name == name);
}

/// A matrix and what is added after the multiplication.
class Affine {
  Affine(Kernel kernel, Float32List weights, this._bias, this.rows, this._columns)
    : columns = (_columns + 3) & ~3,
      stride = (rows + 7) & ~7 {
    final out = Float32List(stride * columns);
    for (var r = 0; r < rows; r++) {
      final to = (r & ~7) * columns + (r & 7), from = r * _columns;
      for (var c = 0; c < _columns; c++) {
        out[to + c * 8] = weights[from + c];
      }
    }
    _tiles = kernel.tiles(out, stride, columns);
  }

  factory Affine.of(Kernel kernel, ModelNode node) {
    final weights = node.matrix('W'), bias = node.matrix('b');
    return Affine(kernel, weights.numbers, bias.numbers, bias.numbers.length, weights.shape.last);
  }

  final Float32List? _bias;
  final int rows, _columns;

  /// Numbers that a vector takes before and after, with some unused at the end.
  final int columns, stride;
  late final Tiles _tiles;

  /// Results for [n] vectors, each [stride] numbers after the last.
  Float32List apply(Float32List x, int n) {
    final y = Float32List(n * stride);
    applyInto(x, n, y);
    return y;
  }

  /// Writes results for [n] vectors into [y], each [stride] numbers after the
  /// last.
  void applyInto(Float32List x, int n, Float32List y) {
    if (n > 0) _tiles.multiply(x, n, y);
    final bias = _bias;
    if (bias == null) return;
    for (var i = 0; i < n; i++) {
      final at = i * stride;
      for (var r = 0; r < rows; r++) {
        y[at + r] += bias[r];
      }
    }
  }
}

/// Keeps the largest of several candidates for each number, then brings the
/// numbers to a common scale.
class MaxoutNorm {
  MaxoutNorm(Kernel kernel, ModelNode maxout, ModelNode norm)
    : _affine = Affine.of(kernel, maxout),
      pieces = maxout.matrix('b').shape[1],
      width = maxout.matrix('b').shape[0],
      _scale = norm.matrix('G').numbers,
      _shift = norm.matrix('b').numbers {
    _row = Float64List(width);
  }

  final Affine _affine;
  final Float32List _scale, _shift;
  final int pieces, width;
  late final Float64List _row;

  int get columns => _affine.columns;

  /// Adds the results for [n] vectors to [out] from [at] on, using [base] (or
  /// [out] itself) as the residual input.
  void addTo(Float32List out, int at, Float32List x, int n, {Float32List? base}) {
    final y = _affine.apply(x, n), row = _row, source = base ?? out;
    for (var i = 0; i < n; i++) {
      var from = i * _affine.stride, sum = 0.0;
      for (var o = 0; o < width; o++) {
        var best = y[from++];
        for (var p = 1; p < pieces; p++) {
          final other = y[from++];
          if (other > best) best = other;
        }
        row[o] = best;
        sum += best;
      }
      final mean = sum / width;
      var squares = 0.0;
      for (var o = 0; o < width; o++) {
        final d = row[o] - mean;
        squares += d * d;
      }
      final by = 1 / _root(squares / width + 1e-8);
      final to = at + i * width;
      for (var o = 0; o < width; o++) {
        out[to + o] = source[to + o] + ((row[o] - mean) * by * _scale[o] + _shift[o]);
      }
    }
  }
}

double _root(double x) => Float64x2.splat(x).sqrt().x;

class _Embedding {
  _Embedding(ModelNode node, this.column) : _seed = node.attribute('seed')! as int {
    final matrix = node.matrix('E');
    _count = matrix.shape[0];
    _width = matrix.shape[1];
    _numbers = matrix.numbers;
    _numbers4 =
        _useSimd && _width & 3 == 0 && _numbers.offsetInBytes & 15 == 0 && _numbers.length & 3 == 0
        ? Float32x4List.sublistView(_numbers)
        : null;
  }

  late final int _count, _width;
  late final Float32List _numbers;
  late final Float32x4List? _numbers4;
  final int _seed;

  /// Which feature of a word is looked up.
  final Feature column;
  final _rows = Int32List(4);

  void write(Hash64 id, Float32List out, int at, [Float32x4List? out4]) {
    final width = _width;
    embeddingRows(id, _seed, _count, _rows, 0);
    final numbers4 = _numbers4;
    if (numbers4 != null && out4 != null && at & 3 == 0) {
      final quads = width >> 2;
      final a = _rows[0] * quads, b = _rows[1] * quads;
      final c = _rows[2] * quads, d = _rows[3] * quads;
      final to = at >> 2;
      for (var i = 0; i < quads; i++) {
        out4[to + i] = numbers4[a + i] + numbers4[b + i] + numbers4[c + i] + numbers4[d + i];
      }
      return;
    }
    final numbers = _numbers;
    final a = _rows[0] * width, b = _rows[1] * width, c = _rows[2] * width, d = _rows[3] * width;
    for (var i = 0; i < width; i++) {
      out[at + i] = numbers[a + i] + numbers[b + i] + numbers[c + i] + numbers[d + i];
    }
  }
}

/// Turns words into vectors that know their neighbours: spaCy's MultiHashEmbed
/// and MaxoutWindowEncoder.
class Tok2Vec {
  Tok2Vec(Kernel kernel, ModelFile file, this._vectors) {
    final columns = [
      for (final name in file.named('extract_features').single.attribute('columns')! as List)
        featureOf(name),
    ];
    for (final node in file.named('hashembed')) {
      _embeddings.add(_Embedding(node, columns[node.attribute('column')! as int]));
    }
    final static = file.named('static_vectors').firstOrNull;
    if (static != null) {
      if (_vectors == null) throw const FormatException('The vectors of the words are missing');
      final weights = static.matrix('W');
      _static = Affine(kernel, weights.numbers, null, weights.shape[0], weights.shape[1]);
    }
    final maxouts = file.named('maxout').toList(), norms = file.named('layernorm').toList();
    if (maxouts.length != norms.length || maxouts.isEmpty) {
      throw const FormatException('The encoder of the pipeline is of an unknown kind');
    }
    final layers = [
      for (var i = 0; i < maxouts.length; i++) MaxoutNorm(kernel, maxouts[i], norms[i]),
    ];
    _mix = layers.first;
    _layers = layers.sublist(1);
    width = _mix.width;
    _window = file.named('expand_window').firstOrNull?.attribute('window_size') as int? ?? 1;
    final parts = _embeddings.length + (_static == null ? 0 : 1);
    if (maxouts.first.matrix('W').shape.last != parts * width ||
        maxouts.skip(1).any((m) => m.matrix('W').shape.last != (2 * _window + 1) * width)) {
      throw const FormatException('The encoder of the pipeline is of an unknown kind');
    }
  }

  final Vectors? _vectors;
  final List<_Embedding> _embeddings = [];
  Affine? _static;
  late final MaxoutNorm _mix;
  late final List<MaxoutNorm> _layers;
  late final int _window;

  /// Numbers in the vector of a word.
  late final int width;

  static const _chunk = 60;

  /// Computes vectors for [words], [width] numbers each, in small steps. In the
  /// end, [done] gets them.
  Iterable<void> vectors(List<WordFeatures> words, void Function(Float32List) done) sync* {
    final n = words.length;
    // The encoder sees rows of zeros before the first word and after the last,
    // which take part in the computation.
    final around = _window * _layers.length, all = n + 2 * around;
    var curr = Float32List(all * width);
    for (var from = 0; from < n; from += _chunk) {
      final end = from + _chunk < n ? from + _chunk : n;
      final x = _embed(words, from, end);
      _mix.addTo(curr, (around + from) * width, x, end - from);
      yield null;
    }
    var next = _layers.isEmpty ? curr : Float32List(all * width);
    for (final layer in _layers) {
      final step = layer.columns;
      // A chunk needs a row of the one before as it was.
      for (var from = 0; from < all; from += _chunk) {
        final end = from + _chunk < all ? from + _chunk : all;
        final x = Float32List((end - from) * step);
        for (var i = from; i < end; i++) {
          for (var w = 0; w <= 2 * _window; w++) {
            final other = i + w - _window, to = (i - from) * step + w * width;
            if (other < 0 || other >= all) continue;
            x.setRange(to, to + width, curr, other * width);
          }
        }
        layer.addTo(next, from * width, x, end - from, base: curr);
        yield null;
      }
      final swap = curr;
      curr = next;
      next = swap;
    }
    done(Float32List.sublistView(curr, around * width, (around + n) * width));
  }

  Float32List _embed(List<WordFeatures> words, int from, int end) {
    final n = end - from, step = _mix.columns, out = Float32List(n * step);
    final out4 = _useSimd && out.offsetInBytes & 15 == 0 && out.length & 3 == 0
        ? Float32x4List.sublistView(out)
        : null;
    for (var i = 0; i < n; i++) {
      var at = i * step;
      for (final embedding in _embeddings) {
        embedding.write(words[from + i][embedding.column], out, at, out4);
        at += width;
      }
    }
    final static = _static;
    if (static == null) return out;
    final x = Float32List(static.columns * n);
    for (var i = 0; i < n; i++) {
      _vectors!.write(words[from + i].text, x, i * static.columns);
    }
    final y = static.apply(x, n), at = _embeddings.length * width;
    for (var i = 0; i < n; i++) {
      out.setRange(i * step + at, i * step + at + width, y, i * static.stride);
    }
    return out;
  }
}
