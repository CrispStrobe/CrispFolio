import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_import/src/dictunifier.dart';
import 'package:test/test.dart';

Uint8List _u32(int value) => (ByteData(4)..setUint32(0, value, Endian.little)).buffer.asUint8List();

List<int> _record(String title, String body) {
  final data = utf8.encode(
    '<d:entry xmlns:d="urn:test" d:title="$title">\n<h1>$title</h1>'
    '<pre>$body</pre></d:entry>\n',
  );
  return [..._u32(data.length), ...data];
}

Uint8List _dictionary(List<List<int>> blocks) {
  final bytes = BytesBuilder();
  for (final block in blocks) {
    final compressed = const ZLibEncoder().encode(block);
    bytes
      ..add(_u32(compressed.length + 8))
      ..add(_u32(compressed.length + 4))
      ..add(_u32(block.length))
      ..add(compressed);
  }
  final header = ByteData(96)
    ..setUint32(64, bytes.length + 32, Endian.little)
    ..setUint32(76, 32, Endian.little)
    ..setUint32(84, blocks.length, Endian.little);
  return Uint8List.fromList([
    ...header.buffer.asUint8List(),
    ...bytes.takeBytes(),
    ...Uint8List(32),
  ]);
}

void main() {
  test('reads multiple dictionary blocks and preserves homographs and paragraph breaks', () {
    final data = _dictionary([
      [
        ..._record('a(1)', '<d:index d:value="unused"/><b>α</b>&amp;β<br>γ'),
        ..._record('a (2)', '<script>ignored</script><i>second</i>'),
      ],
      _record('λόγος', 'Wörter &lt;test&gt; <style>ignored</style><p>more</p>'),
    ]);
    expect(dictUnifierArticles(data), [
      ('a', 'α&β\nγ'),
      ('a', 'second'),
      ('λόγος', 'Wörter <test>\nmore'),
    ]);
  });

  test('rejects broken frames, corrupt compressed bytes and incomplete records', () {
    final valid = _record('word', 'definition');
    final file = _dictionary([valid]);
    for (final bytes in [
      Uint8List(20),
      file.sublist(0, 100),
      Uint8List.fromList(file)..[68] = 1,
      Uint8List.fromList(file)..[100] = 0,
      Uint8List.fromList(file)..[104] = 1,
      Uint8List.fromList(file)..[108] = 0,
      _dictionary([
        valid,
        [1],
      ]),
      _dictionary([valid, valid.sublist(0, valid.length - 1)]),
      _dictionary([_record('', 'text')]),
      _dictionary([_record('head', '')]),
      _dictionary([_record('head', 'a\x00b')]),
    ]) {
      expect(() => dictUnifierArticles(bytes).toList(), throwsFormatException);
    }
  });
}
