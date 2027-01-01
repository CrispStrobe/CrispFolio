import 'dart:convert';
import 'dart:typed_data';

import 'licence.dart';
import 'pack.dart';
import 'scholarly_identity.dart';
import 'search_scopes.dart';

/// One visible catalogue offer, without downloading or inspecting the text.
class CatalogueMetadataRow {
  const CatalogueMetadataRow(this.info, {this.collectionId});

  final PackInfo info;

  /// Null denotes a standalone catalogue offer, rather than a collection.
  final String? collectionId;
}

/// Lightweight identity/rights of an offer. The immutable metadata is fetched
/// only for export or saving revision pins, not for rendering a result count.
class CatalogueSelectionOffer {
  const CatalogueSelectionOffer(this.editionId, this.licence, this.metadata);

  final String editionId;
  final Licence licence;
  final CatalogueMetadataRow Function() metadata;
}

/// A frozen, rights-filtered selection of downloadable edition IDs. The first
/// eligible offer supplies its provenance when the same edition occurs in
/// several collection/work groups.
class CatalogueSelectionSnapshot {
  CatalogueSelectionSnapshot(
    Iterable<CatalogueMetadataRow> rows, {
    required bool forStore,
    required bool partial,
  }) : this.fromOffers(
         rows.map((row) => CatalogueSelectionOffer(row.info.id, row.info.licence, () => row)),
         forStore: forStore,
         partial: partial,
       );

  CatalogueSelectionSnapshot.fromOffers(
    Iterable<CatalogueSelectionOffer> offers, {
    required this.forStore,
    required this.partial,
  }) : _offers = List.unmodifiable(_uniqueOffers(offers, forStore));

  final bool forStore;
  final bool partial;
  final List<CatalogueSelectionOffer> _offers;

  static Iterable<CatalogueSelectionOffer> _uniqueOffers(
    Iterable<CatalogueSelectionOffer> offers,
    bool forStore,
  ) sync* {
    final seen = <String>{};
    final allowed = <String, bool>{};
    for (final offer in offers) {
      if (allowed.putIfAbsent(
            offer.licence.id,
            () => offer.licence.availableInCorpus(forStore: forStore),
          ) &&
          seen.add(offer.editionId)) {
        yield offer;
      }
    }
  }

  int get editionCount => _offers.length;

  late final List<String> editionIds = List.unmodifiable(_offers.map((offer) => offer.editionId));

  /// Fail closed if delayed metadata differs from the already counted offer.
  late final List<CatalogueMetadataRow> rows = List.unmodifiable([
    for (final offer in _offers) _verifiedMetadata(offer),
  ]);

  CatalogueMetadataRow _verifiedMetadata(CatalogueSelectionOffer offer) {
    final row = offer.metadata();
    if (row.info.id != offer.editionId ||
        row.info.licence.id != offer.licence.id ||
        !row.info.licence.availableInCorpus(forStore: forStore)) {
      throw StateError('Catalogue offer metadata changed: ${offer.editionId}');
    }
    return row;
  }

  /// Explicit IDs include offered but uninstalled editions; resolution reports
  /// these as missing until installed. Never silently persist a partial index.
  SearchScope toSearchScope(String name) {
    if (partial || editionCount == 0 || name.trim().isEmpty) {
      throw StateError('A complete nonempty named catalogue selection is required');
    }
    return SearchScope(
      id: '',
      name: name,
      editionIds: editionIds,
      pinnedRevisions: SearchScope.snapshotRevisions(editionIds, rows.map((r) => r.info)),
    );
  }
}

/// Stable column names for a spreadsheet or downstream research script.
const catalogueMetadataColumns = [
  'edition_id',
  'work_id',
  'author_id',
  'translation_id',
  'author',
  'title',
  'language',
  'edition',
  'translator',
  'collection_id',
  'source',
  'source_revision',
  'licence',
  'attribution',
  'references',
  'author_ambiguous',
];

/// Stable column names for author-level aggregate exports (`CAT-01`).
const catalogueAuthorMetadataColumns = [
  'author_id',
  'author',
  'author_ambiguous',
  'work_count',
  'edition_count',
  'languages',
  'licences',
  'collections',
];

