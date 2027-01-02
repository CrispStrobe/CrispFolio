import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String language, List<String> passages) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Constructed profile fixture',
      source: 'test',
    ),
  );
  for (var i = 0; i < passages.length; i++) {
    b.passage('${i + 1}');
    for (final term in passages[i].split(' ')) {
      b.token(term);
    }
  }
  return Pack.open(b.build());
}

void main() {
  final pack = _pack('theme', 'en', [
    'the the truth light faith',
    'truth faith wisdom light',
    'the city road bridge',
    'city road stone bridge',
  ]);
  final source = _pack('source', 'la', [
    'et et et lux lux veritas',
    'et sapientia veritas',
    'et fides lumen',
  ]);
  final target = _pack('target', 'la', ['et lux veritas']);

  test('topic profile freezes actual terms and reproduces both fitted models', () {
    for (final algorithm in TopicAlgorithm.values) {
      final original = fitTopicModel(
        {'theme': pack},
        algorithm: algorithm,
        topicCount: 2,
        feature: FeatureUnit.word,
        unit: TopicUnit.passage,
        minDocFreq: 1,
        maxDocFreqRatio: 1,
        removeStopwords: true,
        stopwords: {'truth'},
        iterations: 10,
        seed: 7,
      );
      final raw = original.preprocessing['vocabulary_profile'] as Map<String, Object?>;
      final profile = TopicVocabularyProfile.fromJson(raw);
      expect(profile.toJson(), raw);
      expect(profile.presetTerms, contains('the'));
      expect(profile.excludeTerms, ['truth']);
      final replay = fitTopicModel(
        {'theme': pack},
        vocabularyProfile: profile,
        algorithm: algorithm,
        topicCount: 2,
        iterations: 10,
        seed: 7,
      );
      expect(replay.toJson()['topics'], original.toJson()['topics']);
      expect(replay.toJson()['documents'], original.toJson()['documents']);
      expect(replay.preprocessing['vocabulary_profile'], raw);
      expect(replay.preprocessing['input_sha256'], {'theme': sha256Hex(pack.bytes)});
      expect(replay.totalTokens, lessThan(pack.tokenCount));
      expect(pack.tokenCount, 17);
    }
  });

  test('topic profiles reject different languages, missing layers and invalid schemas', () {
    final profile = TopicVocabularyProfile(
      language: 'en',
      feature: 'lemma',
      documentUnit: 'passage',
    );
    expect(() => fitTopicModel({'theme': pack}, vocabularyProfile: profile), throwsFormatException);
    final raw = profile.toJson();
    expect(() => TopicVocabularyProfile.fromJson({...raw, 'version': 2}), throwsFormatException);
    expect(() => TopicVocabularyProfile.fromJson({...raw, 'unknown': 1}), throwsFormatException);
    expect(
      () => TopicVocabularyProfile.fromJson({...raw, 'max_doc_freq_ratio': 0}),
      throwsFormatException,
    );
    expect(() => profile.check(['en', 'fr']), throwsFormatException);
    final pos = TopicVocabularyProfile(
      language: 'en',
      feature: 'word',
      documentUnit: 'passage',
      allowedPos: ['NOUN'],
    );
    expect(() => fitTopicModel({'theme': pack}, vocabularyProfile: pos), throwsFormatException);
  });

  test('Tesserae profile replays exact anchors, matches and offsets', () {
    final profile = TesseraeAnchorProfile(
      language: 'la',
      stopwordCount: 0,
      excludeTerms: ['ET'],
      maxSourceDfRatio: 2 / 3,
    );
    final raw = profile.toJson();
    expect(TesseraeAnchorProfile.fromJson(raw).toJson(), raw);
    final recipe = ReuseRecipe(mode: ReuseMode.tesserae, tesseraeAnchorProfile: profile);
    final replay = ReuseRecipe.fromJson(recipe.toJson());
    expect(replay.toJson(), recipe.toJson());
    final explicit = ReuseRecipe(
      mode: ReuseMode.tesserae,
      tesseraeStopwordCount: 0,
      tesseraeExcludeTerms: ['ET'],
      tesseraeMaxSourceDfRatio: 2 / 3,
    );
    List<Object?> rows(ReuseRecipe recipe) => [
      for (final m in ReuseIndex.build([source], recipe: recipe).scan(target))
        (m.sourceRef, m.targetRef, m.sourceStart, m.sourceEnd, m.targetStart, m.targetEnd, m.score),
    ];
    expect(rows(replay), rows(explicit));
    expect(rows(replay), isNotEmpty);
    expect(() => ReuseIndex.build([pack], recipe: replay), throwsFormatException);
    expect(() => ReuseIndex.build([source], recipe: replay).scan(pack), throwsFormatException);
    expect(
      () => ReuseRecipe.fromJson({...recipe.toJson(), 'tesserae_stopword_count': 99}),
      throwsFormatException,
    );
    expect(
      () => TesseraeAnchorProfile.fromJson({...raw, 'feature': 'surface'}),
      throwsFormatException,
    );
    expect(ReuseRecipe.fromJson(const ReuseRecipe().toJson()).tesseraeStopwordCount, 10);
  });
}
