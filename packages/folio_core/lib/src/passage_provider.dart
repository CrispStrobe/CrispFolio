import 'pack.dart';
import 'usage_rights.dart';

/// Provider-qualified identity avoids accidentally switching translations when
/// an upstream uses the same edition ID. No network provider is implicit.
class ProviderEdition {
  const ProviderEdition(this.provider, this.edition);
  final String provider;
  final PackInfo edition;
}

class PassageResult {
  const PassageResult(this.edition, this.passages, this.usage);
  final ProviderEdition edition;
  final List<({String reference, String text})> passages;
  final UsageReport usage;

  /// A result covers only the edition's actual rows, not every canonical verse
  /// between its endpoints. No guessed or borrowed rows are inserted.
  Map<String, Object?> toJson() => {
    'provider': edition.provider,
    'edition': edition.edition.toJson(),
    'coverage': 'edition-local',
    'passages': [
      for (final p in passages) {'ref': p.reference, 'text': p.text},
    ],
    'usage': usage.toJson(),
  };
}

abstract interface class PassageProvider {
  String get id;
  Future<List<ProviderEdition>> editions();
  Future<UsageReport> usage(String edition);
  Future<PassageResult> passage(String edition, String first, {String? last});
}

/// Installed packs are a provider. Exact endpoints and bounded ranges avoid
/// silent truncation, cross-edition substitution and unrequested bulk reads.
class LocalPassageProvider implements PassageProvider {
  LocalPassageProvider({required this.list, required this.open, this.maxPassages = 500}) {
    if (maxPassages <= 0) throw ArgumentError.value(maxPassages);
  }
  final List<PackInfo> Function() list;
  final Future<Pack> Function(String) open;
  final int maxPassages;

  @override
  String get id => 'local';

  @override
  Future<List<ProviderEdition>> editions() async => [
    for (final info in list()) ProviderEdition(id, info),
  ];

  PackInfo _info(String edition) =>
      list().where((p) => p.id == edition).firstOrNull ??
      (throw ArgumentError.value(edition, 'edition', 'Not installed'));

  @override
  Future<UsageReport> usage(String edition) async => UsageReport(_info(edition));

  @override
  Future<PassageResult> passage(String edition, String first, {String? last}) async {
    _info(edition);
    final pack = await open(edition);
    if (pack.info.id != edition) throw StateError('Provider returned a different edition');
    int exact(String ref) {
      final match = pack.find(ref).where((p) => pack.refs[p] == ref).firstOrNull;
      if (match == null) throw ArgumentError.value(ref, 'reference', 'Not present in edition');
      return match;
    }

    final start = exact(first), end = exact(last ?? first);
    if (end < start || end - start + 1 > maxPassages) {
      throw RangeError('Reversed or oversized passage range');
    }
    return PassageResult(
      ProviderEdition(id, pack.info),
      List.unmodifiable([
        for (var p = start; p <= end; p++) (reference: pack.refs[p], text: pack.passageText(p)),
      ]),
      UsageReport(pack.info),
    );
  }
}

/// Lifecycle and enforcement status of an edition-specific provider grant (`PARITY-01`).
enum ProviderPermissionStatus {
  /// Reviewed, non-expired, non-revoked grant permits the requested access.
  active,

  /// No grant has been registered for this `(provider, edition)` pair.
  missing,

  /// A grant record exists but has not completed independent review.
  unreviewed,

  /// The grant's expiry timestamp has passed.
  expired,

  /// The grant was explicitly revoked.
  revoked,

  /// The grant does not authorize the requested [UsagePurpose].
  purposeDisallowed,

  /// Offline caching or offline access is not permitted by this grant.
  offlineDisallowed,
}

