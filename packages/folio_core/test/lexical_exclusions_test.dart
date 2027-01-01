import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String words, {String language = 'en'}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Constructed regression fixture',
      source: 'test',
    ),
  )..passage('1');
  for (final word in words.split(' ')) {
    b.token(word);
  }
  return Pack.open(b.build());
}

void main() {
  final target = _pack('target', 'The the light and truth the wisdom');
  final reference = _pack('reference', 'the the truth and night night wisdom');
  final left = Subcorpus.ofPacks('target', [target]);
  final right = Subcorpus.ofPacks('reference', [reference]);
  const excluded = ['THE', 'and'];

  test('preset is language-specific and uses search folding', () {
    expect(commonFunctionWordsV1('en-US'), contains('the'));
    expect(commonFunctionWordsV1('en'), isNot(contains('not')));
    expect(commonFunctionWordsV1('la'), isNot(contains('the')));
    expect(commonFunctionWordsV1('unknown'), isEmpty);
    expect(LexicalExclusions(['Vt'], 'la').matches('ut'), isTrue);
    expect(LexicalExclusions(['für'], 'de').matches('FUR'), isTrue);
    expect(LexicalExclusions(['καί'], 'grc').matches('και'), isTrue);
    expect(LexicalExclusions(['the'], 'en').matches('theory'), isFalse);
  });

  test('frequency exclusion precedes top-N and preserves lexical counts', () {
    final stats = WordStatistics(target, lemmas: false);
    final full = stats.frequent();
    expect(full.first.count, 3);
    final filtered = stats.frequent(excludeTerms: excluded, limit: 1);
    expect(
      filtered.single,
      isIn(full.where((w) => !['the', 'and'].contains(w.word.toLowerCase()))),
    );
    expect(filtered.single.count, 1);
    expect(target.tokenCount, 7);
  });

  test('literal feature tables retain full denominators and case distinctions', () {
    final full = researchFeatures(left, layer: 'surface', unit: 'pack');
    final filtered = researchFeatures(left, layer: 'surface', unit: 'pack', excludeTerms: excluded);
    expect(
      filtered,
      full
          .where((row) => !['the', 'and'].contains((row['value'] as String).toLowerCase()))
          .toList(),
    );
    expect(filtered.every((row) => row['tokens'] == 7 && row['observed'] == 7), isTrue);
    expect(
      researchFeatures(
        left,
        layer: 'surface',
        unit: 'pack',
        excludeTerms: ['the', 'and', 'light', 'truth', 'wisdom'],
      ),
      isEmpty,
    );
    expect(
      () => researchFeatures(left, layer: 'pos', unit: 'pack', excludeTerms: excluded),
      throwsFormatException,
    );
  });

  test('both keyness implementations preserve scores and reference margins', () {
    final full = researchFeatures(left, layer: 'surface', unit: 'pack', reference: right);
    final filtered = researchFeatures(
      left,
      layer: 'surface',
      unit: 'pack',
      reference: right,
      excludeTerms: excluded,
    );
    expect(
      filtered,
      full
          .where((row) => !['the', 'and'].contains((row['value'] as String).toLowerCase()))
          .toList(),
    );
    final a = corpusKeyness(left, right, unit: FeatureUnit.word);
    final b = corpusKeyness(left, right, unit: FeatureUnit.word, excludeTerms: excluded);
    expect(b.targetTokens, a.targetTokens);
    expect(b.referenceTokens, a.referenceTokens);
    expect(
      b.items,
      a.items.where((item) => !['the', 'and'].contains(item.term.toLowerCase())).toList(),
    );
  });

  test('collocations preserve window geometry and scores', () {
    final query = Query.parse('light');
    final full = collocationsFor([target], query, window: 2, minFreq: 1);
    final filtered = collocationsFor(
      [target],
      query,
      window: 2,
      minFreq: 1,
      excludeTerms: excluded,
    );
    expect(
      filtered,
      full.where((item) => !['the', 'and'].contains(item.word.toLowerCase())).toList(),
    );
    expect(filtered.single.word, 'truth');
  });

  test('n-grams hide only all-excluded bundles and never invent adjacency', () {
    final full = corpusNgrams([target], n: 2, minFreq: 1);
    final filtered = corpusNgrams([target], n: 2, minFreq: 1, excludeTerms: excluded);
    expect(filtered.totalTokens, full.totalTokens);
    final filter = LexicalExclusions(excluded, 'en');
    final expected = full.entries.where((item) => !item.tokens.every(filter.matches));
    final retained = {for (final item in expected) item.ngram: item};
    expect(filtered.entries.map((item) => item.ngram), unorderedEquals(retained.keys));
    for (final item in filtered.entries) {
      final original = retained[item.ngram]!;
      expect(item.count, original.count);
      expect(item.per10k, original.per10k);
      expect(item.pmi, original.pmi);
      expect(item.tokens, original.tokens);
    }
    expect(filtered.entries.any((item) => item.ngram.toLowerCase() == 'light truth'), isFalse);
    expect(filtered.entries.any((item) => item.ngram.toLowerCase() == 'light and'), isTrue);
  });

  test('pooling mixed folding conventions fails explicitly only with exclusions', () {
    final latin = _pack('latin', 'et lux', language: 'la');
    expect(
      () => LexicalExclusions.forLanguages(excluded, ['en', latin.info.language]),
      throwsFormatException,
    );
    expect(LexicalExclusions.forLanguages([], ['en', 'la']).isEmpty, isTrue);
  });
}
