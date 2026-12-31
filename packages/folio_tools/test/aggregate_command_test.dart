import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

Pack _teiPack(String id, String xml) {
  final info = PackInfo(
    id: id,
    title: id,
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Test',
    source: 'none',
  );
  return Pack.open(importTei(xml, info, paragraphs: true).pack.build());
}

void main() {
  final library = MemoryLibrary([
    _teiPack(
      'doc1',
      '<TEI><text><body><div n="1"><p n="1">'
          '<cit type="biblical"><quote>In principio</quote> '
          '<bibl corresp="JHN.1.1">Ioan. 1,1</bibl></cit> '
          '<persName ref="#aug">Augustinus</persName>'
          '</p></div></body></text></TEI>',
    ),
    _teiPack(
      'doc2',
      '<TEI><text><body><div n="1"><p n="1">'
          '<cit type="biblical"><quote>In principio erat</quote> '
          '<bibl corresp="JHN.1.1">Ioan. 1,1</bibl></cit> '
          '<cit type="biblical"><quote>Dixit Deus</quote> '
          '<bibl corresp="GEN.1.3">Gen. 1,3</bibl></cit>'
          '</p></div></body></text></TEI>',
    ),
  ]);

  final aggregateCmd = commands.singleWhere((c) => c.name == 'aggregate');

  test('aggregate command groups TEI citations across multiple installed texts', () async {
    expect(aggregateCmd.tool, 'aggregate_tei_structure');
    final res = await aggregateCmd(library, {
      'text': 'all',
      'tag': 'cit',
      'group_by': 'bibl/@corresp',
    });

    expect(res['total'], 3);
    expect(res['distinct_groups'], 2);
    final groups = (res['groups'] as List).cast<Json>();
    expect(groups[0]['key'], 'JHN.1.1');
    expect(groups[0]['count'], 2);
    expect(groups[1]['key'], 'GEN.1.3');
    expect(groups[1]['count'], 1);

    final rendered = aggregateCmd.show(res);
    expect(rendered, contains('cit grouped by bibl/@corresp'));
    expect(rendered, contains('JHN.1.1'));
    expect(rendered, contains('GEN.1.3'));
  });

  test('aggregate command lists tag inventory by default and rejects invalid selectors', () async {
    final inv = await aggregateCmd(library, {'text': 'doc1'});
    expect(inv['total'], 4);
    expect((inv['available_tags'] as List), ['bibl', 'cit', 'persName', 'quote']);

    await expectLater(
      () => aggregateCmd(library, {'text': 'doc1', 'tag': 'cit['}),
      throwsA(isA<UserError>()),
    );
  });

  test('aggregate command renders csv and markdown tables', () async {
    final csvRes = await aggregateCmd(library, {
      'text': 'all',
      'tag': 'cit',
      'group_by': 'bibl/@corresp',
      'format': 'csv',
    });
    final csv = aggregateCmd.show(csvRes);
    expect(csv, startsWith('key,count,tokens,sample_ref,sample_text\n'));
    expect(csv, contains('JHN.1.1,2,'));
    expect(csv, contains('GEN.1.3,1,'));

    final mdRes = await aggregateCmd(library, {
      'text': 'all',
      'tag': 'cit',
      'group_by': 'bibl/@corresp',
      'format': 'markdown',
    });
    final md = aggregateCmd.show(mdRes);
    expect(md, contains('| Key | Count | Tokens | Sample |'));
    expect(md, contains('| JHN.1.1 | 2 |'));
  });
}
