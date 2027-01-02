import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;

const _maxBlock = 16 * 1024 * 1024;

/// Reads the unprotected DictUnifier layout of Apple Dictionary Body.data.
/// Each block contains complete UTF-8 records with little-endian lengths.
/// Repeated headwords keep their own records, in source order.
Iterable<(String, String)> dictUnifierArticles(Uint8List bytes) sync* {
  final header = ByteData.sublistView(bytes);
  int u32(int offset) => header.getUint32(offset, Endian.little);
  // Read the section size as two words for browsers without getUint64.
  if (bytes.length < 96 || u32(68) != 0 || u32(76) != 32 || u32(84) == 0) {
    throw const FormatException('Unsupported DictUnifier Body.data header');
  }
  final end = 64 + u32(64), blocks = u32(84);
  if (end > bytes.length || end < 96 + 12 * blocks) {
    throw const FormatException('Incomplete DictUnifier Body.data section');
  }
  var at = 96;
  for (var block = 1; block <= blocks; block++) {
    if (at + 12 > end) throw FormatException('Missing dictionary block $block');
    final length = u32(at), inner = u32(at + 4), expected = u32(at + 8);
    final next = at + 4 + length;
    if (length <= 8 ||
        length > _maxBlock ||
        next > end ||
        inner != length - 4 ||
        expected == 0 ||
        expected > _maxBlock) {
      throw FormatException('Invalid dictionary block $block');
    }
    final Uint8List data;
    try {
      data = const ZLibDecoder().decodeBytes(
        Uint8List.sublistView(bytes, at + 12, next),
        verify: true,
        maxOutputSize: expected,
      );
    } on Object {
      throw FormatException('Cannot unpack dictionary block $block');
    }
    if (data.length != expected) throw FormatException('Wrong size for dictionary block $block');
    final view = ByteData.sublistView(data);
    var offset = 0;
    while (offset < data.length) {
      if (offset + 4 > data.length) throw FormatException('Missing record size in block $block');
      final size = view.getUint32(offset, Endian.little);
      offset += 4;
      if (size == 0 || size > data.length - offset) {
        throw FormatException('Invalid record size in block $block');
      }
      yield _article(utf8.decode(Uint8List.sublistView(data, offset, offset + size)));
      offset += size;
    }
    at = next;
  }
  if (at != end) throw const FormatException('Unexpected data after the last dictionary block');
}

final _number = RegExp(r'\s*\([0-9]+\)$');
final _space = RegExp(r'\s+');
final _invalid = RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f\ufffe\uffff]');
final _index = RegExp(r'<d:index\b[^>]*?/>', caseSensitive: false);
const _breaks = {'p', 'div', 'br', 'li', 'tr', 'td', 'pre'};

(String, String) _article(String raw) {
  if (!raw.trimRight().endsWith('</d:entry>') || _invalid.hasMatch(raw)) {
    throw const FormatException('Incomplete or invalid dictionary record');
  }
  // Body.data mixes XML empty elements and HTML void elements. Remove empty
  // index tags before parsing so an HTML parser cannot absorb the following text.
  final nodes = html.parseFragment(raw.replaceAll(_index, '')).children;
  if (nodes.length != 1 || nodes.single.localName != 'd:entry') {
    throw const FormatException('Expected one d:entry per dictionary record');
  }
  final root = nodes.single;
  final title = (root.attributes['d:title'] ?? '').trim().replaceAll(_space, ' ');
  final key = title.replaceFirst(_number, '');
  final text = StringBuffer();

  void visit(dom.Node node) {
    if (node is dom.Text) {
      text.write(node.data);
    } else if (node is dom.Element) {
      final tag = node.localName;
      if (const {'script', 'style', 'h1', 'd:index'}.contains(tag)) return;
      if (_breaks.contains(tag)) text.writeln();
      for (final child in node.nodes) {
        visit(child);
      }
      if (_breaks.contains(tag) && tag != 'br') text.writeln();
    }
  }

  visit(root);
  final lines = const LineSplitter().convert(text.toString());
  final body = lines
      .map((s) => s.trim().replaceAll(_space, ' '))
      .where((s) => s.isNotEmpty)
      .join('\n');
  if (title.isEmpty || body.isEmpty) throw const FormatException('Missing headword or definition');
  return (key.isEmpty ? title : key, body);
}
