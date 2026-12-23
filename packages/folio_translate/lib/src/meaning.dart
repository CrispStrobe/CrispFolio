import 'dart:math';
import 'dart:typed_data';

import 'gguf.dart';
import 'kernel.dart';
import 'layers.dart';
import 'tokenizer.dart';

/// Turns texts into vectors that point the same way if the texts mean the same,
/// in whichever language: an encoder of the kind XLM-RoBERTa, such as
/// multilingual-e5.
class MeaningModel {
  MeaningModel(GgufFile file) {
    if (file.values['general.architecture'] != 'bert') {
      throw const FormatException('This model is not of the kind "bert"');
    }
    int number(String key) => file.values['bert.$key'] as int;
    Matrix matrix(String name) =>
        file.matrices[name] ?? (throw FormatException('The model lacks "$name"'));
    size = number('embedding_length');
    _heads = number('attention.head_count');
    final least = (file.values['bert.attention.layer_norm_epsilon'] as num).toDouble();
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
    LayerNorm norm(String name) =>
        LayerNorm(matrix('$name.weight').toList(), matrix('$name.bias').toList(), least: least);
    final kernel = Kernel();
    Linear linear(String name) =>
        Linear(matrix('$name.weight'), matrix('$name.bias').toList(), kernel: kernel);
    _words = matrix('token_embd.weight');
    _positions = matrix('position_embd.weight');
    _kind = Float32List(size);
    file.matrices['token_types.weight']?.read(0, _kind);
    _first = norm('token_embd_norm');
    for (var i = 0; i < number('block_count'); i++) {
      final n = 'blk.$i';
      _layers.add((
        q: linear('$n.attn_q'),
        k: linear('$n.attn_k'),
        v: linear('$n.attn_v'),
        o: linear('$n.attn_output'),
        attended: norm('$n.attn_output_norm'),
        up: linear('$n.ffn_up'),
        down: linear('$n.ffn_down'),
        forwarded: norm('$n.layer_output_norm'),
      ));
    }
  }

  /// How many numbers a vector has.
  late final int size;
  late final int _heads, _start, _end, _unknown;
  late final Pieces _pieces;
  final _ids = <String, int>{};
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

  /// The numbers of the pieces of [text]. What goes beyond [longest] is left out.
  List<int> encode(String text, {int longest = 256}) {
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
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
    final ids = encode(text), n = ids.length;
    var x = Float32List(n * size);
    final word = Float32List(size), place = Float32List(size);
    for (final (i, id) in ids.indexed) {
      _words.read(id, word);
      _positions.read(i, place);
      for (var j = 0; j < size; j++) {
        x[i * size + j] = word[j] + place[j] + _kind[j];
      }
    }
    x = _first.add(x, Float32List(x.length), n);
    for (final layer in _layers) {
      final seen = _attend(layer.q(x, n), layer.k(x, n), layer.v(x, n), n);
      x = layer.attended.add(x, layer.o(seen, n), n);
      final wide = layer.up(x, n);
      for (var i = 0; i < wide.length; i++) {
        wide[i] = _gelu(wide[i]);
      }
      x = layer.forwarded.add(x, layer.down(wide, n), n);
      yield null;
    }
    final out = Float32List(size);
    for (var i = 0; i < x.length; i++) {
      out[i % size] += x[i];
    }
    yield toLength1(out);
  }

  Float32List _attend(Float32List q, Float32List k, Float32List v, int n) {
    final out = Float32List(n * size), width = size ~/ _heads, quads = width ~/ 4;
    final root = 1 / sqrt(width), weights = Float64List(n);
    final q4 = quadsOf(q), k4 = quadsOf(k);
    final v4 = quadsOf(v), o4 = quadsOf(out);
    for (var h = 0; h < _heads; h++) {
      for (var i = 0; i < n; i++) {
        final at = (i * size + h * width) ~/ 4;
        var top = double.negativeInfinity;
        for (var j = 0; j < n; j++) {
          final w = weights[j] = dot(q4, at, k4, (j * size + h * width) ~/ 4, quads) * root;
          if (w > top) top = w;
        }
        var sum = 0.0;
        for (var j = 0; j < n; j++) {
          sum += weights[j] = exp(weights[j] - top);
        }
        for (var j = 0; j < n; j++) {
          addScaled(o4, at, v4, (j * size + h * width) ~/ 4, weights[j] / sum, quads);
        }
      }
    }
    return out;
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

double _gelu(double x) {
  if (x <= -_reach) return 0;
  if (x >= _reach) return x;
  final at = (x + _reach) * _steps, i = at.toInt();
  final low = _geluTable[i];
  return low + (_geluTable[i + 1] - low) * (at - i);
}
