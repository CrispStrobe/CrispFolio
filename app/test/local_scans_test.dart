import 'dart:typed_data';

import 'package:crispfolio/data/local_scans.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';

void main() {
  final scans = historicalOcrScans(['أ.jpg', 'ب.jpg'], firstPage: 10, pageOrder: true);
  final records = [
    for (final (i, scan) in scans.indexed)
      HistoricalOcrRecord(
        scan: scan,
        result: HistoricalOcrResult(
          page: HistoricalOcrPage(
            printedPage: scan.printedPage,
            blocks: [
              HistoricalOcrBlock(
                type: 'paragraph',
                lines: i == 0 ? ['Die ſchöne Geſchich-'] : ['te.'],
              ),
              if (i == 1) const HistoricalOcrBlock(type: 'footnote', lines: ['Nota.'], marker: '*'),
            ],
          ),
          review: HistoricalOcrReview(
            confidence: i == 0 ? 'high' : 'low',
            changes: const [],
            notes: const [],
          ),
          ocrModel: 'Draft',
          reviewModel: 'Review',
          passesUsed: 2,
        ),
      ),
  ];
  Future<List<Uint8List>> create(LocalScans store, {bool fail = false}) => store.create(
    id: 'scan-100',
    title: 'Book',
    language: 'de',
    author: '',
    source: '',
    licence: 'LicenseRef-Unknown',
    scans: scans,
    records: records,
    render: (i) async {
      if (fail && i == 1) throw const FormatException();
      return Uint8List.fromList([i]);
    },
    progress: (_) {},
  );
  test('a split paragraph, footnote and doubtful scan keep the same physical leaves', () async {
    final store = LocalScans(MemoryStorage());
    final packs = await create(store);
    final lines = Pack.open(packs.first), reading = Pack.open(packs.last);
    expect(scans[0].id, isNot(scans[1].id));
    expect(lines.passageCount, 3);
    expect(reading.passageText(0), 'Die schöne Geschichte.');
    expect(reading.passageText(1), '* Nota.');
    final index = (await store.index(reading))!;
    expect(index.matches(lines), isTrue);
    expect(index.at(true, 0).map((s) => s.page), ['10', '11']);
    expect(index.nextQuestion('10').page, '11');
    expect(index.at(false, 2).single.paragraph, 1);
    expect(await store.read(index, '11'), [1]);
  });
  test('failed page decoding rolls back already staged scans', () async {
    final storage = MemoryStorage();
    await expectLater(create(LocalScans(storage), fail: true), throwsFormatException);
    expect(storage.files, isEmpty);
  });
}
