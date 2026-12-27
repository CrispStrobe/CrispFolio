import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test('Drey catalogue downloads match the two reviewed editions', () {
    final entries = catalogue.where((e) => e.info().id.startsWith('drey-1819-'));
    expect(entries, hasLength(2));
    for (final entry in entries) {
      final info = entry.info();
      expect(info.language, 'de');
      expect(info.notes.join(' '), contains('akhIz-PHtqwC'));
      expect(
        entry.made.toString(),
        'https://crispstrobe.github.io/CrispFolio/readings/v1/${info.id}.folio.gz',
      );
      expect(entryOf(entry.ticket).info().id, info.id);
    }
  });

  final folder = Platform.environment['DREY_PACKS'];
  if (folder != null) {
    test('open both generated Drey downloads', () {
      for (final name in ['reading', 'diplomatic']) {
        final info = entryOf('drey-1819-unified-$name').info();
        final compressed = File('$folder/${info.id}.folio.gz').readAsBytesSync();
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
}
