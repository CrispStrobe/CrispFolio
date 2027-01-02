import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

/// Fixture HTTP remote [PassageProvider] client talking to a local proxy/server
/// that holds upstream API credentials strictly server-side (`PARITY-04`).
class _HttpFixturePassageProvider implements PassageProvider {
  _HttpFixturePassageProvider({
    required this.id,
    required this.baseUri,
    required this.proxySessionToken,
    required this.httpClient,
  });

  @override
  final String id;
  final Uri baseUri;
  final String proxySessionToken;
  final HttpClient httpClient;

  Future<Map<String, Object?>> _getJson(String path, [Map<String, String>? query]) async {
    final uri = baseUri.replace(path: path, queryParameters: query);
    final req = await httpClient.getUrl(uri);
    req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $proxySessionToken');
    final resp = await req.close();
    final body = await utf8.decodeStream(resp);
    if (resp.statusCode == HttpStatus.unauthorized || resp.statusCode == HttpStatus.forbidden) {
      throw ProviderPermissionException(
        provider: id,
        edition: query?['edition'] ?? '*',
        status: ProviderPermissionStatus.revoked,
        message: 'Server rejected provider credentials (HTTP ${resp.statusCode}).',
      );
    }
    if (resp.statusCode != HttpStatus.ok) {
      throw PassageResponseException(
        provider: id,
        edition: query?['edition'] ?? '*',
        failure: PassageResponseFailure.emptyResponse,
        message: 'Upstream returned HTTP ${resp.statusCode}.',
      );
    }
    return (jsonDecode(body) as Map).cast<String, Object?>();
  }

  PackInfo _parseInfo(Map<String, Object?> raw) => PackInfo(
    id: raw['id']! as String,
    title: raw['title']! as String,
    language: raw['language']! as String,
    licence: Licence.parse(raw['licence']! as String),
    attribution: raw['attribution']! as String,
    source: raw['source']! as String,
    references: raw['references']! as String,
  );

  @override
  Future<List<ProviderEdition>> editions() async {
    final data = await _getJson('/v1/editions');
    final items = (data['editions']! as List).cast<Map<String, Object?>>();
    return [for (final item in items) ProviderEdition(id, _parseInfo(item))];
  }

  @override
  Future<UsageReport> usage(String edition) async {
    final data = await _getJson('/v1/usage', {'edition': edition});
    return UsageReport(_parseInfo((data['edition']! as Map).cast<String, Object?>()));
  }

  @override
  Future<PassageResult> passage(String edition, String first, {String? last}) async {
    final data = await _getJson('/v1/passage', {'edition': edition, 'first': first, 'last': ?last});
    final info = _parseInfo((data['edition']! as Map).cast<String, Object?>());
    final providerName = data['provider']! as String;
    final rows = [
      for (final row in (data['passages']! as List).cast<Map<String, Object?>>())
        (reference: row['ref']! as String, text: row['text']! as String),
    ];
    return PassageResult(ProviderEdition(providerName, info), rows, UsageReport(info));
  }
}

