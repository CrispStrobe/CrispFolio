import 'dart:convert';
import 'dart:typed_data';

import 'hash.dart';

/// Vectors of words made of the vectors of their pieces, as floret does. Rows
/// stay in the file until a word needs them.
class Vectors {
  Vectors(Map<String, Object?> settings, this._file)
    : _shortest = settings['minn']! as int,
      _longest = settings['maxn']! as int,
      _hashes = settings['hash_count']! as int,
      _seed = settings['hash_seed']! as int,
      _begin = settings['bow']! as String,
      _end = settings['eow']! as String {
    // A file of numpy: a mark, the version, the length of the head, the head.
    final data = ByteData.sublistView(_file);
    final long = _file[6] > 1;
    final head = long ? data.getUint32(8, Endian.little) : data.getUint16(8, Endian.little);
    _start = (long ? 12 : 10) + head;
    final text = latin1.decode(Uint8List.sublistView(_file, long ? 12 : 10, _start));
    final shape = RegExp(r"'shape': \((\d+), (\d+)\)").firstMatch(text);
    if (shape == null || !text.contains("'<f4'") || text.contains("'fortran_order': True")) {
      throw const FormatException('The vectors of the pipeline cannot be read');
    }
    _rows = int.parse(shape[1]!);
    width = int.parse(shape[2]!);
    _data = data;
    _sums = Float64List(width);
  }

  static const _maxCache = 4096;

  final Uint8List _file;
  final int _shortest, _longest, _hashes, _seed;
  final String _begin, _end;
  late final ByteData _data;
  late final int _start, _rows;
  late final Float64List _sums;
  final Map<String, Float32List> _cache = {};

  /// Numbers in a vector.
  late final int width;

  /// Rows of the pieces of [word], some of them several times.
  List<int> rows(String word) {
    if (word.isEmpty) return const [];
    final whole = '$_begin$word$_end', runes = whole.runes.toList();
    final out = <int>[];
    void add(String piece) =>
        out.addAll(murmur128(utf8.encode(piece), _seed).take(_hashes).map((h) => h % _rows));
    add(whole);
    for (var n = _shortest; n <= _longest; n++) {
      for (var i = 0; i + n <= runes.length; i++) {
        add(String.fromCharCodes(runes, i, i + n));
      }
    }
    return out;
  }

  /// Writes the vector of [word] to [out] at [at].
  void write(String word, Float32List out, int at) {
    if (word.isEmpty) return;
    var cached = _cache[word];
    if (cached == null) {
      final rows = this.rows(word);
      if (rows.isEmpty) return;
      final sums = _sums;
      sums.fillRange(0, width, 0.0);
      for (final row in rows) {
        var from = _start + row * width * 4;
        for (var i = 0; i < width; i++) {
          sums[i] += _data.getFloat32(from, Endian.little);
          from += 4;
        }
      }
      final count = rows.length;
      cached = Float32List(width);
      for (var i = 0; i < width; i++) {
        cached[i] = sums[i] / count;
      }
      if (_cache.length >= _maxCache) _cache.clear();
      _cache[word] = cached;
    }
    out.setRange(at, at + width, cached);
  }
}
