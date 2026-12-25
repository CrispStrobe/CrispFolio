import 'rights.dart';

/// Standard bibliographic catalogues for incunabula and early printed books
/// (`docs/MEDIEVAL_SOURCES.md` §2).
///
/// Link-outs only: CrispFolio never mirrors restricted catalogue databases.
enum BibliographicCatalogue {
  /// Gesamtkatalog der Wiegendrucke (GW).
  gw,

  /// Incunabula Short Title Catalogue (ISTC).
  istc,

  /// Verzeichnis der im deutschen Sprachbereich erschienenen Drucke des 16. Jh.
  vd16,

  /// Verzeichnis der im deutschen Sprachraum erschienenen Drucke des 17. Jh.
  vd17,

  /// Verzeichnis der im deutschen Sprachraum erschienenen Drucke des 18. Jh.
  vd18,

  /// Bayerische Staatsbibliothek Inkunabelkatalog (BSB-Ink).
  bsbInk,

  /// Universal Short Title Catalogue (USTC).
  ustc,
}

final _gwNumeric = RegExp(r'^(?:GW\s*)?(\d{4,6}[a-z]?)$', caseSensitive: false);
final _gwManuscriptOrder = RegExp(r'^(?:GW\s*)?(M\d{4,6}[a-z]?)$', caseSensitive: false);
final _istcPattern = RegExp(r'^i[a-z]\d{8}[a-z]?$', caseSensitive: false);
final _vd16Pattern = RegExp(r'^(?:VD16\s+)?([A-Z]{1,3}\s+\d{1,6})$', caseSensitive: false);
final _vd17Pattern = RegExp(r'^(?:VD17\s+)?(\d{1,3}:\d{5,8}[0-9Xx])$', caseSensitive: false);
final _vd18Pattern = RegExp(r'^(?:VD18\s+)?(\d{7,10}(?:-\d{3})?)$', caseSensitive: false);
final _bsbInkPattern = RegExp(r'^(?:BSB-Ink\s+)?([A-Z]-\d{1,5}(?:\.\d+)?)$', caseSensitive: false);
final _ustcPattern = RegExp(r'^(?:USTC\s+)?(\d{5,8})$', caseSensitive: false);

/// Normalizes a catalogue identifier for deduplication and link-out building.
String normaliseCatalogueId(BibliographicCatalogue catalogue, String rawId) {
  final trimmed = rawId.trim().replaceAll(RegExp(r'\s+'), ' ');
  switch (catalogue) {
    case BibliographicCatalogue.gw:
      final ms = _gwManuscriptOrder.firstMatch(trimmed);
      if (ms != null) return ms[1]!.toUpperCase();
      final num = _gwNumeric.firstMatch(trimmed);
      if (num != null) return num[1]!.padLeft(5, '0');
      throw FormatException('Invalid GW identifier "$rawId" (expected e.g. M32587 or 09123)');
    case BibliographicCatalogue.istc:
      final clean = trimmed.toLowerCase();
      if (!_istcPattern.hasMatch(clean)) {
        throw FormatException('Invalid ISTC identifier "$rawId" (expected e.g. ip00496000)');
      }
      return clean;
    case BibliographicCatalogue.vd16:
      final m = _vd16Pattern.firstMatch(trimmed);
      if (m == null) {
        throw FormatException(
          'Invalid VD16 identifier "$rawId" (expected e.g. N 1549 or ZV 11234)',
        );
      }
      return m[1]!.toUpperCase();
    case BibliographicCatalogue.vd17:
      final m = _vd17Pattern.firstMatch(trimmed);
      if (m == null) {
        throw FormatException('Invalid VD17 identifier "$rawId" (expected e.g. 23:234567X)');
      }
      return m[1]!.toUpperCase();
    case BibliographicCatalogue.vd18:
      final m = _vd18Pattern.firstMatch(trimmed);
      if (m == null) {
        throw FormatException('Invalid VD18 identifier "$rawId" (expected e.g. 10234567)');
      }
      return m[1]!;
    case BibliographicCatalogue.bsbInk:
      final m = _bsbInkPattern.firstMatch(trimmed);
      if (m == null) {
        throw FormatException('Invalid BSB-Ink identifier "$rawId" (expected e.g. P-387)');
      }
      return m[1]!.toUpperCase();
    case BibliographicCatalogue.ustc:
      final m = _ustcPattern.firstMatch(trimmed);
      if (m == null) {
        throw FormatException('Invalid USTC identifier "$rawId" (expected numeric ID)');
      }
      return m[1]!;
  }
}

