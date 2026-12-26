import 'package:test/test.dart';

import '../tool/evaluate_plato.dart';

void main() {
  test('Greek prose controls preserve accents and break at speakers and sections', () {
    final parts = turns('[{"text":"ΣΩ. τίς ἐστιν; ΚΡ. Ἐγώ."},{"text":"ἄνθρωπος ἦν."}]');
    expect(parts, [
      ['τίς', 'ἐστιν'],
      ['Ἐγώ'],
      ['ἄνθρωπος', 'ἦν'],
    ]);
  });
}
