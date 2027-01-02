import 'dart:typed_data';

import 'package:test/test.dart';

import '../../../tool/semantic_window_pool.dart';

void main() {
  test('prompt-inclusive windows preserve every word in order', () {
    int count(String text) => 2 + text.split(' ').length;
    final windows = tokenWindows('one  two\nthree four five six seven', count, budget: 5);
    expect(windows, [
      (text: 'one two three', words: 3),
      (text: 'four five six', words: 3),
      (text: 'seven', words: 1),
    ]);
    expect(windows.every((w) => count(w.text) <= 5), isTrue);
  });
  test('single-window vector is returned exactly', () {
    final v = Float32List.fromList([.6, .8]);
    expect(identical(poolWindows([(text: 'a', words: 1)], (_) => v), v), isTrue);
  });
  test('weighted directions have unit norm', () {
    final v = poolWindows([
      (text: 'a b c', words: 3),
      (text: 'd', words: 1),
    ], (t) => Float32List.fromList(t == 'd' ? [0, 1] : [1, 0]));
    expect(v[0], closeTo(3 / 3.16227766, 1e-6));
    expect(v[1], closeTo(1 / 3.16227766, 1e-6));
  });
  test('invalid windows and vectors fail closed', () {
    expect(() => tokenWindows(' ', (_) => 1), throwsArgumentError);
    expect(() => tokenWindows('oversized', (_) => 257), throwsArgumentError);
    expect(() => poolWindows([], (_) => Float32List(2)), throwsArgumentError);
    expect(() => poolWindows([(text: 'a', words: 1)], (_) => Float32List(2)), throwsArgumentError);
    expect(
      () => poolWindows([
        (text: 'a', words: 1),
        (text: 'b', words: 1),
      ], (t) => Float32List.fromList(t == 'a' ? [1] : [0, 1])),
      throwsArgumentError,
    );
    expect(
      () => poolWindows([
        (text: 'a', words: 1),
        (text: 'b', words: 1),
      ], (t) => Float32List.fromList(t == 'a' ? [1] : [-1])),
      throwsArgumentError,
    );
  });
}