/// Normalized, rights-filtered, deduplicated edition metadata row (`CAT-01`).
class CatalogueMetadataRecord {
  const CatalogueMetadataRecord({
    required this.editionId,
    required this.workId,
    required this.authorId,
    required this.translationId,
    required this.author,
    required this.title,
    required this.language,
    required this.edition,
    required this.translator,
    required this.collectionId,
    required this.source,
    required this.sourceRevision,
    required this.licence,
    required this.attribution,
    required this.references,
    required this.authorAmbiguous,
  });

  final String editionId;
  final String workId;
  final String authorId;
  final String translationId;
  final String? author;
  final String title;
  final String language;
  final String? edition;
  final String? translator;
  final String? collectionId;
  final String source;
  final String? sourceRevision;
  final String licence;
  final String attribution;
  final String references;
  final bool authorAmbiguous;

  List<String> get cells => [
    editionId,
    workId,
    authorId,
    translationId,
    author ?? '',
    title,
    language,
    edition ?? '',
    translator ?? '',
    collectionId ?? '',
    source,
    sourceRevision ?? '',
    licence,
    attribution,
    references,
    authorAmbiguous.toString(),
  ];

  Map<String, Object?> toJson({bool partial = false}) => {
    'scope': 'edition',
    'index_partial': partial,
    'edition_id': editionId,
    'work_id': workId,
    'author_id': authorId,
    'translation_id': translationId,
    'author': author,
    'title': title,
    'language': language,
    'edition': edition,
    'translator': translator,
    'collection_id': collectionId,
    'source': source,
    'source_revision': sourceRevision,
    'licence': licence,
    'attribution': attribution,
    'references': references,
    'author_ambiguous': authorAmbiguous,
  };
}

/// Aggregated author summary derived solely from filtered visible offers (`CAT-01`).
class CatalogueAuthorAggregate {
  const CatalogueAuthorAggregate({
    required this.authorId,
    required this.author,
    required this.authorAmbiguous,
    required this.workCount,
    required this.editionCount,
    required this.languages,
    required this.licences,
    required this.collections,
  });

  final String authorId;
  final String? author;
  final bool authorAmbiguous;
  final int workCount;
  final int editionCount;
  final List<String> languages;
  final List<String> licences;
  final List<String> collections;

  List<String> get cells => [
    authorId,
    author ?? '',
    authorAmbiguous.toString(),
    workCount.toString(),
    editionCount.toString(),
    languages.join('; '),
    licences.join('; '),
    collections.join('; '),
  ];

  Map<String, Object?> toJson({bool partial = false}) => {
    'scope': 'author',
    'index_partial': partial,
    'author_id': authorId,
    'author': author,
    'author_ambiguous': authorAmbiguous,
    'work_count': workCount,
    'edition_count': editionCount,
    'languages': languages,
    'licences': licences,
    'collections': collections,
  };
}

final _formulaStart = RegExp(r'^[\s\uFEFF]*[=+\-@]|^[\t\r\n]');
final _quotedCell = RegExp(r'["\t\r\n]');
final _invalidXmlChars = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]');

String _spreadsheetSafe(String value) => _formulaStart.hasMatch(value) ? "'$value" : value;

String _tsvCell(String value) {
  // Spreadsheet software may evaluate formula-like text even in quoted cells.
  // Prefix only potentially active values; otherwise retain the source verbatim.
  final safe = _spreadsheetSafe(value);
  return _quotedCell.hasMatch(safe) ? '"${safe.replaceAll('"', '""')}"' : safe;
}

String? _nonEmpty(String? value) => value == null || value.isEmpty ? null : value;

/// Returns rights-filtered, deduplicated edition metadata records in input order.
List<CatalogueMetadataRecord> catalogueMetadataRecords(
  Iterable<CatalogueMetadataRow> rows, {
  required bool forStore,
}) {
  final out = <CatalogueMetadataRecord>[];
  final seen = <String>{};
  for (final row in rows) {
    final info = row.info;
    if (!info.licence.availableInCorpus(forStore: forStore)) continue;
    final identity = ScholarlyIdentity.fromPackInfo(info);
    final record = CatalogueMetadataRecord(
      editionId: identity.editionId,
      workId: identity.workId,
      authorId: identity.authorId,
      translationId: identity.translationId,
      author: _nonEmpty(info.author),
      title: info.title,
      language: info.language,
      edition: _nonEmpty(info.edition),
      translator: _nonEmpty(info.translator),
      collectionId: _nonEmpty(row.collectionId),
      source: info.source,
      sourceRevision: _nonEmpty(info.revision),
      licence: info.licence.id,
      attribution: info.attribution,
      references: info.references,
      authorAmbiguous: identity.ambiguousAuthor,
    );
    final key = record.cells.map(_tsvCell).join('\t');
    if (seen.add(key)) out.add(record);
  }
  return out;
}

