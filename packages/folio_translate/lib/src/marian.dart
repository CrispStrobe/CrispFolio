import 'dart:math';
import 'dart:typed_data';

import 'gguf.dart';
import 'tokenizer.dart';

/// What the model says for one sentence. [links] gives, for each word of the
/// translation, the word of the source it looked at most and how firmly, from
/// 0 to 1. Words are counted between spaces.
typedef Rendering = ({String text, List<({int source, double weight})> links});

/// A Marian model: encoder and decoder with attention, as in Opus-MT.
class MarianModel {
  /// With [fast], all numbers are kept ready, which takes four times as much
  /// memory as the file.
  MarianModel(GgufFile file, {bool fast = false}) : tokenizer = MarianTokenizer(file) {
    if (file.values['general.architecture'] != 'marian') {
      throw const FormatException('This model is not of the kind "marian"');
    }
    int number(String key) => file.values['marian.$key'] as int;
    Matrix matrix(String name) =>
        file.matrices[name] ?? (throw FormatException('The model lacks "$name"'));
    if (number('normalize_before') != 0) {
      throw const FormatException('This variant of Marian is not supported');
    }
    _size = number('d_model');
    _heads = number('encoder.n_heads');
    _pad = number('pad_token_id');
    _end = number('eos_token_id');
    _start = number('decoder_start_token_id');
    _scale = number('scale_embedding') != 0 ? sqrt(_size) : 1.0;
    _activation = switch (file.values['marian.activation_function']) {
      'relu' => (x) => x > 0 ? x : 0,
      'swish' || 'silu' => (x) => x / (1 + exp(-x)),
      final other => throw FormatException('Activation "$other" is not supported'),
    };
    _embedding = matrix('shared.embed.weight');
    _bias = matrix('final_logits_bias').toList();
    if (fast) _embedding.expand();
    _Linear linear(String name) {
      final weight = matrix('$name.weight');
      if (fast) weight.expand();
      return _Linear(weight, matrix('$name.bias').toList());
    }

    _Norm norm(String name) =>
        _Norm(matrix('$name.weight').toList(), matrix('$name.bias').toList());
    _Attention attention(String name) => _Attention(
      linear('${name}_q'),
      linear('${name}_k'),
      linear('${name}_v'),
      linear('${name}_o'),
      norm('${name}_ln'),
    );
    for (var i = 0; i < number('encoder.n_layers'); i++) {
      final n = 'enc.blk.$i';
      _encoder.add(
        _Layer(
          attention('$n.attn'),
          null,
          linear('$n.ffn_up'),
          linear('$n.ffn_down'),
          norm('$n.ffn_ln'),
        ),
      );
    }
    for (var i = 0; i < number('decoder.n_layers'); i++) {
      final n = 'dec.blk.$i';
      _decoder.add(
        _Layer(
          attention('$n.attn'),
          attention('$n.cross'),
          linear('$n.ffn_up'),
          linear('$n.ffn_down'),
          norm('$n.ffn_ln'),
        ),
      );
    }
  }

  final MarianTokenizer tokenizer;
  late final int _size, _heads, _pad, _end, _start;
  late final double _scale;
  late final double Function(double x) _activation;
  late final Matrix _embedding;
  late final Float32List _bias;
  final _encoder = <_Layer>[], _decoder = <_Layer>[];

