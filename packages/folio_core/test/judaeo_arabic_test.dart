import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String language, List<(String, List<String>)> passages) {
  final builder = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'test',
      references: 'plain',
    ),
  );
  for (final (ref, tokens) in passages) {
    builder.passage(ref);
    for (var i = 0; i < tokens.length; i++) {
      builder.token(tokens[i], after: i + 1 < tokens.length ? ' ' : '');
    }
  }
  return Pack.open(builder.build());
}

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
      expect(view.restore(), source);
      // Final forms ם/ן/ף/ץ/ך are preserved in source segments.
      expect(view.segments.map((s) => s.sourceSlice).join(), source);

      // Upper dot (U+05C4), geresh (U+05F3), shin/sin dots, and final forms round-trip cleanly.
      const hebrewSamples = [
        'צׄרב דׄאלך אלכׄלק פי מץׄמון אלכתאב',
        'ע׳רץ׳ ד׳אלך כ׳לק צ׳רב ט׳אהר ת׳אבת מקאלה׳',
        'שׁם שׂם מלך שלום בין כסף ארץ',
      ];
      for (final s in hebrewSamples) {
        final v = judaeoArabicToArabic(s);
        expect(v.restoreSource(), s);
        expect(v.segments.map((seg) => seg.sourceSlice).join(), s);
      }
      expect(judaeoArabicToArabic('מקאלהׄ עׄרץׄ שׁם שׂם').rendered, 'مقالة غرض شم سم');
    },
  );

  test('exposes explicit ambiguities for undotted Judaeo-Arabic letters', () {
    final undotted = judaeoArabicToArabic('גאיה דכר צרורה');
    // ג (ج/غ), final ה (ه/ة), ד (د/ذ), כ (ك/خ), צ (ص/ض), final ה (ه/ة).
    expect(undotted.ambiguities, isNotEmpty);
    expect(undotted.hasAmbiguities, isTrue);
    final gimel = undotted.ambiguities.firstWhere((a) => a.sourceText == 'ג');
    expect(gimel.alternatives, containsAll(['ج', 'غ']));
    expect(gimel.summary, 'ג → ج / غ');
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

  test('Query cross-script search matches Arabic and Judaeo-Arabic while keeping text= strict', () {
    final jrbPack = _pack('guide-jrb', 'jrb', [
      ('1.1', ['אלעקל', 'אלפעאל', 'פי', 'מקאלהׄ', 'אלחאירין']),
      ('1.2', ['צׄרב', 'דׄאלך', 'אלכׄלק', 'גרץׄ', 'שי']),
      ('1.3', ['ערץ׳', 'מקאלה']),
    ]);

    expect(Query.parse('العقل').run(jrbPack).map((h) => jrbPack.refs[h.passage]), ['1.1']);
    expect(Query.parse('مقالة').run(jrbPack).map((h) => jrbPack.refs[h.passage]), ['1.1', '1.3']);
    expect(Query.parse('ضرب').run(jrbPack).map((h) => jrbPack.refs[h.passage]), ['1.2']);
    expect(Query.parse('الخلق').run(jrbPack).map((h) => jrbPack.refs[h.passage]), ['1.2']);
    expect(Query.parse('غرض').run(jrbPack).map((h) => jrbPack.refs[h.passage]), ['1.2', '1.3']);
    expect(Query.parse('شيء').run(jrbPack).map((h) => jrbPack.refs[h.passage]), ['1.2']);

    // Exact text= remains strictly literal.
    expect(Query.parse('text=العقل').run(jrbPack), isEmpty);
    expect(Query.parse('text=אלעקל').run(jrbPack).map((h) => jrbPack.refs[h.passage]), ['1.1']);

    final arPack = _pack('guide-ar', 'ar', [
      ('1.1', ['العقل', 'الفعال', 'مقالة']),
      ('1.2', ['ضرب', 'الخلق', 'غرض']),
      ('1.3', ['צׄרב']),
    ]);
    expect(Query.parse('אלעקל').run(arPack).map((h) => arPack.refs[h.passage]), ['1.1']);
    expect(Query.parse('צׄרב').run(arPack).map((h) => arPack.refs[h.passage]), ['1.2', '1.3']);
    expect(Query.parse('צרב').run(arPack).map((h) => arPack.refs[h.passage]), ['1.2', '1.3']);
    expect(Query.parse('אלכׄלק').run(arPack).map((h) => arPack.refs[h.passage]), ['1.2']);
    expect(Query.parse('text=אלעקל').run(arPack), isEmpty);

    final bounded = judaeoArabicSearchForms('גדתכצתגדתכצת', targetLanguage: 'ar', maxVariants: 8);
    expect(bounded.length, lessThanOrEqualTo(9));
  });
}
