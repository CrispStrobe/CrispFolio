import 'lexical_exclusions.dart';

/// Portable version-1 candidate-selection profile. It does not remove tokens,
/// change model vocabulary, or choose retrieval anchors. Those distinct
/// preprocessing policies require their own versioned schema.
class LexicalCandidateProfile {
  LexicalCandidateProfile({
    required String language,
    required this.operation,
    required this.layer,
    required this.documentUnit,
    required List<String> excludeTerms,
  }) : language = _language(language),
       excludeTerms = List.unmodifiable(_terms(excludeTerms)) {
    final valid = switch (operation) {
      'features' =>
        const {'surface', 'lemma'}.contains(layer) &&
            const {'pack', 'part', 'passage'}.contains(documentUnit),
      'keyness' => const {'surface', 'lemma'}.contains(layer) && documentUnit == 'pack',
      'collocations' => const {'form', 'lemma'}.contains(layer) && documentUnit == 'window',
      'ngrams' => const {'form', 'lemma'}.contains(layer) && documentUnit == 'bundle',
      _ => false,
    };
    if (!valid) {
      throw const FormatException('Incompatible lexical profile operation, layer or document unit');
    }
  }

  final String language;
  final String operation;
  final String layer;
  final String documentUnit;
  final List<String> excludeTerms;

  static const schema = 'folio.lexical-candidate-profile';
  static const version = 1;
  static const normalization = 'pack-search-fold-v1';
  static const selection = 'candidate-only-v1';

  static String _language(String value) {
    final lang = value.toLowerCase().split('-').first;
    if (!RegExp(r'^[a-z]{2,3}$').hasMatch(lang)) {
      throw const FormatException('Expected an ISO language code in lexical profile');
    }
    return switch (lang) {
      'eng' => 'en',
      'lat' => 'la',
      'deu' || 'ger' => 'de',
      'fra' || 'fre' => 'fr',
      'ara' => 'ar',
      'heb' => 'he',
      _ => lang,
    };
  }

  static List<String> _terms(List<String> terms) {
    if (terms.length > 1000 ||
        terms.any((term) => term.trim().isEmpty || RegExp(r'[,\s]').hasMatch(term.trim()))) {
      throw const FormatException('Profile requires up to 1000 individual lexical terms');
    }
    return parseLexicalExclusionTerms(terms.join(','));
  }

  factory LexicalCandidateProfile.fromJson(Map<String, Object?> json) {
    const keys = {
      'schema',
      'version',
      'normalization',
      'selection',
      'language',
      'operation',
      'layer',
      'document_unit',
      'exclude_terms',
    };
    if (json.keys.toSet().length != keys.length ||
        !json.keys.every(keys.contains) ||
        json['schema'] != schema ||
        json['version'] != version ||
        json['normalization'] != normalization ||
        json['selection'] != selection) {
      throw const FormatException('Unsupported lexical candidate profile schema or version');
    }
    String str(String key) {
      final value = json[key];
      if (value is! String || value.isEmpty) throw FormatException('Invalid profile field: $key');
      return value;
    }

    final raw = json['exclude_terms'];
    if (raw is! List || raw.any((v) => v is! String)) {
      throw const FormatException('Invalid profile exclude_terms array');
    }
    return LexicalCandidateProfile(
      language: str('language'),
      operation: str('operation'),
      layer: str('layer'),
      documentUnit: str('document_unit'),
      excludeTerms: raw.cast<String>(),
    );
  }

  void check({
    required Iterable<String> languages,
    required String operation,
    required String layer,
    required String documentUnit,
  }) {
    if (this.operation != operation ||
        this.layer != layer ||
        this.documentUnit != documentUnit ||
        languages.any((lang) => _language(lang) != language)) {
      throw const FormatException(
        'Lexical profile does not match the analysis language, layer or unit',
      );
    }
  }

  Map<String, Object?> toJson() => {
    'schema': schema,
    'version': version,
    'normalization': normalization,
    'selection': selection,
    'language': language,
    'operation': operation,
    'layer': layer,
    'document_unit': documentUnit,
    'exclude_terms': excludeTerms,
  };
}

/// Shared strict validation for the two deliberately distinct preprocessing
/// contracts. Use the actual pack language tag: aliases need not fold alike.
String _profileLanguage(String value) {
  if (!RegExp(r'^[a-z]{2,3}(-[a-zA-Z0-9]+)*$').hasMatch(value)) {
    throw const FormatException('Expected an explicit pack language tag');
  }
  return value;
}

void _checkProfileLanguages(String language, Iterable<String> languages) {
  if (languages.isEmpty || languages.any((value) => value != language)) {
    throw const FormatException('Profile requires matching pack language tags');
  }
}

class _ProfileFields {
  _ProfileFields(this.json, Map<String, Object?> fixed, Set<String> fields) {
    final keys = {...fixed.keys, ...fields};
    if (json.length != keys.length ||
        !json.keys.every(keys.contains) ||
        fixed.entries.any((e) => json[e.key] != e.value)) {
      throw const FormatException('Unsupported research preprocessing profile schema or version');
    }
  }

  final Map<String, Object?> json;

  String string(String key) {
    final value = json[key];
    if (value is String && value.isNotEmpty) return value;
    throw FormatException('Invalid profile field: $key');
  }

  int integer(String key) {
    final value = json[key];
    if (value is int) return value;
    throw FormatException('Invalid profile integer: $key');
  }

  double? fraction(String key, {bool nullable = false}) {
    final value = json[key];
    if (nullable && value == null) return null;
    if (value is num && value.isFinite && value > 0 && value <= 1) {
      return value.toDouble();
    }
    throw FormatException('Invalid profile fraction: $key');
  }

