import 'dart:convert';
import 'dart:typed_data';

const _damaged = FormatException('Damaged SentencePiece model');

/// What is needed from a SentencePiece model, a message in protocol buffers.
({List<String> pieces, List<double> scores, List<int> types, Uint8List map}) readPieces(
  Uint8List bytes,
) {
  final pieces = <String>[], scores = <double>[], types = <int>[];
  var map = Uint8List(0);
  for (final (field, wire, value) in _fields(bytes)) {
    if (field == 1) {
      if (wire != 2 || value is! Uint8List) throw _damaged;
      var text = '', score = 0.0, type = 1;
      for (final (f, w, v) in _fields(value)) {
        if (f == 1) {
          if (w != 2 || v is! Uint8List) throw _damaged;
          text = utf8.decode(v);
        } else if (f == 2) {
          if (w != 5) throw _damaged;
          score = v as double;
        } else if (f == 3) {
          if (w != 0) throw _damaged;
          type = v as int;
        }
      }
      pieces.add(text);
      scores.add(score);
      types.add(type);
    } else if (field == 2 && wire == 2 && value is Uint8List) {
      for (final (f, w, v) in _fields(value)) {
        if (f == 3 && (w != 0 || v != 1)) {
          throw const FormatException('Only unigram models are supported');
        }
      }
    } else if (field == 3 && wire == 2 && value is Uint8List) {
      for (final (f, w, v) in _fields(value)) {
        if (f == 2) {
          if (w != 2 || v is! Uint8List) throw _damaged;
          map = v;
        }
      }
    }
  }
  return (pieces: pieces, scores: scores, types: types, map: map);
}

Iterable<(int, int, Object)> _fields(Uint8List b) sync* {
  final data = ByteData.sublistView(b);
  var at = 0;

  void need(int count) {
    if (count < 0 || count > b.length - at) throw _damaged;
  }

  int number() {
    var out = 0, factor = 1;
    for (var i = 0; i < 8; i++) {
      need(1);
      final byte = b[at++];
      out += (byte & 127) * factor;
      if (byte < 128) return out;
      factor *= 128;
    }
    // Reject overlong varints that exceed 53-bit precision on web or wrap on VM.
    throw _damaged;
  }

  while (at < b.length) {
    final key = number();
    if (key <= 0) throw _damaged;
    final field = key >> 3, wire = key & 7;
    switch (wire) {
      case 0:
        yield (field, wire, number());
      case 1:
        need(8);
        yield (field, wire, data.getFloat64((at += 8) - 8, Endian.little));
      case 2:
        final length = number();
        need(length);
        yield (field, wire, Uint8List.sublistView(b, (at += length) - length, at));
      case 5:
        need(4);
        yield (field, wire, data.getFloat32((at += 4) - 4, Endian.little));
      default:
        throw _damaged;
    }
  }
}
