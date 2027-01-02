/// Guided structured query builder over CrispFolio's [Query] AST and
/// formula-safe TSV / OOXML `.xlsx` search-result exporter (`CAT-09`).
///
/// Pure Dart, no `dart:io`, zero external dependencies.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'edition_citation.dart';
import 'pack.dart';
import 'query.dart';

/// Target layer/matching mode for one term in [GuidedQuerySpec].
enum QueryTermField {
  /// Folded surface form (diacritics/case optional).
  form,

  /// Exact surface spelling (`text=...`).
  exact,

  /// Dictionary lemma layer (`lemma:...`).
  lemma,

  /// Morphological root layer (`root:...`).
  root,
}

/// How multiple terms in [GuidedQuerySpec] combine.
enum QueryProximityMode {
  /// All terms must occur in the same passage (in any order).
  samePassage,

  /// Terms must occur in order with at most [GuidedQuerySpec.maxGap] words between them
  /// (`"t1 ..N t2"` — also matches across passage and page boundaries).
  orderedProximity,

  /// Terms must occur within [GuidedQuerySpec.maxGap] words in either order
  /// (`t1 NEAR/N t2`).
  unorderedProximity,
}

/// One structured term in a [GuidedQuerySpec] (`CAT-09`).
class GuidedQueryTerm {
  const GuidedQueryTerm({
    required this.alternatives,
    this.field = QueryTermField.form,
    this.wildcardPrefix = false,
    this.wildcardSuffix = false,
    this.cliticAware = false,
    this.negated = false,
  });

  /// One or more alternative readings for this term slot (joined with `|`).
  final List<String> alternatives;
  final QueryTermField field;
  final bool wildcardPrefix;
  final bool wildcardSuffix;

  /// When true on an Arabic surface-form query, expands each alternative with
  /// common proclitics (`ال`, `و`, `وال`, `ف`, `فال`, `ب`, `بال`, `ل`, `لل`,
  /// `ك`, `كال`) while keeping the original token first.
  final bool cliticAware;
  final bool negated;

  bool get isEmpty => alternatives.every((a) => a.trim().isEmpty);

  /// Compiles this term slot into CrispFolio [Query] syntax.
  String compile({bool allowNegation = true}) {
    final expanded = <String>[];
    final seen = <String>{};
    for (final raw in alternatives) {
      final clean = raw.trim();
      if (clean.isEmpty) continue;
      final base = _applyWildcards(clean);
      if (seen.add(base)) expanded.add(base);
      if (cliticAware && field == QueryTermField.form && _hasArabic(clean)) {
        for (final variant in expandArabicClitics(clean)) {
          final w = _applyWildcards(variant);
          if (seen.add(w)) expanded.add(w);
        }
      }
    }
    if (expanded.isEmpty) return '';
    final joined = expanded.join('|');
    final prefixed = switch (field) {
      QueryTermField.form => joined,
      QueryTermField.exact => 'text=$joined',
      QueryTermField.lemma => 'lemma:$joined',
      QueryTermField.root => 'root:$joined',
    };
    return (allowNegation && negated) ? '-$prefixed' : prefixed;
  }

  String _applyWildcards(String token) {
    if (field == QueryTermField.exact) return token;
    final pre = wildcardPrefix && !token.startsWith('*') ? '*' : '';
    final suf = wildcardSuffix && !token.endsWith('*') ? '*' : '';
    return '$pre$token$suf';
  }
}

/// Expands a single Arabic word into common unsegmented proclitic surface
/// variants while keeping the exact original [word] first (`CAT-09`).
List<String> expandArabicClitics(String word) {
  final trimmed = word.trim();
  if (trimmed.isEmpty || !_hasArabic(trimmed)) return [trimmed];
  final bare = trimmed.startsWith('ال') && trimmed.length > 3 ? trimmed.substring(2) : trimmed;
  final out = <String>[trimmed];
  final seen = <String>{trimmed};
  void add(String candidate) {
    if (seen.add(candidate)) out.add(candidate);
  }

  add(bare);
  add('ال$bare');
  for (final p in const ['و', 'ف', 'ب', 'ك', 'ل']) {
    add('$p$bare');
    add(p == 'ل' ? 'لل$bare' : '$pال$bare');
  }
  return List.unmodifiable(out);
}

/// Layer-availability audit for a [GuidedQuerySpec] against a concrete [Pack].
class QueryLayerAudit {
  const QueryLayerAudit({
    required this.packId,
    required this.requiredLayers,
    required this.availableLayers,
    required this.missingLayers,
    required this.warnings,
  });

