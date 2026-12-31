import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('check reversed adjacent lines only with substantial horizontal overlap', () {
    const first = [10, 90, 110, 110];
    expect(ocrOrderWarning(first, [20, 10, 110, 40]), isTrue);
    expect(ocrOrderWarning(first, [20, 120, 110, 130]), isFalse);
    expect(ocrOrderWarning(first, [115, 10, 215, 40]), isFalse);
    expect(ocrOrderWarning(first, [11, 12, 14, 17]), isFalse);
    expect(ocrOrderWarning(first, []), isFalse);
    expect(ocrOrderWarning(first, [double.nan, 10, 55, 20]), isFalse);
  });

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
    expect(ocrPunctuationDraft('a�z', 'a�z.'), isNull);
    expect(ocrPunctuationDraft('Joh 1:12', 'Joh 11:2'), isNull);
    expect(ocrPunctuationDraft('١،٥', '١٥'), isNull);
    expect(ocrPunctuationDraft('١،٥', '١،٥؟'), '١،٥؟');
    expect(ocrPunctuationDraft('عَلَم', 'ع،َلَم'), isNull);
    expect(ocrPunctuationDraft('ὁ λόγος', 'ὁ λόγος.'), 'ὁ λόγος.');
    expect(ocrPunctuationDraft('𐀀ſ', '𐀀s.'), '𐀀ſ.');
  });
}
