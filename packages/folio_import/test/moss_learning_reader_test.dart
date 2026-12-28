import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  const id = 'moss-first-greek-reader-exocortex';
  test('Moss is optional Tier B and rejects an unverified payload', () async {
    final entries = catalogue.where((entry) => entry.info().id == id);
    if (storeBuild) {
      expect(entries, isEmpty);
      return;
    }
    final entry = entries.single;
    expect(entry.info().licence.corpusTier, CorpusTier.b);
    expect(entry.info().licence.availableInCorpus(forStore: true), isFalse);
    final visited = <Uri>[];
    await expectLater(
      entry.build((uri, {range}) async {
        visited.add(uri);
        return utf8.encode('1.1\tλόγος\n');
      }),
      throwsFormatException,
    );
    expect(
      visited.single.toString(),
      'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
      'f307b7141fc9544b30aa4a0b83b2613ecd8e5ab0/learning/tier-b/moss-first-greek-reader/readings.tsv',
    );
  });
  final fixture = Platform.environment['MOSS_READER_TSV'];
  test('reopen verified exact edition, preserving each source line', () async {
    final result = await catalogue
        .singleWhere((entry) => entry.info().id == id)
        .build((uri, {range}) => File(fixture!).readAsBytes());
    final pack = Pack.open(result.pack.build());
    final lines = await File(fixture!).readAsLines();
    expect(pack.passageCount, 2060);
    expect(pack.parts, hasLength(145));
    for (final (i, line) in lines.indexed) {
      final fields = line.split('\t');
      expect(pack.refs[i], fields[0]);
      expect(pack.passageText(i), fields[1]);
    }
  }, skip: fixture == null || storeBuild ? 'Set MOSS_READER_TSV in a non-store build.' : false);
}
