import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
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
