import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

Future<Uint8List> _liveFetch(Uri uri, {(int, int)? range}) async {
  final client = HttpClient();
  try {
    final req = await client.getUrl(uri);
    req.headers.set(HttpHeaders.userAgentHeader, 'CrispFolio-LiveTest/1.0');
    final resp = await req.close();
    if (resp.statusCode != 200) {
      throw StateError('HTTP ${resp.statusCode} for $uri');
    }
    final builder = BytesBuilder(copy: false);
    await for (final chunk in resp) {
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
    'live HF catalogue download & SHA-256 verification of Tier A Pickthall and Rodwell and Tier B quran-wikisource',
    () async {
      for (final (id, expectedTier, expectedLang) in [
        ('pickthall', CorpusTier.a, 'en'),
        ('rodwell', CorpusTier.a, 'en'),
        ('quran-wikisource', CorpusTier.b, 'ar'),
      ]) {
        final entry = catalogue.singleWhere((e) => e.info().id == id);
        final info = entry.info();
        expect(info.licence.corpusTier, expectedTier, reason: id);
        expect(info.language, expectedLang, reason: id);
        expect(info.revision, '65d952e7b152198e5d6c92500a4ae48bc09086ef', reason: id);

        {
          final imported = await entry.build(_liveFetch);
          final pack = Pack.open(imported.pack.build());
          expect(isQuran(pack), isTrue, reason: id);
          expect(pack.passageCount, 6236, reason: id);
          expect(pack.resolve('2:255'), hasLength(1));
          expect(pack.resolve('Juz 30').first, pack.find('78.1').single);
          expect(pack.resolve('Manzil 7').first, pack.find('50.1').single);
          expect(pack.resolve('Sajdah 10').single, pack.find('32.15').single);
        }
      }
    },
  );
}
