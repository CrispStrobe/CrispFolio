import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info([String licence = 'CC-BY-NC-4.0']) => PackInfo(
  id: wrootEvidenceId,
  title: 'Source ledger',
  language: 'mul',
  source: 'fixture',
  attribution: 'test',
  licence: Licence.parse(licence),
  references: 'index',
);

const works = 'id_prefix\tslug\ttome\ttitle\nbon-a\ta\t1\tA\nbon-b\tb\t1\tB\n';
const citations =
    'chunk_id\tvolume\tsection\tanchor_label\tclass\traw_text\t'
    'normalized_target\tconfidence\tresolution\n'
    'bon-a-1\t1\ttext\t3\tcrossref\t"ref ""quoted"""\tbon-b-1\tA\tchunk\n'
    'bon-a-1\t1\ttext\t4\tcrossref\tnot exact\tbon-b-1\tB\tambiguous\n'
    'bon-a-1\t1\ttext\t5\tcrossref\tnot admitted\tbon-b-2\tA\tchunk\n'
    'bon-b-1\t1\ttext\t6\tscripture\t"Gen\t1"\tGen 1:1\tA\tverse\n';
const authorities =
    'chunk_id\tvolume\tnote\tauthor\twork\tlocus\tlocus_key\traw\n'
    'bon-a-1\t1\t1\taristotle\tethica\tc. 3\t3\t"Aristot.\nEthic."\n';
const chunks = ['bon-a-1', 'bon-b-1', 'bon-a-2'];

ImportResult build({String? rows, PackInfo? metadata, (int, int, int)? expected}) =>
    importWrootEvidence(
      works: works,
      citations: rows ?? citations,
      authorities: authorities,
      chunkIds: chunks,
      info: metadata ?? info(),
      expectedCounts: expected,
    );

void main() {
  test('preserves all evidence rows, exact admitted locations and backlinks', () {
    final pack = Pack.open(build(expected: (3, 4, 1)).pack.build());
    final ledger = WrootEvidence.of(pack);
    expect(pack.passageCount, 3);
    expect(pack.annotations.where((a) => a.type == 'wroot-evidence'), hasLength(5));
    final entries = ledger.outgoing('bon-a-1');
    expect(entries, hasLength(4));
    expect(entries.first.data['raw_text'], 'ref "quoted"');
    expect(entries.last.data['raw'], 'Aristot.\nEthic.');
    expect(pack.passageText(0), contains('aristotle'));
    expect(ledger.incoming('bon-b-1'), hasLength(1));
    expect(ledger.incoming('bon-b-2'), isEmpty);
    expect(WrootEvidence.place(entries.first, destination: true, language: 'en'), (
      id: 'wroot-bonaventure.bon-b-en',
      ref: 'bon-b-1',
    ));
    for (final a in entries.skip(1)) {
      expect(WrootEvidence.place(a, destination: true, language: 'la'), isNull);
    }
    expect(ledger.outgoing('bon-a-2'), isEmpty);
    expect(ledger.source('bon-a-2', 'la'), (id: 'wroot-bonaventure.bon-a-la', ref: 'bon-a-2'));
    expect(ledger.source('bon-absent', 'en'), isNull);
  });

  test('structured search filters raw evidence and paginates without guessing links', () async {
    final ledger = WrootEvidence.of(Pack.open(build().pack.build()));
    final all = ledger.search();
    expect(all.total, 5);
    expect(ledger.search(limit: 2).rows, all.rows.take(2));
    expect(ledger.search(offset: 2, limit: 2).rows, all.rows.skip(2).take(2));
    expect(ledger.search(offset: 5).rows, isEmpty);
    expect(ledger.search(table: 'citation').total, 4);
    expect(ledger.search(table: 'authority', author: 'ARISTÓTLE', work: 'éthica').total, 1);
    expect(ledger.search(query: 'aristot. ethic.').rows.single.data['note'], '1');
    expect(ledger.search(query: 'crossref ambiguous').total, 1);
    final asyncResult = await ledger.searchAsync(query: 'crossref ambiguous');
    expect(asyncResult.total, 1);
    expect(asyncResult.rows, ledger.search(query: 'crossref ambiguous').rows);
    expect(ledger.search(query: 'bon-b-2').rows.single.data['resolution'], 'chunk');
    expect(ledger.search(table: 'citation', author: 'aristotle').total, 0);
    expect(ledger.search(query: 'missing').total, 0);
    expect(ledger.search(offset: -5, limit: 0).rows, all.rows.take(1));
  });

  test('rejects unclear grant, missing chunks, ragged rows and wrong counts', () {
    expect(() => build(metadata: info('CC0-1.0')), throwsFormatException);
    expect(
      () => build(rows: citations.replaceFirst('bon-a-1', 'bon-missing')),
      throwsFormatException,
    );
    expect(() => build(rows: '$citations\nnot enough\n'), throwsFormatException);
    expect(() => build(expected: (3, 5, 1)), throwsFormatException);
    expect(() => importVerifiedWrootEvidence(Uint8List(20), info()), throwsFormatException);
  });

  test('catalogue offers only the Tier B derivative, with immutable archive', () {
    final entries = catalogue.where((e) => e.info().id == wrootEvidenceId);
    if (storeBuild) {
      expect(entries, isEmpty);
    } else {
      final item = entries.single;
      expect(item.verifiedArchive, wrootEvidenceArchive);
      expect(item.verifiedArchive.toString(), contains(wrootEvidenceRevision));
      expect(item.info().licence.corpusTier, CorpusTier.b);
      expect(item.info().licence.storeSafe, isFalse);
      expect(entryOf(item.ticket).info().id, wrootEvidenceId);
    }
  });
}
