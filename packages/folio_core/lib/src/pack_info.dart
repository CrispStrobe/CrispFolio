part of 'pack.dart';

/// The translator of texts that are old translations by people whose names nobody knows, as the Peshitta.
const unknownTranslator = 'Anonymous';

/// After the name of a translator that is only probable or a tradition.
const attributedTranslator = ' (attributed)';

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
    this.translator,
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

  /// Who translated the text, if it is a translation and its source says so. Several names have commas
  /// between them, and [attributedTranslator] follows one that is not certain.
  final String? translator;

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

  /// Text-only OCR/triage metrics for this volume, when loaded and measured.
  OcrQualityScore? get ocrQuality => ocrQualityScoreFor(id);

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
    'jrb',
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
    'translator': ?translator,
    'language': language,
    'licence': licence.id,
    'attribution': attribution,
    'source': source,
    'revision': ?revision,
    'references': references,
    'numbering': ?numbering,
    if (notes.isNotEmpty) 'notes': notes,
  };

  static final _safeId = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]*$');

  /// Reads the description from the first bytes of a pack file, or returns
  /// null if [start] is too short to hold it.
  static PackInfo? peek(Uint8List start) {
    if (start.length < 12 || latin1.decode(Uint8List.sublistView(start, 0, 8)) != _magic) {
      throw const FormatException('Not a CrispFolio pack');
    }
    final length = ByteData.sublistView(start).getUint32(8, Endian.little);
    if (12 + length > start.length) return null;
    final header = jsonDecode(utf8.decode(Uint8List.sublistView(start, 12, 12 + length)));
    if (header is! Map<String, Object?> || header['info'] is! Map<String, Object?>) {
      throw const FormatException('Not a CrispFolio pack');
    }
    return fromJson(header['info']! as Map<String, Object?>);
  }

  static PackInfo fromJson(Map<String, Object?> j) {
    final id = j['id'];
    if (id is! String || !_safeId.hasMatch(id) || id.contains('..')) {
      throw const FormatException('Invalid pack id');
    }
    final title = j['title'], language = j['language'], licence = j['licence'];
    final attribution = j['attribution'], source = j['source'];
    if (title is! String ||
        language is! String ||
        licence is! String ||
        attribution is! String ||
        source is! String) {
      throw const FormatException('Invalid pack metadata');
    }
    return PackInfo(
      id: id,
      title: title,
      author: j['author'] as String?,
      edition: j['edition'] as String?,
      translator: j['translator'] as String?,
      language: language,
      licence: Licence.parse(licence),
      attribution: attribution,
      source: source,
      revision: j['revision'] as String?,
      references: j['references'] as String? ?? 'plain',
      numbering: j['numbering'] as String?,
      notes: [...?(j['notes'] as List<Object?>?)?.cast<String>()],
    );
  }
}
