import 'package:crispfolio/data/read_aloud.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('read from current verse through its chapter only', () {
    const refs = ['MAT.1.1', 'MAT.1.2', 'MAT.1.3', 'MAT.10.1', 'MAT.10.2'];
    expect(readingLimit(refs.length, (i) => refs[i], 1), 3);
    expect(readingLimit(refs.length, (i) => refs[i], 4), 5);
  });
  test('bound a long unstructured text without loading every passage', () {
    expect(readingLimit(100000, (i) => '$i', 24), 74);
  });
}
