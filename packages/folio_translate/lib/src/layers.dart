import 'dart:math';
import 'dart:typed_data';

import 'gguf.dart';
import 'kernel.dart';

/// A matrix and what is added after it.
class Linear {
  /// With a [kernel], the numbers are laid out for it beforehand, which may
  /// take four times as much memory as the file.
  Linear(this.weight, this.bias, {Kernel? kernel}) {
    if (kernel == null) return;
    if (weight.eightBits case final data? when weight.filledColumns - weight.columns < 32) {
      _tiles = kernel.eightBits(data, weight.rows, weight.columns, bias);
      if (_biased = _tiles != null) return;
    }
    // Eight rows at a time, column by column. Empty rows fill up the last tile.
    final rows = _tiledRows, columns = weight.columns;
    final numbers = Float32List(rows * columns), row = Float32List(columns);
    for (var r = 0; r < weight.rows; r++) {
      weight.read(r, row);
      final at = (r ~/ 8) * 8 * columns + r % 8;
      for (var c = 0; c < columns; c++) {
        numbers[at + c * 8] = row[c];
      }
    }
    _tiles = kernel.tiles(numbers, rows, columns);
  }

  final Matrix weight;
  final Float32List bias;
  Tiles? _tiles;

  /// Whether the kernel adds the bias.
  var _biased = false;

  int get _tiledRows => (weight.rows + 7) & ~7;

  /// Applies the matrix to [n] vectors.
  Float32List call(Float32List x, int n) {
    final rows = weight.rows, tiles = _tiles;
    if (tiles == null) return multiply(weight, bias, x, n);
    final all = Float32List(n * _tiledRows);
    tiles.multiply(x, n, all);
    if (_biased && _tiledRows == rows) return all;
    final out = all.length == n * rows ? all : Float32List(n * rows);
    for (var i = 0; i < n; i++) {
      final from = i * _tiledRows, to = i * rows;
      for (var r = 0; r < rows; r++) {
        out[to + r] = all[from + r] + (_biased ? 0 : bias[r]);
      }
    }
    return out;
  }
}

/// Applies [up], an activation, and [down] to [n] vectors.
Float32List feed(Kernel? kernel, Linear up, Linear down, Activation kind, Float32List x, int n) {
  if (up._biased && down._biased && down._tiledRows == down.weight.rows) {
    if (kernel?.feed(up._tiles, down._tiles, kind, x, n) case final out?) return out;
  }
  final wide = up(x, n);
  switch (kind) {
    case Activation.relu:
      for (var i = 0; i < wide.length; i++) {
        if (wide[i] < 0) wide[i] = 0;
      }
    case Activation.silu:
      for (var i = 0; i < wide.length; i++) {
        wide[i] /= 1 + exp(-wide[i]);
      }
    case Activation.gelu:
      gelu(wide);
  }
  return down(wide, n);
}

/// Brings vectors to a common scale.
class LayerNorm {
  LayerNorm(this.weight, this.bias, {this.least = 1e-5});

  final Float32List weight, bias;

  /// Keeps vectors without any spread from being divided by nothing.
  final double least;

  /// Brings each of [n] vectors to a common scale.
  Float32List call(Float32List x, int n) => add(x, Float32List(x.length), n);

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
Float32List multiply(Matrix matrix, Float32List bias, Float32List x, int n) {
  final rows = matrix.rows, quads = matrix.columns ~/ 4, out = Float32List(n * rows);
  final row = Float32List(matrix.columns), row4 = quadsOf(row), x4 = quadsOf(x);
  final four = Float64List(4);
  for (var r = 0; r < rows; r++) {
    matrix.read(r, row);
    final b = bias[r];
    var i = 0;
    for (; i + 4 <= n; i += 4) {
      dotFour(row4, x4, i * quads, quads, four);
      for (var k = 0; k < 4; k++) {
        out[(i + k) * rows + r] = four[k] + b;
      }
    }
    for (; i < n; i++) {
      out[i * rows + r] = dot(row4, 0, x4, i * quads, quads) + b;
    }
  }
  return out;
}

const _steps = 512, _reach = 6;

/// The Gaussian error linear unit, from a table between -6 and 6.
final Float64List _geluTable = () {
  final out = Float64List(2 * _reach * _steps + 2);
  // The normal distribution, summed up in small steps (Simpson's rule).
  double density(double x) => exp(-x * x / 2) / sqrt(2 * pi);
  var below = 0.0;
  for (var i = 0; i < out.length; i++) {
    final x = i / _steps - _reach;
    out[i] = x * below;
    const h = 1 / _steps;
    below += h / 6 * (density(x) + 4 * density(x + h / 2) + density(x + h));
  }
  return out;
}();

/// Applies the unit to all numbers of [x], in place.
Float32List gelu(Float32List x) {
  for (var i = 0; i < x.length; i++) {
    final v = x[i];
    if (v >= _reach) continue;
    if (v <= -_reach) {
      x[i] = 0;
      continue;
    }
    final at = (v + _reach) * _steps, k = at.toInt(), low = _geluTable[k];
    x[i] = low + (_geluTable[k + 1] - low) * (at - k);
  }
  return x;
}