/// Builds a discovery link-out URL for [gwId] at the Gesamtkatalog der
/// Wiegendrucke (GW).
Uri gwLinkOut(String gwId) {
  final id = normaliseCatalogueId(BibliographicCatalogue.gw, gwId);
  final doc = id.startsWith('M') ? id : 'GW$id';
  return Uri.https('www.gesamtkatalogderwiegendrucke.de', '/docs/$doc.htm');
}

/// Builds a discovery link-out URL for [istcId] at CERL/British Library ISTC.
Uri istcLinkOut(String istcId) {
  final id = normaliseCatalogueId(BibliographicCatalogue.istc, istcId);
  return Uri.https('data.cerl.org', '/istc/$id');
}

/// Builds a discovery link-out URL for [vd16Id] at Gateway Bayern (VD16).
Uri vd16LinkOut(String vd16Id) {
  final id = normaliseCatalogueId(BibliographicCatalogue.vd16, vd16Id);
  return Uri.https('gateway-bayern.de', '/VD16 $id');
}

/// Builds a discovery link-out URL for [vd17Id] at K10plus (VD17).
Uri vd17LinkOut(String vd17Id) {
  final id = normaliseCatalogueId(BibliographicCatalogue.vd17, vd17Id);
  return Uri.https('kxp.k10plus.de', '/DB=1.28/CMD', {
    'ACT': 'SRCHA',
    'IKT': '8079',
    'TRM': "'$id'",
  });
}

/// Builds a discovery link-out URL for [vd18Id] at K10plus (VD18).
Uri vd18LinkOut(String vd18Id) {
  final id = normaliseCatalogueId(BibliographicCatalogue.vd18, vd18Id);
  return Uri.https('kxp.k10plus.de', '/DB=1.65/CMD', {
    'ACT': 'SRCHA',
    'IKT': '8079',
    'TRM': "'VD18 $id'",
  });
}

/// Builds a discovery link-out URL for [bsbInkId] at BSB-Ink.
Uri bsbInkLinkOut(String bsbInkId) {
  final id = normaliseCatalogueId(BibliographicCatalogue.bsbInk, bsbInkId);
  return Uri.https('inkunabeln.digitale-sammlungen.de', '/Ausgabe/$id.html');
}

/// Builds a discovery link-out URL for [ustcId] at USTC.
Uri ustcLinkOut(String ustcId) {
  final id = normaliseCatalogueId(BibliographicCatalogue.ustc, ustcId);
  return Uri.https('www.ustc.ac.uk', '/editions/$id');
}

/// Builds the canonical discovery link-out URL for any supported
/// [BibliographicCatalogue].
Uri bibliographicLinkOut(BibliographicCatalogue catalogue, String id) => switch (catalogue) {
  BibliographicCatalogue.gw => gwLinkOut(id),
  BibliographicCatalogue.istc => istcLinkOut(id),
  BibliographicCatalogue.vd16 => vd16LinkOut(id),
  BibliographicCatalogue.vd17 => vd17LinkOut(id),
  BibliographicCatalogue.vd18 => vd18LinkOut(id),
  BibliographicCatalogue.bsbInk => bsbInkLinkOut(id),
  BibliographicCatalogue.ustc => ustcLinkOut(id),
};

