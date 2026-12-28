import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test(
    'judaeoArabicToArabic preserves exact source code points, final forms, marks and mixed text',
    () {
      const source = 'אלעקל אלפעאל (Maimonides, 1190) פי ג̇איה̈ אלכמאל: קאל צ̇רורה̈.';
      final view = judaeoArabicToArabic(source);

      expect(view.rendered, contains('العقل الفعال'));
      expect(view.rendered, contains('(Maimonides, 1190)'));
      expect(view.rendered, contains('غاية'));
      expect(view.rendered, contains('ضرورة'));
      // Exact code-point round-trip restoration.
      expect(view.restoreSource(), source);
      // Final forms ם/ן/ף/ץ/ך are preserved in source segments.
      expect(view.segments.map((s) => s.sourceSlice).join(), source);
    },
  );

  test('exposes explicit ambiguities for undotted Judaeo-Arabic letters', () {
    final undotted = judaeoArabicToArabic('גאיה דכר צרורה');
    // ג (ج/غ), final ה (ه/ة), ד (د/ذ), כ (ك/خ), צ (ص/ض), final ה (ه/ة).
    expect(undotted.ambiguities, isNotEmpty);
    final gimel = undotted.ambiguities.firstWhere((a) => a.sourceText == 'ג');
    expect(gimel.alternatives, containsAll(['ج', 'غ']));
    final tsadi = undotted.ambiguities.firstWhere((a) => a.sourceText == 'צ');
    expect(tsadi.alternatives, containsAll(['ص', 'ض']));
    expect(undotted.restoreSource(), 'גאיה דכר צרורה');
  });

  test('arabicToJudaeoArabic emits proper final forms, dotted diacritics and exact round-trip', () {
    const arabic = 'العقل الفعّال غاية ضرورة سلام';
    final dotted = arabicToJudaeoArabic(arabic);
    expect(dotted.rendered, startsWith('אלעקל'));
    expect(dotted.rendered, endsWith('סלאם')); // word-final mem -> ם
    expect(dotted.rendered, contains('ג\u0307')); // غ -> ג̇
    expect(dotted.rendered, contains('צ\u0307')); // ض -> צ̇
    expect(dotted.rendered, contains('ה\u0308')); // ة -> ה̈
    expect(dotted.restoreSource(), arabic);
    expect(dotted.ambiguities, isEmpty);

    // Undotted mode flags conflated letters explicitly.
    final undotted = arabicToJudaeoArabic(arabic, dotted: false);
    expect(undotted.ambiguities.map((a) => a.sourceText), containsAll(['غ', 'ض', 'ة']));
    expect(undotted.restoreSource(), arabic);
  });

  test('judaeoArabicSearchKeys matches queries across Arabic and Hebrew scripts', () {
    final arKeys = judaeoArabicSearchKeys('العقل الفعّال');
    final jaKeys = judaeoArabicSearchKeys('אלעקל אלפעאל');
    expect(arKeys.any(jaKeys.contains), isTrue);

    final dottedJa = judaeoArabicSearchKeys('ג̇איה̈');
    final undottedJa = judaeoArabicSearchKeys('גאיה');
    final arWord = judaeoArabicSearchKeys('غاية');
    expect(dottedJa.any(arWord.contains), isTrue);
    expect(undottedJa.any(arWord.contains), isTrue);
  });
}
