import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  String? candidate(String word) => arabicArticleCandidate(compactLexicalFold('ar', word));

  test('a definite article gives one conservative nominal spelling', () {
    expect(candidate('ٱلْقَلَمُ'), 'قلم');
    expect(candidate('وَبِالْكُتُبِ'), 'كتب');
    expect(candidate('فَكَالْمَدْرَسَةِ'), 'مدرسة');
    expect(candidate('لِلْفَتَى'), 'فتى');
    expect(candidate('وَلِلْأَسْئِلَةِ'), 'أسئلة');
    expect(candidate('الْمُؤْمِنُونَ'), 'مؤمنون');
  });

  test('no article suggestion for bare, short, closed class or mixed tokens', () {
    for (final word in [
      'كتب',
      'وكتب',
      'بكتاب',
      'ألقلم',
      'ال',
      'اللَّه',
      'والذين',
      'القلم1',
      'القلم هنا',
    ]) {
      expect(candidate(word), isNull, reason: word);
    }
  });
}
