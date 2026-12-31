import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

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
