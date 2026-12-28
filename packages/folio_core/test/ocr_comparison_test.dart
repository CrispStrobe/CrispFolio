import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('align reflowed OCR without normalizing the source', () {
    final lines = ['Die Geſchich-', 'te der Welt', '', 'und ihre Kritik.'];
    expect(projectOcrPage(lines, 'Die Geschichte der Welt,\nund ihre Kritik.'), [
      'Die Geschich',
      'te der Welt,',
      '',
      'und ihre Kritik.',
    ]);
    expect(lines.first, 'Die Geſchich-');
    expect(projectOcrPage(['𐀀αβ', 'مرحبا'], '𐀀αβ مرحبا'), ['𐀀αβ', 'مرحبا']);
  });

  test('reject unrelated, empty and oversized comparisons', () {
    expect(projectOcrPage(['word'], 'evil'), isNull);
    expect(projectOcrPage([''], 'text'), isNull);
    expect(projectOcrPage(['test'], ''), isNull);
    expect(projectOcrPage(['x' * 30000], 'x' * 30000), isNull);
  });

  test('draft changes only punctuation and preserves long s', () {
    expect(ocrPunctuationDraft('ſein Werk.', 'sein Werk?'), 'ſein Werk?');
    expect(ocrPunctuationDraft('ſein Werk.', 'sein Werk.'), isNull);
    expect(ocrPunctuationDraft('ſein Werk.', 'seine Werke!'), isNull);
    expect(ocrPunctuationDraft('Druck-', 'Druck'), isNull);
    expect(ocrPunctuationDraft('𐀀،', '𐀀؟'), '𐀀؟');
    expect(ocrPunctuationDraft('', '...'), isNull);
  });
}
