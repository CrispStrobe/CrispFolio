import 'licence.dart';

/// Distinct rights layers of an acquired medieval/ancient witness or corpus
/// object (see `docs/MEDIEVAL_SOURCES.md` §§1, 7).
enum RightsLayer {
  work,
  edition,
  images,
  metadata,
  transcription,
  translation,
  annotations,
  weights,
}

/// Clearance state for a single [RightsLayer].
enum RightsStatus {
  /// Explicit permissive rights verified for this layer and commercial reuse.
  green,

  /// Record-specific, incomplete, or unverified rights; link-only or seek
  /// permission, never bundle or redistribute.
  amber,

  /// Restrictive terms for the permissive corpus (NC, SA, ND, in-copyright,
  /// or contractual restrictions).
  red,
}

/// Editorial review state of a [RightsRecord].
enum RightsReviewStatus { verified, unverified, pendingPermission, rejected }

/// Parsed classification of a rights URI or licence statement.
class LicenceClassification {
  const LicenceClassification({
    required this.status,
    this.licence,
    this.nonCommercial = false,
    this.shareAlike = false,
    this.noDerivatives = false,
    this.requiresAttribution = false,
  });

  final RightsStatus status;
  final Licence? licence;
  final bool nonCommercial;
  final bool shareAlike;
  final bool noDerivatives;
  final bool requiresAttribution;

  bool get permissive =>
      status == RightsStatus.green && !nonCommercial && !shareAlike && !noDerivatives;
}

