part of 'pack.dart';

/// What a pack is, where it came from and on what terms.
class PackInfo {
  PackInfo({
    required this.id,
    required this.title,
    required this.language,
    required this.licence,
    required this.attribution,
    required this.source,
    this.author,
    this.edition,
    this.references = 'plain',
    this.numbering,
    this.revision,
    this.notes = const [],
  });

  /// Short stable id, such as `macula-greek`.
  final String id;
  final String title;
  final String? author;

  /// The edition the text represents, as a reader would cite it.
  final String? edition;

  /// BCP 47 or ISO 639 code of the main language.
  final String language;
  final Licence licence;

  /// The credit line the licence asks for.
  final String attribution;

  /// Address of the source data, with [revision] if it has one.
  final String source;
  String? revision;

  /// Name of the reference system: `bible` (book, chapter, verse), `lexicon`
  /// (one passage per entry), `commentary` (verses or ranges), `forms` (one
  /// passage for the forms of a word) or `plain`.
  final String references;

  /// How biblical verses are counted: `eng`, `lxx` or `vul`, or null for the
  /// numbers of the Hebrew and Greek texts.
  final String? numbering;

  /// What a reader has to know, such as layers left out or known faults.
  final List<String> notes;

  PackInfo withNotes(List<String> notes) => fromJson({...toJson(), 'notes': notes});

  bool get rightToLeft => const {
    'ar',
    'ara',
    'fa',
    'fas',
    'per',
    'hbo',
    'he',
    'heb',
    'arc',
    'syc',
    'syr',
    'ota',
    'ur',
  }.contains(language.split('-').first);

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'author': ?author,
    'edition': ?edition,
    'language': language,
    'licence': licence.id,
    'attribution': attribution,
    'source': source,
    'revision': ?revision,
    'references': references,
    'numbering': ?numbering,
    if (notes.isNotEmpty) 'notes': notes,
  };

  /// Reads the description from the first bytes of a pack file, or returns
  /// null if [start] is too short to hold it.
  static PackInfo? peek(Uint8List start) {
    if (start.length < 12 || latin1.decode(Uint8List.sublistView(start, 0, 8)) != _magic) {
      throw const FormatException('Not a CrispFolio pack');
    }
    final length = ByteData.sublistView(start).getUint32(8, Endian.little);
    if (12 + length > start.length) return null;
    final header = jsonDecode(utf8.decode(Uint8List.sublistView(start, 12, 12 + length)));
    return fromJson((header as Map<String, Object?>)['info'] as Map<String, Object?>);
  }

  static PackInfo fromJson(Map<String, Object?> j) => PackInfo(
    id: j['id'] as String,
    title: j['title'] as String,
    author: j['author'] as String?,
    edition: j['edition'] as String?,
    language: j['language'] as String,
    licence: Licence.parse(j['licence'] as String),
    attribution: j['attribution'] as String,
    source: j['source'] as String,
    revision: j['revision'] as String?,
    references: j['references'] as String? ?? 'plain',
    numbering: j['numbering'] as String?,
    notes: [...?(j['notes'] as List<Object?>?)?.cast<String>()],
  );
}
