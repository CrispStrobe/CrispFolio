import 'dart:math';
import 'dart:typed_data';

import 'gguf.dart';
import 'kernel.dart';
import 'layers.dart';

/// The encoder of a BERT model: gives a vector for each piece of a text that
/// tells what the piece means where it stands.
class BertEncoder {
  BertEncoder(GgufFile file) {
    if (file.values['general.architecture'] != 'bert') {
      throw const FormatException('This model is not of the kind "bert"');
    }
    int number(String key) => file.values['bert.$key'] as int;
    size = number('embedding_length');
    _heads = number('attention.head_count');
    final least = (file.values['bert.attention.layer_norm_epsilon'] as num).toDouble();
    LayerNorm norm(String name) => layerNorm(file, name, least: least);
    Linear linear(String name) => layer(file, name, columns: size, kernel: kernel);
    _words = matrixOf(file, 'token_embd.weight', columns: size);
    _positions = matrixOf(file, 'position_embd.weight', columns: size);
    _kind = Float32List(size);
    file.matrices['token_types.weight']?.read(0, _kind);
    _first = norm('token_embd_norm');
    for (var i = 0; i < number('block_count'); i++) {
      final n = 'blk.$i', up = linear('$n.ffn_up');
      _layers.add((
        q: linear('$n.attn_q'),
        k: linear('$n.attn_k'),
        v: linear('$n.attn_v'),
        o: linear('$n.attn_output'),
        attended: norm('$n.attn_output_norm'),
        up: up,
        down: layer(file, '$n.ffn_down', columns: up.weight.rows, kernel: kernel),
        forwarded: norm('$n.layer_output_norm'),
      ));
    }
  }

  static Matrix matrixOf(GgufFile file, String name, {int? columns}) {
    final whole = file.matrices[name] ?? (throw FormatException('The model lacks "$name"'));
    return columns == null || columns == whole.columns
        ? whole
        : Matrix.part(whole, columns: columns);
  }

  static Linear layer(GgufFile file, String name, {int? columns, Kernel? kernel}) => Linear(
    matrixOf(file, '$name.weight', columns: columns),
    matrixOf(file, '$name.bias').toList(),
    kernel: kernel,
  );

  static LayerNorm layerNorm(GgufFile file, String name, {required double least}) => LayerNorm(
    matrixOf(file, '$name.weight').toList(),
    matrixOf(file, '$name.bias').toList(),
    least: least,
  );

  /// How many numbers a vector has.
  late final int size;

  /// How many pieces a text may have.
  int get longest => _positions.rows;
  final kernel = Kernel();
  late final int _heads;
  late final Matrix _words, _positions;
  late final Float32List _kind;
  late final LayerNorm _first;
  final _layers =
      <
        ({
          Linear q,
          Linear k,
          Linear v,
          Linear o,
          LayerNorm attended,
          Linear up,
          Linear down,
          LayerNorm forwarded,
        })
      >[];

  /// The vectors for the pieces [ids], one after the other. They come with the
  /// last step; the others give null, so that a page can stay responsive.
  Iterable<Float32List?> steps(List<int> ids) sync* {
    final n = ids.length;
    var x = Float32List(n * size);
    final word = Float32List(size), place = Float32List(size);
    for (final (i, id) in ids.indexed) {
      _words.read(id, word);
      _positions.read(i, place);
      for (var j = 0; j < size; j++) {
        x[i * size + j] = word[j] + place[j] + _kind[j];
      }
    }
    x = _first(x, n);
    for (final layer in _layers) {
      yield null;
      final seen = _attend(layer.q(x, n), layer.k(x, n), layer.v(x, n), n);
      x = layer.attended.add(x, layer.o(seen, n), n);
      final wide = gelu(layer.up(x, n));
      x = layer.forwarded.add(x, layer.down(wide, n), n);
    }
    yield x;
  }

  Float32List _attend(Float32List q, Float32List k, Float32List v, int n) {
    // The kernel takes four numbers at a time: narrow heads are filled up with zeros.
    final narrow = size ~/ _heads, width = (narrow + 3) & ~3, quads = width ~/ 4;
    final row = _heads * width, out = Float32List(n * row);
    final q4 = quadsOf(_respace(q, narrow, width)), k4 = quadsOf(_respace(k, narrow, width));
    final v4 = quadsOf(_respace(v, narrow, width)), o4 = quadsOf(out);
    final root = 1 / sqrt(narrow), weights = Float64List(n);
    for (var h = 0; h < _heads; h++) {
      for (var i = 0; i < n; i++) {
        final at = (i * row + h * width) ~/ 4;
        var top = double.negativeInfinity;
        for (var j = 0; j < n; j++) {
          final w = weights[j] = dot(q4, at, k4, (j * row + h * width) ~/ 4, quads) * root;
          if (w > top) top = w;
        }
        var sum = 0.0;
        for (var j = 0; j < n; j++) {
          sum += weights[j] = exp(weights[j] - top);
        }
        for (var j = 0; j < n; j++) {
          addScaled(o4, at, v4, (j * row + h * width) ~/ 4, weights[j] / sum, quads);
        }
      }
    }
    return _respace(out, width, narrow);
  }

  /// Rows of [from] numbers become rows of [to] numbers.
  static Float32List _respace(Float32List x, int from, int to) {
    if (from == to) return x;
    final rows = x.length ~/ from, out = Float32List(rows * to), both = min(from, to);
    for (var r = 0; r < rows; r++) {
      for (var j = 0; j < both; j++) {
        out[r * to + j] = x[r * from + j];
      }
    }
    return out;
  }
}

const _steps = 512, _reach = 6;

/// The Gaussian error linear unit, from a table between -6 and 6.
final Float64List _geluTable = () {
  final out = Float64List(2 * _reach * _steps + 2);
  // The normal distribution, summed up in small steps (Simpson's rule).
  double density(double x) => exp(-x * x / 2) / sqrt(2 * pi);
  var below = 0.0;
  for (var i = 0; i < out.length; i++) {
    final x = i / _steps - _reach;
    out[i] = x * below;
    const h = 1 / _steps;
    below += h / 6 * (density(x) + 4 * density(x + h / 2) + density(x + h));
  }
  return out;
}();

/// Applies the unit to all numbers of [x], in place.
Float32List gelu(Float32List x) {
  for (var i = 0; i < x.length; i++) {
    final v = x[i];
    if (v >= _reach) continue;
    if (v <= -_reach) {
      x[i] = 0;
      continue;
    }
    final at = (v + _reach) * _steps, k = at.toInt(), low = _geluTable[k];
    x[i] = low + (_geluTable[k + 1] - low) * (at - k);
  }
  return x;
}
