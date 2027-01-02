import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

const _limit = 16 * 1024 * 1024;
void _require(bool ok) {
  if (!ok) throw const FormatException('Invalid or unsupported Dictan FDB dictionary');
}

/// Read only SQLite rowid table pages and their overflow chains. No SQL,
/// indexes, extensions or file system access. See sqlite.org/fileformat2.html.
class _Tables {
  final Uint8List bytes;
  final int size;
  final roots = <String, int>{};
  final used = <int>{};

  _Tables(this.bytes) : size = bytes.length < 100 ? 0 : ByteData.sublistView(bytes).getUint16(16) {
    _require(
      size >= 512 &&
          (size & (size - 1)) == 0 &&
          bytes.length % size == 0 &&
          ascii.decode(bytes.sublist(0, 16)) == 'SQLite format 3\x00' &&
          bytes[20] == 0 &&
          ByteData.sublistView(bytes).getUint32(56) == 1,
    );
    for (final (_, fields) in _rows(1, 0)) {
      _require(fields.length == 5);
      if (fields[0] == 'table' && fields[1] is String && fields[3] is int) {
        roots[fields[1] as String] = fields[3] as int;
      }
    }
  }

  Uint8List _page(int id) {
    _require(id > 0 && id <= bytes.length ~/ size && used.add(id));
    return Uint8List.sublistView(bytes, (id - 1) * size, id * size);
  }

  Iterable<(int, List<Object?>)> table(String name) => _rows(roots[name] ?? 0, 0);

  Iterable<(int, List<Object?>)> _rows(int id, int depth) sync* {
    _require(depth < 32);
    final page = _page(id), view = ByteData.sublistView(page);
    final start = id == 1 ? 100 : 0;
    final leaf = page[start] == 13;
    _require(leaf || page[start] == 5);
    final count = view.getUint16(start + 3), pointers = start + (leaf ? 8 : 12);
    _require(pointers + 2 * count <= size);
    for (var i = 0; i < count; i++) {
      final at = view.getUint16(pointers + 2 * i);
      _require(at >= pointers + 2 * count && at < size);
      if (!leaf) {
        _require(at + 4 <= size);
        yield* _rows(view.getUint32(at), depth + 1);
        continue;
      }
      final cell = _Cursor(page, at);
      final length = cell.number(), key = cell.number();
      _require(length > 0 && length <= _limit && length <= bytes.length);
      final min = (size - 12) * 32 ~/ 255 - 23;
      final k = min + (length - min) % (size - 4);
      final local = length <= size - 35 ? length : (k <= size - 35 ? k : min);
      final data = Uint8List(length);
      _require(cell.pos + local <= size);
      data.setRange(0, local, page, cell.pos);
      if (local < length) {
        _require(cell.pos + local + 4 <= size);
        var next = view.getUint32(cell.pos + local);
        for (var offset = local; offset < length; offset += size - 4) {
          final more = _page(next);
          final end = offset + size - 4;
          data.setRange(offset, end < length ? end : length, more, 4);
          next = ByteData.sublistView(more).getUint32(0);
        }
        _require(next == 0);
      }
      final header = _Cursor(data, 0);
      final stop = header.number();
      _require(stop >= header.pos && stop <= data.length && stop <= 128);
      final body = _Cursor(data, stop);
      final row = <Object?>[];
      while (header.pos < stop) {
        row.add(body.field(header.number()));
      }
      _require(header.pos == stop && body.pos == length);
      yield (key, row);
    }
    if (!leaf) yield* _rows(view.getUint32(start + 8), depth + 1);
  }
}

class _Cursor {
  _Cursor(this.data, this.pos);
  final Uint8List data;
  int pos;
  int number() {
    var value = 0;
    for (var i = 0; i < 5; i++) {
      _require(pos < data.length);
      final b = data[pos++];
      value = value * 128 + b % 128;
      if (b < 128) return value;
    }
    throw const FormatException('Unsupported SQLite integer');
  }

  Object? field(int code) {
    if (code == 0) return null;
    if (code == 8 || code == 9) return code - 8;
    _require(code <= 4 || code >= 12);
    final length = code <= 4 ? code : (code - 12) ~/ 2;
    _require(pos + length <= data.length);
    final part = Uint8List.sublistView(data, pos, pos + length);
    pos += length;
    if (code <= 4) return part.fold<int>(0, (n, b) => 256 * n + b);
    return code.isOdd ? utf8.decode(part) : part;
  }
}

/// Single-part FDB version 3 with UTF-8 BASIC articles and no auxiliary tables.
class Dictan {
  final _Tables _db;
  final _meta = <String, String>{};
  String? language;
  String? get title => _meta['base.name.full'] ?? _meta['base.name.short'];
  Dictan(Uint8List bytes) : _db = _Tables(bytes) {
    for (final (_, row) in _db.table('base_properties')) {
      _require(row.length == 3 && row[1] is String);
      if (row[2] is String) _meta[row[1] as String] = row[2] as String;
    }
    _require(
      _meta['format.name'] == 'FDB' &&
          _meta['format.version'] == '3' &&
          _meta['base.type'] == 'DICTIONARY' &&
          _meta['words.number'] == _meta['articles.number'],
    );
    for (final key in [
      'words.mappings.number',
      'words.relations.number',
      'media.resources.number',
      'abbreviations.number',
    ]) {
      _require((_meta[key] ?? '0') == '0');
    }
    if (_db.roots.containsKey('language_directions')) {
      final row = _db.table('language_directions').firstOrNull?.$2;
      if (row != null && row.length == 3 && row[1] is String) language = row[1] as String;
    }
  }

  Iterable<(String, String)> articles() sync* {
    final words = _db.table('words').iterator;
    final georges = _meta['base.name.short'] == 'Georges';
    final suffix = RegExp(r',?[⁰¹²³⁴⁵⁶⁷⁸⁹]+$|,$');
    var index = 0, total = 0;
    for (final (first, row) in _db.table('article_blocks')) {
      _require(first == index && row.length == 2 && row[1] is Uint8List);
      final block = ZLibDecoder().decodeBytes(
        row[1] as Uint8List,
        verify: true,
        maxOutputSize: _limit,
      );
      total += block.length;
      _require(block.length >= 8 && total <= 256 * 1024 * 1024);
      final view = ByteData.sublistView(block);
      final count = view.getUint32(0);
      var at = 4 + count * 4;
      _require(count > 0 && at <= block.length - 4);
      for (var i = 0; i < count; i++) {
        final len = view.getUint32(4 + 4 * i);
        _require(len > 0 && at + len <= block.length - 4 && words.moveNext());
        final (id, fields) = words.current;
        _require(id == index && fields.length == 2 && fields[1] is String);
        final title = fields[1] as String;
        yield (
          georges ? title.replaceFirst(suffix, '') : title,
          utf8.decode(Uint8List.sublistView(block, at, at + len)),
        );
        index++;
        at += len;
      }
      _require(at == block.length - 4 && view.getUint32(at) == 0);
    }
    _require(index > 0 && !words.moveNext() && '$index' == _meta['articles.number']);
  }
}
