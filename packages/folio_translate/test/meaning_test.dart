import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/src/gguf_writer.dart' show eightBits;
import 'package:folio_translate/src/kernel.dart';
import 'package:folio_translate/src/layers.dart';
import 'package:test/test.dart';

/// A GGUF file with matrices of random numbers.
Uint8List gguf(Map<String, Object> values, Map<String, (int rows, int columns)> matrices) {
  final out = BytesBuilder();
  void u32(int v) => out.add(Uint8List(4)..buffer.asByteData().setUint32(0, v, Endian.little));
  void u64(int v) {
    u32(v);
    u32(0);
  }

  void string(String s) {
    final b = utf8.encode(s);
    u64(b.length);
    out.add(b);
  }

  void f32(double v) => out.add(Uint8List.sublistView(Float32List.fromList([v])));
  out.add(utf8.encode('GGUF'));
  u32(3);
  u64(matrices.length);
  u64(values.length);
  values.forEach((key, value) {
    string(key);
    switch (value) {
      case int():
        u32(4);
        u32(value);
      case double():
        u32(6);
        f32(value);
      case String():
        u32(8);
        string(value);
      case List<String>():
        u32(9);
        u32(8);
        u64(value.length);
        value.forEach(string);
      case List<double>():
        u32(9);
        u32(6);
        u64(value.length);
        value.forEach(f32);
      case List<int>():
        u32(9);
        u32(4);
        u64(value.length);
        value.forEach(u32);
    }
  });
  var at = 0;
  matrices.forEach((name, shape) {
    string(name);
    u32(2);
    u64(shape.$2);
    u64(shape.$1);
    u32(0);
    u64(at);
    at += (shape.$1 * shape.$2 * 4 + 31) ~/ 32 * 32;
  });
  final random = Random(3);
  matrices.forEach((name, shape) {
    while (out.length % 32 != 0) {
      out.addByte(0);
    }
    for (var i = 0; i < shape.$1 * shape.$2; i++) {
      f32(random.nextDouble() - 0.5);
    }
  });
  return out.takeBytes();
}

