import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

/// Rules for the glyphs 1 to 3 (dalet, bet, resh), 4 to 6 (qamats, dagesh, tsere), and 8 and 9
/// (shin and its right dot): dalet gets the first two marks, bet the last, shin its dot, and resh a
/// tsere if dagesh and qamats follow it in this order.
Uint8List _rules({String script = 'hebr', bool withOption = false}) {
  final table = BytesBuilder();
  void u16(List<int> values) {
    for (final v in values) {
      table.add([v >> 8, v & 255]);
    }
  }

  // Each with its type and its only subtable.
  const lookups = [
    // One glyph becomes several: dalet with dagesh and qamats.
    (2, [1, 16, 1, 8, 3, 1, 5, 4, 1, 1, 1]),
    // Bet with tsere, shin with its dot.
    (2, [1, 22, 2, 10, 16, 2, 2, 6, 2, 8, 9, 1, 2, 2, 8]),
    // Resh before dagesh and qamats: the next lookup.
    (6, [3, 0, 1, 20, 2, 26, 32, 1, 0, 3, 1, 1, 3, 1, 1, 5, 1, 1, 4]),
    // Resh with tsere.
    (2, [1, 14, 1, 8, 2, 3, 6, 1, 1, 3]),
  ];
  u16([1, 0, 0, 0, 10]); // The lookups begin at 10.
  u16([lookups.length]);
  var at = 2 + 2 * lookups.length;
  for (final (_, subtable) in lookups) {
    u16([at]);
    at += 8 + 2 * subtable.length;
  }
  for (final (type, subtable) in lookups) {
    u16([type, 0, 1, 8, ...subtable]);
  }
  final header = utf8.encode(
    jsonEncode({
      'script': script,
      'glyphs': 10,
      'marks': [4, 5, 6, 7, 9],
      'lookups': [0, 1, 2],
      if (withOption)
        'options': {
          'mishnah': [3],
        },
      'characters': {
        '${0x5D3}': 1,
        '${0x5D1}': 2,
        '${0x5E8}': 3,
        '${0x5B8}': 4,
        '${0x5BC}': 5,
        '${0x5E9}': 8,
        '${0x5C1}': 9,
      },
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
  test('the Kaufmann option uses the same file and cannot leak into default readings', () {
    final defaultRules = markModels.singleWhere((m) => m.id == mishnahRules.id);
    expect(defaultRules.mishnah, isFalse);
    expect(mishnahRules.mishnah, isTrue);
    expect(mishnahRules.address, defaultRules.address);
    expect(mishnahRules.sha256, defaultRules.sha256);
    final marker = RuleMarker.ofFile(_rules(withOption: true));
    expect(marker.read('רב').single.text, compose('רבֵ'));
    expect(marker.read('רב', mishnah: true).single.text, compose('רֵבֵ'));
    expect(marker.read('רב').single.text, compose('רבֵ'));
    expect(() => RuleMarker.ofFile(_rules()).read('רב', mishnah: true), throwsFormatException);
  });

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

  test('marks that are printed are read as a font reads them, and stay', () {
    final marker = RuleMarker.ofFile(_rules());
    String read(String text) => marker.read(text).single.text;
    const resh = '\u05E8', dagesh = '\u05BC', qamats = '\u05B8', tsere = '\u05B5';
    // Unicode sorts the vowel before the dagesh, the rules want it behind.
    expect(read('$resh$qamats$dagesh'), compose('$resh$qamats$dagesh$tsere'));
    expect(read('$resh$dagesh$qamats'), compose('$resh$qamats$dagesh$tsere'));
    expect(read('$resh$qamats'), '$resh$qamats');
    // A shin has one dot.
    expect(read('\u05E9'), compose('\u05E9\u05C1'));
    expect(read('\u05E9\u05C2'), '\u05E9\u05C2');
    // Behind a joiner the rules go on, though the words are read one by one.
    expect([for (final r in marker.read('ד\u200Dב')) r.text], ['דָּ', 'בֵ'].map(compose));
    expect(
      [for (final r in marker.read('$resh\u200D$qamats$dagesh ב')) r.text].last,
      compose('בֵ'),
    );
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
