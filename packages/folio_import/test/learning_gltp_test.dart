import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

const revision = '66a42196eb9a4911fad56a3f22ddbbc9df1e4715';
const prefix = 'learning/tier-b/gltp';

void main() {
  test('GLTP entries are optional Tier B and reject a corrupt source', () async {
    final entries = catalogue.where((entry) => entry.info().source.contains('/$prefix/'));
    if (storeBuild) {
      expect(entries, isEmpty);
      return;
    }
    expect(entries, hasLength(19));
    expect(entries.map((entry) => entry.info().id).toSet(), hasLength(19));
    for (final entry in entries) {
      expect(entry.info().revision, revision);
      expect(entry.info().licence.corpusTier, CorpusTier.b);
      expect(entry.info().licence.availableInCorpus(forStore: true), isFalse);
      final visited = <Uri>[];
      await expectLater(
        entry.build((uri, {range}) async {
          visited.add(uri);
          return Uint8List.fromList(utf8.encode('1.1 λόγος'));
        }),
        throwsFormatException,
      );
      expect(visited.single.toString(), contains('/$revision/$prefix/${entry.info().id}/'));
    }
  });

  final fixture = Platform.environment['GLTP_FIXTURE'];
  test('reopen all 19 verified editions and preserve every ref and source text', () async {
    final directory = Directory(fixture!);
    final manifest =
        jsonDecode(File('${directory.path}/learning_gltp_sources.json').readAsStringSync())
            as List<dynamic>;
    var rows = 0;
    for (final raw in manifest) {
      final source = raw as Map<String, dynamic>;
      final id = source['id'] as String;
      final files = (source['files'] as List<dynamic>).cast<Map<String, dynamic>>();
      final entry = catalogue.singleWhere((entry) => entry.info().id == id);
      final result = await entry.build((uri, {range}) async {
        final file = files.singleWhere((file) => file['filename'] == uri.pathSegments.last);
        return File('${directory.path}/${file['blob']}.txt').readAsBytes();
      });
      final pack = Pack.open(result.pack.build());
      final seen = <String, int>{};
      var i = 0;
      for (final file in files) {
        final lines = File('${directory.path}/${file['blob']}.txt').readAsLinesSync();
        for (final line in lines) {
          final split = line.indexOf(' ');
          final ref = line.substring(0, split);
          final count = seen.update(ref, (value) => value + 1, ifAbsent: () => 1);
          expect(pack.refs[i], count == 1 ? ref : '$ref~$count', reason: id);
          // The reader trims trailing space; the stored text/after layers
          // still carry the exact source characters.
          final reconstructed = StringBuffer(pack.lead(i));
          for (var t = pack.start(i); t < pack.end(i); t++) {
            reconstructed
              ..write(pack.layer('text')!.value(t))
              ..write(pack.layer('after')!.value(t));
          }
          expect(reconstructed.toString(), line.substring(split + 1), reason: '$id/$ref');
          i++;
        }
      }
      expect(pack.passageCount, i, reason: id);
      rows += i;
    }
    expect(rows, 3534);
  }, skip: fixture == null || storeBuild ? 'Set GLTP_FIXTURE in a non-store build.' : false);
}