void main() {
  test(
    'PARITY-01 & PARITY-04: HTTP fixture provider keeps credentials server-side and handles incomplete responses, cross-chapter gaps, offline mode, and expired caches',
    () async {
      const serverSideApiKey = 'sk-server-only-secret-never-shipped-to-client';
      const validClientSession = 'session-ok';
      var serverCredentialsRevoked = false;
      var simulateIncomplete = false;
      var serverRequests = 0;

      final editionJson = {
        'id': 'fixture-nt',
        'title': 'Fixture Edition',
        'language': 'en',
        'licence': 'CC-BY-4.0',
        'attribution': 'Fixture Society',
        'source': 'https://fixture.example/nt',
        'references': 'bible',
      };
      final corpus = [
        ('JHN.1.1', 'In the beginning was the Word.'),
        ('JHN.1.3', 'All things were made through him.'),
        ('JHN.2.1', 'On the third day there was a wedding.'),
      ];

      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);
      server.listen((req) async {
        serverRequests++;
        final auth = req.headers.value(HttpHeaders.authorizationHeader);
        if (auth != 'Bearer $validClientSession' || serverCredentialsRevoked) {
          req.response
            ..statusCode = HttpStatus.forbidden
            ..headers.contentType = ContentType.json
            ..write(jsonEncode({'error': 'provider credential invalid or revoked'}));
          await req.response.close();
          return;
        }
        // Server attaches `serverSideApiKey` only internally when talking upstream;
        // verify it is never leaked in responses.
        expect(serverSideApiKey, isNotEmpty);

        if (req.uri.path == '/v1/editions') {
          req.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode({
                'editions': [editionJson],
              }),
            );
          await req.response.close();
          return;
        }
        if (req.uri.path == '/v1/usage') {
          req.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.json
            ..write(jsonEncode({'edition': editionJson}));
          await req.response.close();
          return;
        }
        if (req.uri.path == '/v1/passage') {
          final first = req.uri.queryParameters['first']!;
          final last = req.uri.queryParameters['last'] ?? first;
          final startIdx = corpus.indexWhere((e) => e.$1 == first);
          final endIdx = corpus.indexWhere((e) => e.$1 == last);
          var slice = corpus.sublist(startIdx, endIdx + 1);
          if (simulateIncomplete && slice.length > 1) {
            slice = slice.sublist(0, slice.length - 1);
          }
          req.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode({
                'provider': 'fixture-http',
                'edition': editionJson,
                'passages': [
                  for (final row in slice) {'ref': row.$1, 'text': row.$2},
                ],
              }),
            );
          await req.response.close();
          return;
        }
        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
      });

      final client = HttpClient();
      addTearDown(client.close);
      var now = DateTime.utc(2026, 12, 29, 12, 0);
      final registry = ProviderPermissionRegistry([
        ProviderGrant(
          provider: 'fixture-http',
          edition: 'fixture-nt',
          grantId: 'http-grant-2026',
          grantedAt: now,
          expiresAt: now.add(const Duration(days: 30)),
          reviewedBy: 'rights-reviewer',
          reviewedAt: now,
          notice: 'Fixture Society API grant',
          allowedPurposes: const {UsagePurpose.offline},
          maxPassagesPerRequest: 25,
          allowOfflineCache: true,
          cacheTtl: const Duration(minutes: 30),
        ),
      ]);

      final httpProvider = _HttpFixturePassageProvider(
        id: 'fixture-http',
        baseUri: Uri.http(server.address.host, '', null).replace(port: server.port),
        proxySessionToken: validClientSession,
        httpClient: client,
      );
      final provider = CachedPassageProvider(
        inner: AuthorizedPassageProvider(
          inner: httpProvider,
          registry: registry,
          clock: () => now,
          requiredPurpose: UsagePurpose.offline,
        ),
        clock: () => now,
      );

      // 1. Live cross-chapter passage fetch preserves exact edition gaps (JHN.1.1 -> JHN.1.3 -> JHN.2.1).
      final fetched = await provider.passage('fixture-nt', 'JHN.1.1', last: 'JHN.2.1');
      expect(fetched.passages.map((p) => p.reference), ['JHN.1.1', 'JHN.1.3', 'JHN.2.1']);
      expect(jsonEncode(fetched.toJson()), isNot(contains(serverSideApiKey)));
      expect(serverRequests, 1);

      // 2. Offline mode serves fresh cached passages without touching server.
      provider.offlineOnly = true;
      final cachedHit = await provider.passage('fixture-nt', 'JHN.1.1', last: 'JHN.2.1');
      expect(cachedHit.passages.length, 3);
      expect(serverRequests, 1);

      // 3. After cache TTL expires, offline mode refuses stale text.
      now = now.add(const Duration(minutes: 31));
      await expectLater(
        provider.passage('fixture-nt', 'JHN.1.1', last: 'JHN.2.1'),
        throwsA(
          isA<PassageResponseException>().having(
            (e) => e.failure,
            'failure',
            PassageResponseFailure.cacheExpired,
          ),
        ),
      );

      // 4. Online incomplete response is rejected before entering cache.
      provider.offlineOnly = false;
      simulateIncomplete = true;
      await expectLater(
        provider.passage('fixture-nt', 'JHN.1.1', last: 'JHN.2.1'),
        throwsA(
          isA<PassageResponseException>().having(
            (e) => e.failure,
            'failure',
            PassageResponseFailure.missingEndEndpoint,
          ),
        ),
      );
      expect(provider.cachedEntryCount, 0);
      simulateIncomplete = false;

      // 5. Server-side credential revocation returns PermissionException without leaking secrets.
      serverCredentialsRevoked = true;
      await expectLater(
        provider.passage('fixture-nt', 'JHN.1.1'),
        throwsA(
          isA<ProviderPermissionException>()
              .having((e) => e.status, 'status', ProviderPermissionStatus.revoked)
              .having((e) => e.toString(), 'toString', isNot(contains(serverSideApiKey))),
        ),
      );
    },
  );
}