  /// Translates one sentence with [beams] candidates at a time. Each step gives
  /// null, the last one the result, so that a page can stay responsive.
  Iterable<Rendering?> translate(String text, {String? target, int beams = 4}) sync* {
    final source = tokenizer.encode(text, target: target);
    if (source.ids.length == (target == null ? 1 : 2)) {
      yield (text: '', links: const []);
      return;
    }
    final length = source.ids.length;
    var states = _embed(source.ids, [for (var i = 0; i < length; i++) i]);
    for (final layer in _encoder) {
      final a = layer.self;
      final keys = a.k(states, length), values = a.v(states, length);
      final seen = _attend(a, a.q(states, length), length, (_) => [(keys, values, length)]);
      states = _forward(layer, a.norm.add(states, seen, length), length);
      yield null;
    }
    final memory = [
      for (final layer in _decoder)
        (layer.cross!.k(states, length), layer.cross!.v(states, length), length),
    ];

    var open = [
      _Beam(const [], 0, [for (final _ in _decoder) const []], const []),
    ];
    final done = <_Beam>[];
    final limit = min(length * 3 + 10, 400);
    for (var step = 0; step < limit; step++) {
      final n = open.length;
      var x = _embed([
        for (final b in open) b.ids.isEmpty ? _start : b.ids.last,
      ], List.filled(n, step));
      final looked = List.generate(n, (_) => Float32List(length));
      for (final (l, layer) in _decoder.indexed) {
        final a = layer.self, c = layer.cross!;
        final keys = a.k(x, n), values = a.v(x, n);
        for (final (b, beam) in open.indexed) {
          Float32List part(Float32List all) =>
              Float32List.sublistView(all, b * _size, (b + 1) * _size);
          beam.past[l] = [...beam.past[l], (part(keys), part(values), 1)];
        }
        x = a.norm.add(x, _attend(a, a.q(x, n), n, (b) => open[b].past[l]), n);
        final seen = _attend(c, c.q(x, n), n, (_) => [memory[l]], looked: looked);
        x = _forward(layer, c.norm.add(x, seen, n), n);
      }
      final next = <(double, int, int)>[];
      for (final (b, scores) in _scores(x, n).indexed) {
        for (final (id, score) in _best(scores, beams * 2)) {
          next.add((open[b].score + score, b, id));
        }
      }
      next.sort((a, b) => b.$1.compareTo(a.$1));
      final going = <_Beam>[];
      for (final (score, b, id) in next.take(beams * 2)) {
        if (going.length == beams) break;
        final beam = open[b];
        final grown = _Beam([...beam.ids, id], score, [...beam.past], [...beam.looks, looked[b]]);
        if (id == _end) {
          done.add(grown);
        } else {
          going.add(grown);
        }
      }
      open = going;
      yield null;
      if (open.isEmpty) break;
      if (done.length >= beams) {
        done.sort((a, b) => b.value.compareTo(a.value));
        // Nothing still open can overtake the best ones.
        if (open.first.score / (step + 1) <= done[beams - 1].value || beams == 1) break;
      }
    }
    if (done.isEmpty) done.addAll(open);
    done.sort((a, b) => b.value.compareTo(a.value));
    yield _render(done.first, source.words);
  }

  Rendering _render(_Beam beam, List<int> sourceWords) {
    final target = tokenizer.decode(beam.ids);
    final words = sourceWords.fold(-1, max) + 1, count = target.words.fold(-1, max) + 1;
    final sums = List.generate(count, (_) => Float64List(words));
    final pieces = List.filled(count, 0);
    for (final (t, word) in target.words.indexed) {
      if (word < 0) continue;
      pieces[word]++;
      for (final (s, w) in sourceWords.indexed) {
        if (w >= 0) sums[word][w] += beam.looks[t][s];
      }
    }
    return (
      text: target.text,
      links: [
        for (final (i, row) in sums.indexed)
          () {
            var best = 0;
            for (var w = 1; w < words; w++) {
              if (row[w] > row[best]) best = w;
            }
            return (source: best, weight: row[best] / pieces[i]);
          }(),
      ],
    );
  }

  Float32List _embed(List<int> ids, List<int> positions) {
    final out = Float32List(ids.length * _size), row = Float32List(_size);
    final half = _size ~/ 2;
    for (final (i, id) in ids.indexed) {
      _embedding.read(id, row);
      for (var j = 0; j < _size; j++) {
        final turn = positions[i] / pow(10000, 2 * (j % half) / _size);
        out[i * _size + j] = row[j] * _scale + (j < half ? sin(turn) : cos(turn));
      }
    }
    return out;
  }