/// Reviewed, edition-specific permission grant required before enabling any
/// remote [PassageProvider] (`PARITY-01`).
///
/// Wildcard editions (`*`) and unexpiry-bounded grants are rejected on
/// construction so permissions remain explicit and auditable.
class ProviderGrant {
  ProviderGrant({
    required this.provider,
    required this.edition,
    required this.grantId,
    required this.grantedAt,
    required this.expiresAt,
    required this.notice,
    this.reviewedBy = '',
    this.reviewedAt,
    this.revokedAt,
    this.revocationReason = '',
    Set<UsagePurpose> allowedPurposes = const {},
    this.maxPassagesPerRequest = 50,
    this.allowOfflineCache = false,
    this.cacheTtl = Duration.zero,
  }) : allowedPurposes = Set.unmodifiable(allowedPurposes) {
    final p = provider.trim();
    final e = edition.trim();
    if (p.isEmpty || p != provider) {
      throw ArgumentError.value(provider, 'provider', 'Must be a non-empty trimmed provider ID');
    }
    if (e.isEmpty || e != edition || e == '*' || e.contains('*')) {
      throw ArgumentError.value(edition, 'edition', 'Grant must target one exact edition ID');
    }
    if (grantId.trim().isEmpty) {
      throw ArgumentError.value(grantId, 'grantId', 'Must be non-empty');
    }
    if (!expiresAt.toUtc().isAfter(grantedAt.toUtc())) {
      throw ArgumentError.value(expiresAt, 'expiresAt', 'Must be strictly after grantedAt');
    }
    if (maxPassagesPerRequest <= 0) {
      throw ArgumentError.value(maxPassagesPerRequest, 'maxPassagesPerRequest', 'Must be positive');
    }
    if (cacheTtl.isNegative) {
      throw ArgumentError.value(cacheTtl, 'cacheTtl', 'Cannot be negative');
    }
    if (allowOfflineCache && cacheTtl == Duration.zero) {
      throw ArgumentError.value(
        cacheTtl,
        'cacheTtl',
        'Offline cache grants must specify a positive cacheTtl',
      );
    }
    if (notice.trim().isEmpty) {
      throw ArgumentError.value(notice, 'notice', 'Required attribution or provider terms notice');
    }
  }

  final String provider;
  final String edition;
  final String grantId;
  final DateTime grantedAt;
  final DateTime expiresAt;
  final String reviewedBy;
  final DateTime? reviewedAt;
  final DateTime? revokedAt;
  final String revocationReason;
  final Set<UsagePurpose> allowedPurposes;
  final int maxPassagesPerRequest;
  final bool allowOfflineCache;
  final Duration cacheTtl;
  final String notice;

  /// Whether an independent reviewer has signed off on this grant.
  bool get isReviewed => reviewedBy.trim().isNotEmpty && reviewedAt != null;

  /// Evaluates grant status fail-closed at [now].
  ProviderPermissionStatus statusAt(
    DateTime now, {
    UsagePurpose? purpose,
    bool requireOfflineCache = false,
  }) {
    final utcNow = now.toUtc();
    if (revokedAt != null && !utcNow.isBefore(revokedAt!.toUtc())) {
      return ProviderPermissionStatus.revoked;
    }
    if (!isReviewed) {
      return ProviderPermissionStatus.unreviewed;
    }
    if (!utcNow.isBefore(expiresAt.toUtc())) {
      return ProviderPermissionStatus.expired;
    }
    if (requireOfflineCache && !allowOfflineCache) {
      return ProviderPermissionStatus.offlineDisallowed;
    }
    if (purpose != null && !allowedPurposes.contains(purpose)) {
      return ProviderPermissionStatus.purposeDisallowed;
    }
    return ProviderPermissionStatus.active;
  }

  /// Returns a revoked copy of this grant taking effect at [at].
  ProviderGrant revoke(DateTime at, {required String reason}) {
    if (reason.trim().isEmpty) {
      throw ArgumentError.value(reason, 'reason', 'Revocation reason is required');
    }
    return ProviderGrant(
      provider: provider,
      edition: edition,
      grantId: grantId,
      grantedAt: grantedAt,
      expiresAt: expiresAt,
      notice: notice,
      reviewedBy: reviewedBy,
      reviewedAt: reviewedAt,
      revokedAt: at.toUtc(),
      revocationReason: reason.trim(),
      allowedPurposes: allowedPurposes,
      maxPassagesPerRequest: maxPassagesPerRequest,
      allowOfflineCache: allowOfflineCache,
      cacheTtl: cacheTtl,
    );
  }