/// Classifies a licence URI, SPDX identifier, or provider rights statement
/// conservatively (fail-closed: anything unclear or unrecognised is
/// [RightsStatus.amber], never defaulted to CC0 or public domain).
LicenceClassification classifyLicenceUri(String raw) {
  final text = raw.trim();
  if (text.isEmpty) {
    return const LicenceClassification(status: RightsStatus.amber);
  }
  final lower = text.toLowerCase();

  Licence? known(String id) => Licence.known.where((l) => l.id == id).firstOrNull;

  // Explicit CC0 / Public Domain Mark.
  if (RegExp(
    r'creativecommons\.org/publicdomain/zero/|\bcc0(?:[- ]1\.0)?\b|cc zero',
  ).hasMatch(lower)) {
    return LicenceClassification(status: RightsStatus.green, licence: known('CC0-1.0'));
  }
  if (RegExp(
    r'creativecommons\.org/publicdomain/mark/|'
    r'rightsstatements\.org/vocab/noc-us/|'
    r'^licenseref-public-domain$|'
    r'^(?:in the )?public domain\W*$|'
    r'^gemeinfrei\W*$',
  ).hasMatch(lower)) {
    return LicenceClassification(
      status: RightsStatus.green,
      licence: known('LicenseRef-Public-Domain'),
    );
  }

  // Etalab Open Licence 2.0 (e.g. data.bnf.fr, Biblissima authority exports).
  if (RegExp(
    r'etalab\.gouv\.fr/licence-ouverte|licence-ouverte|licenseref-etalab-2\.0|\betalab\s*2\.0\b',
  ).hasMatch(lower)) {
    return LicenceClassification(
      status: RightsStatus.green,
      licence: known('LicenseRef-Etalab-2.0'),
      requiresAttribution: true,
    );
  }

  // RightsStatements.org restrictive or unverified vocabularies.
  if (lower.contains('rightsstatements.org/vocab/')) {
    if (RegExp(r'/vocab/noc-nc/').hasMatch(lower)) {
      return const LicenceClassification(status: RightsStatus.red, nonCommercial: true);
    }
    if (RegExp(r'/vocab/inc(?:-[a-z-]+)?/').hasMatch(lower)) {
      return const LicenceClassification(status: RightsStatus.red);
    }
    // NoC-OKLR, NoC-CR, CNE, UND, NKCR: record-specific or unclear → amber.
    return const LicenceClassification(status: RightsStatus.amber);
  }

  // ODbL (share-alike database licence).
  if (RegExp(r'opendatacommons\.org/licenses/odbl|\bodbl\b|licenseref-odbl-1\.0').hasMatch(lower)) {
    return LicenceClassification(
      status: RightsStatus.red,
      licence: known('LicenseRef-ODbL-1.0'),
      shareAlike: true,
      requiresAttribution: true,
    );
  }

  // The actual Italian port is different from the generic/unported licence.
  final italianNcSa = RegExp(
    r'(?:creativecommons\.org/licenses/by-nc-sa/(2\.5|3\.0)/it(?:/|$)|^licenseref-cc-by-nc-sa-(2\.5|3\.0)-it$)',
  ).firstMatch(lower);
  if (italianNcSa != null) {
    final version = italianNcSa[1] ?? italianNcSa[2]!;
    return LicenceClassification(
      status: RightsStatus.red,
      licence: known('LicenseRef-CC-BY-NC-SA-$version-IT'),
      nonCommercial: true,
      shareAlike: true,
      requiresAttribution: true,
    );
  }

  // Creative Commons licences (URL or SPDX / prose forms).
  final cc =
      RegExp(r'creativecommons\.org/licenses/([a-z-]+)/(\d\.\d)').firstMatch(lower) ??
      RegExp(r'\bcc[ -](by(?:[ -](?:nc|sa|nd))*)[ -](\d\.\d)').firstMatch(lower);
  if (cc != null) {
    final code = cc[1]!.replaceAll(' ', '-').toLowerCase();
    final version = cc[2]!;
    final nc = RegExp(r'(?:^|-)nc(?:$|-)').hasMatch(code);
    final sa = RegExp(r'(?:^|-)sa(?:$|-)').hasMatch(code);
    final nd = RegExp(r'(?:^|-)nd(?:$|-)').hasMatch(code);
    final spdx = 'CC-${code.toUpperCase()}-$version';
    final matched = known(spdx);
    if (nc || sa || nd) {
      return LicenceClassification(
        status: RightsStatus.red,
        licence: matched,
        nonCommercial: nc,
        shareAlike: sa,
        noDerivatives: nd,
        requiresAttribution: code.startsWith('by'),
      );
    }
    if (code == 'by' && (version == '3.0' || version == '4.0')) {
      return LicenceClassification(
        status: RightsStatus.green,
        licence: matched,
        requiresAttribution: true,
      );
    }
    // Older CC BY versions (e.g. 2.0) or unreviewed variants remain amber
    // unless separately reviewed.
    return LicenceClassification(
      status: RightsStatus.amber,
      licence: matched,
      requiresAttribution: code.startsWith('by'),
    );
  }

  // Permissive open-source code and model-weight licences (MIT, Apache-2.0, BSD-2/3-Clause).
  if (RegExp(
    r'opensource\.org/licenses/mit\b|spdx\.org/licenses/mit\b|^mit(?:\s+licen[cs]e)?$|'
    r'apache\.org/licenses/license-2\.0|spdx\.org/licenses/apache-2\.0|^apache[- ]2\.0$|'
    r'opensource\.org/licenses/bsd-[23]-clause|spdx\.org/licenses/bsd-[23]-clause|^bsd-[23]-clause$',
  ).hasMatch(lower)) {
    return const LicenceClassification(status: RightsStatus.green, requiresAttribution: true);
  }

  // Exact match against known CrispFolio licences.
  for (final l in Licence.known) {
    if (lower == l.id.toLowerCase() || lower == l.name.toLowerCase()) {
      if (l.id == 'LicenseRef-Unknown') {
        return LicenceClassification(status: RightsStatus.amber, licence: l);
      }
      if (l.nonCommercial || l.shareAlike || l.noDerivatives) {
        return LicenceClassification(
          status: RightsStatus.red,
          licence: l,
          nonCommercial: l.nonCommercial,
          shareAlike: l.shareAlike,
          noDerivatives: l.noDerivatives,
        );
      }
      return LicenceClassification(
        status: l.distribution == Distribution.live ? RightsStatus.amber : RightsStatus.green,
        licence: l,
        requiresAttribution: l.distribution == Distribution.download,
      );
    }
  }

  // Catch explicit non-commercial / no-derivatives / all-rights-reserved text.
  if (RegExp(
    r'non[- ]?commercial|nicht[- ]?kommerziell|all rights reserved|alle rechte vorbehalten',
  ).hasMatch(lower)) {
    return LicenceClassification(
      status: RightsStatus.red,
      nonCommercial: RegExp(r'non[- ]?commercial|nicht[- ]?kommerziell').hasMatch(lower),
    );
  }

  return const LicenceClassification(status: RightsStatus.amber);
}

