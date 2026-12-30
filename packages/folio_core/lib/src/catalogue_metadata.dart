import 'pack.dart';
import 'scholarly_identity.dart';

/// One visible catalogue offer, without downloading or inspecting the text.
class CatalogueMetadataRow {
  const CatalogueMetadataRow(this.info, {this.collectionId});

  final PackInfo info;

  /// Null denotes a standalone catalogue offer, rather than a collection.
  final String? collectionId;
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

final _formulaStart = RegExp(r'^[\s\uFEFF]*[=+\-@]|^[\t\r\n]');
final _quotedCell = RegExp(r'["\t\r\n]');

String _tsvCell(String value) {
  // Spreadsheet software may evaluate formula-like text even in quoted cells.
  // Prefix only potentially active values; otherwise retain the source verbatim.
  if (_formulaStart.hasMatch(value)) value = "'$value";
  return _quotedCell.hasMatch(value) ? '"${value.replaceAll('"', '""')}"' : value;
}

/// Exports the caller's filtered offers in their original order as UTF-8-ready TSV.
///
/// Unknown values are empty. Identical rows are deduplicated; editions and
/// differing source/collection records remain distinct. The rights gate also
/// applies here so a store export cannot accidentally include open-build-only
/// metadata. No text payloads or network requests are involved.
String exportCatalogueMetadataTsv(
  Iterable<CatalogueMetadataRow> rows, {
  required bool forStore,
}) {
  final out = StringBuffer()..writeln(catalogueMetadataColumns.join('\t'));
  final seen = <String>{};
  for (final row in rows) {
    final info = row.info;
    if (!info.licence.availableInCorpus(forStore: forStore)) continue;
    final identity = ScholarlyIdentity.fromPackInfo(info);
    final line = [
      identity.editionId,
      identity.workId,
      identity.authorId,
      identity.translationId,
      info.author ?? '',
      info.title,
      info.language,
      info.edition ?? '',
      info.translator ?? '',
      row.collectionId ?? '',
      info.source,
      info.revision ?? '',
      info.licence.id,
      info.attribution,
      info.references,
      if (identity.ambiguousAuthor) 'true' else 'false',
    ].map(_tsvCell).join('\t');
    if (seen.add(line)) out.writeln(line);
  }
  return out.toString();
}
