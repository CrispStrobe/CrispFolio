import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import '../tool/benchmark_metre.dart' show scheme;
import '../tool/evaluate_ranking.dart';

void main() {
  test('training counts use only validated five-foot patterns', () {
    expect(frequencies(['{"scheme":"DSDDD"}', '{"scheme":"DSDDD"}']), {'DSDDD': 2});
    expect(() => frequencies([]), throwsFormatException);
    expect(() => frequencies(['{"scheme":"DSXDD"}']), throwsFormatException);
  });

  // Hypotactic, Posthomerica 1.36 and Punica 1.73. See docs/HEXAMETER.md.
  test('frequency can resolve an exact tie in either direction', () {
    for (final mixed in [false, true]) {
      const greek = 'ἀλλ ἄρα πασάων μέγ ὑπείρεχε Πενθεσίλεια';
      const latin = 'a Belo numerabat avos namque orba marito';
      expect(scheme(scanGreekHexameter(greek, mixedText: mixed)), 'SDDDD');
      expect(
        scheme(scanGreekHexameter(greek, mixedText: mixed, schemePrior: {'DSDDD': 1})),
        'DSDDD',
      );
      expect(scheme(scanLatinHexameter(latin, mixedText: mixed)), 'SDDSD');
      expect(
        scheme(scanLatinHexameter(latin, mixedText: mixed, schemePrior: {'DDSSD': 1})),
        'DDSSD',
      );
      expect(
        scheme(scanLatinHexameter(latin, mixedText: mixed, schemePrior: {'DDSSD': 1, 'SDDSD': 1})),
        'SDDSD',
      );
    }
  });

  test('even an extreme frequency cannot force an impossible pattern', () {
    const prior = {'DDDDD': 1000000};
    expect(
      scheme(scanLatinHexameter(List.filled(12, 'mā').join(' '), schemePrior: prior)),
      'SSSSS',
    );
    expect(scanGreekHexameter('μῆνιν', schemePrior: prior).resolved, isFalse);
  });
}
