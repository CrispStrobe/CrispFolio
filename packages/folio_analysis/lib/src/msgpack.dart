import 'dart:convert';
import 'dart:typed_data';

import 'hash.dart';

/// Reads data in the MessagePack format, one value after the other.
class MsgpackReader {
  MsgpackReader(this._bytes, [this.at = 0]) : _data = ByteData.sublistView(_bytes) {
    if (at < 0 || at > _bytes.length) {
      throw const FormatException('Truncated MessagePack data');
    }
  }

  MsgpackReader._withData(this._bytes, this._data, this.at) {
    if (at < 0 || at > _bytes.length) {
      throw const FormatException('Truncated MessagePack data');
    }
  }

  static const _maxDepth = 128;

  final Uint8List _bytes;
  final ByteData _data;

  /// The place of the next value.
  int at;
  int _depth = 0;

  bool get atEnd => at >= _bytes.length;

  /// The next value: null, a boolean, a number, text, bytes, a list or a map.
  /// Whole numbers beyond 2^53 become a [Hash64], since browsers cannot hold them.
  Object? read() {
    final type = _byte();
    if (type < 0x80) return type;
    if (type < 0x90) return _map(type & 15);
    if (type < 0xA0) return _list(type & 15);
    if (type < 0xC0) return _text(type & 31);
    if (type >= 0xE0) return type - 256;
    return switch (type) {
      0xC0 => null,
      0xC2 => false,
      0xC3 => true,
      0xC4 => _binary(_byte()),
      0xC5 => _binary(_u16()),
      0xC6 => _binary(_u32()),
      0xCA => _f32(),
      0xCB => _f64(),
      0xCC => _byte(),
      0xCD => _u16(),
      0xCE => _u32(),
      0xCF => _large(),
      0xD0 => _i8(),
      0xD1 => _i16(),
      0xD2 => _i32(),
      0xD3 => _i32() * 0x100000000 + _u32(),
      0xD9 => _text(_byte()),
      0xDA => _text(_u16()),
      0xDB => _text(_u32()),
      0xDC => _list(_u16()),
      0xDD => _list(_u32()),
      0xDE => _map(_u16()),
      0xDF => _map(_u32()),
      _ => throw FormatException('Unknown MessagePack type $type'),
    };
  }

  /// How many pairs the map has that comes next. Its keys and values follow.
  int enterMap() => _enter(0x80, 0xDE, 'map');

  /// How many values the list has that comes next.
  int enterList() => _enter(0x90, 0xDC, 'list');

  int _enter(int small, int large, String kind) {
    final type = _byte();
    if (type & 0xF0 == small) return type & 15;
    if (type == large) return _u16();
    if (type == large + 1) return _u32();
    throw FormatException('A $kind is missing in the MessagePack data');
  }

  /// Goes past the next value without building it.
  void skip() {
    for (var left = 1; left > 0; left--) {
      final type = _byte();
      if (type < 0x80 || type >= 0xE0) continue;
      if (type < 0x90) {
        left += _expectItems((type & 15) * 2);
      } else if (type < 0xA0) {
        left += _expectItems(type & 15);
      } else if (type < 0xC0) {
        _pass(type & 31);
      } else {
        switch (type) {
          case 0xC0 || 0xC2 || 0xC3:
            break;
          case 0xCC || 0xD0:
            _pass(1);
          case 0xCD || 0xD1:
            _pass(2);
          case 0xCA || 0xCE || 0xD2:
            _pass(4);
          case 0xCB || 0xCF || 0xD3:
            _pass(8);
          case 0xC4 || 0xD9:
            _pass(_byte());
          case 0xC5 || 0xDA:
            _pass(_u16());
          case 0xC6 || 0xDB:
            _pass(_u32());
          case 0xDC:
            left += _expectItems(_u16());
          case 0xDD:
            left += _expectItems(_u32());
          case 0xDE:
            left += _expectItems(_u16() * 2);
          case 0xDF:
            left += _expectItems(_u32() * 2);
          default:
            throw FormatException('Unknown MessagePack type $type');
        }
      }
      if (left - 1 > _bytes.length - at) {
        throw const FormatException('Truncated MessagePack data');
      }
    }
  }