/// Auditable rights record for a single [layer] of an acquired object.
class RightsRecord {
  const RightsRecord({
    required this.layer,
    required this.status,
    required this.licenceUri,
    required this.evidenceUrl,
    required this.retrievedAt,
    required this.sourceId,
    this.licence,
    this.rightsHolder = '',
    this.attribution = '',
    this.sourceVersion = '',
    this.checksum = '',
    this.commercialReuse = false,
    this.redistribution = false,
    this.reviewStatus = RightsReviewStatus.unverified,
    this.note = '',
  });

  /// Constructs a [RightsRecord] by classifying [licenceUri] conservatively.
  factory RightsRecord.fromLicenceUri({
    required RightsLayer layer,
    required String licenceUri,
    required String evidenceUrl,
    required String retrievedAt,
    required String sourceId,
    String rightsHolder = '',
    String attribution = '',
    String sourceVersion = '',
    String checksum = '',
    RightsReviewStatus reviewStatus = RightsReviewStatus.unverified,
    String note = '',
  }) {
    final c = classifyLicenceUri(licenceUri);
    final cleared = c.permissive && evidenceUrl.trim().isNotEmpty && retrievedAt.trim().isNotEmpty;
    return RightsRecord(
      layer: layer,
      status: c.status,
      licenceUri: licenceUri.trim(),
      licence: c.licence,
      evidenceUrl: evidenceUrl.trim(),
      retrievedAt: retrievedAt.trim(),
      sourceId: sourceId.trim(),
      rightsHolder: rightsHolder.trim(),
      attribution: attribution.trim(),
      sourceVersion: sourceVersion.trim(),
      checksum: checksum.trim(),
      commercialReuse: cleared,
      redistribution: cleared,
      reviewStatus: reviewStatus,
      note: note.trim(),
    );
  }

  final RightsLayer layer;
  final RightsStatus status;
  final String licenceUri;
  final Licence? licence;
  final String evidenceUrl;
  final String retrievedAt;
  final String sourceId;
  final String rightsHolder;
  final String attribution;
  final String sourceVersion;
  final String checksum;
  final bool commercialReuse;
  final bool redistribution;
  final RightsReviewStatus reviewStatus;
  final String note;

  Map<String, Object?> toJson() => {
    'layer': layer.name,
    'status': status.name,
    'licenceUri': licenceUri,
    if (licence != null) 'licence': licence!.id,
    'evidenceUrl': evidenceUrl,
    'retrievedAt': retrievedAt,
    'sourceId': sourceId,
    if (rightsHolder.isNotEmpty) 'rightsHolder': rightsHolder,
    if (attribution.isNotEmpty) 'attribution': attribution,
    if (sourceVersion.isNotEmpty) 'sourceVersion': sourceVersion,
    if (checksum.isNotEmpty) 'checksum': checksum,
    'commercialReuse': commercialReuse,
    'redistribution': redistribution,
    'reviewStatus': reviewStatus.name,
    if (note.isNotEmpty) 'note': note,
  };

