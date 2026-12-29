/// Each preset keeps independent customizations for words, passages and aids.
/// Automatic uses the original settings keys so existing layouts survive.
enum StudyPreset {
  automatic,
  biblical,
  quranic,
  classical,
  historical,
  manuscript;

  String key(String scope) => this == automatic ? scope : '$name/$scope';

  List<String> priority(String scope) => switch ((scope, this)) {
    ('word', automatic) => const [],
    ('word', historical) => const [
      'articles',
      'word',
      'sentence',
      'arabic-dictionaries',
      'sources',
    ],
    ('word', manuscript) => const [
      'word',
      'sentence',
      'articles',
      'arabic-dictionaries',
      'sources',
    ],
    ('word', _) => const ['word', 'articles', 'sentence', 'arabic-dictionaries', 'sources'],
    ('passage', manuscript) => const ['readings', 'compare', 'notes', 'personal', 'words'],
    ('passage', historical) => const [
      'wroot-index-source',
      'wroot-source-index',
      'vn-primary',
      'neoplatonic-links',
      'ethics-lemmas',
      'vn-commentaries',
      'notes',
      'compare',
      'personal',
      'readings',
    ],
    ('passage', classical) => const [
      'words',
      'compare',
      'neoplatonic-links',
      'vn-primary',
      'readings',
      'ethics-lemmas',
      'vn-commentaries',
      'notes',
    ],
    ('passage', quranic) => const ['words', 'compare', 'notes', 'related', 'personal'],
    ('passage', _) => const ['words', 'compare', 'personal', 'notes', 'readings', 'related'],
    ('aids', biblical) => const [
      'translation',
      'crossReferences',
      'commentary',
      'dictionary',
      'edition',
    ],
    ('aids', quranic) => const ['points', 'analysis', 'dictionary', 'translation', 'commentary'],
    ('aids', classical) => const ['dictionary', 'words', 'analysis', 'edition', 'translation'],
    ('aids', historical) => const ['commentary', 'translation', 'names', 'dictionary'],
    ('aids', manuscript) => const ['edition', 'commentary', 'dictionary', 'translation'],
    _ => const [],
  };

  bool compact(String scope, String id) => switch ((scope, id)) {
    ('passage', 'related') => this == historical || this == manuscript || this == classical,
    ('passage', 'readings') => this == biblical || this == quranic || this == historical,
    ('passage', 'words') => this == manuscript || this == historical,
    ('aids', 'machine' || 'search') => this != automatic,
    _ => false,
  };
}