  Map<String, Object?> toJson() => {
    'provider': provider,
    'edition': edition,
    'grantId': grantId,
    'grantedAt': grantedAt.toUtc().toIso8601String(),
    'expiresAt': expiresAt.toUtc().toIso8601String(),
    'reviewedBy': reviewedBy,
    if (reviewedAt != null) 'reviewedAt': reviewedAt!.toUtc().toIso8601String(),
    if (revokedAt != null) 'revokedAt': revokedAt!.toUtc().toIso8601String(),
    if (revocationReason.isNotEmpty) 'revocationReason': revocationReason,
    'allowedPurposes': [for (final p in allowedPurposes) p.name]..sort(),
    'maxPassagesPerRequest': maxPassagesPerRequest,
    'allowOfflineCache': allowOfflineCache,
    'cacheTtlSeconds': cacheTtl.inSeconds,
    'notice': notice,
  };

  /// Parses a serialized [ProviderGrant], returning `null` if malformed.
  static ProviderGrant? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final provider = raw['provider'];
    final edition = raw['edition'];
    final grantId = raw['grantId'];
    final grantedRaw = raw['grantedAt'];
    final expiresRaw = raw['expiresAt'];
    final notice = raw['notice'];
    if (provider is! String ||
        edition is! String ||
        grantId is! String ||
        grantedRaw is! String ||
        expiresRaw is! String ||
        notice is! String) {
      return null;
    }
    final grantedAt = DateTime.tryParse(grantedRaw);
    final expiresAt = DateTime.tryParse(expiresRaw);
    if (grantedAt == null || expiresAt == null) return null;

    final reviewedBy = raw['reviewedBy'] is String ? raw['reviewedBy'] as String : '';
    final reviewedAtRaw = raw['reviewedAt'];
    final reviewedAt = reviewedAtRaw is String ? DateTime.tryParse(reviewedAtRaw) : null;
    if (reviewedAtRaw != null && reviewedAt == null) return null;

    final revokedAtRaw = raw['revokedAt'];
    final revokedAt = revokedAtRaw is String ? DateTime.tryParse(revokedAtRaw) : null;
    if (revokedAtRaw != null && revokedAt == null) return null;

    final revocationReason = raw['revocationReason'] is String
        ? raw['revocationReason'] as String
        : '';

    final purposesRaw = raw['allowedPurposes'];
    final purposes = <UsagePurpose>{};
    if (purposesRaw is List) {
      for (final item in purposesRaw) {
        if (item is! String) return null;
        final match = UsagePurpose.values.where((p) => p.name == item).firstOrNull;
        if (match == null) return null;
        purposes.add(match);
      }
    } else if (purposesRaw != null) {
      return null;
    }

    final maxPassages = raw['maxPassagesPerRequest'] is int
        ? raw['maxPassagesPerRequest'] as int
        : 50;
    final allowOfflineCache = raw['allowOfflineCache'] is bool
        ? raw['allowOfflineCache'] as bool
        : false;
    final cacheTtlSeconds = raw['cacheTtlSeconds'] is int ? raw['cacheTtlSeconds'] as int : 0;

    try {
      return ProviderGrant(
        provider: provider,
        edition: edition,
        grantId: grantId,
        grantedAt: grantedAt.toUtc(),
        expiresAt: expiresAt.toUtc(),
        notice: notice,
        reviewedBy: reviewedBy,
        reviewedAt: reviewedAt?.toUtc(),
        revokedAt: revokedAt?.toUtc(),
        revocationReason: revocationReason,
        allowedPurposes: purposes,
        maxPassagesPerRequest: maxPassages,
        allowOfflineCache: allowOfflineCache,
        cacheTtl: Duration(seconds: cacheTtlSeconds),
      );
    } on ArgumentError {
      return null;
    }
  }
}