  final String packId;
  final List<String> requiredLayers;
  final List<String> availableLayers;
  final List<String> missingLayers;
  final List<String> warnings;

  bool get supported => missingLayers.isEmpty;

  Map<String, Object?> toJson() => {
    'packId': packId,
    'supported': supported,
    'requiredLayers': requiredLayers,
    'availableLayers': availableLayers,
    if (missingLayers.isNotEmpty) 'missingLayers': missingLayers,
    if (warnings.isNotEmpty) 'warnings': warnings,
  };
}

/// Guided structured query builder compiling cleanly to CrispFolio's [Query] AST.
class GuidedQuerySpec {
  const GuidedQuerySpec({
    required this.terms,
    this.proximity = QueryProximityMode.samePassage,
    this.maxGap = 5,
  });

  final List<GuidedQueryTerm> terms;
  final QueryProximityMode proximity;
  final int maxGap;

  bool get isEmpty => terms.every((t) => t.isEmpty);

  /// Compiles the structured specification into a valid [Query] source string.
  String buildQueryString() {
    final active = [
      for (final t in terms)
        if (!t.isEmpty) t,
    ];
    if (active.isEmpty) return '';
    if (active.length == 1) return active.single.compile();
    final gap = maxGap < 0 ? 0 : maxGap;
    return switch (proximity) {
      QueryProximityMode.samePassage => [for (final t in active) t.compile()].join(' '),
      QueryProximityMode.orderedProximity =>
        '"${[for (final t in active) t.compile(allowNegation: false)].join(gap == 0 ? ' ' : ' ..$gap ')}"',
      QueryProximityMode.unorderedProximity => [
        for (final t in active) t.compile(allowNegation: false),
      ].join(' NEAR/$gap '),
    };
  }

  /// Parses the compiled query string into an executable [Query].
  Query parse() => Query.parse(buildQueryString());

  /// Audits whether [pack] provides every layer named by this structured query,
  /// returning explicit non-silent warnings when `lemma` or `root` is absent.
  QueryLayerAudit auditPack(Pack pack) {
    final src = buildQueryString();
    final required = src.isEmpty ? const <String>[] : Query.parse(src).layers.toList();
    final available = pack.queryLayers.toList();
    final missing = [
      for (final l in required)
        if (!pack.queryLayers.contains(l)) l,
    ];
    final warnings = <String>[
      if (missing.isNotEmpty)
        'Edition ${pack.info.id} lacks layer(s): ${missing.join(', ')} '
            '(available: ${available.join(', ')}).',
    ];
    return QueryLayerAudit(
      packId: pack.info.id,
      requiredLayers: List.unmodifiable(required),
      availableLayers: List.unmodifiable(available),
      missingLayers: List.unmodifiable(missing),
      warnings: List.unmodifiable(warnings),
    );
  }
}

// ---------------------------------------------------------------------------
// Formula-safe TSV & OOXML XLSX search-result export (CAT-09)
// ---------------------------------------------------------------------------

/// Stable column names for TSV and XLSX search-result exports (`CAT-09`).
const searchResultExportColumns = [
  'edition_id',
  'ref',
  'matched_span',
  'left_context',
  'right_context',
  'original_volume_page',
  'page_evidence',
  'crosses_page_boundary',
  'query',
  'title',
  'author',
  'language',
  'source',
  'source_version',
  'licence',
  'attribution',
];

/// One exported search-result span row with provenance and evidenced page data.
class SearchResultExportRow {
  const SearchResultExportRow({
    required this.editionId,
    required this.ref,
    required this.matchedSpan,
    required this.leftContext,
    required this.rightContext,
    required this.originalVolumePage,
    required this.pageEvidence,
    required this.crossesPageBoundary,
    required this.query,
    required this.title,
    required this.author,
    required this.language,
    required this.source,
    required this.sourceVersion,
    required this.licence,
    required this.attribution,
  });

  final String editionId;
  final String ref;
  final String matchedSpan;
  final String leftContext;
  final String rightContext;

  /// Original volume/page/folio label ONLY when explicitly evidenced by a
  /// print-page or scan marker on the span/passage; empty otherwise.
  final String originalVolumePage;

  /// Classification from `CitationPageEvidence` (`editionPrintPage`, `scanImage`,
  /// `canonicalPassage`, or `syntheticSegment`).
  final String pageEvidence;

  /// True when the matched span crosses a `page` annotation boundary.
  final bool crossesPageBoundary;
  final String query;
  final String title;
  final String author;
  final String language;
  final String source;
  final String sourceVersion;
  final String licence;
  final String attribution;

