import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final entries = catalogue
      .where((e) => e.info().id.endsWith('-exocortex') && !e.info().id.startsWith('moss-'))
      .toList();
  test('reviewed teaching editions require non-store mode and verified bytes', () async {
    expect(entries, hasLength(storeBuild ? 0 : 9));
    for (final entry in entries) {
      final info = entry.info();
      expect(info.licence.corpusTier, CorpusTier.b);
      expect(info.licence.availableInCorpus(forStore: true), isFalse);
      expect(info.source, endsWith('/learning/tier-b/${info.id}/source.json'));
      await expectLater(
        entry.build((uri, {range}) async {
          expect(uri.toString(), info.source.replaceFirst('source.json', 'readings.tsv'));
          return utf8.encode('1.1\tλόγος\n');
        }),
        throwsFormatException,
      );
    }
  });
  final root = Platform.environment['TEACHING_READERS'];
  test('reopen all 23,647 exact lines including discontinuous digital numbering', () async {
    var count = 0;
    for (final entry in entries) {
      final file = File('$root/${entry.info().id}/readings.tsv');
      final result = await entry.build((uri, {range}) => file.readAsBytes());
      final pack = Pack.open(result.pack.build());
      final rows = await file.readAsLines();
      expect(pack.passageCount, rows.length);
      if (entry.info().id == 'morice-stories-in-attic-greek-exocortex') {
        final refs = [for (var i = 0; i < pack.passageCount; i++) pack.refs[i]];
        expect(refs.toSet(), hasLength(3178));
        expect(refs, containsAll(['62.62.1', '62.62.10', '132.1560', '137.1560']));
      }
      count += rows.length;
      for (final (i, row) in rows.indexed) {
        final fields = row.split('\t');
        expect(pack.refs[i], fields.first);
        expect(pack.passageText(i), fields.last);
      }
    }
    expect(count, 23647);
  }, skip: root == null || storeBuild ? 'Set TEACHING_READERS in a non-store build.' : false);
}