/// Evaluation result for a single `(provider, edition)` permission check (`PARITY-01`).
class ProviderPermissionDecision {
  const ProviderPermissionDecision({
    required this.provider,
    required this.edition,
    required this.status,
    required this.reason,
    required this.checkedAt,
    this.grant,
  });

  final String provider;
  final String edition;
  final ProviderPermissionStatus status;
  final String reason;
  final DateTime checkedAt;
  final ProviderGrant? grant;

  bool get isAllowed => status == ProviderPermissionStatus.active;

  Map<String, Object?> toJson() => {
    'provider': provider,
    'edition': edition,
    'status': status.name,
    'allowed': isAllowed,
    'reason': reason,
    'checkedAt': checkedAt.toUtc().toIso8601String(),
    if (grant != null) 'grantId': grant!.grantId,
    if (grant != null) 'expiresAt': grant!.expiresAt.toUtc().toIso8601String(),
  };
}

/// Fail-closed exception raised when a provider request lacks an active reviewed grant.
class ProviderPermissionException implements Exception {
  const ProviderPermissionException({
    required this.provider,
    required this.edition,
    required this.status,
    required this.message,
    this.grantId,
  });

  final String provider;
  final String edition;
  final ProviderPermissionStatus status;
  final String message;
  final String? grantId;

  @override
  String toString() => 'ProviderPermissionException($provider/$edition: ${status.name} — $message)';
}

/// Failure modes for upstream passage responses and offline/cache policies (`PARITY-04`).
enum PassageResponseFailure {
  emptyResponse,
  providerMismatch,
  editionMismatch,
  missingStartEndpoint,
  missingEndEndpoint,
  emptyPassageText,
  duplicateReference,
  exceedsLimit,
  offlineUnavailable,
  cacheExpired,
}

/// Exception raised when an upstream passage response violates completeness,
/// identity, limit, cache-expiry, or offline-policy invariants (`PARITY-04`).
class PassageResponseException implements Exception {
  const PassageResponseException({
    required this.provider,
    required this.edition,
    required this.failure,
    required this.message,
  });

  final String provider;
  final String edition;
  final PassageResponseFailure failure;
  final String message;

  @override
  String toString() => 'PassageResponseException($provider/$edition: ${failure.name} — $message)';
}

/// Structured audit entry emitted on every authorized or denied provider action (`PARITY-01`).
class ProviderAccessAuditEntry {
  const ProviderAccessAuditEntry({
    required this.provider,
    required this.edition,
    required this.action,
    required this.allowed,
    required this.status,
    required this.at,
    this.passagesReturned = 0,
    this.fromCache = false,
    this.detail = '',
  });

  final String provider;
  final String edition;
  final String action;
  final bool allowed;
  final ProviderPermissionStatus status;
  final DateTime at;
  final int passagesReturned;
  final bool fromCache;
  final String detail;

  Map<String, Object?> toJson() => {
    'provider': provider,
    'edition': edition,
    'action': action,
    'allowed': allowed,
    'status': status.name,
    'at': at.toUtc().toIso8601String(),
    'passagesReturned': passagesReturned,
    'fromCache': fromCache,
    if (detail.isNotEmpty) 'detail': detail,
  };
}

/// Registry of edition-specific reviewed provider grants with expiry, revocation,
/// and compliance reporting (`PARITY-01`).
class ProviderPermissionRegistry {
  ProviderPermissionRegistry([Iterable<ProviderGrant> initial = const []]) {
    for (final grant in initial) {
      register(grant);
    }
  }

  final Map<String, ProviderGrant> _grants = {};

  static String _key(String provider, String edition) => '$provider::$edition';

  void register(ProviderGrant grant) {
    _grants[_key(grant.provider, grant.edition)] = grant;
  }

  ProviderGrant? grantFor(String provider, String edition) => _grants[_key(provider, edition)];

  List<ProviderGrant> grantsForProvider(String provider) => [
    for (final g in _grants.values)
      if (g.provider == provider) g,
  ];

  List<ProviderGrant> get allGrants => List.unmodifiable(_grants.values);

