import 'package:test/test.dart';
import '../../../tool/latin_diagnostic.dart' show latinComparisonFeatures;

void main() {
  test('only explicit aspect distinguishes past forms in harmonized scores', () {
    const tagged = 'Tense=Past|Aspect=Perf|Number=Sing';
    expect(latinComparisonFeatures(tagged, harmonize: false), {'Tense=Past', 'Number=Sing'});
    expect(latinComparisonFeatures(tagged, harmonize: true), {'Tense=Perf', 'Number=Sing'});
    expect(latinComparisonFeatures('Tense=Past|Aspect=Imp', harmonize: true), {'Tense=Imp'});
    expect(latinComparisonFeatures('Tense=Past', harmonize: true), {'Tense=Past'});
  });
}