  void _need(int length) {
    if (length < 0 || length > _bytes.length - at) {
      throw const FormatException('Truncated MessagePack data');
    }
  }

  int _expectItems(int count) {
    if (count < 0 || count > _bytes.length - at) {
      throw const FormatException('Truncated MessagePack data');
    }
    return count;
  }

  void _pass(int length) {
    _need(length);
    at += length;
  }

  int _byte() {
    _need(1);
    return _bytes[at++];
  }

  int _i8() {
    _need(1);
    return _data.getInt8(at++);
  }

  int _u16() {
    _need(2);
    return _data.getUint16((at += 2) - 2);
  }

  int _i16() {
    _need(2);
    return _data.getInt16((at += 2) - 2);
  }

  int _u32() {
    _need(4);
    return _data.getUint32((at += 4) - 4);
  }

  int _i32() {
    _need(4);
    return _data.getInt32((at += 4) - 4);
  }

  double _f32() {
    _need(4);
    return _data.getFloat32((at += 4) - 4);
  }

  double _f64() {
    _need(8);
    return _data.getFloat64((at += 8) - 8);
  }

  Object _large() {
    final high = _u32(), low = _u32();
    return high < 0x200000 ? high * 0x100000000 + low : Hash64(high, low);
  }

  Uint8List _binary(int length) {
    _need(length);
    return Uint8List.sublistView(_bytes, at, at += length);
  }

  String _text(int length) => utf8.decode(_binary(length));

  List<Object?> _list(int length) {
    _expectItems(length);
    if (++_depth > _maxDepth) throw const FormatException('MessagePack nesting is too deep');
    try {
      return [for (var i = 0; i < length; i++) read()];
    } finally {
      _depth--;
    }
  }

  Map<Object?, Object?> _map(int length) {
    _expectItems(length * 2);
    if (++_depth > _maxDepth) throw const FormatException('MessagePack nesting is too deep');
    try {
      final out = <Object?, Object?>{};
      for (var i = 0; i < length; i++) {
        final key = read();
        // Arrays of numpy have names in bytes.
        out[key is Uint8List ? latin1.decode(key) : key] = read();
      }
      return out;
    } finally {
      _depth--;
    }
  }
}

/// The number [id] in the form in which [MsgpackReader] returns it.
Object keyOf(Hash64 id) => id.high < 0x200000 ? id.high * 0x100000000 + id.low : id;

/// A large map from numbers of strings to values, which stays in the file. Only
/// the values that are asked for are read.
class MsgpackTable {
  /// The map begins at [at] in [_bytes].
  MsgpackTable(this._bytes, int at) : _data = ByteData.sublistView(_bytes) {
    _reader = MsgpackReader._withData(_bytes, _data, at);
    final count = _reader.enterMap();
    if (count < 0 || count * 2 > _bytes.length - _reader.at) {
      throw const FormatException('Truncated MessagePack data');
    }
    var size = 16;
    while (size < count * 2) {
      size *= 2;
    }
    _places = Uint32List(size);
    for (var i = 0; i < count; i++) {
      final place = _reader.at;
      var slot = _low(_reader.read()) & (size - 1);
      while (_places[slot] != 0) {
        slot = (slot + 1) & (size - 1);
      }
      _places[slot] = place;
      _reader.skip();
    }
  }

  final Uint8List _bytes;
  final ByteData _data;
  late final MsgpackReader _reader;
  late final Uint32List _places;

  static int _low(Object? key) => switch (key) {
    Hash64(:final low) => low,
    final int n => n & 0xFFFFFFFF,
    _ => throw const FormatException('Unexpected key in a table of the pipeline'),
  };

  /// The value for [text], or null.
  Object? operator [](String text) {
    final key = keyOf(idOf(text)), last = _places.length - 1;
    for (var slot = _low(key) & last; _places[slot] != 0; slot = (slot + 1) & last) {
      _reader.at = _places[slot];
      if (_reader.read() == key) return _reader.read();
    }
    return null;
  }
}
