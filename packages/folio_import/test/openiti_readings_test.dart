import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final readings = catalogue.where((entry) => entry.ticket.startsWith('openiti-'));
  test('OpenITI readings are optional non-store downloads', () {
    expect(readings, hasLength(108));
    expect(readings.where((entry) => entry.ticket.startsWith('openiti-eiw-')), hasLength(70));
    var reviewed = 0;
    for (final entry in readings) {
      final info = entryOf(entry.ticket).info();
      expect(info.licence.id, 'CC-BY-NC-SA-4.0');
      expect(info.licence.distribution, Distribution.download);
      expect(info.licence.storeSafe, isFalse);
      expect(info.rightToLeft, isTrue);
      expect(entry.made, isNull);
      if (entry.ticket.startsWith('openiti-eiw-') && info.notes.isNotEmpty) {
        reviewed++;
        expect(info.title, isNotEmpty);
        expect(info.edition, isNotEmpty);
        expect(info.edition, isNot(startsWith('OpenITI · ')));
      } else {
        expect(info.title, contains(' · '));
      }
    }
    expect(reviewed, 66);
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
            final revision = info.notes.isEmpty
                ? '124ccde40b3fb6f51571eed526ebfb6fefcdcbf5'
                : 'b7d72852c06d0a4909cdd723cf2bb2a4304a8fba';
            expect(
              uri.path,
              startsWith('/datasets/cstr/crispfolio-sources/resolve/$revision/authors/'),
            );
            expect(uri.path, matches(RegExp(r'/eiw-openiti-[0-9a-f]{12}/original.txt$')));
            expect(
              info.source,
              startsWith(
                'https://github.com/OpenITI/RELEASE/blob/'
                'cfc4157a3cf2054c0888f133970a4eaa3e22e58c/data/',
              ),
            );
            final file = Uri.parse(info.source).pathSegments.last;
            expect(info.attribution, contains('OpenITI · $file ·'));
            if (info.notes.isEmpty) expect(info.edition, endsWith(file));
          } else {
            expect(uri.host, 'raw.githubusercontent.com');
            if (entry.ticket == 'openiti-shifa-shir-margoliouth') {
              expect(uri.pathSegments.last, '0428IbnSina.ShifaShicr.GRAR000034-ara1.mARkdown');
            }
            expect(uri.pathSegments[2], matches(RegExp(r'^[a-f0-9]{40}$')));
            final [owner, repo, revision, ...filePath] = uri.pathSegments;
            expect(
              info.source,
              'https://github.com/$owner/$repo/blob/$revision/${filePath.join('/')}',
            );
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
