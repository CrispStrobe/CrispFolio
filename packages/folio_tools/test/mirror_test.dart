import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

import '../tool/mirror.dart';

void main() {
  test('each mirrored edition runs once and volumes never race for a ZIP', () {
    final batches = mirrorBatches(catalogue);
    final entries = catalogue.where((e) => e.closedToBrowsers);
    expect(batches.expand((b) => b), unorderedEquals(entries.map((e) => e.info().id)));
    final owners = <String, Set<int>>{};
    for (final entry in entries) {
      final archive = entry.verifiedArchive;
      if (archive == null) continue;
      final worker = batches.indexWhere((batch) => batch.contains(entry.info().id));
      owners.putIfAbsent(mirrorName(archive), () => <int>{}).add(worker);
    }
    expect(owners['CalvinCommentaries.zip'], hasLength(1));
    expect(owners.values, everyElement(hasLength(1)));
  });
}
