import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final readings = catalogue.where((entry) => entry.ticket.startsWith('openiti-'));
  test('OpenITI readings are optional non-store downloads', () {
    expect(readings, hasLength(29));
    expect(readings.where((entry) => entry.ticket.startsWith('openiti-eiw-')), hasLength(4));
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
          if (entry.ticket.startsWith('openiti-eiw-')) {
            expect(uri.host, 'huggingface.co');
            expect(
              uri.path,
              startsWith(
                '/datasets/cstr/crispfolio-sources/resolve/'
                '4948707af39b4c7b667b7c354fc3004e37c656d8/authors/',
              ),
            );
            expect(uri.path, matches(RegExp(r'/eiw-openiti-[0-9a-f]{12}/original.txt$')));
            expect(
              info.source,
              startsWith(
                'https://github.com/OpenITI/RELEASE/blob/'
                'cfc4157a3cf2054c0888f133970a4eaa3e22e58c/data/',
              ),
            );
            expect(info.edition, endsWith(Uri.parse(info.source).pathSegments.last));
          } else {
            expect(uri.host, 'raw.githubusercontent.com');
            expect(uri.pathSegments[2], matches(RegExp(r'^[a-f0-9]{40}$')));
            expect(info.source, 'https://github.com${uri.path.replaceFirst('AH/', 'AH/blob/')}');
            expect(info.edition, endsWith(uri.pathSegments.last));
          }
          return Uint8List((entry.megabytes * 1000000).round());
        }),
        throwsA(isA<FormatException>().having((e) => e.message, 'error', contains(info.title))),
      );
      expect(calls, 1);
    }
  });
}
