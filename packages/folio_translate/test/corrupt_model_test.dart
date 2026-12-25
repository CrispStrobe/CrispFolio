import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/src/byte_input.dart';
import 'package:folio_translate/src/sentencepiece.dart';
import 'package:folio_translate/src/torch_file.dart';
import 'package:test/test.dart';

Uint8List _zipEntry(String name, List<int> payload) {
  final nameBytes = utf8.encode(name);
  final head = ByteData(26)
    ..setUint16(4, 0, Endian.little) // stored
    ..setUint16(22, nameBytes.length, Endian.little)
    ..setUint16(24, 0, Endian.little);
  return Uint8List.fromList([
    ...head.buffer.asUint8List(),
    ...nameBytes,
    ...payload,
    0x50, 0x4B, 0x07, 0x08, // data descriptor mark
    ...List.filled(12, 0),
  ]);
}

void main() {
  group('SentencePiece hardening', () {
    test('rejects overlong varints, truncated fields, and wrong wire types', () {
      for (final bad in [
        // 10 continuation bytes -> overlong varint
        List.filled(10, 0x80),
        // Truncated varint
        [0x08, 0x80],
        // Truncated length-delimited field
        [0x0A, 0x10, 0x61, 0x62],
        // Truncated float32 (wire type 5)
        [0x0D, 0x00, 0x00],
        // Truncated float64 (wire type 1)
        [0x09, 0x00, 0x00, 0x00],
        // Unknown wire type 7
        [0x0F],
        // Field 1 with varint wire type instead of length-delimited
        [0x08, 0x01],
        // Piece sub-field 2 (score) with varint instead of float32
        [0x0A, 0x02, 0x10, 0x01],
        // Piece sub-field 1 (text) with invalid UTF-8
        [0x0A, 0x04, 0x0A, 0x02, 0xFF, 0xFE],
      ]) {
        expect(() => readPieces(Uint8List.fromList(bad)), throwsFormatException);
      }
    });

    test('randomized fuzz bytes never throw non-FormatException', () {
      final rng = Random(123);
      for (var i = 0; i < 300; i++) {
        final len = rng.nextInt(48);
        final bytes = Uint8List.fromList([for (var j = 0; j < len; j++) rng.nextInt(256)]);
        try {
          readPieces(bytes);
        } on FormatException {
          // Expected on malformed inputs.
        }
      }
    });
  });

  group('TorchFile & ByteInput hardening', () {
    test('ByteInput rejects negative take, negative skip, and backward skipTo', () async {
      final input = ByteInput(Stream.value(Uint8List.fromList([1, 2, 3, 4])));
      addTearDown(input.close);
      await expectLater(input.take(-1), throwsFormatException);
      await expectLater(input.skip(-1), throwsFormatException);
      await input.take(2);
      await expectLater(input.skipTo(1), throwsFormatException);
    });

    test(
      'TorchFile rejects truncated pickle, missing newline, empty stack, and non-string keys',
      () async {
        for (final pickle in [
          // Missing newline after GLOBAL (0x63)
          [0x63, ...'torch'.codeUnits],
          // STOP (0x2E) on empty stack (StateError if unguarded)
          [0x2E],
          // TUPLE (0x74) without mark
          [0x74, 0x2E],
          // Map with integer key instead of String
          [0x7D, 0x4B, 0x01, 0x4B, 0x02, 0x73, 0x2E],
          // Odd number of items before SETITEMS (0x75)
          [0x7D, 0x28, 0x4B, 0x01, 0x75, 0x2E],
          // Truncated SHORT_BINUNICODE
          [0x58, 0xFF, 0x00, 0x00, 0x00, 0x61],
        ]) {
          final input = ByteInput(Stream.value(_zipEntry('model/data.pkl', pickle)));
          final file = TorchFile(input);
          await expectLater(file.matrices(), throwsFormatException);
          await input.close();
        }
      },
    );
  });

  group('Safetensors converter hardening', () {
    test('convertBert rejects huge safetensors header size without allocating', () async {
      final badHeader = ByteData(8)
        ..setUint32(0, 0xFFFFFFFF, Endian.little)
        ..setUint32(4, 1, Endian.little);
      final config = jsonEncode({
        'model_type': 'bert',
        'hidden_act': 'gelu',
        'hidden_size': 4,
        'num_hidden_layers': 1,
        'num_attention_heads': 1,
        'intermediate_size': 4,
        'max_position_embeddings': 8,
      });
      final tokenizer = jsonEncode({
        'model': {
          'type': 'WordPiece',
          'continuing_subword_prefix': '##',
          'vocab': {'[PAD]': 0, '[UNK]': 1, '[CLS]': 2, '[SEP]': 3},
        },
        'normalizer': {'type': 'BertNormalizer', 'lowercase': true, 'strip_accents': true},
        'pre_tokenizer': {'type': 'BertPreTokenizer'},
      });

      await expectLater(
        convertBert(
          config: config,
          tokenizer: tokenizer,
          weights: Stream.value(badHeader.buffer.asUint8List()),
          write: (_) async {},
        ),
        throwsFormatException,
      );
    });

    test('convertMarian rejects out-of-range vocabulary ids and oversized header', () async {
      final config = jsonEncode({
        'model_type': 'marian',
        'd_model': 4,
        'vocab_size': 2,
        'max_position_embeddings': 8,
        'encoder_layers': 1,
        'decoder_layers': 1,
        'encoder_attention_heads': 1,
        'decoder_attention_heads': 1,
        'encoder_ffn_dim': 4,
        'decoder_ffn_dim': 4,
        'activation_function': 'swish',
        'eos_token_id': 0,
        'pad_token_id': 1,
        'decoder_start_token_id': 1,
      });

      await expectLater(
        convertMarian(
          config: config,
          generation: '{}',
          vocabulary: jsonEncode({'a': 99}),
          sourcePieces: Uint8List(0),
          targetPieces: Uint8List(0),
          weights: (from, to) async => Uint8List(to - from),
          write: (_) async {},
        ),
        throwsFormatException,
      );

      final badHeader = ByteData(8)
        ..setUint32(0, 0xFFFFFFFF, Endian.little)
        ..setUint32(4, 1, Endian.little);
      await expectLater(
        convertMarian(
          config: config,
          generation: '{}',
          vocabulary: jsonEncode({'a': 0, 'b': 1}),
          sourcePieces: Uint8List(0),
          targetPieces: Uint8List(0),
          weights: (from, to) async => badHeader.buffer.asUint8List().sublist(from, to),
          write: (_) async {},
        ),
        throwsFormatException,
      );
    });
  });
}