/// Historical imprint date interval (preserving uncertainty, e.g. `c. 1495` or
/// `1485–1490`).
class ImprintRange {
  const ImprintRange({this.yearFrom, this.yearTo, this.uncertain = false});

  final int? yearFrom;
  final int? yearTo;
  final bool uncertain;

  String get display {
    final prefix = uncertain ? 'c. ' : '';
    if (yearFrom != null && yearTo != null && yearFrom != yearTo) {
      return '$prefix$yearFrom–$yearTo';
    }
    final single = yearFrom ?? yearTo;
    return single == null ? 'undated' : '$prefix$single';
  }

  Map<String, Object?> toJson() => {
    'yearFrom': ?yearFrom,
    'yearTo': ?yearTo,
    if (uncertain) 'uncertain': true,
  };

  static ImprintRange fromJson(Map<String, Object?> j) => ImprintRange(
    yearFrom: j['yearFrom'] as int?,
    yearTo: j['yearTo'] as int?,
    uncertain: j['uncertain'] as bool? ?? false,
  );
}

/// An incunable or early-modern printed edition (`MED-03`).
///
/// Represents an abstract typographic edition/issue, distinct from any
/// individual physical copy or holding ([PhysicalCopyRecord]).
class EditionRecord {
  EditionRecord({
    required this.editionId,
    required this.workId,
    required this.title,
    required this.author,
    this.printer = '',
    this.place = '',
    this.imprint,
    this.issueOrState = '',
    this.extent = '',
    Map<BibliographicCatalogue, String> catalogueIds = const {},
    this.provenanceSources = const [],
  }) : catalogueIds = Map.unmodifiable({
         for (final MapEntry(:key, :value) in catalogueIds.entries)
           key: normaliseCatalogueId(key, value),
       }) {
    if (editionId.trim().isEmpty) {
      throw const FormatException('EditionRecord.editionId must not be empty');
    }
  }

  final String editionId;
  final String workId;
  final String title;
  final String author;
  final String printer;
  final String place;
  final ImprintRange? imprint;
  final String issueOrState;
  final String extent;
  final Map<BibliographicCatalogue, String> catalogueIds;

  /// Independent provenance statements for where the bibliographic facts came
  /// from (e.g. colophon transcription, BSB CC0 metadata, institutional OPAC).
  final List<String> provenanceSources;

  /// Discovery link-outs for every catalogue identifier on this edition.
  Map<BibliographicCatalogue, Uri> get linkOuts => {
    for (final MapEntry(:key, :value) in catalogueIds.entries)
      key: bibliographicLinkOut(key, value),
  };

  Map<String, Object?> toJson() => {
    'editionId': editionId,
    'workId': workId,
    'title': title,
    'author': author,
    if (printer.isNotEmpty) 'printer': printer,
    if (place.isNotEmpty) 'place': place,
    if (imprint != null) 'imprint': imprint!.toJson(),
    if (issueOrState.isNotEmpty) 'issueOrState': issueOrState,
    if (extent.isNotEmpty) 'extent': extent,
    if (catalogueIds.isNotEmpty)
      'catalogueIds': {for (final e in catalogueIds.entries) e.key.name: e.value},
    if (provenanceSources.isNotEmpty) 'provenanceSources': provenanceSources,
  };

  static EditionRecord fromJson(Map<String, Object?> j) {
    final rawIds = j['catalogueIds'] as Map<String, Object?>? ?? const {};
    final ids = <BibliographicCatalogue, String>{};
    for (final MapEntry(:key, :value) in rawIds.entries) {
      if (value is! String) continue;
      final cat = BibliographicCatalogue.values.firstWhere(
        (c) => c.name == key,
        orElse: () => throw FormatException('Unknown bibliographic catalogue "$key"'),
      );
      ids[cat] = value;
    }
    return EditionRecord(
      editionId: j['editionId'] as String? ?? '',
      workId: j['workId'] as String? ?? '',
      title: j['title'] as String? ?? '',
      author: j['author'] as String? ?? '',
      printer: j['printer'] as String? ?? '',
      place: j['place'] as String? ?? '',
      imprint: j['imprint'] is Map<String, Object?>
          ? ImprintRange.fromJson(j['imprint']! as Map<String, Object?>)
          : null,
      issueOrState: j['issueOrState'] as String? ?? '',
      extent: j['extent'] as String? ?? '',
      catalogueIds: ids,
      provenanceSources: [...?(j['provenanceSources'] as List<Object?>?)?.cast<String>()],
    );
  }
}

