import 'package:test/test.dart';
import '../../../tool/latin_diagnostic.dart' show alignedLatinTokens, latinComparisonFeatures;

void main() {
  test('model predictions require matching text and token boundaries', () {
    const words = ['et', 'et'];
    final tokens = alignedLatinTokens(
      words,
      '{"text":"et et","tokens":[{"text":"et","head":0},{"text":"et","head":1}]}',
    );
    expect(tokens!.last['head'], 1);
    expect(alignedLatinTokens(words, '{"text":"et et","tokens":[{"text":"etet"}]}'), isNull);
    expect(
      alignedLatinTokens(words, '{"text":"et et","tokens":[{"text":"et"},{"text":"at"}]}'),
      isNull,
    );
    expect(() => alignedLatinTokens(words, '{"text":"at et","tokens":[]}'), throwsFormatException);
  });

  test('only explicit aspect distinguishes past forms in harmonized scores', () {
    const tagged = 'Tense=Past|Aspect=Perf|Number=Sing';
    expect(latinComparisonFeatures(tagged, harmonize: false), {'Tense=Past', 'Number=Sing'});
    expect(latinComparisonFeatures(tagged, harmonize: true), {'Tense=Perf', 'Number=Sing'});
    expect(latinComparisonFeatures('Tense=Past|Aspect=Imp', harmonize: true), {'Tense=Imp'});
    expect(latinComparisonFeatures('Tense=Past', harmonize: true), {'Tense=Past'});
  });
}
