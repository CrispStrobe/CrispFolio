import 'package:test/test.dart';

import '../tool/benchmark_metre.dart' as bench;

void main() {
  test('missing Greek predictions have no accuracy and never use Latin', () {
    expect(bench.scoreGreek({})['accuracy_on_submitted'], isNull);
    final partial = bench.scoreGreek({'Il.1.1': 'DDSDD'});
    expect(partial['coverage'], 0.5);
    expect(partial['accuracy_on_submitted'], 1);
    expect(bench.scoreGreek({'Il.1.2': 'DDDDD'})['accuracy_on_submitted'], 0);
    expect(() => bench.scoreGreek({'Il.1.2': 'X'}), throwsFormatException);
    expect(() => bench.scoreGreek({'unknown': 'DDDDD'}), throwsFormatException);
  });

  test('Latin benchmark includes verse, elision and negative controls', () {
    final report = bench.scoreLatin();
    expect(report['lines'], hasLength(5));
    expect(report['exact_scheme_accuracy'], greaterThanOrEqualTo(0.4));
    expect(report['exact_elision_accuracy'], 1);
    expect(report['prose_false_positive_rate'], lessThan(1));
  });
}
