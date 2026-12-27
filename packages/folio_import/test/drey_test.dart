import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test('Drey catalogue downloads match the two reviewed editions', () {
    final entries = catalogue.where((e) => e.info().id.startsWith('drey-1819-'));
    expect(entries, hasLength(2));
    final root = Directory.current.path.endsWith('folio_import') ? '../..' : '.';
    for (final entry in entries) {
      final info = entry.info();
      final path = entry.made!.path.replaceFirst('/CrispFolio/', '');
      final compressed = File('$root/app/web/$path').readAsBytesSync();
      final pack = Pack.open(Uint8List.fromList(gzip.decode(compressed)));
      expect(pack.info.id, info.id);
      expect(pack.info.title, info.title);
      expect(pack.info.revision, startsWith('sha256:'));
      final reading = info.id.endsWith('-reading');
      expect(pack.refs, hasLength(reading ? 816 : 6792));
      expect(pack.tokenCount, reading ? 50010 : 51812);
      if (reading) {
        expect(pack.annotations.where((a) => a.type == 'note'), hasLength(153));
        expect(
          List.generate(pack.passageCount, (i) => pack.refs[i]),
          containsAll(['title.1', '14.1', '216.1']),
        );
      }
    }
  });
}
