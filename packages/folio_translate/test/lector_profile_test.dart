import 'package:folio_translate/folio_translate.dart';
import 'package:test/test.dart';

void main() {
  test('gate guidance follows CrispEmbed value parsing and quantized model names', () {
    expect(
      missingOcrGates(HtrRecognizerKind.auto, {
        'CRISPEMBED_QWEN35_OCR': 'yes',
        'CRISPEMBED_MINICPM_OCR': 'Off',
      }, model: 'ocr-abc-minicpm-ocr-1.0-q8_0.gguf'),
      ['CRISPEMBED_MINICPM_OCR', 'CRISPEMBED_QWEN35_QUANT'],
    );
    expect(missingOcrGates(HtrRecognizerKind.auto, const {}, model: 'lector-4b-v2-f16'), [
      'CRISPEMBED_QWEN35_OCR',
      'CRISPEMBED_LECTOR_OCR',
    ]);
    expect(
      missingOcrGates(HtrRecognizerKind.qwen2vl, const {}, model: 'qari-ocr-2b-q4_k.gguf'),
      isEmpty,
    );
  });

  test('Lector page routes require matching native identity and default prompt', () {
    for (final kind in HtrRecognizerKind.values) {
      expect(acceptsLectorProfile(kind, 2, ''), kind == HtrRecognizerKind.lector2b);
      expect(acceptsLectorProfile(kind, 4, ''), kind == HtrRecognizerKind.lighton4b);
      expect(
        acceptsLectorProfile(kind, 0, 'custom'),
        kind != HtrRecognizerKind.lector2b && kind != HtrRecognizerKind.lighton4b,
      );
      expect(acceptsLectorProfile(kind, 3, ''), isFalse);
      for (final size in [2, 4]) {
        expect(acceptsLectorProfile(kind, size, 'custom'), isFalse);
      }
    }
  });
}