  List<String> terms(String key) {
    final value = json[key];
    if (value is List && value.every((v) => v is String)) {
      return value.cast<String>();
    }
    throw FormatException('Invalid profile terms: $key');
  }
}

/// Explicit modelling vocabulary policy, not a display-only exclusion list.
/// Frozen preset terms are stored alongside custom terms. This policy may
/// change the DFM and (for chunk units) its filtered-feature segmentation.
class TopicVocabularyProfile {
  TopicVocabularyProfile({
    required String language,
    required this.feature,
    required this.documentUnit,
    List<String> presetTerms = const [],
    List<String> excludeTerms = const [],
    this.minDocFreq = 2,
    this.maxDocFreqRatio = 0.85,
    this.minTermLength = 3,
    this.chunkTokens = 120,
    List<String> allowedPos = const [],
  }) : language = _profileLanguage(language),
       presetTerms = List.unmodifiable(LexicalCandidateProfile._terms(presetTerms)),
       excludeTerms = List.unmodifiable(LexicalCandidateProfile._terms(excludeTerms)),
       allowedPos = List.unmodifiable(
         LexicalCandidateProfile._terms(allowedPos.map((p) => p.toUpperCase()).toList()),
       ) {
    if (!const {'word', 'lemma'}.contains(feature) ||
        !const {'pack', 'passage', 'chunk'}.contains(documentUnit) ||
        minDocFreq < 1 ||
        minDocFreq > 1000 ||
        !maxDocFreqRatio.isFinite ||
        maxDocFreqRatio <= 0 ||
        maxDocFreqRatio > 1 ||
        minTermLength < 1 ||
        minTermLength > 20 ||
        chunkTokens < 15 ||
        chunkTokens > 5000) {
      throw const FormatException('Invalid topic vocabulary profile settings');
    }
  }

  final String language, feature, documentUnit;
  final List<String> presetTerms, excludeTerms, allowedPos;
  final int minDocFreq, minTermLength, chunkTokens;
  final double maxDocFreqRatio;

  static const _fixed = <String, Object?>{
    'schema': 'folio.topic-vocabulary-profile',
    'version': 1,
    'normalization': 'pack-search-fold-v1',
    'selection': 'topic-vocabulary-df-relaxation-v1',
    'chunk_policy': 'filtered-feature-chunks-v1',
  };

  factory TopicVocabularyProfile.fromJson(Map<String, Object?> json) {
    final f = _ProfileFields(json, _fixed, {
      'language',
      'feature',
      'document_unit',
      'preset_terms',
      'exclude_terms',
      'min_doc_freq',
      'max_doc_freq_ratio',
      'min_term_length',
      'chunk_tokens',
      'allowed_pos',
    });
    return TopicVocabularyProfile(
      language: f.string('language'),
      feature: f.string('feature'),
      documentUnit: f.string('document_unit'),
      presetTerms: f.terms('preset_terms'),
      excludeTerms: f.terms('exclude_terms'),
      minDocFreq: f.integer('min_doc_freq'),
      maxDocFreqRatio: f.fraction('max_doc_freq_ratio')!,
      minTermLength: f.integer('min_term_length'),
      chunkTokens: f.integer('chunk_tokens'),
      allowedPos: f.terms('allowed_pos'),
    );
  }

  void check(Iterable<String> languages) => _checkProfileLanguages(language, languages);

  Map<String, Object?> toJson() => {
    ..._fixed,
    'language': language,
    'feature': feature,
    'document_unit': documentUnit,
    'preset_terms': presetTerms,
    'exclude_terms': excludeTerms,
    'min_doc_freq': minDocFreq,
    'max_doc_freq_ratio': maxDocFreqRatio,
    'min_term_length': minTermLength,
    'chunk_tokens': chunkTokens,
    'allowed_pos': allowedPos,
  };
}

/// Passage-level retrieval anchors. This does not delete source tokens or
/// change a topic model's vocabulary. It records the actual Tesserae layer.
class TesseraeAnchorProfile {
  TesseraeAnchorProfile({
    required String language,
    this.stopwordCount = 10,
    List<String> excludeTerms = const [],
    this.maxSourceDfRatio,
  }) : language = _profileLanguage(language),
       excludeTerms = List.unmodifiable(LexicalCandidateProfile._terms(excludeTerms)) {
    final ratio = maxSourceDfRatio;
    if (stopwordCount < 0 || (ratio != null && (!ratio.isFinite || ratio <= 0 || ratio > 1))) {
      throw const FormatException('Invalid Tesserae anchor profile settings');
    }
  }

  final String language;
  final int stopwordCount;
  final List<String> excludeTerms;
  final double? maxSourceDfRatio;

  static const _fixed = <String, Object?>{
    'schema': 'folio.tesserae-anchor-profile',
    'version': 1,
    'normalization': 'pack-search-fold-v1',
    'selection': 'tesserae-rare-anchors-v1',
    'feature': 'lemma-or-text-per-token-v1',
    'document_unit': 'source-passage',
  };

  factory TesseraeAnchorProfile.fromJson(Map<String, Object?> json) {
    final f = _ProfileFields(json, _fixed, {
      'language',
      'stopword_count',
      'exclude_terms',
      'max_source_df_ratio',
    });
    return TesseraeAnchorProfile(
      language: f.string('language'),
      stopwordCount: f.integer('stopword_count'),
      excludeTerms: f.terms('exclude_terms'),
      maxSourceDfRatio: f.fraction('max_source_df_ratio', nullable: true),
    );
  }

  void check(Iterable<String> languages) => _checkProfileLanguages(language, languages);

  Map<String, Object?> toJson() => {
    ..._fixed,
    'language': language,
    'stopword_count': stopwordCount,
    'exclude_terms': excludeTerms,
    'max_source_df_ratio': maxSourceDfRatio,
  };
}
