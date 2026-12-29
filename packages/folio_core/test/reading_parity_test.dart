import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

String get digest => List.filled(64, 'a').join();

PackInfo info(
  String licence, {
  String source = 'https://example.test/edition',
  String credit = 'Editor',
}) => PackInfo(
  id: 'test-edition',
  title: 'Test',
  language: 'en',
  licence: Licence.parse(licence),
  attribution: credit,
  source: source,
  references: 'bible',
);

Pack fixture([List<String> refs = const ['GEN.1.1', 'GEN.1.3', 'GEN.3.2', 'EXO.2.1', 'EXO.2.2']]) {
  final b = PackBuilder(info('CC0-1.0'));
  for (final (i, ref) in refs.indexed) {
    b.passage(ref);
    for (var n = 0; n <= i; n++) {
      b.token('word');
    }
  }
  return Pack.open(b.build());
}

void main() {
  test('plan preserves chapter groups, native order, explicit gaps and counts', () {
    final pack = fixture();
    final plan = ReadingPlan.forPack(pack, 2, digest);
    expect(plan.days.map((d) => (d.first, d.last, d.words)), [
      ('GEN.1.1', 'GEN.1.3', 3),
      ('GEN.3.2', 'EXO.2.2', 12),
    ]);
    expect(plan.days.fold(0, (n, d) => n + d.words), pack.tokenCount);
    expect(ReadingPlan.forPack(pack, 365, digest).days.length, 3);
    expect(() => ReadingPlan.forPack(pack, 0, digest), throwsArgumentError);
    expect(() => ReadingPlan.forPack(pack, 7, 'none'), throwsArgumentError);
  });

  test(
    'section position uses actual words, resets at the next chapter and estimates remaining time',
    () {
      final positions = ReadingSectionIndex(fixture());
      expect(positions.at(0).fraction, 0);
      expect(positions.at(1).fraction, closeTo(1 / 3, 0.0001));
      expect(positions.at(2).fraction, 0);
      expect(positions.at(4).sectionWords, 9);
      expect(positions.at(4).estimatedMinutesLeft, 1);
    },
  );

  test('single chapter and days longer than the available text', () {
    final plan = ReadingPlan.forPack(fixture(['GEN.1.1', 'GEN.1.3']), 30, digest);
    expect(plan.days.map((d) => d.first), ['GEN.1.1', 'GEN.1.3']);
    expect(plan.days.first.minutes(), 1);
    expect(() => plan.days.first.minutes(wordsPerMinute: 0), throwsArgumentError);
  });

  test('progress round trips, supports re-reading and rejects changed identity', () {
    final pack = fixture();
    final plan = ReadingPlan.forPack(pack, 3, digest);
    final original = ReadingProgress(plan, DateTime(2026, 3, 28)).mark(0).mark(0).mark(2);
    final restored = ReadingProgress.restore(plan, jsonDecode(jsonEncode(original.toJson())))!;
    expect(restored.completed, 2);
    expect(restored.next, 1);
    expect(restored.completions, {0: 2, 2: 1});
    expect(restored.scheduledDay(DateTime(2026, 3, 30)), 2);
    expect(restored.clear(0).next, 0);
    expect(
      ReadingProgress.restore(ReadingPlan.forPack(pack, 2, digest), original.toJson()),
      isNull,
    );
    expect(
      ReadingProgress.restore(
        ReadingPlan.forPack(pack, 3, List.filled(64, 'b').join()),
        original.toJson(),
      ),
      isNull,
    );
    expect(ReadingProgress.restore(plan, {'days': 3}), isNull);
    expect(() => restored.mark(3), throwsRangeError);
  });

  test('portable reading progress checks every endpoint and rejects partial corruption', () {
    final pack = fixture();
    final plan = ReadingPlan.forPack(pack, 2, digest);
    final original = ReadingProgress(plan, DateTime(2026, 12, 28)).mark(1).mark(1);
    final data = {'plan': plan.toJson(), 'progress': original.toJson()};
    ReadingProgress? load() =>
        ReadingProgress.fromExport(pack, digest, jsonDecode(jsonEncode(data)));
    expect(load()!.completions, {1: 2});
    expect(ReadingProgress.fromExport(pack, '0' * 64, data), isNull);
    final progress = data['progress']!;
    for (final invalid in [
      {'0': 1, '2': 1},
      {'00': 1},
      {'0': -1},
      {'0': '1'},
    ]) {
      progress['completed'] = invalid;
      expect(load(), isNull);
    }
    progress['completed'] = {'1': 2};
    progress['start'] = '2026-02-31T00:00:00.000Z';
    expect(load(), isNull);
    progress['start'] = original.start.toIso8601String();
    expect(load(), isNotNull);
    (data['plan']!['days'] as List).first['first'] = 'EXO.99.99';
    expect(load(), isNull);
  });

  test('rights keep corpus tier, conditions and AI separately', () {
    UsageStatus status(String licence, UsagePurpose purpose) =>
        UsageReport(info(licence)).decisions[purpose]!.status;
    expect(status('CC0-1.0', UsagePurpose.offline), UsageStatus.allowed);
    expect(status('CC-BY-4.0', UsagePurpose.redistribution), UsageStatus.conditional);
    expect(status('CC-BY-SA-4.0', UsagePurpose.redistribution), UsageStatus.conditional);
    expect(status('CC-BY-NC-4.0', UsagePurpose.commercial), UsageStatus.prohibited);
    expect(status('CC-BY-NC-4.0', UsagePurpose.offline), UsageStatus.conditional);
    expect(status('LicenseRef-Tanzil-Verbatim', UsagePurpose.redistribution), UsageStatus.unknown);
    expect(status('LicenseRef-Unknown', UsagePurpose.offline), UsageStatus.unknown);
    expect(status('LicenseRef-Public-Domain', UsagePurpose.aiTraining), UsageStatus.unknown);
    expect(
      UsageReport(
        info('CC0-1.0', source: ''),
      ).decisions.values.every((d) => d.status == UsageStatus.unknown),
      isTrue,
    );
    expect(
      UsageReport(
        info('CC0-1.0', credit: ''),
      ).decisions.values.every((d) => d.status == UsageStatus.unknown),
      isTrue,
    );
  });

  test(
    'local provider keeps source coverage and rejects missing endpoints and oversized ranges',
    () async {
      final pack = fixture();
      final provider = LocalPassageProvider(
        list: () => [pack.info],
        open: (_) async => pack,
        maxPassages: 3,
      );
      expect((await provider.editions()).single.provider, 'local');
      expect((await provider.usage(pack.info.id)).info.id, pack.info.id);
      final result = await provider.passage(pack.info.id, 'GEN.1.1', last: 'GEN.3.2');
      expect(result.passages.map((p) => p.reference), ['GEN.1.1', 'GEN.1.3', 'GEN.3.2']);
      expect(result.toJson()['coverage'], 'edition-local');
      await expectLater(provider.passage(pack.info.id, 'GEN.1.2'), throwsArgumentError);
      await expectLater(
        provider.passage(pack.info.id, 'GEN.1.1', last: 'EXO.2.2'),
        throwsRangeError,
      );
      await expectLater(provider.passage('not-installed', 'GEN.1.1'), throwsArgumentError);
    },
  );

  test('audio anchors, timestamps, silent gaps and recording identity', () {
    final pack = fixture();
    ReadAlongManifest manifest(List<AudioCue> cues) => ReadAlongManifest(
      edition: pack.info.id,
      editionSha256: digest,
      recordingSha256: digest,
      narrator: 'Fixture narrator',
      credit: 'Fixture credit',
      source: 'local fixture',
      recordingLicence: 'CC0-1.0',
      durationMs: 2000,
      cues: cues,
    );
    final audio = manifest(const [
      AudioCue('GEN.1.1', 100, 500),
      AudioCue('GEN.1.3', 700, 900, token: 0),
    ]);
    expect(audio.matches(pack, digest, digest), isTrue);
    expect(audio.matches(pack, digest, 'wrong'), isFalse);
    expect(audio.at(99), isNull);
    expect(audio.at(100)?.ref, 'GEN.1.1');
    expect(audio.at(500), isNull);
    expect(audio.at(701)?.token, 0);
    expect(audio.at(900), isNull);
    expect(manifest(const [AudioCue('GEN.1.2', 0, 100)]).matches(pack, digest, digest), isFalse);
    expect(
      manifest(const [AudioCue('GEN.1.1', 0, 100, token: 9)]).matches(pack, digest, digest),
      isFalse,
    );
    expect(
      () => manifest(const [AudioCue('GEN.1.1', 0, 800), AudioCue('GEN.1.3', 700, 900)]),
      throwsFormatException,
    );
  });

  test('themes preserve citation, edition, rationale and explicitly provisional relation', () {
    expect(thematicDossiers.map((d) => d.id).toSet().length, thematicDossiers.length);
    for (final topic in thematicDossiers) {
      expect(topic.anchors.map((a) => a.context).toSet().length, 3);
      for (final anchor in topic.anchors) {
        expect(anchor.rationale, isNotEmpty);
        expect(anchor.toJson()['review'], 'editorialCandidate');
        expect(anchor.toJson()['relation'], 'sharedTopic');
      }
    }
  });

  test(
    'PARITY-01: remote providers fail closed without reviewed edition-specific grant and enforce expiry/revocation/reporting',
    () async {
      final pack = fixture();
      var upstreamCalls = 0;
      final upstream = _FixtureRemoteProvider('remote-bib', [pack], onCall: () => upstreamCalls++);
      var now = DateTime.utc(2026, 12, 29, 12, 0);
      final registry = ProviderPermissionRegistry();
      final gated = AuthorizedPassageProvider(
        inner: upstream,
        registry: registry,
        clock: () => now,
        requiredPurpose: UsagePurpose.offline,
      );

      // 1. Rejects wildcard edition grants and non-positive TTL for offline cache.
      expect(
        () => ProviderGrant(
          provider: 'remote-bib',
          edition: '*',
          grantId: 'bad-wild',
          grantedAt: now,
          expiresAt: now.add(const Duration(days: 30)),
          notice: 'Test notice',
        ),
        throwsArgumentError,
      );
      expect(
        () => ProviderGrant(
          provider: 'remote-bib',
          edition: 'test-edition',
          grantId: 'bad-ttl',
          grantedAt: now,
          expiresAt: now.add(const Duration(days: 30)),
          notice: 'Test notice',
          allowOfflineCache: true,
        ),
        throwsArgumentError,
      );

      // 2. Missing grant: editions() hides it, usage() and passage() fail closed before hitting upstream.
      expect(await gated.editions(), isEmpty);
      await expectLater(
        gated.passage('test-edition', 'GEN.1.1'),
        throwsA(
          isA<ProviderPermissionException>().having(
            (e) => e.status,
            'status',
            ProviderPermissionStatus.missing,
          ),
        ),
      );
      expect(upstreamCalls, 1); // only editions() ran; passage() never called upstream

      // 3. Unreviewed grant still fails closed.
      registry.register(
        ProviderGrant(
          provider: 'remote-bib',
          edition: 'test-edition',
          grantId: 'gr-unreviewed',
          grantedAt: now,
          expiresAt: now.add(const Duration(days: 10)),
          notice: 'Pending sign-off',
          allowedPurposes: const {UsagePurpose.offline},
        ),
      );
      await expectLater(
        gated.usage('test-edition'),
        throwsA(
          isA<ProviderPermissionException>().having(
            (e) => e.status,
            'status',
            ProviderPermissionStatus.unreviewed,
          ),
        ),
      );

      // 4. Reviewed grant without required purpose fails with purposeDisallowed.
      registry.register(
        ProviderGrant(
          provider: 'remote-bib',
          edition: 'test-edition',
          grantId: 'gr-reviewed-no-offline',
          grantedAt: now,
          expiresAt: now.add(const Duration(days: 10)),
          reviewedBy: 'editorial-board',
          reviewedAt: now,
          notice: 'Reviewed online-only grant',
          allowedPurposes: const {UsagePurpose.redistribution},
        ),
      );
      await expectLater(
        gated.passage('test-edition', 'GEN.1.1'),
        throwsA(
          isA<ProviderPermissionException>().having(
            (e) => e.status,
            'status',
            ProviderPermissionStatus.purposeDisallowed,
          ),
        ),
      );

      // 5. Active reviewed grant round-trips JSON and allows editions(), usage(), passage().
      final activeGrant = ProviderGrant(
        provider: 'remote-bib',
        edition: 'test-edition',
        grantId: 'gr-2026-01',
        grantedAt: now,
        expiresAt: now.add(const Duration(days: 15)),
        reviewedBy: 'editorial-board',
        reviewedAt: now,
        notice: 'Edition-specific grant for Test',
        allowedPurposes: const {UsagePurpose.offline},
        maxPassagesPerRequest: 4,
        allowOfflineCache: true,
        cacheTtl: const Duration(hours: 6),
      );
      final roundTripped = ProviderGrant.fromJson(jsonDecode(jsonEncode(activeGrant.toJson())))!;
      expect(roundTripped.grantId, 'gr-2026-01');
      expect(roundTripped.isReviewed, isTrue);
      registry.register(roundTripped);

      expect((await gated.editions()).map((e) => e.edition.id), ['test-edition']);
      expect((await gated.usage('test-edition')).info.id, 'test-edition');
      final res = await gated.passage('test-edition', 'GEN.1.1', last: 'GEN.3.2');
      expect(res.passages.map((p) => p.reference), ['GEN.1.1', 'GEN.1.3', 'GEN.3.2']);

      // Compliance report flags soon-expiring grant (15 days <= 30-day window).
      final report = registry.report(now);
      expect((report['counts']! as Map)['active'], 1);
      expect((report['expiringSoon']! as List).length, 1);

      // 6. Expiry immediately blocks further calls.
      now = now.add(const Duration(days: 15));
      await expectLater(
        gated.passage('test-edition', 'GEN.1.1'),
        throwsA(
          isA<ProviderPermissionException>().having(
            (e) => e.status,
            'status',
            ProviderPermissionStatus.expired,
          ),
        ),
      );

      // 7. Revocation takes precedence even before expiry and is logged in auditLog.
      now = DateTime.utc(2026, 12, 30, 12, 0);
      expect(
        registry.revoke('remote-bib', 'test-edition', at: now, reason: 'Publisher withdrew grant'),
        isTrue,
      );
      await expectLater(
        gated.passage('test-edition', 'GEN.1.1'),
        throwsA(
          isA<ProviderPermissionException>()
              .having((e) => e.status, 'status', ProviderPermissionStatus.revoked)
              .having((e) => e.message, 'message', contains('Publisher withdrew grant')),
        ),
      );
      expect(
        gated.auditLog.any((e) => !e.allowed && e.status == ProviderPermissionStatus.revoked),
        isTrue,
      );
    },
  );

  test(
    'PARITY-04: CachedPassageProvider enforces offline policy, expired caches, cross-chapter gaps, and rejects incomplete responses',
    () async {
      final pack = fixture();
      var fetches = 0;
      var dropLast = false;
      var blankMiddle = false;
      final upstream = _FixtureRemoteProvider(
        'remote-bib',
        [pack],
        onCall: () => fetches++,
        mutatePassages: (rows) {
          if (dropLast && rows.length > 1) return rows.sublist(0, rows.length - 1);
          if (blankMiddle && rows.length > 1) {
            return [rows.first, (reference: rows[1].reference, text: '   '), ...rows.skip(2)];
          }
          return rows;
        },
      );
      var now = DateTime.utc(2026, 12, 29, 12, 0);
      final registry = ProviderPermissionRegistry([
        ProviderGrant(
          provider: 'remote-bib',
          edition: 'test-edition',
          grantId: 'gr-cache-1',
          grantedAt: now,
          expiresAt: now.add(const Duration(days: 7)),
          reviewedBy: 'reviewer-a',
          reviewedAt: now,
          notice: 'Cached test grant',
          allowedPurposes: const {UsagePurpose.offline},
          maxPassagesPerRequest: 10,
          allowOfflineCache: true,
          cacheTtl: const Duration(hours: 2),
        ),
      ]);
      final cached = CachedPassageProvider(
        inner: AuthorizedPassageProvider(inner: upstream, registry: registry, clock: () => now),
        clock: () => now,
      );

      // 1. Cross-chapter gap preserved honestly (GEN.1.3 -> GEN.3.2 -> EXO.2.1 without invented verses).
      final crossChapter = await cached.passage('test-edition', 'GEN.1.3', last: 'EXO.2.1');
      expect(crossChapter.passages.map((p) => p.reference), ['GEN.1.3', 'GEN.3.2', 'EXO.2.1']);
      expect(fetches, 1);

      // 2. Offline mode serves fresh cached entry without touching upstream.
      cached.offlineOnly = true;
      final fromCache = await cached.passage('test-edition', 'GEN.1.3', last: 'EXO.2.1');
      expect(fromCache.passages.length, 3);
      expect(fetches, 1);
      expect(cached.cacheLog.last.fromCache, isTrue);

      // 3. Offline cache miss fails cleanly with offlineUnavailable.
      await expectLater(
        cached.passage('test-edition', 'GEN.1.1'),
        throwsA(
          isA<PassageResponseException>().having(
            (e) => e.failure,
            'failure',
            PassageResponseFailure.offlineUnavailable,
          ),
        ),
      );

      // 4. Expired cache entry MUST NOT be served offline.
      now = now.add(const Duration(hours: 2, minutes: 1));
      await expectLater(
        cached.passage('test-edition', 'GEN.1.3', last: 'EXO.2.1'),
        throwsA(
          isA<PassageResponseException>().having(
            (e) => e.failure,
            'failure',
            PassageResponseFailure.cacheExpired,
          ),
        ),
      );

      // 5. Back online: incomplete response (dropped end endpoint) is rejected and not cached.
      cached.offlineOnly = false;
      dropLast = true;
      await expectLater(
        cached.passage('test-edition', 'GEN.1.1', last: 'GEN.3.2'),
        throwsA(
          isA<PassageResponseException>().having(
            (e) => e.failure,
            'failure',
            PassageResponseFailure.missingEndEndpoint,
          ),
        ),
      );
      dropLast = false;

      // 6. Blank passage text in middle of range is rejected.
      blankMiddle = true;
      await expectLater(
        cached.passage('test-edition', 'GEN.1.1', last: 'GEN.3.2'),
        throwsA(
          isA<PassageResponseException>().having(
            (e) => e.failure,
            'failure',
            PassageResponseFailure.emptyPassageText,
          ),
        ),
      );
      blankMiddle = false;

      // 7. Revoking the grant immediately invalidates even fresh cached passages.
      await cached.passage('test-edition', 'GEN.1.1', last: 'GEN.1.3');
      expect(cached.cachedEntryCount, 1);
      registry.revoke('remote-bib', 'test-edition', at: now, reason: 'Terms changed');
      cached.offlineOnly = true;
      await expectLater(
        cached.passage('test-edition', 'GEN.1.1', last: 'GEN.1.3'),
        throwsA(
          isA<ProviderPermissionException>().having(
            (e) => e.status,
            'status',
            ProviderPermissionStatus.revoked,
          ),
        ),
      );
      expect(cached.cachedEntryCount, 0);
    },
  );

  test(
    'PARITY-06: portable attributed links preserve edition, range, licence, and attribution',
    () {
      final pack = fixture();
      final single = EditionCitation.passages(pack, 0, 0);
      final singleUrl = single.portableLink();
      expect(singleUrl, 'https://crispstrobe.github.io/CrispFolio/#/read/test-edition/GEN.1.1');
      expect(EditionCitation.parsePortableLink(singleUrl), (
        edition: 'test-edition',
        ref: 'GEN.1.1',
        endRef: null,
      ));

      final range = EditionCitation.passages(pack, 0, 2);
      final rangeUrl = range.portableLink(baseUrl: 'https://crispstro.be/folio/');
      expect(rangeUrl, 'https://crispstro.be/folio/#/read/test-edition/GEN.1.1?end=GEN.3.2');
      expect(EditionCitation.parsePortableLink(rangeUrl), (
        edition: 'test-edition',
        ref: 'GEN.1.1',
        endRef: 'GEN.3.2',
      ));
      expect(EditionCitation.parsePortableLink('/read/test-edition/EXO.2.1'), (
        edition: 'test-edition',
        ref: 'EXO.2.1',
        endRef: null,
      ));
      expect(EditionCitation.parsePortableLink('https://example.test/not-a-route'), isNull);

      final attributed = range.attributedLink();
      expect(attributed, contains('GEN.1.1–GEN.3.2'));
      expect(attributed, contains('CC0-1.0; Editor'));
      expect(attributed, contains('Source: https://example.test/edition'));
      expect(attributed, contains(range.portableLink()));
    },
  );
}

class _FixtureRemoteProvider implements PassageProvider {
  _FixtureRemoteProvider(this.id, this._packs, {this.onCall, this.mutatePassages});

  @override
  final String id;
  final List<Pack> _packs;
  final void Function()? onCall;
  final List<({String reference, String text})> Function(
    List<({String reference, String text})> rows,
  )?
  mutatePassages;

  @override
  Future<List<ProviderEdition>> editions() async {
    onCall?.call();
    return [for (final p in _packs) ProviderEdition(id, p.info)];
  }

  @override
  Future<UsageReport> usage(String edition) async {
    onCall?.call();
    final pack = _packs.firstWhere((p) => p.info.id == edition);
    return UsageReport(pack.info);
  }

  @override
  Future<PassageResult> passage(String edition, String first, {String? last}) async {
    onCall?.call();
    final pack = _packs.firstWhere((p) => p.info.id == edition);
    final start = pack.find(first).first;
    final end = pack.find(last ?? first).first;
    var rows = [
      for (var i = start; i <= end; i++) (reference: pack.refs[i], text: pack.passageText(i)),
    ];
    if (mutatePassages != null) rows = mutatePassages!(rows);
    return PassageResult(ProviderEdition(id, pack.info), rows, UsageReport(pack.info));
  }
}
