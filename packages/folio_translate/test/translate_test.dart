import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/src/gguf.dart';
import 'package:folio_translate/src/tokenizer.dart';
import 'package:test/test.dart';

/// Fields of a message in protocol buffers.
List<int> text(int field, List<int> bytes) => [field << 3 | 2, ..._number(bytes.length), ...bytes];
List<int> _number(int n) => n < 128 ? [n] : [n & 127 | 128, ..._number(n >> 7)];
List<int> piece(String s, double score, int type) => text(1, [
  ...text(1, utf8.encode(s)),
  2 << 3 | 5,
  ...Uint8List.sublistView(Float32List.fromList([score])),
  3 << 3,
  type,
]);

const vocabulary = [
  '</s>',
  '<unk>',
  '▁deus',
  '▁de',
  'us',
  '▁',
  'd',
  'e',
  'u',
  's',
  '▁Gott',
  '▁ist',
  '>>deu<<',
  '<pad>', //
];

/// A tiny model with random numbers, as Hugging Face would publish it.
Future<Uint8List> tinyModel() async {
  const size = 32, wide = 64, words = 14;
  final random = Random(5);
  final header = <String, Object>{}, numbers = <double>[];
  void add(String name, List<int> shape) {
    final from = numbers.length * 4, count = shape.reduce((a, b) => a * b);
    for (var i = 0; i < count; i++) {
      numbers.add(random.nextDouble() - 0.5);
    }
    header[name] = {
      'dtype': 'F32',
      'shape': shape,
      'data_offsets': [from, numbers.length * 4],
    };
  }

  add('final_logits_bias', [1, words]);
  add('model.shared.weight', [words, size]);
  for (final side in ['encoder', 'decoder']) {
    final pre = 'model.$side.layers.0.';
    for (final a in ['self_attn', if (side == 'decoder') 'encoder_attn']) {
      for (final p in ['q_proj', 'k_proj', 'v_proj', 'out_proj']) {
        add('$pre$a.$p.weight', [size, size]);
        add('$pre$a.$p.bias', [size]);
      }
      add('$pre${a}_layer_norm.weight', [size]);
      add('$pre${a}_layer_norm.bias', [size]);
    }
    add('${pre}fc1.weight', [wide, size]);
    add('${pre}fc1.bias', [wide]);
    add('${pre}fc2.weight', [size, wide]);
    add('${pre}fc2.bias', [size]);
    add('${pre}final_layer_norm.weight', [size]);
    add('${pre}final_layer_norm.bias', [size]);
  }
  final head = utf8.encode(jsonEncode(header));
  final file = Uint8List.fromList([
    ...Uint8List(8)..buffer.asByteData().setUint32(0, head.length, Endian.little),
    ...head,
    ...Uint8List.sublistView(Float32List.fromList(numbers)),
  ]);
  final pieces = Uint8List.fromList([
    ...piece('<unk>', 0, 2),
    ...piece('</s>', 0, 3),
    for (final (i, v) in vocabulary.indexed)
      if (i > 1 && i < 12) ...piece(v, -i.toDouble(), 1),
  ]);
  final out = BytesBuilder();
  await convertMarian(
    config: jsonEncode({
      'model_type': 'marian',
      'd_model': size,
      'vocab_size': words,
      'max_position_embeddings': 16, //
      for (final side in ['encoder', 'decoder']) ...{
        '${side}_layers': 1,
        '${side}_attention_heads': 2,
        '${side}_ffn_dim': wide,
      },
      'scale_embedding': true, 'activation_function': 'swish', 'eos_token_id': 0, //
      'pad_token_id': 13, 'decoder_start_token_id': 13,
    }),
    generation: '{"num_beams": 2, "max_length": null}',
    vocabulary: jsonEncode({for (final (i, v) in vocabulary.indexed) v: i}),
    sourcePieces: pieces,
    targetPieces: pieces,
    weights: (from, to) async => Uint8List.sublistView(file, from, to),
    write: (part) async => out.add(part),
  );
  return out.takeBytes();
}