/// Aggregates deduplicated visible offers by author in first-seen order (`CAT-01`).
List<CatalogueAuthorAggregate> catalogueAuthorAggregates(
  Iterable<CatalogueMetadataRow> rows, {
  required bool forStore,
}) {
  final records = catalogueMetadataRecords(rows, forStore: forStore);
  final order = <(String, String?, bool)>[];
  final worksBy = <(String, String?, bool), Set<String>>{};
  final editionsBy = <(String, String?, bool), Set<String>>{};
  final languagesBy = <(String, String?, bool), Set<String>>{};
  final licencesBy = <(String, String?, bool), Set<String>>{};
  final collectionsBy = <(String, String?, bool), Set<String>>{};

  for (final r in records) {
    final key = (r.authorId, r.authorAmbiguous ? r.author : null, r.authorAmbiguous);
    if (!worksBy.containsKey(key)) {
      order.add(key);
      worksBy[key] = <String>{};
      editionsBy[key] = <String>{};
      languagesBy[key] = <String>{};
      licencesBy[key] = <String>{};
      collectionsBy[key] = <String>{};
    }
    worksBy[key]!.add(r.workId);
    editionsBy[key]!.add(r.editionId);
    if (r.language.isNotEmpty) languagesBy[key]!.add(r.language);
    licencesBy[key]!.add(r.licence);
    if (r.collectionId != null) collectionsBy[key]!.add(r.collectionId!);
  }

  final labelBy = <(String, String?, bool), String?>{};
  for (final r in records) {
    final key = (r.authorId, r.authorAmbiguous ? r.author : null, r.authorAmbiguous);
    labelBy.putIfAbsent(key, () => r.author);
  }

  return [
    for (final key in order)
      CatalogueAuthorAggregate(
        authorId: key.$1,
        author: labelBy[key],
        authorAmbiguous: key.$3,
        workCount: worksBy[key]!.length,
        editionCount: editionsBy[key]!.length,
        languages: languagesBy[key]!.toList()..sort(),
        licences: licencesBy[key]!.toList()..sort(),
        collections: collectionsBy[key]!.toList()..sort(),
      ),
  ];
}

/// Exports the caller's filtered offers in their original order as UTF-8-ready TSV.
///
/// Unknown values are empty. Identical rows are deduplicated; editions and
/// differing source/collection records remain distinct. The rights gate also
/// applies here so a store export cannot accidentally include open-build-only
/// metadata. No text payloads or network requests are involved.
String exportCatalogueMetadataTsv(Iterable<CatalogueMetadataRow> rows, {required bool forStore}) {
  final out = StringBuffer()..writeln(catalogueMetadataColumns.join('\t'));
  for (final record in catalogueMetadataRecords(rows, forStore: forStore)) {
    out.writeln(record.cells.map(_tsvCell).join('\t'));
  }
  return out.toString();
}

/// Exports filtered visible offers as UTF-8 JSON Lines (`CAT-01`).
///
/// Unknown values are explicit JSON `null`; each row records its `scope` and
/// whether the underlying catalogue index was `index_partial`.
String exportCatalogueMetadataJsonl(
  Iterable<CatalogueMetadataRow> rows, {
  required bool forStore,
  bool partial = false,
}) {
  final out = StringBuffer();
  for (final record in catalogueMetadataRecords(rows, forStore: forStore)) {
    out.writeln(jsonEncode(record.toJson(partial: partial)));
  }
  return out.toString();
}

/// Exports author-level aggregate counts for filtered offers as TSV (`CAT-01`).
String exportCatalogueAuthorMetadataTsv(
  Iterable<CatalogueMetadataRow> rows, {
  required bool forStore,
}) {
  final out = StringBuffer()..writeln(catalogueAuthorMetadataColumns.join('\t'));
  for (final aggregate in catalogueAuthorAggregates(rows, forStore: forStore)) {
    out.writeln(aggregate.cells.map(_tsvCell).join('\t'));
  }
  return out.toString();
}