  /// Revokes an existing grant immediately as of [at]. Returns `true` if found.
  bool revoke(String provider, String edition, {required DateTime at, required String reason}) {
    final k = _key(provider, edition);
    final current = _grants[k];
    if (current == null) return false;
    _grants[k] = current.revoke(at, reason: reason);
    return true;
  }

  /// Evaluates whether [provider] is permitted to serve [edition] at [now].
  ProviderPermissionDecision evaluate(
    String provider,
    String edition, {
    required DateTime now,
    UsagePurpose? purpose,
    bool requireOfflineCache = false,
  }) {
    final grant = grantFor(provider, edition);
    if (grant == null) {
      return ProviderPermissionDecision(
        provider: provider,
        edition: edition,
        status: ProviderPermissionStatus.missing,
        reason: 'No reviewed edition-specific grant exists for $provider/$edition.',
        checkedAt: now,
      );
    }
    final status = grant.statusAt(now, purpose: purpose, requireOfflineCache: requireOfflineCache);
    final reason = switch (status) {
      ProviderPermissionStatus.active =>
        'Active reviewed grant ${grant.grantId} (expires ${grant.expiresAt.toUtc().toIso8601String()}).',
      ProviderPermissionStatus.missing =>
        'No reviewed edition-specific grant exists for $provider/$edition.',
      ProviderPermissionStatus.unreviewed =>
        'Grant ${grant.grantId} has not been signed off by an independent reviewer.',
      ProviderPermissionStatus.expired =>
        'Grant ${grant.grantId} expired at ${grant.expiresAt.toUtc().toIso8601String()}.',
      ProviderPermissionStatus.revoked =>
        'Grant ${grant.grantId} was revoked: ${grant.revocationReason}.',
      ProviderPermissionStatus.purposeDisallowed =>
        'Grant ${grant.grantId} does not permit purpose ${purpose?.name ?? 'requested'}.',
      ProviderPermissionStatus.offlineDisallowed =>
        'Grant ${grant.grantId} does not permit offline caching.',
    };
    return ProviderPermissionDecision(
      provider: provider,
      edition: edition,
      status: status,
      reason: reason,
      checkedAt: now,
      grant: grant,
    );
  }

  /// Produces a compliance report across all registered grants at [now],
  /// highlighting active, expired, revoked, unreviewed, and soon-expiring grants.
  Map<String, Object?> report(DateTime now, {Duration expiringWithin = const Duration(days: 30)}) {
    final utcNow = now.toUtc();
    var active = 0, unreviewed = 0, expired = 0, revoked = 0;
    final expiringSoon = <Map<String, Object?>>[];
    final entries = <Map<String, Object?>>[];
    for (final grant in _grants.values) {
      final status = grant.statusAt(utcNow);
      switch (status) {
        case ProviderPermissionStatus.active:
          active++;
          final remaining = grant.expiresAt.toUtc().difference(utcNow);
          if (remaining <= expiringWithin) {
            expiringSoon.add({
              'provider': grant.provider,
              'edition': grant.edition,
              'grantId': grant.grantId,
              'expiresAt': grant.expiresAt.toUtc().toIso8601String(),
              'daysRemaining': remaining.inDays,
            });
          }
        case ProviderPermissionStatus.unreviewed:
          unreviewed++;
        case ProviderPermissionStatus.expired:
          expired++;
        case ProviderPermissionStatus.revoked:
          revoked++;
        case ProviderPermissionStatus.missing:
        case ProviderPermissionStatus.purposeDisallowed:
        case ProviderPermissionStatus.offlineDisallowed:
          break;
      }
      entries.add({...grant.toJson(), 'status': status.name});
    }
    return {
      'checkedAt': utcNow.toIso8601String(),
      'total': _grants.length,
      'counts': {
        'active': active,
        'unreviewed': unreviewed,
        'expired': expired,
        'revoked': revoked,
      },
      'expiringSoon': expiringSoon,
      'grants': entries,
    };
  }
}

