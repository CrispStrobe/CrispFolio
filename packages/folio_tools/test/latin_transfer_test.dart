import 'package:test/test.dart';
import '../../../tool/latin_transfer.dart' show modelAlternative, Results, targetOf;
import '../../../tool/latin_diagnostic.dart' show alignedLatinTokens;

void main() {
  const noun = (form: 'test', lemma: 'first', pos: 'noun', features: 'Number=Sing|Case=Nom');
  const verb = (form: 'test', lemma: 'second', pos: 'verb', features: 'Number=Sing');
  const another = (form: 'test', lemma: 'third', pos: 'verb', features: 'Number=Sing');
  test('require model evidence, missing class, and a single portable lemma', () {
    expect(modelAlternative([noun], [verb], null), isNull);
    expect(modelAlternative([noun, verb], [another], 'VERB'), isNull);
    expect(modelAlternative([noun], [verb, another], 'VERB'), isNull);
    expect(modelAlternative([noun], [verb], 'VERB'), verb);
    expect(modelAlternative([noun], [verb], 'AUX'), verb);
  });
  test('score changes in both directions and ignore feature order', () {
    final delta = Results();
    delta.add(noun, verb, (r) => r == noun);
    delta.add(verb, noun, (r) => r == noun);
    delta.add(noun, (
      form: 'test',
      lemma: 'first',
      pos: 'noun',
      features: 'Case=Nom|Number=Sing',
    ), (r) => true);
    expect(delta.toJson(), {'gains': 1, 'losses': 1, 'changes': 2, 'incorrectAfterChange': 1});
  });
  test('repeated targets require the same lemma, class and tracked features', () {
    final key = targetOf(['1', 'Eius', 'is', 'PRON', '_', 'Case=Gen|Gender=Fem']);
    expect(targetOf(['2', 'eius', 'is', 'PRON', '_', 'Gender=Fem|Case=Gen']), key);
    expect(targetOf(['1', 'eius', 'is', 'PRON', '_', 'Case=Gen|Gender=Masc']), isNot(key));
  });
  test('identical surfaces still require correct UTF-8 ranges', () {
    const doc =
        '{"text":"ā ā","tokens":[{"text":"ā","start":0,"end":2},{"text":"ā","start":3,"end":5}]}';
    expect(alignedLatinTokens(['ā', 'ā'], doc), hasLength(2));
    expect(alignedLatinTokens(['ā', 'ā'], doc.replaceFirst('"start":3', '"start":0')), isNull);
  });
}
