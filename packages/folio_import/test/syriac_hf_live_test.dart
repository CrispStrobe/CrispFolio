import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

Future<Uint8List> _fetchBytes(Uri uri, {(int, int)? range}) async {
  final client = HttpClient()..userAgent = 'CrispFolio-SyriacLiveTest/1.0';
  try {
    final req = await client.getUrl(uri);
    final res = await req.close();
    if (res.statusCode != 200) {
      throw HttpException('HTTP ${res.statusCode} for $uri');
    }
    final builder = BytesBuilder(copy: false);
    await for (final chunk in res) {
      builder.add(chunk);
    }
    return builder.takeBytes();
  } finally {
    client.close(force: true);
  }
}

void main() {
  if (Platform.environment['FOLIO_LIVE'] != '1') {
    test('external source verification', () {}, skip: 'Set FOLIO_LIVE=1');
    return;
  }
  test(
    'live: downloads and SHA-256 verifies pinned Tier A Syriac Aphrahat from cstr/crispfolio-sources',
    () async {
      final entry = catalogue.firstWhere((e) => e.info().id == 'syriac-aphrahat-demo-1');
      expect(entry.info().licence.id, equals('CC-BY-4.0'));
      expect(entry.info().licence.availableInCorpus(forStore: true), isTrue);

      final result = await entry.build(_fetchBytes);
      final pack = Pack.open(result.pack.build());
      expect(pack.passageCount, greaterThan(10));
      expect(pack.info.language, equals('syr'));
    },
  );
}
