import 'dart:math';
import 'dart:typed_data';

import 'gguf.dart';

/// A matrix and what is added after it.
class Linear {
  /// With [fast], the numbers are laid out for the processor beforehand, which
  /// takes four times as much memory as the file.
  Linear(this.weight, this.bias, {bool fast = false}) {
    final rows = weight.rows, columns = weight.columns;
    if (!fast) return;
    if (rows % 8 != 0 || columns % 4 != 0) {
      weight.expand();
      return;
    }
    // Eight rows at a time, column by column.
    final tiles = Float32x4List(rows * columns ~/ 4), out = Float32List.sublistView(tiles);
    final row = Float32List(columns);
    for (var r = 0; r < rows; r++) {
      weight.read(r, row);
      final at = (r ~/ 8) * 8 * columns + r % 8;
      for (var c = 0; c < columns; c++) {
        out[at + c * 8] = row[c];
      }
    }
    _tiles = tiles;
  }

  final Matrix weight;
  final Float32List bias;
  Float32x4List? _tiles;

  /// Applies the matrix to [n] vectors.
  Float32List call(Float32List x, int n) {
    final rows = weight.rows, out = Float32List(n * rows), tiles = _tiles;
    if (tiles == null) {
      multiply(weight, bias, x, n, [
        for (var i = 0; i < n; i++) Float32List.sublistView(out, i * rows, (i + 1) * rows),
      ]);
      return out;
    }
    _multiplyTiles(tiles, rows, weight.columns, x, n, out);
    for (var i = 0; i < out.length; i += rows) {
      for (var r = 0; r < rows; r++) {
        out[i + r] += bias[r];
      }
    }
    return out;
  }
}

/// Multiplies [n] vectors with a matrix laid out in tiles, three at a time:
/// that fills the registers of the processor. The idea is that of the kernel in
/// onnx_runtime_dart.
void _multiplyTiles(
  Float32x4List tiles,
  int rows,
  int columns,
  Float32List x,
  int n,
  Float32List y,
) {
  final quads = columns ~/ 4, rowQuads = rows ~/ 4;
  final x4 = Float32x4List.sublistView(x), out = Float32x4List.sublistView(y);
  for (var t = 0; t < rowQuads; t += 2) {
    final base = t * columns;
    var i = 0;
    for (; i + 3 <= n; i += 3) {
      var a0 = Float32x4.zero(), a1 = Float32x4.zero();
      var b0 = Float32x4.zero(), b1 = Float32x4.zero();
      var c0 = Float32x4.zero(), c1 = Float32x4.zero();
      final xa = i * quads, xb = xa + quads, xc = xb + quads;
      var at = base;
      for (var k = 0; k < quads; k++) {
        final va = x4[xa + k], vb = x4[xb + k], vc = x4[xc + k];
        var w0 = tiles[at], w1 = tiles[at + 1], s = va.shuffle(Float32x4.xxxx);
        a0 += w0 * s;
        a1 += w1 * s;
        s = vb.shuffle(Float32x4.xxxx);
        b0 += w0 * s;
        b1 += w1 * s;
        s = vc.shuffle(Float32x4.xxxx);
        c0 += w0 * s;
        c1 += w1 * s;
        w0 = tiles[at + 2];
        w1 = tiles[at + 3];
        s = va.shuffle(Float32x4.yyyy);
        a0 += w0 * s;
        a1 += w1 * s;
        s = vb.shuffle(Float32x4.yyyy);
        b0 += w0 * s;
        b1 += w1 * s;
        s = vc.shuffle(Float32x4.yyyy);
        c0 += w0 * s;
        c1 += w1 * s;
        w0 = tiles[at + 4];
        w1 = tiles[at + 5];
        s = va.shuffle(Float32x4.zzzz);
        a0 += w0 * s;
        a1 += w1 * s;
        s = vb.shuffle(Float32x4.zzzz);
        b0 += w0 * s;
        b1 += w1 * s;
        s = vc.shuffle(Float32x4.zzzz);
        c0 += w0 * s;
        c1 += w1 * s;
        w0 = tiles[at + 6];
        w1 = tiles[at + 7];
        s = va.shuffle(Float32x4.wwww);
        a0 += w0 * s;
        a1 += w1 * s;
        s = vb.shuffle(Float32x4.wwww);
        b0 += w0 * s;
        b1 += w1 * s;
        s = vc.shuffle(Float32x4.wwww);
        c0 += w0 * s;
        c1 += w1 * s;
        at += 8;
      }
      final o = i * rowQuads + t;
      out[o] = a0;
      out[o + 1] = a1;
      out[o + rowQuads] = b0;
      out[o + rowQuads + 1] = b1;
      out[o + 2 * rowQuads] = c0;
      out[o + 2 * rowQuads + 1] = c1;
    }
    for (; i < n; i++) {
      var a0 = Float32x4.zero(), a1 = Float32x4.zero();
      final xa = i * quads;
      var at = base;
      for (var k = 0; k < quads; k++) {
        final v = x4[xa + k];
        final x = v.shuffle(Float32x4.xxxx), y = v.shuffle(Float32x4.yyyy);
        final z = v.shuffle(Float32x4.zzzz), w = v.shuffle(Float32x4.wwww);
        a0 += tiles[at] * x + tiles[at + 2] * y + tiles[at + 4] * z + tiles[at + 6] * w;
        a1 += tiles[at + 1] * x + tiles[at + 3] * y + tiles[at + 5] * z + tiles[at + 7] * w;
        at += 8;
      }
      out[i * rowQuads + t] = a0;
      out[i * rowQuads + t + 1] = a1;
    }
  }
}

/// Brings vectors to a common scale.
class LayerNorm {
  LayerNorm(this.weight, this.bias, {this.least = 1e-5});

  final Float32List weight, bias;

  /// Keeps vectors without any spread from being divided by nothing.
  final double least;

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
      final by = 1 / sqrt(spread / size + least);
      for (var j = 0; j < size; j++) {
        out[at + j] = (out[at + j] - mean) * by * weight[j] + bias[j];
      }
    }
    return out;
  }
}

/// Multiplies [n] vectors in [x] with [matrix] and adds [bias]. Going row by
/// row, each row is unpacked once for all vectors, and meets four at a time.
void multiply(Matrix matrix, Float32List bias, Float32List x, int n, List<Float32List> out) {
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
      out[i][r] = dot(row, at, x4, i * quads, quads) + b;
    }
  }
}

/// The product of [quads] times four numbers of [a] and [b], from `a[i]` and
/// `b[j]` on.
@pragma('vm:prefer-inline')
double dot(Float32x4List a, int i, Float32x4List b, int j, int quads) {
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
