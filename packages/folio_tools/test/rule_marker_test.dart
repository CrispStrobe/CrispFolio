import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

/// Rules for the glyphs 1 to 3 (dalet, bet, resh) and 4 to 6 (qamats, dagesh, tsere):
/// dalet gets the first two marks, bet the last.
Uint8List _rules({String script = 'hebr'}) {
  final table = BytesBuilder();
  void u16(List<int> values) {
    for (final v in values) {
      table.add([v >> 8, v & 255]);
    }
  }

  u16([1, 0, 0, 0, 10]); // The lookups begin at 10.
  u16([2, 6, 36]); // Two, at 6 and 36 from there.
  // One glyph becomes several: dalet with dagesh and qamats.
  u16([2, 0, 1, 8]);
  u16([1, 16, 1, 8, 3, 1, 5, 4, 1, 1, 1]);
  // Bet with tsere.
  u16([2, 0, 1, 8]);
  u16([1, 14, 1, 8, 2, 2, 6, 1, 1, 2]);
  final header = utf8.encode(
    jsonEncode({
      'script': script,
      'glyphs': 8,
      'marks': [4, 5, 6, 7],
      'lookups': [0, 1],
      'characters': {'${0x5D3}': 1, '${0x5D1}': 2, '${0x5E8}': 3, '${0x5B8}': 4, '${0x5BC}': 5},
      'markers': {'6': '\u05B5'},
      'blank': 7,
    }),
  );
  final size = ByteData(4)..setUint32(0, header.length);
  return Uint8List.fromList(
    XZEncoder().encodeBytes([
      ...ascii.encode('CDR1'),
      ...size.buffer.asUint8List(),
      ...header,
      ...table.takeBytes(),
    ]),
  );
}

void main() {
  test('rules of a font become marks of a text', () {
    final file = _rules(), marker = RuleMarker.ofFile(file);
    List<String> read(String text) => [for (final r in marker.read(text)) r.text];
    expect(RuleMarker.isRules(file), isTrue);
    expect(read('דבר, (דר) אב'), ['דָּבֵר', 'דָּר', 'אבֵ'].map(compose));
    expect(read('ab 12'), hasLength(2));
    expect(read(''), isEmpty);
    // What is printed stays, and is not written twice.
    expect(read('דָבר').single, compose('דָּבֵר'));
    for (final r in marker.read('דבר')) {
      expect((r.share, withoutMarks(r.text, 'hbo')), (0, 'דבר'));
    }
  });

  test('what is no rules file for Hebrew is refused', () {
    expect(RuleMarker.isRules(utf8.encode('GGUF and more')), isFalse);
    for (final file in [
      utf8.encode('GGUF and more'),
      _rules().sublist(0, 40),
      _rules(script: 'grek'),
      Uint8List.fromList(XZEncoder().encodeBytes(utf8.encode('something else'))),
    ]) {
      expect(() => RuleMarker.ofFile(file), throwsFormatException);
    }
  });
}
