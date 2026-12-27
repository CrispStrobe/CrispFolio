import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test('raw OCR, licence and denominator are separate decisions', () {
    const raw = 'historical-arabic-judaica.ia-bulac-res-mon-4-160';
    const plain = 'hq-arabic.al-saduq.al-tawhid.thaqalayn.ar-text';
    expect(rawArabicOcr(raw), isTrue);
    expect(const ArabicCoverageFilter(excludeOcr: true).matches('ar', raw), isFalse);
    expect(const ArabicCoverageFilter(tierA: true).matches('ar', plain), isTrue);
    expect(const ArabicCoverageFilter(tierA: true).matches('ar', 'hadith.bukhari.sahih'), isFalse);
    for (final metric in ArabicMetric.values) {
      expect(metric.percent(plain), 0);
      expect(metric.percent('unknown'), isNull);
    }
  });

  test('measured zero is distinct from unmeasured and other languages', () {
    const plain = 'hadith.bukhari.sahih';
    const zero = ArabicCoverageFilter(max: 0);
    const unknown = ArabicCoverageFilter(unknown: true);
    expect(arabicMarkedPercent(plain), 0);
    expect(zero.matches('ar', plain), isTrue);
    expect(zero.matches('ar', 'missing'), isFalse);
    expect(unknown.matches('ar', plain), isFalse);
    expect(unknown.matches('ar', 'missing'), isTrue);
    expect(unknown.matches('la', 'missing'), isFalse);
  });

  test('range uses unrounded word fractions', () {
    const id = 'arabic-vocalized.bukhari.sahih.hadith-api.ar-vocalized';
    expect(arabicMarkedPercent(id), closeTo(89.158, 0.001));
    expect(const ArabicCoverageFilter(min: 89, max: 90).matches('ar', id), isTrue);
    expect(const ArabicCoverageFilter(max: 89).matches('ar', id), isFalse);
  });
}