/// Validates an upstream [PassageResult] against strict completeness, identity,
/// and per-request limit invariants (`PARITY-04`).
void validatePassageResponse(
  PassageResult result, {
  required String expectedProvider,
  required String expectedEdition,
  required String first,
  String? last,
  required int maxPassages,
}) {
  final endRef = last ?? first;
  if (result.edition.provider != expectedProvider) {
    throw PassageResponseException(
      provider: expectedProvider,
      edition: expectedEdition,
      failure: PassageResponseFailure.providerMismatch,
      message: 'Expected provider "$expectedProvider" but received "${result.edition.provider}".',
    );
  }
  if (result.edition.edition.id != expectedEdition) {
    throw PassageResponseException(
      provider: expectedProvider,
      edition: expectedEdition,
      failure: PassageResponseFailure.editionMismatch,
      message: 'Expected edition "$expectedEdition" but received "${result.edition.edition.id}".',
    );
  }
  if (result.passages.isEmpty) {
    throw PassageResponseException(
      provider: expectedProvider,
      edition: expectedEdition,
      failure: PassageResponseFailure.emptyResponse,
      message: 'Upstream returned zero passages for $first..$endRef.',
    );
  }
  if (result.passages.length > maxPassages) {
    throw PassageResponseException(
      provider: expectedProvider,
      edition: expectedEdition,
      failure: PassageResponseFailure.exceedsLimit,
      message: 'Upstream returned ${result.passages.length} passages (limit $maxPassages).',
    );
  }
  if (result.passages.first.reference != first) {
    throw PassageResponseException(
      provider: expectedProvider,
      edition: expectedEdition,
      failure: PassageResponseFailure.missingStartEndpoint,
      message:
          'Incomplete response: expected start "$first" but received "${result.passages.first.reference}".',
    );
  }
  if (result.passages.last.reference != endRef) {
    throw PassageResponseException(
      provider: expectedProvider,
      edition: expectedEdition,
      failure: PassageResponseFailure.missingEndEndpoint,
      message:
          'Incomplete response: expected end "$endRef" but received "${result.passages.last.reference}".',
    );
  }
  final seen = <String>{};
  for (final p in result.passages) {
    if (!seen.add(p.reference)) {
      throw PassageResponseException(
        provider: expectedProvider,
        edition: expectedEdition,
        failure: PassageResponseFailure.duplicateReference,
        message: 'Upstream returned duplicate reference "${p.reference}".',
      );
    }
    if (p.text.trim().isEmpty) {
      throw PassageResponseException(
        provider: expectedProvider,
        edition: expectedEdition,
        failure: PassageResponseFailure.emptyPassageText,
        message: 'Incomplete response: empty text for "${p.reference}".',
      );
    }
  }
}

/// Fail-closed permission gate wrapping any [PassageProvider] (`PARITY-01`).
///
/// Every call requires an active, reviewed, non-expired, non-revoked
/// edition-specific [ProviderGrant] in [registry], enforces per-request caps
/// and response validation, and records structured audit entries.
class AuthorizedPassageProvider implements PassageProvider {
  AuthorizedPassageProvider({
    required this.inner,
    required this.registry,
    DateTime Function()? clock,
    this.requiredPurpose,
  }) : _clock = clock ?? _utcNow;

  final PassageProvider inner;
  final ProviderPermissionRegistry registry;
  final DateTime Function() _clock;
  final UsagePurpose? requiredPurpose;
  final List<ProviderAccessAuditEntry> _auditLog = [];

  static DateTime _utcNow() => DateTime.now().toUtc();

  List<ProviderAccessAuditEntry> get auditLog => List.unmodifiable(_auditLog);

  @override
  String get id => inner.id;

