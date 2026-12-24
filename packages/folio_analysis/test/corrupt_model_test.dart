import 'dart:math';
import 'dart:typed_data';

import 'package:folio_analysis/src/model.dart';
import 'package:folio_analysis/src/msgpack.dart';
import 'package:test/test.dart';

void main() {
  group('MsgpackReader hardening', () {
    test('rejects empty, truncated, and out-of-bounds offsets with FormatException', () {
      expect(() => MsgpackReader(Uint8List(0)).read(), throwsFormatException);
      expect(() => MsgpackReader(Uint8List(1), -1), throwsFormatException);
      expect(() => MsgpackReader(Uint8List(1), 2), throwsFormatException);

      // Truncated scalars, strings, binaries, lists, maps.
      for (final bytes in [
        [0xC4, 0x05, 0x01], // bin8 length 5 with 1 byte
        [0xC5, 0x00, 0x10, 0x01], // bin16
        [0xC6, 0xFF, 0xFF, 0xFF, 0xFF], // bin32 huge length
        [0xCA, 0x00, 0x00], // float32 truncated
        [0xCB, 0x00, 0x00, 0x00], // float64 truncated
        [0xCC], // uint8 truncated
        [0xCD, 0x01], // uint16 truncated
        [0xCE, 0x01, 0x02], // uint32 truncated
        [0xCF, 0x01, 0x02, 0x03, 0x04], // uint64 truncated
        [0xD0], // int8 truncated
        [0xD1, 0x01], // int16 truncated
        [0xD2, 0x01, 0x02], // int32 truncated
        [0xD3, 0x01, 0x02, 0x03], // int64 truncated
        [0xA5, 0x61, 0x62], // fixstr length 5 with 2 bytes
        [0xDB, 0xFF, 0xFF, 0xFF, 0xFF], // str32 huge length
        [0x95, 0x01, 0x02], // fixarray 5 with 2 items
        [0xDD, 0xFF, 0xFF, 0xFF, 0xFF], // array32 4B items (OOM trap)
        [0xDE, 0xFF, 0xFF], // map16 65535 entries
        [0xDF, 0xFF, 0xFF, 0xFF, 0xFF], // map32 4B entries (OOM trap)
      ]) {
        expect(() => MsgpackReader(Uint8List.fromList(bytes)).read(), throwsFormatException);
        expect(() => MsgpackReader(Uint8List.fromList(bytes)).skip(), throwsFormatException);
      }
    });

    test('rejects deeply nested containers without stack overflow', () {
      // 200 nested 1-element fixarrays + 0 at leaf.
      final nested = Uint8List.fromList([...List.filled(200, 0x91), 0x00]);
      expect(() => MsgpackReader(nested).read(), throwsFormatException);
    });

    test('MsgpackTable rejects huge declared map size without allocating', () {
      final bomb = Uint8List.fromList([0xDF, 0xFF, 0xFF, 0xFF, 0xFF]);
      expect(() => MsgpackTable(bomb, 0), throwsFormatException);
    });

    test('randomized fuzz bytes never throw non-FormatException', () {
      final rng = Random(42);
      for (var i = 0; i < 300; i++) {
        final len = rng.nextInt(48);
        final bytes = Uint8List.fromList([for (var j = 0; j < len; j++) rng.nextInt(256)]);
        for (final action in [
          () => MsgpackReader(bytes).read(),
          () => MsgpackReader(bytes).skip(),
        ]) {
          try {
            action();
          } on FormatException {
            // Expected on malformed inputs.
          }
        }
      }
    });
  });

  group('ModelFile & Matrix hardening', () {
    test('floats rejects byte lengths not divisible by 4', () {
      expect(() => floats(Uint8List(3)), throwsFormatException);
      expect(() => floats(Uint8List(5)), throwsFormatException);
      expect(floats(Uint8List(8)).length, 2);
    });

    test('ModelNode.matrix rejects shape/size mismatch and negative dims', () {
      final badSize = ModelNode('affine', const {}, const {}, {
        'W': {
          'type': '<f4',
          'shape': [2, 3],
          'data': Uint8List(16),
        },
      });
      expect(() => badSize.matrix('W'), throwsFormatException);

      final badDim = ModelNode('affine', const {}, const {}, {
        'W': {
          'type': '<f4',
          'shape': [-1, 2],
          'data': Uint8List(8),
        },
      });
      expect(() => badDim.matrix('W'), throwsFormatException);
    });

    test('ModelFile rejects mismatched attrs/params array lengths', () {
      // Encode map: {'nodes': [{'name': 'a', 'refs': {}}], 'attrs': [], 'params': []}
      final b = <int>[
        0x83, // map(3)
        0xA5, ...'nodes'.codeUnits,
        0x91, // list(1)
        0x82, // map(2)
        0xA4, ...'name'.codeUnits, 0xA1, ...'a'.codeUnits,
        0xA4, ...'refs'.codeUnits, 0x80,
        0xA5, ...'attrs'.codeUnits, 0x90, // empty list
        0xA6, ...'params'.codeUnits, 0x90, // empty list
      ];
      expect(() => ModelFile(Uint8List.fromList(b)), throwsFormatException);
    });
  });
}
