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
    if (!valid)
      throw const FormatException('Incompatible lexical profile operation, layer or document unit');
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