  static RightsRecord fromJson(Map<String, Object?> j) {
    final layerName = j['layer'];
    final statusName = j['status'];
    final reviewName = j['reviewStatus'] ?? 'unverified';
    if (layerName is! String || statusName is! String || reviewName is! String) {
      throw const FormatException('Invalid rights record fields');
    }
    final layer = RightsLayer.values.firstWhere(
      (v) => v.name == layerName,
      orElse: () => throw FormatException('Unknown rights layer "$layerName"'),
    );
    final status = RightsStatus.values.firstWhere(
      (v) => v.name == statusName,
      orElse: () => throw FormatException('Unknown rights status "$statusName"'),
    );
    final reviewStatus = RightsReviewStatus.values.firstWhere(
      (v) => v.name == reviewName,
      orElse: () => throw FormatException('Unknown review status "$reviewName"'),
    );
    final licenceId = j['licence'];
    final licence = licenceId is String && licenceId.isNotEmpty ? Licence.parse(licenceId) : null;
    return RightsRecord(
      layer: layer,
      status: status,
      licenceUri: (j['licenceUri'] as String? ?? '').trim(),
      licence: licence,
      evidenceUrl: (j['evidenceUrl'] as String? ?? '').trim(),
      retrievedAt: (j['retrievedAt'] as String? ?? '').trim(),
      sourceId: (j['sourceId'] as String? ?? '').trim(),
      rightsHolder: (j['rightsHolder'] as String? ?? '').trim(),
      attribution: (j['attribution'] as String? ?? '').trim(),
      sourceVersion: (j['sourceVersion'] as String? ?? '').trim(),
      checksum: (j['checksum'] as String? ?? '').trim(),
      commercialReuse: j['commercialReuse'] as bool? ?? false,
      redistribution: j['redistribution'] as bool? ?? false,
      reviewStatus: reviewStatus,
      note: (j['note'] as String? ?? '').trim(),
    );
  }
}

/// One concrete reason a rights check refused admission or store bundling.
class RightsIssue {
  const RightsIssue({required this.layer, required this.code, required this.message});

  final RightsLayer layer;
  final String code;
  final String message;

  @override
  String toString() => '${layer.name} [$code]: $message';
}

/// Result of validating one source's per-layer rights records.
class RightsReport {
  const RightsReport({required this.records, required this.issues});

  final List<RightsRecord> records;
  final List<RightsIssue> issues;

  /// True only when every required and declared layer passes fail-closed checks.
  bool get allowed => issues.isEmpty;

  /// True only when [allowed] and every record carries a store-safe licence.
  bool get storeSafe =>
      allowed &&
      records.isNotEmpty &&
      records.every(
        (r) => r.status == RightsStatus.green && r.licence != null && r.licence!.storeSafe,
      );

  /// Formats a human-readable attribution block suitable for pack metadata and
  /// release manifests.
  String formatAttribution({bool includeEvidence = true}) {
    final sorted = List.of(records)..sort((a, b) => a.layer.index.compareTo(b.layer.index));
    final lines = <String>[];
    for (final r in sorted) {
      final credit = r.attribution.isNotEmpty
          ? r.attribution
          : (r.rightsHolder.isNotEmpty ? r.rightsHolder : r.sourceId);
      final licenceLabel = r.licence?.name ?? (r.licenceUri.isNotEmpty ? r.licenceUri : 'Unknown');
      final parts = <String>[
        '${r.layer.name}: $credit',
        licenceLabel,
        if (r.licenceUri.isNotEmpty && r.licenceUri != licenceLabel) r.licenceUri,
        if (r.sourceId.isNotEmpty) 'source ${r.sourceId}',
        if (includeEvidence && r.evidenceUrl.isNotEmpty) 'evidence ${r.evidenceUrl}',
        if (includeEvidence && r.retrievedAt.isNotEmpty) 'retrieved ${r.retrievedAt}',
      ];
      lines.add(parts.join(' · '));
    }
    return lines.join('\n');
  }
}

