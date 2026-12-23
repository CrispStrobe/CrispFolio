import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:folio_translate/folio_translate.dart';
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
