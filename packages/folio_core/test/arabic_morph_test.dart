import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('reading identity allows canonical mark order but never drops evidence', () {
    expect(sameArabicReading('حَقِّ', 'حَقِّ'), isTrue);
    expect(sameArabicReading('حَقِ', 'حَقِّ'), isFalse);
    expect(sameArabicReading('حَقُّ', 'حَقِّ'), isFalse);
    expect(sameArabicReading(null, null), isFalse);
    expect(sameArabicReading('', ''), isFalse);
    expect(sameArabicReading(2, '٢'), isFalse);
    expect(sameArabicLetters('سا\u0654ل', 'سَالَ'), isFalse);
    expect(sameArabicLetters('سا\u0654ل', 'سَأَلَ'), isTrue);
    expect(compatibleArabicReading('سا\u0654ِل', 'سَأَلَ'), isFalse);
    expect(compatibleArabicReading('سا\u0654َل', 'سَأَلَ'), isTrue);
  });

  test('printed vowels constrain evidence independently of mark order', () {
    expect(compatibleArabicReading('عُلِم', 'عَلِمَ'), isFalse);
    expect(compatibleArabicReading('عُلِم', 'عُلِمَ'), isTrue);
    expect(compatibleArabicReading('حَقِّ', 'حَقِّ'), isTrue);
    expect(compatibleArabicReading('حَقّ', 'حَقَ'), isFalse);
    expect(compatibleArabicReading('إن', 'أَنَّ'), isFalse);
    expect(
      arabicCandidateEvidence('مِن', [
        {'diac': 'مَنْ', 'lex': 'مَنْ'},
        {'diac': 'مِنْ', 'lex': 'مِنْ'},
      ]).lemma,
      'من',
    );
    expect(
      arabicCandidateEvidence('عُلِم', [
        {'diac': 'عَلِمَ', 'lex': 'عَلِمَ', 'root': 'ع.ل.م'},
      ]),
      (lemma: null, root: null),
    );
  });

  test('attached pronouns distinguish particles from prepositions', () {
    ArabicPronounAnalysis? split(String form, String lex, String pos) =>
        arabicPronounAnalysis({'diac': form, 'lex': lex, 'pos': pos});
    final first = split('أَنِّي', 'أَنَّ', 'conj_sub')!;
    expect(first.person, '1st person');
    expect(first.gender, isNull);
    expect(first.host + first.suffix, 'أَنِّي');
    expect(first.pronounCase, 'accusative');
    final plural = split('وَأَنَّنَا', 'أَنَّ', 'conj_sub')!;
    expect(plural.prefix, 'وَ');
    expect(plural.host, 'أَنَّ');
    expect(plural.number, 'plural');
    expect(split('إِنَّهَا', 'إِنَّ', 'verb_pseudo')?.gender, 'feminine');
    expect(split('لَٰكِنَّهُمَا', 'لَٰكِنَّ', 'verb_pseudo')?.number, 'dual');
    final partitive = split('وَمِنْهُم', 'مِنْ', 'prep')!;
    expect(partitive.prefix, 'وَ');
    expect(partitive.host, 'مِنْ');
    expect(partitive.suffix, 'هُم');
    expect(partitive.pronounCase, 'genitive');
    expect(split('مِنْهَا', 'مِنْ', 'prep')?.pronounCase, 'genitive');
    expect(split('أَنَّهُ', 'أَنْ', 'conj_sub'), isNull);
    expect(split('أَنَّهُ', 'أَنَّ', 'verb'), isNull);
    expect(split('أَنَّهِ', 'أَنَّ', 'conj_sub'), isNull);
    expect(split('أنه', 'أَنَّ', 'conj_sub'), isNull);
    expect(split('أَنَّكَ', 'أَنَّ', 'conj_sub'), isNull);
  });

  test('prepositional suffixes require vocalization, host lemma and class', () {
    ArabicPrepPronoun? split(String form, String lex, [String pos = 'prep']) =>
        arabicPrepPronoun({'diac': form, 'lex': lex, 'pos': pos});
    expect(split('مِنْهَا', 'مِنْ'), (
      host: 'مِنْ',
      suffix: 'هَا',
      number: 'singular',
      gender: 'feminine',
    ));
    expect(split('عَلَيْهِ', 'عَلَى')?.gender, 'masculine');
    expect(split('فِيهِمَا', 'فِي')?.number, 'dual');
    expect(split('فِيهِمَا', 'فِي')?.gender, isNull);
    expect(split('لَهُم', 'لِ')?.number, 'plural');
    expect(split('بِهِنَّ', 'بِ')?.gender, 'feminine');
    expect(split('عَلَيْهُ', 'عَلَى'), isNull);
    expect(split('منها', 'مِنْ'), isNull);
    expect(split('مِنْهَا', 'مِنْ', 'noun'), isNull);
    expect(split('مِنْهَا', 'عَنْ'), isNull);
    expect(split('فِيَّ', 'فِي'), isNull);
  });

  test('Arabic dictionary fallbacks require independent agreement by source spelling', () {
    final candidates = [
      {'diac': 'أَلِحمدٍ', 'root': 'NTWS', 'lex': 'حمد'},
      {'diac': 'الحَمْدُ', 'root': 'ح.م.د', 'lex': 'حَمْد'},
      {'diac': 'الحَمْدِ', 'root': 'حمد', 'lex': 'حَمْد'},
    ];
    expect(arabicCandidateEvidence('الحمد', candidates), (lemma: 'حمد', root: 'حمد'));
    candidates.add({'diac': 'الحَمْدَ', 'root': 'NTWS', 'lex': 'حمد'});
    expect(arabicCandidateEvidence('الحمد', candidates), (lemma: 'حمد', root: null));
    candidates.add({'diac': 'الحَمْدَ', 'root': 'حمد', 'lex': 'حَمِدَة'});
    expect(arabicCandidateEvidence('الحمد', candidates), (lemma: null, root: null));
    expect(camelRoot('ن.ب.أ'), 'نبأ');
    expect(camelRoot('د.ح.ر.ج'), 'دحرج');
    expect(camelRoot('NTWS'), isNull);
  });

  test('isArabicWord and normalizeArabic strip diacritics and normalise hamza', () {
    expect(isArabicWord('بِسْمِ'), isTrue);
    expect(isArabicWord('λόγος'), isFalse);
    expect(normalizeArabic('بِسْمِ'), 'بسم');
    expect(normalizeArabic('إِلَىٰ'), 'الي');
    expect(normalizeArabic('أَنتُمْ'), 'انتم');
    expect(normalizeArabic('كِتَـابٌ'), 'كتاب');
  });

  test('segments proclitics, enclitics, and extracts roots for classical & Quranic words', () {
    final kitab = analyzeArabicWord('وَالْكِتَابُ')!;
    expect(kitab.proclitics, ['و', 'ال']);
    expect(kitab.stem, 'كتاب');
    expect(kitab.root, 'كتب');
    expect(kitab.pos, 'NOUN');
    expect(kitab.features, containsAll(['Conj=و', 'Definite=Def']));

    final theirBook = analyzeArabicWord('كِتَابُهُمْ')!;
    expect(theirBook.enclitics, ['هم']);
    expect(theirBook.root, 'كتب');

    final verb = analyzeArabicWord('يَكْتُبُونَ')!;
    expect(verb.enclitics, ['ون']);
    expect(verb.pos, 'VERB');
    expect(verb.root, 'كتب');
    expect(verb.features, containsAll(['Aspect=Imp', 'Number=Plur', 'Person=3']));
    expect(
      analyzeArabicWord('تكتبين')!.features,
      containsAll(['Gender=Fem', 'Number=Sing', 'Person=2']),
    );
    expect(
      analyzeArabicWord('فقالوا')!.features,
      containsAll(['Aspect=Perf', 'Number=Plur', 'Person=3']),
    );
    final weak = analyzeArabicWord('يَتَّسِعُ')!;
    expect(weak.root, 'وسع');
    expect(weak.features, containsAll(['Aspect=Imp', 'Person=3', 'Gender=Masc', 'Number=Sing']));

    final worlds = analyzeArabicWord('لِلْعَالَمِينَ')!;
    expect(worlds.proclitics, ['ل', 'ال']);
    expect(worlds.enclitics, ['ين']);
    expect(worlds.root, 'علم');
    expect(worlds.pos, 'NOUN');

    final bism = analyzeArabicWord('بِسْمِ')!;
    expect(bism.proclitics, ['ب']);
    expect(bism.root, 'سمو');

    final allah = analyzeArabicWord('اللَّهِ')!;
    expect(allah.root, 'اله');
    expect(allah.pos, 'PROPN');

    final rahim = analyzeArabicWord('الرَّحِيمِ')!;
    expect(rahim.proclitics, ['ال']);
    expect(rahim.root, 'رحم');
  });

  test('preserves the attested hamzated root of prophecy after clitics', () {
    for (final word in ['النُّبُوَّةِ', 'وَبِالنُّبُوَّةِ', 'النُّبُوءَةِ']) {
      expect(arabicLexeme(word)?.headword, 'نُبُوَّة');
      final analysis = analyzeArabicWord(word)!;
      expect(analysis.root, 'نبأ');
      expect(analysis.pos, 'NOUN');
      expect(analysis.features, containsAll(['Definite=Def', 'Gender=Fem', 'Number=Sing']));
    }
    expect(arabicLexeme('النب'), isNull);
  });

  test('Lane nouns preserve weak and doubled roots and group broken plurals', () {
    for (final (word, headword, root, gender, number) in [
      ('وَالرِّسَالَةِ', 'رِسَالَة', 'رسل', 'Fem', 'Sing'),
      ('الرَّسُولِ', 'رَسُول', 'رسل', 'Masc', 'Sing'),
      ('الضلالة', 'ضَلَالَة', 'ضلل', 'Fem', 'Sing'),
      ('باليقين', 'يَقِين', 'يقن', 'Masc', 'Sing'),
      ('الحقائق', 'حَقِيقَة', 'حقق', 'Fem', 'Plur'),
      ('براهين', 'بُرْهَان', 'برهن', 'Masc', 'Plur'),
      ('وَبِالْبَرَاهِينِ', 'بُرْهَان', 'برهن', 'Masc', 'Plur'),
      ('الأدلّة', 'دَلِيل', 'دلل', 'Masc', 'Plur'),
      ('الدلائل', 'دَلِيل', 'دلل', 'Masc', 'Plur'),
    ]) {
      expect(arabicLexeme(word)?.headword, headword, reason: word);
      final analysis = analyzeArabicWord(word)!;
      expect(analysis.root, root, reason: word);
      expect(analysis.features, containsAll(['Gender=$gender', 'Number=$number']), reason: word);
    }
    expect(analyzeArabicWord('براهين')!.proclitics, isEmpty);
    expect(analyzeArabicWord('وبالبراهين')!.proclitics, ['و', 'ب', 'ال']);
    expect(arabicLexeme('البره'), isNull);
  });

  test('recognises closed-class particles and returns null for non-Arabic tokens', () {
    final prep = analyzeArabicWord('فِي')!;
    expect(prep.pos, 'ADP');
    expect(prep.proclitics, isEmpty);

    final pron = analyzeArabicWord('الَّذِينَ')!;
    expect(pron.pos, 'PRON');

    expect(analyzeArabicWord('Verbum'), isNull);
    expect(analyzeArabicWord('123'), isNull);
  });
}