/// Exports author-level aggregate counts for filtered offers as JSONL (`CAT-01`).
String exportCatalogueAuthorMetadataJsonl(
  Iterable<CatalogueMetadataRow> rows, {
  required bool forStore,
  bool partial = false,
}) {
  final out = StringBuffer();
  for (final aggregate in catalogueAuthorAggregates(rows, forStore: forStore)) {
    out.writeln(jsonEncode(aggregate.toJson(partial: partial)));
  }
  return out.toString();
}

/// Exports filtered offers as a pure-Dart OOXML `.xlsx` workbook (`CAT-01`).
///
/// Includes three worksheets:
/// 1. `Editions` — deduplicated visible edition rows (formula-neutralized).
/// 2. `Authors` — author-level aggregate counts across those filtered editions.
/// 3. `Info` — scope, corpus tier (`store`/`open`), counts, and partial-index flag.
Uint8List exportCatalogueMetadataXlsx(
  Iterable<CatalogueMetadataRow> rows, {
  required bool forStore,
  bool partial = false,
}) {
  final editions = catalogueMetadataRecords(rows, forStore: forStore);
  final authors = catalogueAuthorAggregates(rows, forStore: forStore);

  final editionSheet = _xlsxWorksheet([
    [for (final col in catalogueMetadataColumns) _XlsxCell.text(col)],
    for (final r in editions) [for (final cell in r.cells) _XlsxCell.text(cell)],
  ]);

  final authorSheet = _xlsxWorksheet([
    [for (final col in catalogueAuthorMetadataColumns) _XlsxCell.text(col)],
    for (final a in authors)
      [
        _XlsxCell.text(a.authorId),
        _XlsxCell.text(a.author ?? ''),
        _XlsxCell.text(a.authorAmbiguous.toString()),
        _XlsxCell.number(a.workCount),
        _XlsxCell.number(a.editionCount),
        _XlsxCell.text(a.languages.join('; ')),
        _XlsxCell.text(a.licences.join('; ')),
        _XlsxCell.text(a.collections.join('; ')),
      ],
  ]);

  final infoSheet = _xlsxWorksheet([
    [_XlsxCell.text('field'), _XlsxCell.text('value')],
    [_XlsxCell.text('row_scope'), _XlsxCell.text('filtered_visible_offers')],
    [_XlsxCell.text('corpus_tier'), _XlsxCell.text(forStore ? 'store' : 'open')],
    [_XlsxCell.text('index_partial'), _XlsxCell.text(partial.toString())],
    if (partial)
      [
        _XlsxCell.text('warning'),
        _XlsxCell.text(
          'Some collection indexes were still loading when this export was generated; results may be incomplete.',
        ),
      ],
    [_XlsxCell.text('edition_rows'), _XlsxCell.number(editions.length)],
    [_XlsxCell.text('author_rows'), _XlsxCell.number(authors.length)],
  ]);

  return _storeZip({
    '[Content_Types].xml': utf8.encode(_xlsxContentTypes),
    '_rels/.rels': utf8.encode(_xlsxRootRels),
    'xl/workbook.xml': utf8.encode(_xlsxWorkbook),
    'xl/_rels/workbook.xml.rels': utf8.encode(_xlsxWorkbookRels),
    'xl/worksheets/sheet1.xml': utf8.encode(editionSheet),
    'xl/worksheets/sheet2.xml': utf8.encode(authorSheet),
    'xl/worksheets/sheet3.xml': utf8.encode(infoSheet),
  });
}

class _XlsxCell {
  const _XlsxCell.text(this.stringValue) : numberValue = null;
  const _XlsxCell.number(this.numberValue) : stringValue = null;
  final String? stringValue;
  final int? numberValue;
}

