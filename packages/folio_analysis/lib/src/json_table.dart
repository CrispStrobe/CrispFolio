import 'dart:convert';
import 'dart:typed_data';

import 'hash.dart';

const _quote = 0x22, _backslash = 0x5C;

/// Goes past the string that begins at [at], and returns the place after it.
int _afterString(Uint8List json, int at) {
  at++;
  while (json[at] != _quote) {
    at += json[at] == _backslash ? 2 : 1;
  }
  return at + 1;
}

int _afterSpace(Uint8List json, int at) {
  while (json[at] <= 0x20) {
    at++;
  }
  return at;
}

/// Goes past any value.
int _afterValue(Uint8List json, int at) {
  var depth = 0;
  while (true) {
    final c = json[at];
    if (c == _quote) {
      at = _afterString(json, at);
    } else if (c == 0x7B || c == 0x5B) {
      depth++;
      at++;
    } else if (c == 0x7D || c == 0x5D || c == 0x2C) {
      if (depth == 0) return at;
      at++;
      if (c == 0x2C) continue;
      depth--;
    } else {
      at++;
      continue;
    }
    if (depth == 0) return at;
  }
}

Object? _decode(Uint8List json, int from, int end) =>
    jsonDecode(utf8.decode(Uint8List.sublistView(json, from, end)));

/// Reads JSON strings to bytes in UTF-8, without building strings: there are
/// millions of them, and few are needed.
class _StringReader {
  _StringReader(this._json);

  final Uint8List _json;
  var bytes = Uint8List(256);
  int length = 0;

  /// The number of the string read last.
  Hash64 get id => murmur64(bytes, 0, length);

  /// Reads the string that begins at [at], and returns the place after it.
  int read(int at) {
    final json = _json;
    length = 0;
    at++;
    while (json[at] != _quote) {
      if (length + 4 > bytes.length) {
        bytes = Uint8List(bytes.length * 2)..setRange(0, length, bytes);
      }
      final c = json[at++];
      if (c != _backslash) {
        bytes[length++] = c;
        continue;
      }
      final e = json[at++];
      if (e != 0x75) {
        bytes[length++] = switch (e) {
          0x62 => 8,
          0x66 => 12,
          0x6E => 10,
          0x72 => 13,
          0x74 => 9,
          _ => e,
        };
        continue;
      }
      var rune = _hex(at);
      at += 4;
      if (rune & 0xFC00 == 0xD800 && json[at] == _backslash) {
        rune = 0x10000 + ((rune & 0x3FF) << 10) + (_hex(at + 2) & 0x3FF);
        at += 6;
      }
      if (rune < 0x80) {
        bytes[length++] = rune;
      } else if (rune < 0x800) {
        bytes[length++] = 0xC0 | rune >> 6;
        bytes[length++] = 0x80 | rune & 63;
      } else if (rune < 0x10000) {
        bytes[length++] = 0xE0 | rune >> 12;
        bytes[length++] = 0x80 | rune >> 6 & 63;
        bytes[length++] = 0x80 | rune & 63;
      } else {
        bytes[length++] = 0xF0 | rune >> 18;
        bytes[length++] = 0x80 | rune >> 12 & 63;
        bytes[length++] = 0x80 | rune >> 6 & 63;
        bytes[length++] = 0x80 | rune & 63;
      }
    }
    return at + 1;
  }

  int _hex(int at) {
    var out = 0;
    for (var i = at; i < at + 4; i++) {
      final c = _json[i];
      out = out * 16 + (c < 0x3A ? c - 0x30 : (c | 0x20) - 0x57);
    }
    return out;
  }
}

/// A large JSON object whose values stay in the file. Only those that are asked
/// for are read.
class JsonTable {
  JsonTable._(this._json, this._places, this.length);

  factory JsonTable(Uint8List json) {
    JsonTable? out;
    open(json, (table) => out = table).forEach((_) {});
    return out!;
  }

  /// Opens a table in small steps, and gives it to [done].
  static Iterable<void> open(Uint8List json, void Function(JsonTable) done) sync* {
    var at = _start(json, 0x7B);
    final reader = _StringReader(json);
    // For each entry its place and part of its number.
    var entries = Uint32List(1 << 12), count = 0;
    while (json[at] != 0x7D) {
      if (count * 2 == entries.length) {
        entries = Uint32List(count * 4)..setRange(0, count * 2, entries);
      }
      entries[count * 2] = at;
      at = _afterSpace(json, reader.read(at)) + 1; // colon
      entries[count * 2 + 1] = reader.id.low;
      at = _afterSpace(json, _afterValue(json, _afterSpace(json, at)));
      if (json[at] == 0x2C) at = _afterSpace(json, at + 1);
      if (++count % 5000 == 0) yield null;
    }
    var size = 16;
    while (size < count * 2) {
      size *= 2;
    }
    final places = Uint32List(size);
    for (var i = 0; i < count; i++) {
      var slot = entries[i * 2 + 1] & (size - 1);
      while (places[slot] != 0) {
        slot = (slot + 1) & (size - 1);
      }
      places[slot] = entries[i * 2];
      if (i % 50000 == 49999) yield null;
    }
    done(JsonTable._(json, places, count));
  }

  final Uint8List _json;
  final Uint32List _places;

  /// Number of entries.
  final int length;

  /// The value for [key], or null.
  Object? operator [](String key) {
    final last = _places.length - 1;
    for (
      var slot = murmur64(utf8.encode(key)).low & last;
      _places[slot] != 0;
      slot = (slot + 1) & last
    ) {
      final end = _afterString(_json, _places[slot]);
      if (_decode(_json, _places[slot], end) != key) continue;
      final from = _afterSpace(_json, _afterSpace(_json, end) + 1);
      return _decode(_json, from, _afterValue(_json, from));
    }
    return null;
  }
}

int _start(Uint8List json, int bracket) {
  final at = _afterSpace(json, 0);
  if (json[at] != bracket) throw const FormatException('Unexpected JSON in the pipeline');
  return _afterSpace(json, at + 1);
}

/// Finds the texts for the numbers in [wanted] in a JSON list of strings, and
/// puts them there. Goes in small steps.
Iterable<void> findStrings(Uint8List json, Map<Hash64, String?> wanted) sync* {
  final reader = _StringReader(json);
  var at = _start(json, 0x5B);
  for (var n = 0; json[at] != 0x5D; n++) {
    at = _afterSpace(json, reader.read(at));
    final id = reader.id;
    if (wanted.containsKey(id)) {
      wanted[id] = utf8.decode(Uint8List.sublistView(reader.bytes, 0, reader.length));
    }
    if (json[at] == 0x2C) at = _afterSpace(json, at + 1);
    if (n % 5000 == 4999) yield null;
  }
}
