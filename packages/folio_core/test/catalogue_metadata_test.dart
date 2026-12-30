import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo _info(
  String id, {
  String title = 'Metaphysics',
  String licence = 'CC0-1.0',
  String attribution = 'Credit',
}) => PackInfo(
  id: id,
  author: 'Aristotle',
  title: title,
  language: 'ar',
  edition: 'Test edition',
  translator: 'Translator',
  licence: Licence.parse(licence),
  attribution: attribution,
  source: 'https://example.org/source',
  revision: 'immutable',
);

void main() {
  test('exports exact editions, canonical IDs and source provenance', () {
    final info = _info('test-a');
    final first = CatalogueMetadataRow(info, collectionId: 'arabic');
    final rows = [first, first, CatalogueMetadataRow(_info('test-b'), collectionId: 'arabic')];
    final tsv = exportCatalogueMetadataTsv(rows, forStore: false);
    final lines = tsv.trimRight().split('\n');
    expect(lines, hasLength(3));
    expect(lines.first.split('\t'), catalogueMetadataColumns);
    final fields = lines[1].split('\t');
    final identity = ScholarlyIdentity.fromPackInfo(info);
    expect(fields, [
      identity.editionId,
      identity.workId,
      identity.authorId,
      identity.translationId,
      'Aristotle',
      'Metaphysics',
      'ar',
      'Test edition',
      'Translator',
      'arabic',
      'https://example.org/source',
      'immutable',
      'CC0-1.0',
      'Credit',
      'plain',
      'false',
    ]);
    expect(lines[2].split('\t').first, 'test-b');
  });

  test('retains Unicode and quotes TSV metacharacters, neutralising formulas', () {
    final rows = [
      CatalogueMetadataRow(_info('a', title: 'كتاب "العلم"\tنص', attribution: '=1+1')),
      CatalogueMetadataRow(_info('b', attribution: 'line 1\nline 2')),
      CatalogueMetadataRow(_info('c', attribution: '  @value')),
    ];
    final tsv = exportCatalogueMetadataTsv(rows, forStore: false);
    expect(tsv, contains('"كتاب ""العلم""\tنص"'));
    expect(tsv, contains("\t'=1+1\t"));
    expect(tsv, contains('"line 1\nline 2"'));
    expect(tsv, contains("\t'  @value\t"));
  });

  test('honours both store and open corpus rights, including empty results', () {
    final rows = [
      CatalogueMetadataRow(_info('permitted')),
      CatalogueMetadataRow(_info('tier-b', licence: 'CC-BY-SA-4.0')),
      CatalogueMetadataRow(_info('excluded', licence: 'LicenseRef-Tanzil-Verbatim')),
      CatalogueMetadataRow(_info('unknown', licence: 'LicenseRef-Unknown')),
    ];
    final store = exportCatalogueMetadataTsv(rows, forStore: true);
    expect(store, contains('permitted\t'));
    expect(store, isNot(contains('tier-b\t')));
    expect(store, isNot(contains('excluded\t')));
    expect(store, isNot(contains('unknown\t')));
    final open = exportCatalogueMetadataTsv(rows, forStore: false);
    expect(open, contains('tier-b\t'));
    expect(open, isNot(contains('excluded\t')));
    expect(open, isNot(contains('unknown\t')));
    expect(
      exportCatalogueMetadataTsv(const [], forStore: true),
      '${catalogueMetadataColumns.join('\t')}\n',
    );
  });
}
