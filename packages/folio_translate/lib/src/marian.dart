import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';

import 'gguf.dart';
import 'kernel.dart';
import 'layers.dart';
import 'tokenizer.dart';

/// What the model says for one sentence. [links] gives, for each word of the
/// translation, the word of the source it looked at most and how firmly, from
/// 0 to 1. Words are counted between spaces.
typedef Rendering = ({String text, List<({int source, double weight})> links});

/// Retains the public list and record shapes used by other engines and isolates.
/// Scores are geometric means of selected piece probabilities, not accuracy.
class ScoredLinks<T> extends UnmodifiableListView<T> {
  ScoredLinks(super.source, this.scores, {this.alignment, this.alternatives})
    : assert(source.length == scores.length),
      assert(alternatives == null || alternatives.length == source.length),
      assert(alignment == null || alignment.length == source.length);
  final List<String>? alternatives;
  final List<double?>? alignment;
  final List<double?> scores;
}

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
    final half = _size ~/ 2;
    _invFreq = Float64List(half);
    for (var j = 0; j < half; j++) {
      _invFreq[j] = 1.0 / pow(10000, 2 * j / _size);
    }
    _activation = switch (file.values['marian.activation_function']) {
      'relu' => Activation.relu,
      'swish' || 'silu' => Activation.silu,
      final other => throw FormatException('Activation "$other" is not supported'),
    };
    _embedding = matrix('shared.embed.weight');
    final kernel = _kernel = fast ? Kernel() : null;
    _likeness = Linear(_embedding, matrix('final_logits_bias').toList(), kernel: kernel);
    Linear linear(String name) =>
        Linear(matrix('$name.weight'), matrix('$name.bias').toList(), kernel: kernel);

    LayerNorm norm(String name) =>
        LayerNorm(matrix('$name.weight').toList(), matrix('$name.bias').toList());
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
  late final Float64List _invFreq;
  late final Activation _activation;
  late final Kernel? _kernel;
  late final Matrix _embedding;

  /// How well a state fits each piece.
  late final Linear _likeness;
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
    final width = _size ~/ _heads, kernel = _kernel;
    for (final layer in _encoder) {
      final a = layer.self;
      final queries = a.q(states, length), keys = a.k(states, length), values = a.v(states, length);
      final out = kernel != null && width % 4 == 0 ? Float32List(length * _size) : null;
      final Float32List seen;
      if (kernel != null &&
          out != null &&
          kernel.attend(queries, keys, values, length, _heads, width, out)) {
        seen = a.o(out, length);
      } else {
        final block = [(quadsOf(keys), quadsOf(values), length)];
        seen = _attend(a, queries, length, (_) => block, out: out);
      }
      states = _forward(layer, a.norm.add(states, seen, length), length);
      yield null;
    }
    final memory = [
      for (final layer in _decoder)
        [
          (
            quadsOf(layer.cross!.k(states, length)),
            quadsOf(layer.cross!.v(states, length)),
            length,
          ),
        ],
    ];

    var open = [
      _Beam(const [], 0, const [], [for (final _ in _decoder) const []], const []),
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
          Quads part(Float32List all) =>
              quadsOf(Float32List.sublistView(all, b * _size, (b + 1) * _size));
          beam.past[l] = [...beam.past[l], (part(keys), part(values), 1)];
        }
        x = a.norm.add(x, _attend(a, a.q(x, n), n, (b) => open[b].past[l]), n);
        final seen = _attend(c, c.q(x, n), n, (_) => memory[l], looked: looked);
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
        final grown = _Beam(
          [...beam.ids, id],
          score,
          [...beam.logProbs, score - beam.score],
          [...beam.past],
          [...beam.looks, looked[b]],
        );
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
    yield _render(done.first, source.words, done.skip(1).take(beams - 1));
  }

  Rendering _render(_Beam beam, List<int> sourceWords, Iterable<_Beam> others) {
    final target = tokenizer.decode(beam.ids);
    final words = sourceWords.fold(-1, max) + 1, count = target.words.fold(-1, max) + 1;
    // A competing sentence is a word alternative only when the rest of the
    // sentence is identical. Never compare positions after insertions.
    final alternatives = List.filled(count, '');
    final chosen = target.text.split(' ');
    if (chosen.length == count && !chosen.contains('')) {
      for (final other in others) {
        final decoded = tokenizer.decode(other.ids);
        final tokens = decoded.text.split(' ');
        if (tokens.length != count ||
            tokens.contains('') ||
            decoded.words.fold(-1, max) + 1 != count) {
          continue;
        }
        final changed = [
          for (var i = 0; i < count; i++)
            if (tokens[i] != chosen[i]) i,
        ];
        if (changed.length != 1) continue;
        final i = changed.single;
        if (alternatives[i].isNotEmpty) continue;
        var sum = 0.0, n = 0;
        for (final (t, w) in decoded.words.indexed) {
          if (w == i) {
            sum += other.logProbs[t];
            n++;
          }
        }
        if (n > 0) {
          alternatives[i] = '${tokens[i]} · MT ${(100 * exp(sum / n)).toStringAsFixed(1)}%';
        }
      }
    }
    final sums = List.generate(count, (_) => Float64List(words));
    final pieces = List.filled(count, 0);
    final logs = Float64List(count);
    for (final (t, word) in target.words.indexed) {
      if (word < 0) continue;
      pieces[word]++;
      logs[word] += beam.logProbs[t];
      for (final (s, w) in sourceWords.indexed) {
        if (w >= 0) sums[word][w] += beam.looks[t][s];
      }
    }
    return (
      text: target.text,
      links: ScoredLinks(
        [
          for (final (i, row) in sums.indexed)
            () {
              var best = 0;
              for (var w = 1; w < words; w++) {
                if (row[w] > row[best]) best = w;
              }
              return (source: best, weight: row[best] / pieces[i]);
            }(),
        ],
        [for (var i = 0; i < count; i++) pieces[i] == 0 ? null : exp(logs[i] / pieces[i])],
        alternatives: alternatives,
      ),
    );
  }

  Float32List _embed(List<int> ids, List<int> positions) {
    final out = Float32List(ids.length * _size), row = Float32List(_size);
    final half = _size ~/ 2;
    final posEnc = Float64List(_size);
    int? lastPos;
    for (final (i, id) in ids.indexed) {
      final pos = positions[i];
      if (pos != lastPos) {
        lastPos = pos;
        for (var j = 0; j < half; j++) {
          final turn = pos * _invFreq[j];
          posEnc[j] = sin(turn);
          posEnc[half + j] = cos(turn);
        }
      }
      _embedding.read(id, row);
      final base = i * _size;
      for (var j = 0; j < _size; j++) {
        out[base + j] = row[j] * _scale + posEnc[j];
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
    List<(Quads, Quads, int)> Function(int q) past, {
    List<Float32List>? looked,
    Float32List? out,
  }) {
    final target = out ?? Float32List(n * _size), width = _size ~/ _heads, quads = width ~/ 4;
    final sizeQuads = _size ~/ 4;
    final root = 1 / sqrt(width), share = 1 / (_heads * _decoder.length);
    final q4 = quadsOf(queries), o4 = quadsOf(target);
    for (var q = 0; q < n; q++) {
      final blocks = past(q);
      final total = blocks.fold(0, (sum, b) => sum + b.$3);
      final weights = Float64List(total);
      for (var h = 0; h < _heads; h++) {
        final hQuads = h * quads;
        final qAt = q * sizeQuads + hQuads;
        var place = 0, top = double.negativeInfinity;
        for (final (k4, _, count) in blocks) {
          for (var i = 0; i < count; i++) {
            final w = dot(q4, qAt, k4, i * sizeQuads + hQuads, quads) * root;
            weights[place++] = w;
            if (w > top) top = w;
          }
        }
        var sum = 0.0;
        for (var i = 0; i < total; i++) {
          sum += weights[i] = exp(weights[i] - top);
        }
        final invSum = 1.0 / sum;
        place = 0;
        for (final (_, v4, count) in blocks) {
          for (var i = 0; i < count; i++) {
            final w = weights[place] * invSum;
            addScaled(o4, qAt, v4, i * sizeQuads + hQuads, w, quads);
            if (looked != null) looked[q][place] += w * share;
            place++;
          }
        }
      }
    }
    return a.o(target, n);
  }

  Float32List _forward(_Layer layer, Float32List x, int n) =>
      layer.norm.add(x, feed(_kernel, layer.up, layer.down, _activation, x, n), n);

  /// The logarithm of the probability of every piece, for each of [n] states.
  List<Float32List> _scores(Float32List x, int n) {
    final all = _likeness(x, n), size = _embedding.rows;
    final out = [
      for (var i = 0; i < n; i++) Float32List.sublistView(all, i * size, (i + 1) * size),
    ];
    for (final scores in out) {
      // Never chosen, and without weight in the sum.
      scores[_pad] = -1e9;
      if (_kernel?.share(scores) case final sum?) {
        final all = log(sum);
        for (var i = 0; i < scores.length; i++) {
          scores[i] -= all;
        }
        continue;
      }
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
  _Beam(this.ids, this.score, this.logProbs, this.past, this.looks);

  final List<int> ids;
  final double score;
  final List<double> logProbs;

  /// Keys and values of the words so far, by layer.
  final List<List<(Quads, Quads, int)>> past;

  /// Where the model looked when it wrote each piece.
  final List<Float32List> looks;

  double get value => score / ids.length;
}

class _Layer {
  _Layer(this.self, this.cross, this.up, this.down, this.norm);

  final _Attention self;
  final _Attention? cross;
  final Linear up, down;
  final LayerNorm norm;
}

class _Attention {
  _Attention(this.q, this.k, this.v, this.o, this.norm);

  final Linear q, k, v, o;
  final LayerNorm norm;
}
