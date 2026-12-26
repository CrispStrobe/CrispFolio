import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final readings = catalogue.where((entry) => entry.ticket.startsWith('openiti-'));
  test('OpenITI readings are optional non-store downloads', () {
    expect(readings, hasLength(11));
    for (final entry in readings) {
      final info = entryOf(entry.ticket).info();
      expect(info.licence.id, 'CC-BY-NC-SA-4.0');
      expect(info.licence.distribution, Distribution.download);
      expect(info.licence.storeSafe, isFalse);
      expect(info.rightToLeft, isTrue);
      expect(entry.made, isNull);
      expect(info.title, contains(' · '));
    }
  });

  test('OpenITI paths identify the cited revision and reject substituted bytes', () async {
    for (final entry in readings) {
      final info = entry.info();
      var calls = 0;
      await expectLater(
        entry.build((uri, {range}) async {
          calls++;
          expect(uri.host, 'raw.githubusercontent.com');
          expect(uri.pathSegments[2], matches(RegExp(r'^[a-f0-9]{40}$')));
          expect(info.source, 'https://github.com${uri.path.replaceFirst('AH/', 'AH/blob/')}');
          expect(info.edition, endsWith(uri.pathSegments.last));
          return Uint8List((entry.megabytes * 1000000).round());
        }),
        throwsA(isA<FormatException>().having((e) => e.message, 'error', contains(info.title))),
      );
      expect(calls, 1);
    }
  });
}
