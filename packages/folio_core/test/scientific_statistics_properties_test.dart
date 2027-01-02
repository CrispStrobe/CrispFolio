import 'dart:math' as math;

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _fixture(String id, int matches, int length) {
  final builder = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'en',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Generated test',
      source: 'none',
    ),
  )..passage('1');
  for (var i = 0; i < length; i++) {
    builder.token(i < matches ? 'term' : 'other');
  }
  return Pack.open(builder.build());
}

// Independent entropy identity for the likelihood ratio, not the
// implementation's expected-cell formula. It also handles zero margins.
double _expected(int a, int n, int b, int m) {
  double f(int x) => x == 0 ? 0.0 : x * math.log(x);
  final cells = f(a) + f(n - a) + f(b) + f(m - b);
  final margins = f(n) + f(m) + f(a + b) + f(n + m - a - b);
  final magnitude = math.max(0.0, 2.0 * (cells + f(n + m) - margins));
  return a * m >= b * n ? magnitude : -magnitude;
}

void main() {
  test('seeded keyness differential and metamorphic properties (512 tables)', () {
    final random = math.Random(20270102);
    for (var i = 0; i < 512; i++) {
      final n = 1 + random.nextInt(40);
      final m = 1 + random.nextInt(40);
      final a = random.nextInt(n + 1);
      final b = random.nextInt(m + 1);
      final target = Subcorpus.ofPacks('target', [_fixture('test.target', a, n)]);
      final reference = Subcorpus.ofPacks('reference', [_fixture('test.reference', b, m)]);
      KeynessResult keyness(Subcorpus x, Subcorpus y, {List<String> exclude = const []}) =>
          corpusKeyness(x, y, unit: FeatureUnit.word, minTotalCount: 1, excludeTerms: exclude);

      final forward = keyness(target, reference);
      final reverse = keyness(reference, target);
      final filtered = keyness(target, reference, exclude: ['other']);
      final context = 'seed 20270102 case $i: [$a,$n;$b,$m]';
      expect(forward.targetTokens, n, reason: context);
      expect(forward.referenceTokens, m, reason: context);
      expect(filtered.targetTokens, n, reason: context);
      expect(filtered.referenceTokens, m, reason: context);
      expect(filtered.items.any((r) => r.term == 'other'), isFalse, reason: context);
      for (final (term, x, y) in [('term', a, b), ('other', n - a, m - b)]) {
        if (x + y == 0) continue;
        final row = forward.items.singleWhere((r) => r.term == term);
        final swapped = reverse.items.singleWhere((r) => r.term == term);
        expect(row.targetCount, x, reason: context);
        expect(row.referenceCount, y, reason: context);
        expect(row.logLikelihood, closeTo(_expected(x, n, y, m), 1e-8), reason: context);
        expect(swapped.logLikelihood, closeTo(-row.logLikelihood, 1e-8), reason: context);
        expect(swapped.logRatio, closeTo(-row.logRatio, 1e-10), reason: context);
        if (term == 'term') {
          expect(filtered.items.single.logLikelihood, row.logLikelihood, reason: context);
        }
      }
    }
  });
}
