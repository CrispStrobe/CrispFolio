import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'gguf.dart';

/// Writes the settings and the list of matrices of a GGUF file. The numbers of
/// the matrices follow in their order, each filled up to [alignedSize].
class GgufWriter {
  final _out = BytesBuilder(copy: false);
  var _count = 0;

  void bytes(List<int> b) => _out.add(b);
  void u32(int v) => bytes(Uint8List(4)..buffer.asByteData().setUint32(0, v, Endian.little));
  void f32(double v) => bytes(Uint8List(4)..buffer.asByteData().setFloat32(0, v, Endian.little));
  void u64(int v) {
    u32(v % 0x100000000);
    u32(v ~/ 0x100000000);
  }

  void string(String s) {
    final b = utf8.encode(s);
    u64(b.length);
    bytes(b);
  }

  void _key(String name, int type) {
    _count++;
    string(name);
    u32(type);
  }

  void text(String name, String value) {
    _key(name, 8);
    string(value);
  }

  void whole(String name, int value) {
    _key(name, 4);
    u32(value);
  }

  void number(String name, double value) {
    _key(name, 6);
    f32(value);
  }

  void yes(String name, bool value) {
    _key(name, 7);
    bytes([value ? 1 : 0]);
  }

  void list<T>(String name, int type, List<T> values, void Function(T value) add) {
    _key(name, 9);
    u32(type);
    u64(values.length);
    values.forEach(add);
  }

  void raw(String name, Uint8List value) {
    _key(name, 9);
    u32(0);
    u64(value.length);
    bytes(value);
  }

  /// Everything that comes before the numbers of the [matrices].
  Uint8List head(List<({String name, List<int> shape, int type})> matrices) {
    final settings = _out.takeBytes();
    bytes(ascii.encode('GGUF'));
    u32(3);
    u64(matrices.length);
    u64(_count);
    bytes(settings);
    var offset = 0;
    for (final m in matrices) {
      string(m.name);
      u32(m.shape.length);
      m.shape.reversed.forEach(u64);
      u32(m.type);
      u64(offset);
      offset += alignedSize(m.type, m.shape);
    }
    bytes(Uint8List(_aligned(_out.length) - _out.length));
    return _out.takeBytes();
  }
}

int _aligned(int n) => (n + 31) & ~31;

/// How many bytes a matrix takes: 32 bits for each number (type 0) or about
/// eight (type 8).
int sizeOf(int type, List<int> shape) {
  final all = shape.fold(1, (a, b) => a * b);
  return type == 8 ? all ~/ 32 * 34 : all * 4;
}

int alignedSize(int type, List<int> shape) => _aligned(sizeOf(type, shape));

Float32List floatsOf(Uint8List bytes) => bytes.offsetInBytes % 4 == 0
    ? Float32List.sublistView(bytes)
    : Float32List.sublistView(Uint8List.fromList(bytes));

/// Blocks of 32 numbers: a common factor and eight bits for each.
Uint8List eightBits(Float32List numbers) {
  final out = Uint8List(numbers.length ~/ 32 * 34), data = ByteData.sublistView(out);
  for (var i = 0, at = 0; i < numbers.length; i += 32, at += 34) {
    var top = 0.0;
    for (var k = 0; k < 32; k++) {
      top = max(top, numbers[i + k].abs());
    }
    final scale = top / 127, by = scale == 0 ? 0.0 : 1 / scale;
    data.setUint16(at, toHalf(scale), Endian.little);
    for (var k = 0; k < 32; k++) {
      data.setInt8(at + 2 + k, (numbers[i + k] * by).round());
    }
  }
  return out;
}