  ProviderGrant _requireGrant(
    String edition,
    String action, {
    UsagePurpose? purpose,
    bool requireOfflineCache = false,
  }) {
    final now = _clock().toUtc();
    final decision = registry.evaluate(
      id,
      edition,
      now: now,
      purpose: purpose ?? requiredPurpose,
      requireOfflineCache: requireOfflineCache,
    );
    if (!decision.isAllowed) {
      _auditLog.add(
        ProviderAccessAuditEntry(
          provider: id,
          edition: edition,
          action: action,
          allowed: false,
          status: decision.status,
          at: now,
          detail: decision.reason,
        ),
      );
      throw ProviderPermissionException(
        provider: id,
        edition: edition,
        status: decision.status,
        message: decision.reason,
        grantId: decision.grant?.grantId,
      );
    }
    return decision.grant!;
  }

  @override
  Future<List<ProviderEdition>> editions() async {
    final now = _clock().toUtc();
    final upstream = await inner.editions();
    final allowed = <ProviderEdition>[];
    for (final entry in upstream) {
      if (entry.provider != id) continue;
      final decision = registry.evaluate(id, entry.edition.id, now: now, purpose: requiredPurpose);
      if (decision.isAllowed) allowed.add(entry);
    }
    _auditLog.add(
      ProviderAccessAuditEntry(
        provider: id,
        edition: '*',
        action: 'editions',
        allowed: true,
        status: ProviderPermissionStatus.active,
        at: now,
        passagesReturned: allowed.length,
        detail: '${allowed.length} of ${upstream.length} upstream editions permitted',
      ),
    );
    return List.unmodifiable(allowed);
  }

  @override
  Future<UsageReport> usage(String edition) async {
    final grant = _requireGrant(edition, 'usage');
    final now = _clock().toUtc();
    final report = await inner.usage(edition);
    if (report.info.id != edition) {
      throw PassageResponseException(
        provider: id,
        edition: edition,
        failure: PassageResponseFailure.editionMismatch,
        message: 'Expected usage report for "$edition" but received "${report.info.id}".',
      );
    }
    _auditLog.add(
      ProviderAccessAuditEntry(
        provider: id,
        edition: edition,
        action: 'usage',
        allowed: true,
        status: ProviderPermissionStatus.active,
        at: now,
        detail: grant.grantId,
      ),
    );
    return report;
  }

  @override
  Future<PassageResult> passage(String edition, String first, {String? last}) async {
    final grant = _requireGrant(edition, 'passage');
    final now = _clock().toUtc();
    final result = await inner.passage(edition, first, last: last);
    validatePassageResponse(
      result,
      expectedProvider: id,
      expectedEdition: edition,
      first: first,
      last: last,
      maxPassages: grant.maxPassagesPerRequest,
    );
    _auditLog.add(
      ProviderAccessAuditEntry(
        provider: id,
        edition: edition,
        action: 'passage',
        allowed: true,
        status: ProviderPermissionStatus.active,
        at: now,
        passagesReturned: result.passages.length,
        detail: '$first..${last ?? first}',
      ),
    );
    return result;
  }
}

class _CachedPassageEntry {
  const _CachedPassageEntry({
    required this.result,
    required this.cachedAt,
    required this.expiresAt,
    required this.grantId,
  });

  final PassageResult result;
  final DateTime cachedAt;
  final DateTime expiresAt;
  final String grantId;
}

/// Permission-aware, TTL-bounded passage cache enforcing offline policy and
/// immediate invalidation on grant revocation or expiry (`PARITY-01` & `PARITY-04`).
class CachedPassageProvider implements PassageProvider {
  CachedPassageProvider({required this.inner, DateTime Function()? clock, this.offlineOnly = false})
    : _clock = clock ?? inner._clock;

  final AuthorizedPassageProvider inner;
  final DateTime Function() _clock;

  /// When `true`, network calls are blocked; only fresh, grant-permitted cached
  /// entries may be served.
  bool offlineOnly;

  final Map<String, _CachedPassageEntry> _cache = {};
  final List<ProviderAccessAuditEntry> _cacheLog = [];

  List<ProviderAccessAuditEntry> get cacheLog => List.unmodifiable(_cacheLog);

  int get cachedEntryCount => _cache.length;

  @override
  String get id => inner.id;

  static String _cacheKey(String edition, String first, String? last) =>
      '$edition::$first::${last ?? first}';