/// One physical copy / holding of an [EditionRecord] (`MED-03`).
///
/// Tracks copy-specific foliation, missing leaves, handwritten annotations,
/// provenance, digital facsimile links, and copy-specific image rights
/// independently of the shared edition record.
class PhysicalCopyRecord {
  PhysicalCopyRecord({
    required this.copyId,
    required this.editionId,
    required this.repository,
    required this.shelfmark,
    this.digitalSourceId = '',
    this.manifestUrl = '',
    this.recordUrl = '',
    this.foliation = '',
    this.missingLeaves = const [],
    this.handwrittenAdditions = const [],
    this.provenance = '',
    this.imageRightsStatus = RightsStatus.amber,
  }) {
    if (copyId.trim().isEmpty || editionId.trim().isEmpty) {
      throw const FormatException('PhysicalCopyRecord requires non-empty copyId and editionId');
    }
  }

  final String copyId;
  final String editionId;
  final String repository;
  final String shelfmark;
  final String digitalSourceId;
  final String manifestUrl;
  final String recordUrl;
  final String foliation;
  final List<String> missingLeaves;
  final List<String> handwrittenAdditions;
  final String provenance;

  /// Copy-specific image clearance state: one holding of an edition may be PDM
  /// (`green`) while another holding of the same edition is `amber` or `red`.
  final RightsStatus imageRightsStatus;

  bool get hasDigitalFacsimile =>
      manifestUrl.trim().isNotEmpty || digitalSourceId.trim().isNotEmpty;

  Map<String, Object?> toJson() => {
    'copyId': copyId,
    'editionId': editionId,
    'repository': repository,
    'shelfmark': shelfmark,
    if (digitalSourceId.isNotEmpty) 'digitalSourceId': digitalSourceId,
    if (manifestUrl.isNotEmpty) 'manifestUrl': manifestUrl,
    if (recordUrl.isNotEmpty) 'recordUrl': recordUrl,
    if (foliation.isNotEmpty) 'foliation': foliation,
    if (missingLeaves.isNotEmpty) 'missingLeaves': missingLeaves,
    if (handwrittenAdditions.isNotEmpty) 'handwrittenAdditions': handwrittenAdditions,
    if (provenance.isNotEmpty) 'provenance': provenance,
    'imageRightsStatus': imageRightsStatus.name,
  };

  static PhysicalCopyRecord fromJson(Map<String, Object?> j) {
    final statusName = j['imageRightsStatus'] as String? ?? 'amber';
    final status = RightsStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => throw FormatException('Unknown rights status "$statusName"'),
    );
    return PhysicalCopyRecord(
      copyId: j['copyId'] as String? ?? '',
      editionId: j['editionId'] as String? ?? '',
      repository: j['repository'] as String? ?? '',
      shelfmark: j['shelfmark'] as String? ?? '',
      digitalSourceId: j['digitalSourceId'] as String? ?? '',
      manifestUrl: j['manifestUrl'] as String? ?? '',
      recordUrl: j['recordUrl'] as String? ?? '',
      foliation: j['foliation'] as String? ?? '',
      missingLeaves: [...?(j['missingLeaves'] as List<Object?>?)?.cast<String>()],
      handwrittenAdditions: [...?(j['handwrittenAdditions'] as List<Object?>?)?.cast<String>()],
      provenance: j['provenance'] as String? ?? '',
      imageRightsStatus: status,
    );
  }
}