  List<String> get cells => [
    editionId,
    ref,
    matchedSpan,
    leftContext,
    rightContext,
    originalVolumePage,
    pageEvidence,
    crossesPageBoundary.toString(),
    query,
    title,
    author,
    language,
    source,
    sourceVersion,
    licence,
    attribution,
  ];

  Map<String, Object?> toJson() => {
    'edition_id': editionId,
    'ref': ref,
    'matched_span': matchedSpan,
    'left_context': leftContext,
    'right_context': rightContext,
    'original_volume_page': originalVolumePage.isEmpty ? null : originalVolumePage,
    'page_evidence': pageEvidence,
    'crosses_page_boundary': crossesPageBoundary,
    'query': query,
    'title': title,
    'author': author.isEmpty ? null : author,
    'language': language,
    'source': source,
    'source_version': sourceVersion.isEmpty ? null : sourceVersion,
    'licence': licence,
    'attribution': attribution,
  };
}

/// Complete search-result export bundle with explicit limits and partial-result
/// metadata (never fetches remote data).
class SearchResultExportBundle {
  const SearchResultExportBundle({
    required this.query,
    required this.rows,
    required this.totalMatchingPassages,
    required this.totalMatchingSpans,
    required this.rowLimit,
    required this.truncated,
    this.scopeSummary,
    this.warnings = const [],
  });

  final String query;
  final List<SearchResultExportRow> rows;
  final int totalMatchingPassages;
  final int totalMatchingSpans;
  final int rowLimit;
  final bool truncated;
  final String? scopeSummary;
  final List<String> warnings;

  int get exportedRows => rows.length;

  Map<String, Object?> toJson() => {
    'query': query,
    if (scopeSummary != null && scopeSummary!.isNotEmpty) 'scope': scopeSummary,
    'exportedRows': exportedRows,
    'totalMatchingPassages': totalMatchingPassages,
    'totalMatchingSpans': totalMatchingSpans,
    'rowLimit': rowLimit,
    'truncated': truncated,
    if (warnings.isNotEmpty) 'warnings': warnings,
    'rows': [for (final r in rows) r.toJson()],
  };
}

/// Builds a [SearchResultExportBundle] purely from already-loaded in-memory
/// [results] (zero extra data transfer), respecting [maxRows] and flagging
/// [SearchResultExportBundle.truncated] explicitly whenever hits are capped.
SearchResultExportBundle buildSearchResultExport(
  List<(Pack, List<Hit>)> results, {
  required String query,
  int maxRows = 500,
  int contextTokens = 8,
  String? scopeSummary,
  List<String> warnings = const [],
}) {
  final limit = maxRows < 1 ? 1 : maxRows;
  final ctx = contextTokens < 0 ? 0 : contextTokens;
  final rows = <SearchResultExportRow>[];
  var totalPassages = 0;
  var totalSpans = 0;
  var truncated = false;

  for (final (pack, hits) in results) {
    final info = pack.info;
    totalPassages += hits.length;
    for (final hit in hits) {
      totalSpans += hit.spans.length;
      final passageStart = pack.start(hit.passage);
      final passageEnd = pack.end(hit.passage);
      final citation = EditionCitation.passages(pack, hit.passage, hit.passage);
      final ev = citation.pageEvidence;
      final hasEvidencedPage =
          ev.verifiedPrintPagination || ev.kind == CitationLocationKind.scanImage;

      for (final span in hit.spans) {
        if (rows.length >= limit) {
          truncated = true;
          continue;
        }
        final leftFrom = (span.start - ctx) < passageStart ? passageStart : span.start - ctx;
        final rightTo = (span.end + ctx) > passageEnd ? passageEnd : span.end + ctx;
        final matched = pack.text(span.start, span.end).trim();
        final left = leftFrom < span.start ? pack.text(leftFrom, span.start).trim() : '';
        final right = span.end < rightTo ? pack.text(span.end, rightTo).trim() : '';

        // Detect cross-page spans directly from pack page markers.
        final startPage = span.start < pack.tokenCount ? pack.page(span.start) : null;
        final lastTok = span.end > span.start ? span.end - 1 : span.start;
        final endPage = lastTok < pack.tokenCount ? pack.page(lastTok) : null;
        final crossesPage =
            startPage != null && endPage != null && startPage.isNotEmpty && startPage != endPage;

        final pageLabel = crossesPage
            ? '$startPage–$endPage'
            : (hasEvidencedPage ? ev.labels.join(', ') : '');

        rows.add(
          SearchResultExportRow(
            editionId: info.id,
            ref: pack.refs[hit.passage],
            matchedSpan: matched,
            leftContext: left,
            rightContext: right,
            originalVolumePage: pageLabel,
            pageEvidence: ev.kind.name,
            crossesPageBoundary: crossesPage,
            query: query,
            title: info.title,
            author: info.author ?? '',
            language: info.language,
            source: info.source,
            sourceVersion: info.revision ?? '',
            licence: info.licence.id,
            attribution: info.attribution,
          ),
        );
      }
    }
  }

  return SearchResultExportBundle(
    query: query,
    rows: List.unmodifiable(rows),
    totalMatchingPassages: totalPassages,
    totalMatchingSpans: totalSpans,
    rowLimit: limit,
    truncated: truncated,
    scopeSummary: scopeSummary,
    warnings: List.unmodifiable(warnings),
  );
}

