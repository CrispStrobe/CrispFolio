import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final texts = catalogue.where((entry) => entry.ticket.startsWith('transmission-'));

  test('the archive preserves edition, script, rights and unique source IDs', () {
    expect(texts.map((t) => t.ticket).toSet(), hasLength(7));
    expect(texts.where((t) => t.info().language == 'jrb'), hasLength(2));
    expect(texts.where((t) => t.info().licence.storeSafe), hasLength(6));
    expect(texts.where((t) => t.info().title == 'Kuzari'), hasLength(2));
    expect(fold('ך', 'jrb'), fold('ך', 'he'));
    for (final entry in texts) {
      final info = entryOf(entry.ticket).info();
      expect(info.rightToLeft, isTrue);
      expect(info.attribution, contains(info.edition!));
      expect(info.licence.storeSafe, info.id != 'transmission-treatise-on-logic');
    }
  });

  test('only the exact archive file can reach the importer', () async {
    for (final entry in texts) {
      final info = entry.info();
      await expectLater(
        entry.build((uri, {range}) async {
          expect(uri.host, 'raw.githubusercontent.com');
          expect(uri.pathSegments[2], '0494cd32f48bfe1fa6aa33083a83f7e426299fd6');
          expect(uri.pathSegments.last, '${info.edition}.json');
          expect(uri.toString(), info.source);
          return Uint8List((entry.megabytes * 1000000).round());
        }),
        throwsA(isA<FormatException>().having((e) => e.message, 'error', contains(info.title))),
      );
    }
  });
}