String _xmlEscape(String value) => value
    .replaceAll(_invalidXmlChars, '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

String _xlsxColRef(int index) {
  var n = index + 1;
  final chars = <int>[];
  while (n > 0) {
    final rem = (n - 1) % 26;
    chars.add(65 + rem);
    n = (n - 1) ~/ 26;
  }
  return String.fromCharCodes(chars.reversed);
}

String _xlsxWorksheet(List<List<_XlsxCell>> rows) {
  final out = StringBuffer(
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>',
  );
  for (var r = 0; r < rows.length; r++) {
    final rowNum = r + 1;
    out.write('<row r="$rowNum">');
    final cells = rows[r];
    for (var c = 0; c < cells.length; c++) {
      final ref = '${_xlsxColRef(c)}$rowNum';
      final cell = cells[c];
      if (cell.numberValue != null) {
        out.write('<c r="$ref" t="n"><v>${cell.numberValue}</v></c>');
      } else {
        final safe = _spreadsheetSafe(cell.stringValue ?? '');
        if (safe.isEmpty) {
          out.write('<c r="$ref" t="inlineStr"><is><t/></is></c>');
        } else {
          final preserve =
              safe.startsWith(' ') ||
              safe.endsWith(' ') ||
              safe.contains('\n') ||
              safe.contains('\t');
          final attr = preserve ? ' xml:space="preserve"' : '';
          out.write('<c r="$ref" t="inlineStr"><is><t$attr>${_xmlEscape(safe)}</t></is></c>');
        }
      }
    }
    out.write('</row>');
  }
  out.write('</sheetData></worksheet>');
  return out.toString();
}

const _xlsxContentTypes =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
    '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
    '<Default Extension="xml" ContentType="application/xml"/>'
    '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
    '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
    '<Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
    '<Override PartName="/xl/worksheets/sheet3.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
    '</Types>';

const _xlsxRootRels =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
    '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
    '</Relationships>';

const _xlsxWorkbook =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
    '<sheets>'
    '<sheet name="Editions" sheetId="1" r:id="rId1"/>'
    '<sheet name="Authors" sheetId="2" r:id="rId2"/>'
    '<sheet name="Info" sheetId="3" r:id="rId3"/>'
    '</sheets>'
    '</workbook>';

const _xlsxWorkbookRels =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
    '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
    '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/>'
    '<Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet3.xml"/>'
    '</Relationships>';

final Uint32List _crc32Table = () {
  final table = Uint32List(256);
  for (var i = 0; i < 256; i++) {
    var c = i;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1);
    }
    table[i] = c;
  }
  return table;
}();

int _crc32(List<int> bytes) {
  var c = 0xFFFFFFFF;
  for (final b in bytes) {
    c = _crc32Table[(c ^ b) & 0xFF] ^ (c >>> 8);
  }
  return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

/// Minimal standards-compliant STORE-method ZIP writer (zero external dependencies).
Uint8List _storeZip(Map<String, List<int>> entries) {
  final body = BytesBuilder(copy: false);
  final central = BytesBuilder(copy: false);
  var count = 0;

  void write16(BytesBuilder b, int v) => b.add([v & 0xFF, (v >> 8) & 0xFF]);
  void write32(BytesBuilder b, int v) =>
      b.add([v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF, (v >> 24) & 0xFF]);

  for (final entry in entries.entries) {
    final nameBytes = utf8.encode(entry.key);
    final data = entry.value;
    final crc = _crc32(data);
    final offset = body.length;

    // Local file header (PK\x03\x04), UTF-8 flag (0x0800), method 0 (STORE).
    write32(body, 0x04034b50);
    write16(body, 20);
    write16(body, 0x0800);
    write16(body, 0);
    write16(body, 0);
    write16(body, 0);
    write32(body, crc);
    write32(body, data.length);
    write32(body, data.length);
    write16(body, nameBytes.length);
    write16(body, 0);
    body.add(nameBytes);
    body.add(data);

    // Central directory header (PK\x01\x02).
    write32(central, 0x02014b50);
    write16(central, 20);
    write16(central, 20);
    write16(central, 0x0800);
    write16(central, 0);
    write16(central, 0);
    write16(central, 0);
    write32(central, crc);
    write32(central, data.length);
    write32(central, data.length);
    write16(central, nameBytes.length);
    write16(central, 0);
    write16(central, 0);
    write16(central, 0);
    write16(central, 0);
    write32(central, 0);
    write32(central, offset);
    central.add(nameBytes);
    count++;
  }

  final centralOffset = body.length;
  final centralBytes = central.toBytes();
  body.add(centralBytes);

  // End of central directory record (PK\x05\x06).
  write32(body, 0x06054b50);
  write16(body, 0);
  write16(body, 0);
  write16(body, count);
  write16(body, count);
  write32(body, centralBytes.length);
  write32(body, centralOffset);
  write16(body, 0);

  return body.toBytes();
}