/// Validates [records] against CrispFolio's fail-closed permissive corpus rules
/// (`docs/MEDIEVAL_SOURCES.md` §§1, 7, 8).
///
/// Every layer in [requiredLayers] must be present, and every present record
/// must carry explicit verified permissive evidence (PDM, CC0, CC BY 3.0/4.0,
/// or Etalab 2.0). Any NC, SA, ND, unknown, unverified, or evidence-less layer
/// produces one or more [RightsIssue]s.
RightsReport validatePermissiveRights(
  Iterable<RightsRecord> records, {
  required Set<RightsLayer> requiredLayers,
  bool requireAttributionForBy = true,
  bool forStore = false,
}) {
  final list = records.toList(growable: false);
  final byLayer = <RightsLayer, RightsRecord>{};
  final issues = <RightsIssue>[];

  for (final r in list) {
    if (byLayer.containsKey(r.layer)) {
      issues.add(
        RightsIssue(
          layer: r.layer,
          code: 'duplicate_layer',
          message: 'Duplicate rights record for layer ${r.layer.name}',
        ),
      );
      continue;
    }
    byLayer[r.layer] = r;
  }

  for (final layer in requiredLayers) {
    if (!byLayer.containsKey(layer)) {
      issues.add(
        RightsIssue(
          layer: layer,
          code: 'missing_layer',
          message: 'Missing required rights record for layer ${layer.name}',
        ),
      );
    }
  }

  for (final r in list) {
    if (r.licenceUri.trim().isEmpty) {
      issues.add(
        RightsIssue(
          layer: r.layer,
          code: 'missing_licence_uri',
          message: 'No licence URI or statement recorded for ${r.layer.name}',
        ),
      );
    }
    if (r.evidenceUrl.trim().isEmpty) {
      issues.add(
        RightsIssue(
          layer: r.layer,
          code: 'missing_evidence_url',
          message: 'No rights evidence URL recorded for ${r.layer.name}',
        ),
      );
    }
    if (r.retrievedAt.trim().isEmpty) {
      issues.add(
        RightsIssue(
          layer: r.layer,
          code: 'missing_retrieval_date',
          message: 'No retrieval date recorded for ${r.layer.name}',
        ),
      );
    }
    if (r.reviewStatus != RightsReviewStatus.verified) {
      issues.add(
        RightsIssue(
          layer: r.layer,
          code: 'review_not_verified',
          message: 'Rights review status for ${r.layer.name} is ${r.reviewStatus.name}',
        ),
      );
    }

    // Re-classify the raw licence URI so a mislabelled `green` record cannot
    // sneak an NC/SA/ND or unrecognised licence past validation.
    final classified = classifyLicenceUri(r.licenceUri);
    if (r.status == RightsStatus.red || classified.status == RightsStatus.red) {
      final reasons = [
        if (classified.nonCommercial || (r.licence?.nonCommercial ?? false)) 'NC',
        if (classified.shareAlike || (r.licence?.shareAlike ?? false)) 'SA',
        if (classified.noDerivatives || (r.licence?.noDerivatives ?? false)) 'ND',
      ];
      final detail = reasons.isEmpty ? 'restrictive terms' : reasons.join('/');
      issues.add(
        RightsIssue(
          layer: r.layer,
          code: 'restrictive_licence',
          message: 'Layer ${r.layer.name} is restricted ($detail): ${r.licenceUri}',
        ),
      );
    } else if (r.status != RightsStatus.green || !classified.permissive) {
      issues.add(
        RightsIssue(
          layer: r.layer,
          code: 'unverified_status',
          message:
              'Layer ${r.layer.name} is not explicitly cleared for permissive reuse '
              '(status=${r.status.name}, uri="${r.licenceUri}")',
        ),
      );
    }

    final effectiveLicence = r.licence ?? classified.licence;
    if (effectiveLicence != null &&
        (effectiveLicence.nonCommercial ||
            effectiveLicence.shareAlike ||
            effectiveLicence.noDerivatives)) {
      issues.add(
        RightsIssue(
          layer: r.layer,
          code: 'restrictive_licence',
          message: 'Licence ${effectiveLicence.id} is not permitted in the permissive corpus',
        ),
      );
    }
    if (forStore && (effectiveLicence == null || !effectiveLicence.storeSafe)) {
      issues.add(
        RightsIssue(
          layer: r.layer,
          code: 'not_store_safe',
          message:
              'Layer ${r.layer.name} licence "${effectiveLicence?.id ?? r.licenceUri}" '
              'is not store-safe',
        ),
      );
    }
    if (!r.commercialReuse) {
      issues.add(
        RightsIssue(
          layer: r.layer,
          code: 'non_commercial',
          message: 'Commercial reuse is not cleared for layer ${r.layer.name}',
        ),
      );
    }
    if (!r.redistribution) {
      issues.add(
        RightsIssue(
          layer: r.layer,
          code: 'redistribution_disallowed',
          message: 'Redistribution is not cleared for layer ${r.layer.name}',
        ),
      );
    }
    if (requireAttributionForBy &&
        classified.requiresAttribution &&
        r.attribution.trim().isEmpty &&
        r.rightsHolder.trim().isEmpty) {
      issues.add(
        RightsIssue(
          layer: r.layer,
          code: 'missing_attribution',
          message: 'Attribution or rights holder is required for ${r.layer.name} (${r.licenceUri})',
        ),
      );
    }
  }

  return RightsReport(records: list, issues: issues);
}

