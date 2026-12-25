import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  group('Conditional IIIF retrieval (MED-02)', () {
    final manifestUri = bsbManifest('bsb00038569');
    final manifestJson = jsonEncode({
      '@context': 'http://iiif.io/api/presentation/2/context.json',
      '@id': manifestUri.toString(),
      'label': 'Petrus Lombardus: Sententiarum libri quattuor I',
      'license': 'https://creativecommons.org/publicdomain/mark/1.0/',
      'attribution': 'Bayerische Staatsbibliothek München',
      'related': 'https://www.digitale-sammlungen.de/de/details/bsb00038569',
      'metadata': [
        {
          'label': 'Metadata License',
          'value': 'https://creativecommons.org/publicdomain/zero/1.0/',
        },
      ],
      'sequences': [
        {
          'canvases': [
            {
              '@id': 'https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00038569/canvas/1',
              'label': '1r',
              'images': [
                {
                  'resource': {
                    '@id':
                        'https://api.digitale-sammlungen.de/iiif/image/v2/bsb00038569_00001/full/full/0/default.jpg',
                    'service': {
                      '@id': 'https://api.digitale-sammlungen.de/iiif/image/v2/bsb00038569_00001',
                    },
                  },
                },
              ],
            },
          ],
        },
      ],
    });

    test('sends ETag / Last-Modified headers and reuses cached body on HTTP 304', () async {
      final cache = MemoryIiifCache();
      var requests = 0;
      final seenHeaders = <Map<String, String>>[];

      final client = MockClient((req) async {
        requests++;
        seenHeaders.add(Map.of(req.headers));
        if (req.headers['If-None-Match'] == '"v1-bsb00038569"' &&
            req.headers['If-Modified-Since'] == 'Thu, 24 Dec 2026 12:00:00 GMT') {
          return http.Response('', 304);
        }
        return http.Response(
          manifestJson,
          200,
          headers: {
            'content-type': 'application/json',
            'etag': '"v1-bsb00038569"',
            'last-modified': 'Thu, 24 Dec 2026 12:00:00 GMT',
          },
        );
      });

      final fixedNow = DateTime.utc(2026, 12, 25, 16, 30);
      final first = await fetchMedievalWitness(
        manifestUri,
        client: client,
        cache: cache,
        reviewStatus: RightsReviewStatus.verified,
        now: () => fixedNow,
      );
      expect(requests, 1);
      expect(first.fromCache, isFalse);
      expect(first.witness.sourceId, 'bsb:bsb00038569');
      expect(first.witness.manifestChecksum, hasLength(64));
      expect(first.witness.retrievedAt, '2026-12-25T16:30:00.000Z');
      expect(first.witness.validatePermissive(forStore: true).storeSafe, isTrue);

      // Second request sends conditional headers and receives 304 Not Modified.
      final second = await fetchMedievalWitness(
        manifestUri,
        client: client,
        cache: cache,
        reviewStatus: RightsReviewStatus.verified,
        now: () => DateTime.utc(2026, 12, 26, 8, 0),
      );
      expect(requests, 2);
      expect(second.fromCache, isTrue);
      expect(seenHeaders[1]['If-None-Match'], '"v1-bsb00038569"');
      expect(seenHeaders[1]['If-Modified-Since'], 'Thu, 24 Dec 2026 12:00:00 GMT');
      expect(second.witness.manifestChecksum, first.witness.manifestChecksum);

      // Offline pack round-trip from the cached conditional fetch.
      final pack = Pack.open(
        second.witness
            .toOfflinePackBuilder(
              packId: 'bsb-00038569',
              language: 'la',
              forStore: true,
              folioTexts: {'1r': 'Cupientes aliquid'},
            )
            .build(),
      );
      expect(pack.info.id, 'bsb-00038569');
      expect(pack.passageText(0), 'Cupientes aliquid');
      expect(
        pack.info.notes.any((n) => n == 'manifestSha256: ${first.witness.manifestChecksum}'),
        isTrue,
      );
    });

    test('refuses HTTP errors and never caches invalid JSON', () async {
      final cache = MemoryIiifCache();
      final errClient = MockClient((_) async => http.Response('rate limited', 429));
      await expectLater(
        () => fetchIiifManifestConditional(manifestUri, client: errClient, cache: cache),
        throwsA(isA<UserError>()),
      );
      expect(cache.length, 0);

      final badJsonClient = MockClient((_) async => http.Response('{not-json', 200));
      await expectLater(
        () => fetchIiifManifestConditional(manifestUri, client: badJsonClient, cache: cache),
        throwsFormatException,
      );
      expect(cache.length, 0);
    });
  });
}
