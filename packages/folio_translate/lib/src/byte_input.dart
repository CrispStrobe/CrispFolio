import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

/// The parts of a stream of bytes, one after the other.
class ByteInput {
  ByteInput(Stream<List<int>> stream) : _parts = StreamIterator(stream);

  final StreamIterator<List<int>> _parts;
  var _part = Uint8List(0);

  /// The place in the part, and in all.
  int _at = 0, _place = 0;

  Future<void> _next() async {
    if (!await _parts.moveNext()) throw const FormatException('The model is incomplete');
    final part = _parts.current;
    _part = part is Uint8List ? part : Uint8List.fromList(part);
    _at = 0;
  }

  Future<Uint8List> take(int count) async {
    if (count < 0) throw const FormatException('The model is not as expected');
    final out = Uint8List(count);
    for (var done = 0; done < count;) {
      if (_at == _part.length) await _next();
      final now = min(count - done, _part.length - _at);
      out.setRange(done, done + now, _part, _at);
      done += now;
      _at += now;
    }
    _place += count;
    return out;
  }

  /// Everything before the bytes [mark], and goes on behind them.
  Future<Uint8List> until(List<int> mark, {int most = 1 << 24}) async {
    final out = BytesBuilder();
    var found = 0;
    while (found < mark.length) {
      if (_at == _part.length) await _next();
      final from = _at;
      while (_at < _part.length && found < mark.length) {
        final byte = _part[_at++];
        // Enough for marks that do not repeat their first byte.
        found = byte == mark[found]
            ? found + 1
            : byte == mark.first
            ? 1
            : 0;
      }
      out.add(Uint8List.sublistView(_part, from, _at));
      _place += _at - from;
      if (out.length > most) throw const FormatException('The model is not as expected');
    }
    final all = out.takeBytes();
    return Uint8List.sublistView(all, 0, all.length - mark.length);
  }

  Future<void> skip(int count) async {
    if (count < 0) throw const FormatException('The model is not as expected');
    await skipTo(_place + count);
  }

  Future<void> skipTo(int place) async {
    if (place < _place) throw const FormatException('The model is not as expected');
    while (_place < place) {
      if (_at == _part.length) await _next();
      final now = min(place - _place, _part.length - _at);
      _at += now;
      _place += now;
    }
  }

  Future<void> close() => _parts.cancel();
}