  /// Removes all entries whose TTL or grant expiry has passed.
  int purgeExpired() {
    final now = _clock().toUtc();
    final before = _cache.length;
    _cache.removeWhere((_, entry) => !now.isBefore(entry.expiresAt));
    return before - _cache.length;
  }

  /// Drops all cached passages belonging to [edition].
  void invalidateEdition(String edition) {
    _cache.removeWhere((key, _) => key.startsWith('$edition::'));
  }

  @override
  Future<List<ProviderEdition>> editions() async {
    if (offlineOnly) {
      throw PassageResponseException(
        provider: id,
        edition: '*',
        failure: PassageResponseFailure.offlineUnavailable,
        message: 'Cannot list remote editions while offline-only mode is active.',
      );
    }
    return inner.editions();
  }

  @override
  Future<UsageReport> usage(String edition) async {
    if (offlineOnly) {
      throw PassageResponseException(
        provider: id,
        edition: edition,
        failure: PassageResponseFailure.offlineUnavailable,
        message: 'Cannot fetch remote usage metadata while offline-only mode is active.',
      );
    }
    return inner.usage(edition);
  }

  @override
  Future<PassageResult> passage(String edition, String first, {String? last}) async {
    final now = _clock().toUtc();
    final decision = inner.registry.evaluate(
      id,
      edition,
      now: now,
      purpose: inner.requiredPurpose,
      requireOfflineCache: offlineOnly,
    );
    if (!decision.isAllowed) {
      if (decision.status == ProviderPermissionStatus.revoked ||
          decision.status == ProviderPermissionStatus.expired) {
        invalidateEdition(edition);
      }
      _cacheLog.add(
        ProviderAccessAuditEntry(
          provider: id,
          edition: edition,
          action: 'passage',
          allowed: false,
          status: decision.status,
          at: now,
          fromCache: false,
          detail: decision.reason,
        ),
      );
      throw ProviderPermissionException(
        provider: id,
        edition: edition,
        status: decision.status,
        message: decision.reason,
        grantId: decision.grant?.grantId,
      );
    }
    final grant = decision.grant!;
    final key = _cacheKey(edition, first, last);
    final cached = _cache[key];
    if (cached != null) {
      final validGrant = cached.grantId == grant.grantId;
      final fresh = now.isBefore(cached.expiresAt) && now.isBefore(grant.expiresAt.toUtc());
      if (grant.allowOfflineCache && validGrant && fresh) {
        _cacheLog.add(
          ProviderAccessAuditEntry(
            provider: id,
            edition: edition,
            action: 'passage',
            allowed: true,
            status: ProviderPermissionStatus.active,
            at: now,
            passagesReturned: cached.result.passages.length,
            fromCache: true,
            detail: '$first..${last ?? first}',
          ),
        );
        return cached.result;
      }
      _cache.remove(key);
      if (offlineOnly) {
        throw PassageResponseException(
          provider: id,
          edition: edition,
          failure: PassageResponseFailure.cacheExpired,
          message:
              'Cached passage for $edition $first..${last ?? first} expired and offline-only mode blocks refresh.',
        );
      }
    }
    if (offlineOnly) {
      throw PassageResponseException(
        provider: id,
        edition: edition,
        failure: PassageResponseFailure.offlineUnavailable,
        message:
            'Passage $edition $first..${last ?? first} is not cached and offline-only mode is active.',
      );
    }
    final result = await inner.passage(edition, first, last: last);
    if (grant.allowOfflineCache && grant.cacheTtl > Duration.zero) {
      final ttlExpiry = now.add(grant.cacheTtl);
      final grantExpiry = grant.expiresAt.toUtc();
      final effectiveExpiry = ttlExpiry.isBefore(grantExpiry) ? ttlExpiry : grantExpiry;
      if (effectiveExpiry.isAfter(now)) {
        _cache[key] = _CachedPassageEntry(
          result: result,
          cachedAt: now,
          expiresAt: effectiveExpiry,
          grantId: grant.grantId,
        );
      }
    }
    return result;
  }
}