  /// Attention of [n] queries. [past] gives the keys and values of query `q`
  /// in blocks, each with its number of places. [looked] collects, averaged
  /// over heads and layers, where each query looked.
  Float32List _attend(
    _Attention a,
    Float32List queries,
    int n,
    List<(Float32List, Float32List, int)> Function(int q) past, {
    List<Float32List>? looked,
  }) {
    final out = Float32List(n * _size), width = _size ~/ _heads, quads = width ~/ 4;
    final root = 1 / sqrt(width), share = 1 / (_heads * _decoder.length);
    final q4 = Float32x4List.sublistView(queries), o4 = Float32x4List.sublistView(out);
    for (var q = 0; q < n; q++) {
      final blocks = past(q);
      final total = blocks.fold(0, (sum, b) => sum + b.$3);
      final weights = Float64List(total);
      for (var h = 0; h < _heads; h++) {
        final qAt = (q * _size + h * width) ~/ 4;
        var place = 0, top = double.negativeInfinity;
        for (final (keys, _, count) in blocks) {
          final k4 = Float32x4List.sublistView(keys);
          for (var i = 0; i < count; i++) {
            final w = _dot(q4, qAt, k4, (i * _size + h * width) ~/ 4, quads) * root;
            weights[place++] = w;
            if (w > top) top = w;
          }
        }
        var sum = 0.0;
        for (var i = 0; i < total; i++) {
          sum += weights[i] = exp(weights[i] - top);
        }
        place = 0;
        for (final (_, values, count) in blocks) {
          final v4 = Float32x4List.sublistView(values);
          for (var i = 0; i < count; i++) {
            final w = weights[place] / sum, by = Float32x4.splat(w);
            final from = (i * _size + h * width) ~/ 4;
            for (var j = 0; j < quads; j++) {
              o4[qAt + j] += v4[from + j] * by;
            }
            if (looked != null) looked[q][place] += w * share;
            place++;
          }
        }
      }
    }
    return a.o(out, n);
  }

  Float32List _forward(_Layer layer, Float32List x, int n) {
    final wide = layer.up(x, n);
    for (var i = 0; i < wide.length; i++) {
      wide[i] = _activation(wide[i]);
    }
    return layer.norm.add(x, layer.down(wide, n), n);
  }

  /// The logarithm of the probability of every piece, for each of [n] states.
  List<Float32List> _scores(Float32List x, int n) {
    final out = List.generate(n, (_) => Float32List(_embedding.rows));
    _multiply(_embedding, _bias, x, n, out);
    for (final scores in out) {
      scores[_pad] = double.negativeInfinity;
      final top = scores.reduce(max);
      var sum = 0.0;
      for (final s in scores) {
        // Smaller ones vanish in the sum.
        if (s > top - 20) sum += exp(s - top);
      }
      final all = top + log(sum);
      for (var i = 0; i < scores.length; i++) {
        scores[i] -= all;
      }
    }
    return out;
  }

  static List<(int, double)> _best(Float32List scores, int count) {
    final out = <(int, double)>[];
    var least = double.negativeInfinity;
    for (var i = 0; i < scores.length; i++) {
      final s = scores[i];
      if (out.length == count && s <= least) continue;
      var at = out.length;
      while (at > 0 && out[at - 1].$2 < s) {
        at--;
      }
      out.insert(at, (i, s));
      if (out.length > count) out.removeLast();
      least = out.last.$2;
    }
    return out;
  }
}

class _Beam {
  _Beam(this.ids, this.score, this.past, this.looks);

  final List<int> ids;
  final double score;

  /// Keys and values of the words so far, by layer.
  final List<List<(Float32List, Float32List, int)>> past;

  /// Where the model looked when it wrote each piece.
  final List<Float32List> looks;

  double get value => score / ids.length;
}

