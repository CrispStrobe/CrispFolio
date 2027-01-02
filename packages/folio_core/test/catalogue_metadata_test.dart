import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo _info(
  String id, {
  String? author = 'Aristotle',
  String title = 'Metaphysics',
  String language = 'ar',
  String? edition = 'Test edition',
  String? translator = 'Translator',
  String licence = 'CC0-1.0',
  String attribution = 'Credit',
  String? revision = 'immutable',
}) => PackInfo(
  id: id,
  author: author,
  title: title,
  language: language,
  edition: edition,
  translator: translator,
  licence: Licence.parse(licence),
  attribution: attribution,
  source: 'https://example.org/source',
  revision: revision,
);

/// Minimal STORE-ZIP reader for verifying pure-Dart XLSX structure and CRC-32.
Map<String, String> _readStoreZipUtf8(Uint8List bytes) {
  final view = ByteData.sublistView(bytes);
  final out = <String, String>{};
  var off = 0;
  while (off + 4 <= bytes.length && view.getUint32(off, Endian.little) == 0x04034b50) {
    final method = view.getUint16(off + 8, Endian.little);
    expect(method, 0);
    final size = view.getUint32(off + 18, Endian.little);
    final nameLen = view.getUint16(off + 26, Endian.little);
    final extraLen = view.getUint16(off + 28, Endian.little);
    final nameStart = off + 30;
    final name = utf8.decode(bytes.sublist(nameStart, nameStart + nameLen));
    final dataStart = nameStart + nameLen + extraLen;
    out[name] = utf8.decode(bytes.sublist(dataStart, dataStart + size));
    off = dataStart + size;
  }
  expect(view.getUint32(off, Endian.little), 0x02014b50);
  return out;
}