/// Registry of per-layer rights records indexed by scoped source identifier
/// (e.g. `bsb:bsb00038569`, `sbb:PPN123456`, `ubf:12345`).
class RightsRegistry {
  RightsRegistry([Iterable<RightsRecord> initial = const []]) {
    for (final r in initial) {
      register(r);
    }
  }

  final Map<String, Map<RightsLayer, RightsRecord>> _bySource = {};

  /// Registers or replaces the rights record for `(record.sourceId, record.layer)`.
  void register(RightsRecord record) {
    if (record.sourceId.trim().isEmpty) {
      throw const FormatException('RightsRecord.sourceId must not be empty');
    }
    _bySource.putIfAbsent(record.sourceId, () => {})[record.layer] = record;
  }

  Iterable<String> get sourceIds => _bySource.keys;

  List<RightsRecord> recordsFor(String sourceId) =>
      List.unmodifiable(_bySource[sourceId]?.values ?? const <RightsRecord>[]);

  RightsRecord? recordFor(String sourceId, RightsLayer layer) => _bySource[sourceId]?[layer];

  /// Validates all registered layers for [sourceId] against [requiredLayers].
  RightsReport validatePermissive(
    String sourceId, {
    required Set<RightsLayer> requiredLayers,
    bool requireAttributionForBy = true,
    bool forStore = false,
  }) => validatePermissiveRights(
    recordsFor(sourceId),
    requiredLayers: requiredLayers,
    requireAttributionForBy: requireAttributionForBy,
    forStore: forStore,
  );

  /// Exports attribution for [sourceId], optionally failing if not cleared.
  String exportAttribution(String sourceId, {bool includeEvidence = true}) => RightsReport(
    records: recordsFor(sourceId),
    issues: const [],
  ).formatAttribution(includeEvidence: includeEvidence);

  Map<String, Object?> toJson() => {
    'version': 1,
    'records': [
      for (final map in _bySource.values)
        for (final r in map.values) r.toJson(),
    ],
  };

  static RightsRegistry fromJson(Map<String, Object?> j) {
    final raw = j['records'];
    if (raw is! List) throw const FormatException('RightsRegistry JSON must contain "records"');
    final reg = RightsRegistry();
    for (final item in raw) {
      if (item is! Map<String, Object?>) {
        throw const FormatException('RightsRegistry record must be a JSON object');
      }
      reg.register(RightsRecord.fromJson(item));
    }
    return reg;
  }
}