void main() {
  late final Uint8List bytes;
  setUpAll(() async => bytes = await tinyModel());

  test('numbers of 16 bits', () {
    expect(toHalf(1), 0x3C00);
    expect(toHalf(-2), 0xC000);
    expect(toHalf(65504), 0x7BFF);
    expect(toHalf(0.000030517578125), 0x0200);
    expect(toHalf(5.960464477539063e-8), 1);
  });

  test('a converted model can be read', () {
    final file = GgufFile(bytes);
    expect(file.values['marian.d_model'], 32);
    expect(file.values['tokenizer.ggml.tokens'], vocabulary);
    expect(file.matrices.length, 16 + 26 + 4);
    final m = file.matrices['enc.blk.0.ffn_up.weight']!;
    expect([m.rows, m.columns], [64, 32]);
    // Eight bits keep each number to about a two hundredth.
    expect(m.toList().every((v) => v.abs() <= 0.503), isTrue);
    expect(m.toList().any((v) => v.abs() > 0.4), isTrue);
  });

  test('text is cut into the most probable pieces', () {
    final t = MarianTokenizer(GgufFile(bytes));
    final e = t.encode(' deus  de x ', target: 'deu');
    expect(
      [for (final id in e.ids) vocabulary[id]],
      [
        '>>deu<<', '▁deus', '▁de', '▁', '<unk>', '</s>', //
      ],
    );
    expect(e.words, [-1, 0, 1, 2, 2, -1]);
    expect(t.targets, {'deu'});
    final d = t.decode([10, 11, 4, 0]);
    expect(d.text, 'Gott istus');
    expect(d.words, [0, 1, 1, -1]);
  });

  test('both ways of calculating agree, and every word has a link', () async {
    Future<Rendering> run({required bool fast}) =>
        DartTranslator.ofFile(bytes, fast: fast).translate(['deus de deus'], target: 'deu').first;
    final a = await run(fast: false), b = await run(fast: true);
    expect(a.text, isNotEmpty);
    expect(b.text, a.text);
    expect(a.links.length, a.text.split(' ').length);
    for (final answer in [a, b]) {
      final probabilities = (answer.links as ScoredLinks<Object?>).scores;
      expect(probabilities, hasLength(answer.links.length));
      expect(probabilities, everyElement(inInclusiveRange(0, 1)));
    }
    for (final l in a.links) {
      expect(l.source, inInclusiveRange(0, 2));
      expect(l.weight, inInclusiveRange(0, 1.0001));
    }
  });

  test('nothing gives nothing, and damage is noticed', () async {
    final t = DartTranslator.ofFile(bytes);
    expect((await t.translate(['  ']).first).text, isEmpty);
    expect(() => GgufFile(Uint8List(40)), throwsFormatException);
    expect(
      () => GgufFile(Uint8List.sublistView(bytes, 0, bytes.length - 500)),
      throwsFormatException,
    );
    // Truncated string length and truncated array length throw FormatException, not RangeError.
    final badStr = Uint8List(36)
      ..setAll(0, ascii.encode('GGUF'))
      ..buffer.asByteData().setUint32(4, 3, Endian.little)
      ..buffer.asByteData().setUint32(8, 0, Endian.little) // tensors
      ..buffer.asByteData().setUint32(16, 1, Endian.little) // kv count
      ..buffer.asByteData().setUint32(24, 9999, Endian.little); // string length past EOF
    expect(() => GgufFile(badStr), throwsFormatException);
    // Empty tensor shape is rejected.
    final emptyShape = Uint8List(48)
      ..setAll(0, ascii.encode('GGUF'))
      ..buffer.asByteData().setUint32(4, 3, Endian.little)
      ..buffer.asByteData().setUint32(8, 1, Endian.little) // 1 tensor
      ..buffer.asByteData().setUint32(16, 0, Endian.little) // 0 kv
      ..buffer.asByteData().setUint32(24, 1, Endian.little) // name len 1
      ..[32] = 0x78; // 'x', then 0 dims, type 0, offset 0
    expect(() => GgufFile(emptyShape), throwsFormatException);
  });
}
