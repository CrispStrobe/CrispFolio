import 'package:crispfolio/data/read_aloud.dart' show readingLimit;
import 'package:crispfolio/data/read_aloud_io.dart' show readingSegments;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('native speech keeps Unicode and strips controls before dispatch', () {
    final text = 'a' * 399 + '𐀀';
    final lines = readingSegments('Isaac.\nJacobus?\x00$text').toList();
    expect(lines.take(2), ['Isaac.', 'Jacobus?']);
    expect(lines.skip(2).join(), text);
    expect(lines.every((line) => line.length <= 400), isTrue);
  });
  test('Greek playback keeps verse breaks and long phrases intact', () {
    final words = List.filled(80, 'χαῖρε').join(' ');
    final lines = readingSegments('Ἐν ἀρχῇ\r\nὁ λόγος.\n…\n$words', greek: true).toList();
    expect(lines, ['Ἐν ἀρχῇ', 'ὁ λόγος.', words]);
    final long = readingSegments('$words $words', greek: true).toList();
    expect(long.join(' '), '$words $words');
    expect(long.every((s) => s.length <= 510), isTrue);
  });
  test('read from current verse through its chapter only', () {
    const refs = ['MAT.1.1', 'MAT.1.2', 'MAT.1.3', 'MAT.10.1', 'MAT.10.2'];
    expect(readingLimit(refs.length, (i) => refs[i], 1), 3);
    expect(readingLimit(refs.length, (i) => refs[i], 4), 5);
  });
  test('bound a long unstructured text without loading every passage', () {
    expect(readingLimit(100000, (i) => '$i', 24), 74);
  });
}
