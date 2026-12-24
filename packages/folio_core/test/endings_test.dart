import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('Arabic words lose the vowel that was added to their last letter', () {
    String of(String word) => withoutEnding(word, withoutMarks(word, 'ar'));
    expect(of('كِتَابُ'), 'كِتَاب');
    expect(of('كِتَابٌ'), 'كِتَاب');
    expect(of('يَكْتُبْ'), 'يَكْتُب');
    expect(of('الحَقُّ'), 'الحَقّ', reason: 'the doubling belongs to the word');
    expect(of('كِتَابًا'), 'كِتَابا');
    expect(of('كِتَاباً'), 'كِتَابا', reason: 'the other way to write it');
    expect(of('هُدًى'), 'هُدى');
    expect(of('كَتَبَا'), 'كَتَبَا', reason: 'a long vowel');
    expect(of('عَلَى'), 'عَلَى');
    expect(of('وَ'), 'وَ', reason: 'it has nothing else');
    expect(of(''), '');
  });

  test('what was printed stays', () {
    expect(withoutEnding('كِتَابُ', 'كتابُ'), 'كِتَابُ');
    expect(withoutEnding('كِتَابًا', 'كتابًا'), 'كِتَابًا');
    expect(withoutEnding('حَقُّ', 'حقُّ'), 'حَقُّ');
  });

  test('readings that differ in the ending are one', () {
    final all = [
      Reading('عِلْمُ', .4), Reading('عَلَمَ', .3), Reading('عِلمِ', .2), Reading('عَلِمَ', .1), //
    ];
    final read = withoutEndings(all, 'علم');
    expect([for (final r in read) r.text], ['عِلْم', 'عَلَم', 'عَلِم']);
    expect(read.first.share, closeTo(.6, 1e-9));
    // The share of a model and those of the texts do not add up.
    final chosen = [
      Reading('عَلَمَ', .7), Reading('عِلْمُ', .5), Reading('عَلَمُ', .3), Reading('عِلْمِ', .2), //
    ];
    final apart = withoutEndings(chosen, 'علم', byModel: true);
    expect([for (final r in apart) r.text], ['عَلَم', 'عِلْم']);
    expect(apart.first.share, .7);
    expect(apart.last.share, closeTo(.7, 1e-9));
    expect(withoutEndings([], 'علم'), isEmpty);
    final spelled = [Reading('الرَّجُلُ', .6), Reading('الْرَّجُلِ', .4)];
    final one = withoutEndings(spelled, 'الرجل', byModel: true).single;
    expect((one.text, one.share), ('الرَّجُل', .6));
  });

  test('only Arabic has them', () {
    expect(hasVowelEndings('ar'), isTrue);
    expect(hasVowelEndings('hbo'), isFalse);
    expect(hasVowelEndings('arc'), isFalse, reason: 'Aramaic');
  });
}
