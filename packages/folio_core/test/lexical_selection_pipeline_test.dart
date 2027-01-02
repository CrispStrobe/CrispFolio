import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String language, String words) {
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
  test('DFM selects columns before top N and preserves raw, rate and TF-IDF cells', () {
    final a = _pack('a', 'en', 'the the light and truth the wisdom');
    final b = _pack('b', 'en', 'the the truth and night night wisdom');
    for (final weighting in DfmWeighting.values) {
      final full = buildDocumentFeatureMatrix([a, b], unit: FeatureUnit.word, weighting: weighting);
      final filtered = buildDocumentFeatureMatrix(
        [a, b],
        unit: FeatureUnit.word,
        weighting: weighting,
        excludeTerms: ['THE', 'and'],
      );
      expect(filtered.documents.map((d) => d.tokens), [7, 7]);
      expect(filtered.features, full.features.where((f) => !['the', 'and'].contains(f)));
      expect(filtered.toJson()['exclude_terms'], ['THE', 'and']);
      for (var j = 0; j < filtered.features.length; j++) {
        final k = full.features.indexOf(filtered.features[j]);
        expect(filtered.docFreq[j], full.docFreq[k]);
        for (var i = 0; i < filtered.documents.length; i++) {
          expect(filtered.valueAt(i, j), full.valueAt(i, k));
        }
      }
    }
    final top = buildDocumentFeatureMatrix([a], maxFeatures: 1, excludeTerms: ['the', 'and']);
    expect(top.features, hasLength(1));
    expect(top.features, isNot(contains('the')));
    expect(
      () => buildDocumentFeatureMatrix([a], unit: FeatureUnit.pos, excludeTerms: ['the']),
      throwsFormatException,
    );
    expect(
      () => buildDocumentFeatureMatrix([a], customQueries: ['light'], excludeTerms: ['the']),
      throwsFormatException,
    );
    expect(
      () => buildDocumentFeatureMatrix([a, _pack('la', 'la', 'et lux')], excludeTerms: ['the']),
      throwsFormatException,
    );
  });

  test('DF thresholds use document incidence, not total frequency; rows are retained', () {
    final a = _pack('a', 'en', 'the the light light light');
    final b = _pack('b', 'en', 'the truth');
    final c = _pack('c', 'en', 'the');
    final result = buildDocumentFeatureMatrix([a, b, c], unit: FeatureUnit.word, maxDocs: 1);
    expect(result.features, ['light', 'truth']);
    expect(result.docFreq, [1, 1]);
    expect(result.documents.map((d) => d.tokens), [5, 2, 1]);
    expect(result.rows.last, isEmpty);
    expect(result.toJson()['feature_selection'], {
      'semantics': 'column_selection_preserve_document_lengths',
      'min_docs': 1,
      'max_docs': 1,
      'population': 3,
    });
    final ubiquitous = buildDocumentFeatureMatrix([a, b, c], minDocs: 3, maxDocs: 3);
    expect(ubiquitous.features, ['the']);
    expect(() => buildDocumentFeatureMatrix([a, b], minDocs: 2, maxDocs: 1), throwsFormatException);
  });

  test('topic stoplists follow each language, custom v/u folding and retained negation', () {
    final packs = {
      'en': _pack('en', 'en', 'the et very not light'),
      'la': _pack('la', 'la', 'et the very non lux'),
      'grc': _pack('grc', 'grc', 'καί λόγος οὐ'),
      'ar': _pack('ar', 'ar', 'إِلَى نور لا'),
      'es': _pack('es', 'es', 'the very luz'),
    };
    for (final algorithm in TopicAlgorithm.values) {
      TopicModelResult run() => fitTopicModel(
        packs,
        algorithm: algorithm,
        unit: TopicUnit.pack,
        feature: FeatureUnit.word,
        topicCount: 2,
        minTermLength: 1,
        minDocFreq: 1,
        maxDocFreqRatio: 1,
        stopwords: {'very'},
        iterations: 10,
        topWords: 50,
      );
      final result = run();
      expect(result.toJson(), run().toJson());
      expect(
        {for (final d in result.documents) d.packId: d.tokens},
        {'en': 3, 'la': 3, 'grc': 2, 'ar': 2, 'es': 2},
      );
      final terms = result.topics.expand((t) => t.topTerms.map((w) => w.term)).toSet();
      expect(terms, containsAll(['the', 'et', 'not', 'non', fold('οὐ', 'grc'), fold('لا', 'ar')]));
      expect(terms, isNot(contains('very')));
      expect(terms, isNot(contains('uery')));
      expect(result.totalTokens, 12);
      expect(result.preprocessing['input_pack_tokens'], 19);
      expect(result.preprocessing['tokens_after_lexical_and_pos_filter'], 12);
      expect(result.preprocessing['unsupported_default_languages'], ['es']);
      final stops = result.preprocessing['effective_stopwords'] as Map;
      expect(stops['en'], contains('very'));
      expect(stops['en'], isNot(contains('et')));
      expect(stops['la'], contains('uery'));
      expect(stops['la'], isNot(contains('the')));
    }
  });

  test('custom-only stopwords work when defaults disabled; empty receipt is preserved', () {
    final a = _pack('en', 'en', 'the very light');
    final custom = fitTopicModel(
      {'en': a},
      topicCount: 2,
      unit: TopicUnit.pack,
      minTermLength: 1,
      minDocFreq: 1,
      maxDocFreqRatio: 1,
      removeStopwords: false,
      stopwords: {'very'},
      iterations: 10,
    );
    expect(custom.totalTokens, 2);
    expect(custom.preprocessing['defaults_enabled'], false);
    expect(custom.preprocessing['effective_stopwords'], {
      'en': ['very'],
    });
    final empty = fitTopicModel(
      {'en': _pack('en', 'en', 'the and')},
      topicCount: 2,
      unit: TopicUnit.pack,
      minTermLength: 1,
    );
    expect(empty.totalTokens, 0);
    expect(empty.preprocessing['input_pack_tokens'], 2);
    expect(empty.preprocessing['tokens_after_lexical_and_pos_filter'], 0);
  });
}