/// Exports [bundle] as UTF-8, spreadsheet-formula-safe TSV (`CAT-09`).
String exportSearchResultsTsv(SearchResultExportBundle bundle) {
  final lines = <String>[
    searchResultExportColumns.join('\t'),
    for (final row in bundle.rows) row.cells.map(_tsvSafeCell).join('\t'),
  ];
  return '${lines.join('\n')}\n';
}

/// Exports [bundle] as a standards-compliant, formula-safe OOXML `.xlsx`
/// workbook with `Results` and `Info` sheets (zero external dependencies).
Uint8List exportSearchResultsXlsx(SearchResultExportBundle bundle) {
  final resultsSheet = _xlsxWorksheet([
    [for (final h in searchResultExportColumns) _XlsxCell.text(h)],
    for (final row in bundle.rows) [for (final c in row.cells) _XlsxCell.text(c)],
  ]);

  final infoSheet = _xlsxWorksheet([
    const [_XlsxCell.text('key'), _XlsxCell.text('value')],
    [_XlsxCell.text('query'), _XlsxCell.text(bundle.query)],
    if (bundle.scopeSummary != null && bundle.scopeSummary!.isNotEmpty)
      [_XlsxCell.text('scope'), _XlsxCell.text(bundle.scopeSummary!)],
    [_XlsxCell.text('exported_rows'), _XlsxCell.number(bundle.exportedRows)],
    [_XlsxCell.text('total_matching_passages'), _XlsxCell.number(bundle.totalMatchingPassages)],
    [_XlsxCell.text('total_matching_spans'), _XlsxCell.number(bundle.totalMatchingSpans)],
    [_XlsxCell.text('row_limit'), _XlsxCell.number(bundle.rowLimit)],
    [_XlsxCell.text('truncated'), _XlsxCell.text(bundle.truncated.toString())],
    if (bundle.warnings.isNotEmpty)
      [_XlsxCell.text('warnings'), _XlsxCell.text(bundle.warnings.join('; '))],
  ]);

  return _storeZip({
    '[Content_Types].xml': utf8.encode(_searchXlsxContentTypes),
    '_rels/.rels': utf8.encode(_searchXlsxRootRels),
    'xl/workbook.xml': utf8.encode(_searchXlsxWorkbook),
    'xl/_rels/workbook.xml.rels': utf8.encode(_searchXlsxWorkbookRels),
    'xl/worksheets/sheet1.xml': utf8.encode(resultsSheet),
    'xl/worksheets/sheet2.xml': utf8.encode(infoSheet),
  });
}

// ---------------------------------------------------------------------------
// Formula safety & minimal OOXML STORE ZIP writer
// ---------------------------------------------------------------------------

final _formulaPrefix = RegExp(r'^[=+\-@\t\r]');
final _invalidXmlChars = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]');

String _spreadsheetSafe(String value) =>
    value.isNotEmpty && _formulaPrefix.hasMatch(value) ? "'$value" : value;

String _tsvSafeCell(String value) {
  final flattened = value.replaceAll(RegExp(r'[\t\r\n]+'), ' ');
  return _spreadsheetSafe(flattened);
}

bool _hasArabic(String s) => RegExp(r'[\u0600-\u06FF]').hasMatch(s);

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

const _searchXlsxContentTypes =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
    '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
    '<Default Extension="xml" ContentType="application/xml"/>'
    '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
    '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
    '<Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
    '</Types>';

const _searchXlsxRootRels =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
    '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
    '</Relationships>';

const _searchXlsxWorkbook =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
    '<sheets>'
    '<sheet name="Results" sheetId="1" r:id="rId1"/>'
    '<sheet name="Info" sheetId="2" r:id="rId2"/>'
    '</sheets>'
    '</workbook>';

const _searchXlsxWorkbookRels =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
    '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
    '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/>'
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