class _Layer {
  _Layer(this.self, this.cross, this.up, this.down, this.norm);

  final _Attention self;
  final _Attention? cross;
  final _Linear up, down;
  final _Norm norm;
}

class _Attention {
  _Attention(this.q, this.k, this.v, this.o, this.norm);

  final _Linear q, k, v, o;
  final _Norm norm;
}

class _Linear {
  _Linear(this.weight, this.bias);

  final Matrix weight;
  final Float32List bias;

  /// Applies the matrix to [n] vectors. Going row by row, each row is unpacked
  /// only once for all of them.
  Float32List call(Float32List x, int n) {
    final rows = weight.rows, out = Float32List(n * rows);
    final into = [
      for (var i = 0; i < n; i++) Float32List.sublistView(out, i * rows, (i + 1) * rows),
    ];
    _multiply(weight, bias, x, n, into);
    return out;
  }
}

class _Norm {
  _Norm(this.weight, this.bias);

  final Float32List weight, bias;

  /// Adds [x] and [y] and brings each of the [n] vectors to a common scale.
  Float32List add(Float32List x, Float32List y, int n) {
    final size = weight.length, out = Float32List(x.length);
    for (var i = 0; i < n; i++) {
      final at = i * size;
      var sum = 0.0;
      for (var j = 0; j < size; j++) {
        sum += out[at + j] = x[at + j] + y[at + j];
      }
      final mean = sum / size;
      var spread = 0.0;
      for (var j = 0; j < size; j++) {
        final d = out[at + j] - mean;
        spread += d * d;
      }
      final by = 1 / sqrt(spread / size + 1e-5);
      for (var j = 0; j < size; j++) {
        out[at + j] = (out[at + j] - mean) * by * weight[j] + bias[j];
      }
    }
    return out;
  }
}

/// Multiplies [n] vectors in [x] with [matrix] and adds [bias]. Going row by
/// row, each row is unpacked once for all vectors, and meets four at a time.
void _multiply(Matrix matrix, Float32List bias, Float32List x, int n, List<Float32List> out) {
  final rows = matrix.rows, quads = matrix.columns ~/ 4, x4 = Float32x4List.sublistView(x);
  for (var r = 0; r < rows; r++) {
    final row = matrix.row(r), at = matrix.startOf(r), b = bias[r];
    var i = 0;
    for (; i + 4 <= n; i += 4) {
      var s0 = Float32x4.zero(), s1 = Float32x4.zero(), s2 = Float32x4.zero();
      var s3 = Float32x4.zero();
      final x0 = i * quads, x1 = x0 + quads, x2 = x1 + quads, x3 = x2 + quads;
      for (var k = 0; k < quads; k++) {
        final w = row[at + k];
        s0 += w * x4[x0 + k];
        s1 += w * x4[x1 + k];
        s2 += w * x4[x2 + k];
        s3 += w * x4[x3 + k];
      }
      out[i][r] = s0.x + s0.y + s0.z + s0.w + b;
      out[i + 1][r] = s1.x + s1.y + s1.z + s1.w + b;
      out[i + 2][r] = s2.x + s2.y + s2.z + s2.w + b;
      out[i + 3][r] = s3.x + s3.y + s3.z + s3.w + b;
    }
    for (; i < n; i++) {
      out[i][r] = _dot(row, at, x4, i * quads, quads) + b;
    }
  }
}

@pragma('vm:prefer-inline')
double _dot(Float32x4List a, int i, Float32x4List b, int j, int quads) {
  var s0 = Float32x4.zero(), s1 = Float32x4.zero();
  final end = quads & ~1;
  for (var k = 0; k < end; k += 2) {
    s0 += a[i + k] * b[j + k];
    s1 += a[i + k + 1] * b[j + k + 1];
  }
  if (end < quads) s0 += a[i + end] * b[j + end];
  final s = s0 + s1;
  return s.x + s.y + s.z + s.w;
}