/// Crosswalk linking independently sourced [EditionRecord]s to multiple
/// [PhysicalCopyRecord]s without collapsing distinct holdings or inflating
/// copy counts into work/edition counts (`MED-03`).
class EditionCrosswalk {
  EditionCrosswalk();

  final Map<String, EditionRecord> _editions = {};
  final Map<String, PhysicalCopyRecord> _copies = {};

  Iterable<EditionRecord> get editions => _editions.values;
  Iterable<PhysicalCopyRecord> get copies => _copies.values;

  void addEdition(EditionRecord edition) {
    // Reject conflicting catalogue ID collisions across different edition IDs.
    for (final MapEntry(:key, :value) in edition.catalogueIds.entries) {
      final existing = findByCatalogueId(key, value);
      if (existing != null && existing.editionId != edition.editionId) {
        throw FormatException(
          'Catalogue ID ${key.name}:$value already belongs to edition "${existing.editionId}"',
        );
      }
    }
    _editions[edition.editionId] = edition;
  }

  void addCopy(PhysicalCopyRecord copy) {
    if (!_editions.containsKey(copy.editionId)) {
      throw FormatException(
        'Cannot register copy "${copy.copyId}": unknown edition "${copy.editionId}"',
      );
    }
    if (_copies.containsKey(copy.copyId)) {
      throw FormatException('Duplicate copyId "${copy.copyId}"');
    }
    _copies[copy.copyId] = copy;
  }

  EditionRecord? edition(String editionId) => _editions[editionId];

  EditionRecord? findByCatalogueId(BibliographicCatalogue catalogue, String rawId) {
    final norm = normaliseCatalogueId(catalogue, rawId);
    for (final e in _editions.values) {
      if (e.catalogueIds[catalogue] == norm) return e;
    }
    return null;
  }

  /// All physical copies recorded for [editionId].
  List<PhysicalCopyRecord> copiesOf(String editionId) => [
    for (final c in _copies.values)
      if (c.editionId == editionId) c,
  ];

  /// Only copies of [editionId] whose images are explicitly cleared (`green`).
  List<PhysicalCopyRecord> clearedCopiesOf(String editionId) => [
    for (final c in copiesOf(editionId))
      if (c.imageRightsStatus == RightsStatus.green) c,
  ];

  /// Distinct counts so holdings/scans are never conflated with editions or works.
  ({int workCount, int editionCount, int copyCount, int digitisedCopyCount, int clearedCopyCount})
  get counts => (
    workCount: {for (final e in _editions.values) e.workId}.length,
    editionCount: _editions.length,
    copyCount: _copies.length,
    digitisedCopyCount: _copies.values.where((c) => c.hasDigitalFacsimile).length,
    clearedCopyCount: _copies.values.where((c) => c.imageRightsStatus == RightsStatus.green).length,
  );

  Map<String, Object?> toJson() => {
    'version': 1,
    'editions': [for (final e in _editions.values) e.toJson()],
    'copies': [for (final c in _copies.values) c.toJson()],
  };

  static EditionCrosswalk fromJson(Map<String, Object?> j) {
    final cw = EditionCrosswalk();
    final rawEditions = j['editions'];
    final rawCopies = j['copies'];
    if (rawEditions is! List || rawCopies is! List) {
      throw const FormatException('EditionCrosswalk JSON requires "editions" and "copies" lists');
    }
    for (final item in rawEditions) {
      if (item is! Map<String, Object?>) {
        throw const FormatException('Edition entry must be a JSON object');
      }
      cw.addEdition(EditionRecord.fromJson(item));
    }
    for (final item in rawCopies) {
      if (item is! Map<String, Object?>) {
        throw const FormatException('Copy entry must be a JSON object');
      }
      cw.addCopy(PhysicalCopyRecord.fromJson(item));
    }
    return cw;
  }
}