void main() {
  test('the fast way to multiply gives the same as the plain one', () {
    for (final (rows, columns) in [(8, 4), (16, 24), (12, 8)]) {
      final file = GgufFile(gguf({'a': 1}, {'m': (rows, columns), 'x': (7, columns)}));
      final m = file.matrices['m']!, bias = Float32List.fromList(List.filled(rows, 0.25));
      final x = file.matrices['x']!.toList();
      for (final n in [1, 3, 5, 7]) {
        final part = Float32List.fromList(x.sublist(0, n * columns));
        final plain = Linear(m, bias)(part, n), fast = Linear(m, bias, kernel: Kernel())(part, n);
        // And both as in the textbook.
        final w = m.toList();
        for (var i = 0; i < n * rows; i++) {
          var sum = 0.25;
          for (var c = 0; c < columns; c++) {
            sum += w[i % rows * columns + c] * x[i ~/ rows * columns + c];
          }
          expect(plain[i], closeTo(sum, 1e-5));
          expect(fast[i], closeTo(sum, 1e-5));
        }
      }
    }
  });

  // In browsers, these go through tool/kernel.c: `dart test -p chrome`.
  group('the kernel', () {
    final random = Random(5), kernel = Kernel();
    Float32List numbers(int count, [double most = 1]) => Float32List.fromList([
      for (var i = 0; i < count; i++) (random.nextDouble() * 2 - 1) * most,
    ]);

    test('multiplies numbers of eight bits', () {
      for (final (rows, columns) in [(8, 32), (24, 64), (12, 96), (16, 40)]) {
        final filled = (columns + 31) ~/ 32 * 32, w = numbers(rows * filled), bias = numbers(rows);
        final tiles = kernel.eightBits(eightBits(w), rows, columns, bias);
        if (tiles == null) return;
        final all = (rows + 7) & ~7;
        for (final n in [1, 2, 3, 4, 5, 8]) {
          final x = numbers(n * columns, 3), y = Float32List(n * all);
          tiles.multiply(x, n, y);
          for (var i = 0; i < n; i++) {
            for (var r = 0; r < rows; r++) {
              var sum = bias[r];
              for (var c = 0; c < columns; c++) {
                sum += w[r * filled + c] * x[i * columns + c];
              }
              expect(
                y[i * all + r],
                closeTo(sum, 0.03 * sqrt(columns)),
                reason: '$rows x $columns, $n',
              );
            }
          }
        }
      }
    });

    test('applies activations between two matrices', () {
      final up = numbers(64 * 32), down = numbers(32 * 64), none = Float32List(64);
      final first = kernel.eightBits(eightBits(up), 64, 32, none);
      final second = kernel.eightBits(eightBits(down), 32, 64, Float32List(32));
      for (final kind in Activation.values) {
        final x = numbers(3 * 32, 2), y = kernel.feed(first, second, kind, x, 3);
        if (y == null) return;
        for (var i = 0; i < 3; i++) {
          final wide = Float32List(64);
          for (var r = 0; r < 64; r++) {
            for (var c = 0; c < 32; c++) {
              wide[r] += up[r * 32 + c] * x[i * 32 + c];
            }
          }
          for (var r = 0; r < 64; r++) {
            final v = wide[r];
            wide[r] = switch (kind) {
              Activation.relu => max(v, 0),
              Activation.silu => v / (1 + exp(-v)),
              Activation.gelu => gelu(Float32List.fromList([v]))[0],
            };
          }
          for (var r = 0; r < 32; r++) {
            var sum = 0.0;
            for (var c = 0; c < 64; c++) {
              sum += down[r * 64 + c] * wide[c];
            }
            expect(y[i * 32 + r], closeTo(sum, 0.5), reason: '$kind');
          }
        }
      }
    });

    test('lets vectors look at each other', () {
      const n = 7, heads = 2, width = 8, size = heads * width;
      final q = numbers(n * size, 3), k = numbers(n * size, 3), v = numbers(n * size);
      final out = Float32List(n * size);
      if (!kernel.attend(q, k, v, n, heads, width, out)) return;
      for (var h = 0; h < heads; h++) {
        for (var i = 0; i < n; i++) {
          final weights = [
            for (var j = 0; j < n; j++)
              () {
                var sum = 0.0;
                for (var c = 0; c < width; c++) {
                  sum += q[i * size + h * width + c] * k[j * size + h * width + c];
                }
                return exp(sum / sqrt(width));
              }(),
          ];
          final all = weights.reduce((a, b) => a + b);
          for (var c = 0; c < width; c++) {
            var sum = 0.0;
            for (var j = 0; j < n; j++) {
              sum += weights[j] / all * v[j * size + h * width + c];
            }
            expect(out[i * size + h * width + c], closeTo(sum, 1e-5));
          }
        }
      }
    });

    test('adds up shares', () {
      final x = numbers(1001, 9), given = [...x], sum = kernel.share(x);
      if (sum == null) return;
      final top = given.reduce(max);
      expect(sum, closeTo(given.fold(0.0, (s, v) => s + exp(v - top)), sum * 1e-5));
      expect([for (final v in x) v + top], [for (final v in given) closeTo(v, 1e-5)]);
    });
  });

  group('a small model', () {
    const size = 16;
    final model = MeaningModel(
      GgufFile(
        gguf(
          {
            'general.architecture': 'bert',
            'bert.embedding_length': size,
            'bert.block_count': 2,
            'bert.attention.head_count': 2,
            'bert.attention.layer_norm_epsilon': 1e-12,
            'tokenizer.ggml.bos_token_id': 0,
            'tokenizer.ggml.eos_token_id': 2,
            'tokenizer.ggml.unknown_token_id': 3,
            'tokenizer.ggml.tokens': ['<s>', '<pad>', '</s>', '<unk>', '▁lux', '▁l', 'ux', '▁et'],
            'tokenizer.ggml.scores': <double>[0, 0, 0, 0, -3, -2, -4, -2],
            'tokenizer.ggml.token_type': [3, 3, 3, 2, 1, 1, 1, 1],
          },
          {
            'token_embd.weight': (8, size),
            'position_embd.weight': (20, size),
            'token_embd_norm.weight': (1, size),
            'token_embd_norm.bias': (1, size),
            for (var i = 0; i < 2; i++) ...{
              for (final n in ['attn_q', 'attn_k', 'attn_v', 'attn_output', 'ffn_down'])
                'blk.$i.$n.weight': (size, n == 'ffn_down' ? 32 : size),
              for (final n in ['attn_q', 'attn_k', 'attn_v', 'attn_output', 'ffn_down'])
                'blk.$i.$n.bias': (1, size),
              'blk.$i.ffn_up.weight': (32, size),
              'blk.$i.ffn_up.bias': (1, 32),
              for (final n in ['attn_output_norm', 'layer_output_norm']) ...{
                'blk.$i.$n.weight': (1, size),
                'blk.$i.$n.bias': (1, size),
              },
            },
          },
        ),
      ),
    );

    test('cuts text into pieces', () {
      expect(model.encode(' lux  et abc '), [0, 4, 7, 3, 2]);
      expect(model.encode('lux lux lux lux', longest: 4), [0, 4, 4, 2]);
      expect(model.encode(''), [0, 2]);
    });

    test('gives directions of length 1 that depend on the text', () async {
      final [a, b, c] = await DartEncoder(model).encode(['lux et', 'lux et', 'et lux']).toList();
      expect(a, b);
      expect(a, isNot(c));
      expect(a.fold(0.0, (s, x) => s + x * x), closeTo(1, 1e-5));
    });
  });
}