void main() {
  test('counting does not build metadata; mismatched delayed metadata fails closed', () {
    var calls = 0;
    final info = _info('a');
    final selection = CatalogueSelectionSnapshot.fromOffers(
      [
        CatalogueSelectionOffer('a', info.licence, () {
          calls++;
          return CatalogueMetadataRow(info);
        }),
        CatalogueSelectionOffer('a', info.licence, () => throw StateError('duplicate')),
      ],
      forStore: true,
      partial: false,
    );
    expect(selection.editionCount, 1);
    expect(selection.editionIds, ['a']);
    expect(calls, 0);
    expect(selection.rows.single.info.id, 'a');
    expect(selection.rows.single.info.id, 'a');
    expect(calls, 1);
    final mismatch = CatalogueSelectionSnapshot.fromOffers(
      [CatalogueSelectionOffer('other', info.licence, () => CatalogueMetadataRow(info))],
      forStore: true,
      partial: false,
    );
    expect(() => mismatch.rows, throwsStateError);
  });

  test('selection snapshot keeps counts, export formats and saved scope aligned', () {
    final first = CatalogueMetadataRow(_info('a'), collectionId: 'first');
    final selection = CatalogueSelectionSnapshot(
      [
        first,
        CatalogueMetadataRow(first.info, collectionId: 'second'),
        CatalogueMetadataRow(_info('b')),
        CatalogueMetadataRow(_info('restricted', licence: 'CC-BY-SA-4.0')),
      ],
      forStore: true,
      partial: false,
    );
    expect(selection.editionCount, 2);
    expect(selection.editionIds, ['a', 'b']);
    final normalized = catalogueMetadataRecords(selection.rows, forStore: selection.forStore);
    expect(normalized.map((r) => r.editionId), selection.editionIds);
    expect(normalized.first.collectionId, 'first');
    final tsv = exportCatalogueMetadataTsv(selection.rows, forStore: true);
    expect(tsv.trimRight().split('\n'), hasLength(3));
    final jsonl = exportCatalogueMetadataJsonl(selection.rows, forStore: true);
    expect(
      jsonl.trimRight().split('\n').map((l) => jsonDecode(l)['edition_id']),
      selection.editionIds,
    );
    final workbook = _readStoreZipUtf8(exportCatalogueMetadataXlsx(selection.rows, forStore: true));
    expect(workbook['xl/worksheets/sheet1.xml'], contains('<row r="3">'));
    expect(workbook['xl/worksheets/sheet1.xml'], isNot(contains('<row r="4">')));
    final scope = selection.toSearchScope('Selected editions');
    expect(scope.editionIds, selection.editionIds);
    expect(scope.pinnedRevisions, {'a': 'immutable', 'b': 'immutable'});
    final resolved = scope.resolve([first.info], offeredIds: selection.editionIds);
    expect(resolved.matched.map((p) => p.id), ['a']);
    expect(resolved.missingIds, ['b']);
    expect(
      () => CatalogueSelectionSnapshot(
        [first],
        forStore: true,
        partial: true,
      ).toSearchScope('Partial'),
      throwsStateError,
    );
  });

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

  test('JSONL export distinguishes unknown fields, scope, partial index, and store rights', () {
    final rows = [
      CatalogueMetadataRow(
        _info(
          'ed-1',
          author: null,
          title: 'دلالة الحائرين',
          edition: null,
          translator: null,
          revision: null,
        ),
      ),
      CatalogueMetadataRow(
        _info(
          'ed-1',
          author: null,
          title: 'دلالة الحائرين',
          edition: null,
          translator: null,
          revision: null,
        ),
      ),
      CatalogueMetadataRow(_info('ed-tier-b', licence: 'CC-BY-SA-4.0')),
    ];
    final jsonl = exportCatalogueMetadataJsonl(rows, forStore: true, partial: true);
    final lines = jsonl.trimRight().split('\n');
    expect(lines, hasLength(1));
    final obj = jsonDecode(lines.single) as Map<String, dynamic>;
    expect(obj['scope'], 'edition');
    expect(obj['index_partial'], isTrue);
    expect(obj['edition_id'], 'ed-1');
    expect(obj['author'], isNull);
    expect(obj['edition'], isNull);
    expect(obj['translator'], isNull);
    expect(obj['collection_id'], isNull);
    expect(obj['source_revision'], isNull);
    expect(obj['title'], 'دلالة الحائرين');
    expect(exportCatalogueMetadataJsonl(const [], forStore: true), isEmpty);
  });

  test('author aggregate export counts distinct works/editions and isolates ambiguous names', () {
    final rows = [
      CatalogueMetadataRow(
        _info('a1', author: 'Aristotle', title: 'Metaphysics', language: 'grc'),
        collectionId: 'greek',
      ),
      CatalogueMetadataRow(
        _info('a2', author: 'Aristotle', title: 'Metaphysics', language: 'ar'),
        collectionId: 'arabic',
      ),
      CatalogueMetadataRow(
        _info('a3', author: 'Aristotle', title: 'Physics', language: 'grc'),
        collectionId: 'greek',
      ),
      CatalogueMetadataRow(
        _info('ambig', author: 'Thomas', title: 'Sermon', language: 'la', licence: 'CC-BY-4.0'),
        collectionId: 'latin',
      ),
      CatalogueMetadataRow(
        _info('tier-b', author: 'Aristotle', title: 'Ethics', licence: 'CC-BY-SA-4.0'),
        collectionId: 'open',
      ),
    ];
    final storeAuthors = catalogueAuthorAggregates(rows, forStore: true);
    expect(storeAuthors, hasLength(2));
    expect(storeAuthors[0].authorId, 'author:aristotle');
    expect(storeAuthors[0].workCount, 2);
    expect(storeAuthors[0].editionCount, 3);
    expect(storeAuthors[0].languages, ['ar', 'grc']);
    expect(storeAuthors[0].collections, ['arabic', 'greek']);
    expect(storeAuthors[1].author, 'Thomas');
    expect(storeAuthors[1].authorAmbiguous, isTrue);
    expect(storeAuthors[1].workCount, 1);

    final tsv = exportCatalogueAuthorMetadataTsv(rows, forStore: true);
    expect(tsv.split('\n').first.split('\t'), catalogueAuthorMetadataColumns);
    expect(
      tsv,
      contains('author:aristotle\tAristotle\tfalse\t2\t3\tar; grc\tCC0-1.0\tarabic; greek'),
    );

    final jsonl = exportCatalogueAuthorMetadataJsonl(rows, forStore: false, partial: true);
    final parsed = [
      for (final line in jsonl.trimRight().split('\n')) jsonDecode(line) as Map<String, dynamic>,
    ];
    expect(parsed.first['scope'], 'author');
    expect(parsed.first['index_partial'], isTrue);
    expect(parsed.first['edition_count'], 4);
  });

  test('pure-Dart XLSX workbook contains Editions, Authors, Info sheets with formula safety', () {
    final rows = [
      CatalogueMetadataRow(
        _info('x1', title: 'מורה נבוכים & <test>', attribution: '=SUM(A1:A2)'),
        collectionId: 'hebrew',
      ),
      CatalogueMetadataRow(
        _info('x2', licence: 'CC-BY-SA-4.0', attribution: '+1+2'),
        collectionId: 'open',
      ),
    ];
    final bytes = exportCatalogueMetadataXlsx(rows, forStore: true, partial: true);
    final entries = _readStoreZipUtf8(bytes);
    expect(
      entries.keys,
      unorderedEquals([
        '[Content_Types].xml',
        '_rels/.rels',
        'xl/workbook.xml',
        'xl/_rels/workbook.xml.rels',
        'xl/worksheets/sheet1.xml',
        'xl/worksheets/sheet2.xml',
        'xl/worksheets/sheet3.xml',
      ]),
    );
    final editionsXml = entries['xl/worksheets/sheet1.xml']!;
    expect(editionsXml, contains('מורה נבוכים &amp; &lt;test&gt;'));
    expect(editionsXml, contains('&apos;=SUM(A1:A2)'));
    expect(editionsXml, isNot(contains('x2')));

    final authorsXml = entries['xl/worksheets/sheet2.xml']!;
    expect(authorsXml, contains('author:aristotle'));
    expect(authorsXml, contains('t="n"><v>1</v>'));

    final infoXml = entries['xl/worksheets/sheet3.xml']!;
    expect(infoXml, contains('filtered_visible_offers'));
    expect(infoXml, contains('store'));
    expect(infoXml, contains('warning'));
    expect(infoXml, contains('still loading'));
  });
}
