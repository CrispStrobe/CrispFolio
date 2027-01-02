import 'dart:typed_data';

import 'package:test/test.dart';

import '../../../tool/semantic_window_similarity.dart';

EmbeddedWindow w(List<double> v, [int words = 1]) =>
    (vector: Float32List.fromList(v), words: words);

void main() {
  test('single-window score equals original dot product', () {
    expect(
      windowSimilarity(
        [
          w([1, 0]),
        ],
        [
          w([.6, .8]),
        ],
      ),
      closeTo(.6, 1e-6),
    );
  });
  test('symmetric best matches preserve reorderings and penalize omissions', () {
    final a = [
      w([1, 0], 3),
      w([0, 1]),
    ];
    final b = [
      w([0, 1]),
      w([1, 0]),
    ];
    expect(windowSimilarity(a, b), 1);
    expect(windowSimilarity(a, [b.last]), .875);
    expect(windowSimilarity([b.last], a), .875);
    expect(
      windowSimilarity(a, [
        w([-1, 0]),
      ]),
      closeTo(-.375, 1e-6),
    );
  });
  test('invalid input fails closed', () {
    expect(
      () => windowSimilarity([], [
        w([1]),
      ]),
      throwsArgumentError,
    );
    expect(
      () => windowSimilarity(
        [
          w([1]),
        ],
        [
          w([1, 2]),
        ],
      ),
      throwsArgumentError,
    );
    expect(
      () => windowSimilarity(
        [
          w([0]),
        ],
        [
          w([1]),
        ],
      ),
      throwsArgumentError,
    );
    expect(
      () => windowSimilarity(
        [
          w([1], 0),
        ],
        [
          w([1]),
        ],
      ),
      throwsArgumentError,
    );
  });
}
