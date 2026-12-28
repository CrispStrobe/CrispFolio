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
      references: 'numbers',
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
  test('judaeoArabicToArabic preserves source code points, final forms, marks and mixed text', () {
    const samples = [
      // Classical Blau dotted Judaeo-Arabic (final forms ך ם ן ף ץ + upper dots U+05C4)
      'אלעקל אלפעאל ודלאלהׄ אלחאירין',
      'צׄרב דׄאלך אלכׄלק פי מץׄמון אלכתאב',
      'תׄאבת טׄאהר גׄמלהׄ עׄרץׄ',
      // Geresh convention (U+05F3)
      'ג׳מלה׳ ד׳אלך כ׳לק צ׳רב ט׳אהר ת׳אבת ע׳רץ׳',
      // Pointed Judaeo-Arabic with Hebrew niqqud, dagesh, shin/sin dots, cantillation
      'בְּרֵאשִׁית אֲשֶׁר שָׂם צָׄרַבּ אֶת־הָעוֹלָם׃',
      // Mixed script: Judaeo-Arabic + Arabic + Latin + numerals + punctuation + supplementary plane
      'קאל (Guide I.1) 1190: «אלעקל» = العقل! 📜',
      // Bare final forms and standalone punctuation
      'מלך שלום בין כסף ארץ — 123.',
    ];

    for (final sample in samples) {
      final view = judaeoArabicToArabic(sample);
      expect(view.source, sample);
      expect(view.restore(), sample, reason: 'exact round-trip failed for: $sample');
      expect(view.segments.map((s) => s.sourceText).join(), sample);
      expect(view.segments.map((s) => s.renderedText).join(), view.rendered);
      // Verify contiguous source and rendered offsets.
      var src = 0, ren = 0;
      for (final seg in view.segments) {
        expect(seg.sourceStart, src);
        expect(seg.sourceEnd, src + seg.sourceText.length);
        expect(seg.renderedStart, ren);
        expect(seg.renderedEnd, ren + seg.renderedText.length);
        src = seg.sourceEnd;
        ren = seg.renderedEnd;
      }
      expect(src, sample.length);
      expect(ren, view.rendered.length);
    }

    // Check concrete classical conversions.
    expect(judaeoArabicToArabic('אלעקל').rendered, 'العقل');
    expect(judaeoArabicToArabic('צׄרב').rendered, 'ضرب');
    expect(judaeoArabicToArabic('דׄאלך').rendered, 'ذالك');
    expect(judaeoArabicToArabic('כׄלק').rendered, 'خلق');
    expect(judaeoArabicToArabic('טׄאהר').rendered, 'ظاهر');
    expect(judaeoArabicToArabic('תׄאבת').rendered, 'ثابت');
    expect(judaeoArabicToArabic('מקאלהׄ').rendered, 'مقالة');
    expect(judaeoArabicToArabic('עׄרץׄ').rendered, 'غرض');
    expect(judaeoArabicToArabic('שׁם שׂם').rendered, 'شم سم');

    // Final forms are tagged and preserved in restore().
    final finals = judaeoArabicToArabic('מלך שלום בין כסף ארץ');
    expect(
      finals.segments
          .where((s) => s.kind == JudaeoArabicSegmentKind.finalForm)
          .map((s) => s.sourceText),
      ['ך', 'ם', 'ן', 'ף', 'ץ'],
    );
    expect(finals.restore(), 'מלך שלום בין כסף ארץ');
  });

  test('judaeoArabicToArabic exposes ambiguous undotted letters and clears them when dotted', () {
    final undotted = judaeoArabicToArabic('ג ד ט כ צ ת ה י ש');
    expect(undotted.ambiguities.map((a) => a.summary).toList(), [
      'ג → ج / غ',
      'ד → د / ذ',
      'ט → ط / ظ',
      'כ → ك / خ',
      'צ → ص / ض',
      'ת → ت / ث',
      'ה → ه / ة',
      'י → ي / ى',
      'ש → ش / س',
    ]);

    // Medial ה and י are not flagged as ة / ى ambiguous.
    final medial = judaeoArabicToArabic('הון בין');
    expect(medial.hasAmbiguities, isFalse);

    // Disambiguated dotted forms report zero ambiguities.
    final dotted = judaeoArabicToArabic('גׄ דׄ טׄ כׄ צׄ תׄ הׄ עׄ שׁ שׂ');
    expect(dotted.rendered, 'ج ذ ظ خ ض ث ة غ ش س');
    expect(dotted.hasAmbiguities, isFalse);

    // Offset mapping round-trips cleanly across dotted multi-code-unit segments.
    final mixed = judaeoArabicToArabic('צׄרב');
    expect(mixed.sourceOffsetAt(0), 0); // ض -> צׄ (offset 0..2)
    expect(mixed.sourceOffsetAt(1), 2); // ر -> ר (offset 2..3)
    expect(mixed.renderedOffsetAt(2), 1); // ר -> ر
  });

  test('arabicToJudaeoArabic emits proper final forms, dot conventions, and exact round-trips', () {
    const sample = 'كَتَبَ مُوسَى فِي مَقَالَةٍ عَنْ الضَّرْبِ وَالخَلْقِ وَالغَرَضِ (I.1)';
    for (final style in JudaeoArabicDotStyle.values) {
      final view = arabicToJudaeoArabic(sample, dots: style);
      expect(view.restore(), sample, reason: 'round-trip failed for $style');
    }

    final blau = arabicToJudaeoArabic('ضرب الخلق مقالة كلام بين كشف فرض');
    expect(blau.rendered, 'צׄרב אלכׄלק מקאלהׄ כלאם בין כשף פרץׄ');

    final geresh = arabicToJudaeoArabic('غرض جملة ذلك', dots: JudaeoArabicDotStyle.geresh);
    expect(geresh.rendered, 'ע׳רץ׳ ג׳מלה׳ ד׳לך');
    expect(geresh.hasAmbiguities, isFalse);

    final plain = arabicToJudaeoArabic('ضرب خلق', dots: JudaeoArabicDotStyle.plain);
    expect(plain.rendered, 'צרב כלק');
    expect(plain.hasAmbiguities, isTrue);
  });

  test('Judaeo-Arabic search aids match across scripts while keeping exact text= strict', () {
    final jrbPack = _pack('guide-jrb', 'jrb', [
      ('1.1', ['אלעקל', 'אלפעאל', 'פי', 'מקאלהׄ', 'אלחאירין']),
      ('1.2', ['צׄרב', 'דׄאלך', 'אלכׄלק', 'גרץׄ', 'שי']),
      ('1.3', ['ערץ׳', 'מקאלה']),
    ]);

    // Arabic queries find Hebrew-script Judaeo-Arabic passages seamlessly.
    expect(Query.parse('العقل').run(jrbPack).map((h) => jrbPack.refs[h.passage]), ['1.1']);
    expect(Query.parse('مقالة').run(jrbPack).map((h) => jrbPack.refs[h.passage]), ['1.1', '1.3']);
    expect(Query.parse('ضرب').run(jrbPack).map((h) => jrbPack.refs[h.passage]), ['1.2']);
    expect(Query.parse('الخلق').run(jrbPack).map((h) => jrbPack.refs[h.passage]), ['1.2']);
    expect(Query.parse('غرض').run(jrbPack).map((h) => jrbPack.refs[h.passage]), ['1.2', '1.3']);
    expect(Query.parse('شيء').run(jrbPack).map((h) => jrbPack.refs[h.passage]), ['1.2']);

    // Exact text= stays strictly literal (no silent cross-script conversion).
    expect(Query.parse('text=العقل').run(jrbPack), isEmpty);
    expect(Query.parse('text=אלעקל').run(jrbPack).map((h) => jrbPack.refs[h.passage]), ['1.1']);

    // Reverse direction: Judaeo-Arabic Hebrew queries find Arabic-script passages.
    final arPack = _pack('guide-ar', 'ar', [
      ('1.1', ['العقل', 'الفعال', 'مقالة']),
      ('1.2', ['ضرب', 'الخلق', 'غرض']),
      ('1.3', ['צׄרב']), // embedded Hebrew quotation
    ]);
    expect(Query.parse('אלעקל').run(arPack).map((h) => arPack.refs[h.passage]), ['1.1']);
    expect(Query.parse('צׄרב').run(arPack).map((h) => arPack.refs[h.passage]), ['1.2', '1.3']);
    expect(Query.parse('צרב').run(arPack).map((h) => arPack.refs[h.passage]), ['1.2', '1.3']);
    expect(Query.parse('אלכׄלק').run(arPack).map((h) => arPack.refs[h.passage]), ['1.2']);
    expect(Query.parse('text=אלעקל').run(arPack), isEmpty);

    // Search expansion respects maxVariants bound.
    final bounded = judaeoArabicSearchForms('גדתכצתגדתכצת', targetLanguage: 'ar', maxVariants: 8);
    expect(bounded.length, lessThanOrEqualTo(9)); // baseFold + at most 8 expansions
  });
}
