import 'dart:convert';
import 'dart:typed_data';

/// What is needed from a SentencePiece model, a message in protocol buffers.
({List<String> pieces, List<double> scores, List<int> types, Uint8List map}) readPieces(
  Uint8List bytes,
) {
  final pieces = <String>[], scores = <double>[], types = <int>[];
  var map = Uint8List(0);
  for (final (field, value) in _fields(bytes)) {
    if (field == 1 && value is Uint8List) {
      var text = '', score = 0.0, type = 1;
      for (final (f, v) in _fields(value)) {
        if (f == 1) text = utf8.decode(v as Uint8List);
        if (f == 2) score = v as double;
        if (f == 3) type = v as int;
      }
      pieces.add(text);
      scores.add(score);
      types.add(type);
    } else if (field == 2 && value is Uint8List) {
      for (final (f, v) in _fields(value)) {
        if (f == 3 && v != 1) throw const FormatException('Only unigram models are supported');
      }
    } else if (field == 3 && value is Uint8List) {
      for (final (f, v) in _fields(value)) {
        if (f == 2) map = v as Uint8List;
      }
    }
  }
  return (pieces: pieces, scores: scores, types: types, map: map);
}

Iterable<(int, Object)> _fields(Uint8List b) sync* {
  final data = ByteData.sublistView(b);
  var at = 0;
  int number() {
    var out = 0, factor = 1;
    while (true) {
      final byte = b[at++];
      out += (byte & 127) * factor;
      if (byte < 128) return out;
      factor *= 128;
    }
  }

  while (at < b.length) {
    final key = number();
    switch (key & 7) {
      case 0:
        yield (key >> 3, number());
      case 1:
        yield (key >> 3, data.getFloat64((at += 8) - 8, Endian.little));
      case 2:
        final length = number();
        yield (key >> 3, Uint8List.sublistView(b, (at += length) - length, at));
      case 5:
        yield (key >> 3, data.getFloat32((at += 4) - 4, Endian.little));
      default:
        throw const FormatException('Damaged SentencePiece model');
    }
  }
}
