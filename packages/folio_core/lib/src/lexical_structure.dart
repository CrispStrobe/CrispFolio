/// Structured lexical records shared by importers, lookup commands and the UI.
///
/// The pack layers remain the fast text/index representation. These records
/// sit beside them for presentation and cross-source lookup, so old packs
/// continue to work through a conservative fallback.
class LexicalFormRecord {
  const LexicalFormRecord({
    required this.form,
    this.lemma,
    this.tags = const [],
    this.source,
    this.weight,
    this.provisional = false,
  });

  final String form;
  final String? lemma;
  final List<String> tags;
  final String? source;
  final num? weight;
  final bool provisional;

  Map<String, Object?> toJson() => {
    'form': form,
    if (lemma != null) 'lemma': lemma,
    if (tags.isNotEmpty) 'tags': tags,
    if (source != null) 'source': source,
    if (weight != null) 'weight': weight,
    if (provisional) 'provisional': true,
  };

  factory LexicalFormRecord.fromJson(Map<String, Object?> json) => LexicalFormRecord(
    form: json['form'] as String? ?? '',
    lemma: json['lemma'] as String?,
    tags: ((json['tags'] as List?) ?? const []).cast<String>().toList(growable: false),
    source: json['source'] as String?,
    weight: json['weight'] as num?,
    provisional: json['provisional'] == true,
  );
}

class LexicalSenseRecord {
  const LexicalSenseRecord({
    required this.id,
    required this.order,
    required this.definition,
    this.examples = const [],
    this.labels = const [],
    this.provisional = false,
  });

  final String id;
  final int order;
  final String definition;
  final List<String> examples;
  final List<String> labels;
  final bool provisional;

  Map<String, Object?> toJson() => {
    'id': id,
    'order': order,
    'definition': definition,
    if (examples.isNotEmpty) 'examples': examples,
    if (labels.isNotEmpty) 'labels': labels,
    if (provisional) 'provisional': true,
  };

  factory LexicalSenseRecord.fromJson(Map<String, Object?> json) => LexicalSenseRecord(
    id: json['id'] as String? ?? '',
    order: (json['order'] as num?)?.toInt() ?? 0,
    definition: json['definition'] as String? ?? '',
    examples: ((json['examples'] as List?) ?? const []).cast<String>().toList(growable: false),
    labels: ((json['labels'] as List?) ?? const []).cast<String>().toList(growable: false),
    provisional: json['provisional'] == true,
  );
}

class LexicalEntryRecord {
  const LexicalEntryRecord({
    required this.id,
    required this.headword,
    required this.language,
    this.partOfSpeech,
    this.senses = const [],
    this.forms = const [],
    this.structure = 'fallback',
    this.provisional = false,
    this.notes = const [],
  });

  final String id;
  final String headword;
  final String language;
  final String? partOfSpeech;
  final List<LexicalSenseRecord> senses;
  final List<LexicalFormRecord> forms;

  /// `explicit` (source-supplied records), `teiSense`, `wordnet`, `numbered`
  /// (numbered source lines) or `fallback` (one whole-article sense).
  final String structure;
  final bool provisional;
  final List<String> notes;

  Map<String, Object?> toJson() => {
    'id': id,
    'headword': headword,
    'language': language,
    if (partOfSpeech != null) 'partOfSpeech': partOfSpeech,
    'senses': [for (final s in senses) s.toJson()],
    if (forms.isNotEmpty) 'forms': [for (final f in forms) f.toJson()],
    'structure': structure,
    if (provisional) 'provisional': true,
    if (notes.isNotEmpty) 'notes': notes,
  };

  factory LexicalEntryRecord.fromJson(Map<String, Object?> json) => LexicalEntryRecord(
    id: json['id'] as String? ?? '',
    headword: json['headword'] as String? ?? '',
    language: json['language'] as String? ?? '',
    partOfSpeech: json['partOfSpeech'] as String?,
    senses: [
      for (final s in (json['senses'] as List? ?? const []))
        if (s is Map) LexicalSenseRecord.fromJson(s.cast<String, Object?>()),
    ],
    forms: [
      for (final f in (json['forms'] as List? ?? const []))
        if (f is Map) LexicalFormRecord.fromJson(f.cast<String, Object?>()),
    ],
    structure: json['structure'] as String? ?? 'fallback',
    provisional: json['provisional'] == true,
    notes: ((json['notes'] as List?) ?? const []).cast<String>().toList(growable: false),
  );
}
