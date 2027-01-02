import 'fold.dart';
import 'licence.dart';
import 'pack.dart';
import 'scholarly_identity.dart';

/// Kind of candidate witness in an external corpus manifest (`CAT-11`).
enum CorpusWitnessKind { original, translation, edition, commentary, excerpt }

/// Qualified completeness of an external candidate witness (`CAT-11`).
enum CorpusCompleteness { complete, partial, excerpt, unknown }

/// Outcome of reconciling one external corpus candidate against CrispFolio's
/// held inventories and independent 3-layer rights gate (`CAT-11`).
enum ReconciliationStatus {
  exactOverlap,
  normalizedOverlap,
  newCandidate,
  discoveryReferenceOnly,
  rightsBlocked,
}

/// Independent rights metadata for text, annotation, and metadata layers of an
/// external corpus entry (`CAT-11`).
///
/// An author's death date never clears modern edition, scan, or transcription
/// rights on its own. Each layer is checked independently.
class CorpusRightsAudit {
  const CorpusRightsAudit({
    required this.textLicence,
    required this.annotationLicence,
    required this.metadataLicence,
    required this.attribution,
    required this.sourceVersion,
    this.sha256,
    this.authorDeathYear,
    this.discoveryReferenceOnly = false,
    this.hasIndependentEditionClearance = true,
  });

  /// SPDX/CrispFolio licence ID for the text payload, or `null` if unknown.
  final String? textLicence;

  /// SPDX/CrispFolio licence ID for linguistic/morphological annotations, or
  /// `null` when no external annotations are imported.
  final String? annotationLicence;

  /// SPDX/CrispFolio licence ID for catalogue/manifest metadata, or `null` if unknown.
  final String? metadataLicence;

  final String attribution;
  final String sourceVersion;
  final String? sha256;

  /// Informational historical death year only — NEVER treated as a rights grant.
  final int? authorDeathYear;

  /// `true` for discovery-only catalogues (such as kashshaf.com/corpus) that
  /// are discovery references rather than ingestion grants.
  final bool discoveryReferenceOnly;

  /// Must be `true` when citing historical public-domain text to confirm the
  /// specific edition/transcription itself has independent rights clearance.
  final bool hasIndependentEditionClearance;

  static Licence? _parseLicence(String? id) {
    final trimmed = id?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    try {
      return Licence.parse(trimmed);
    } on FormatException {
      return null;
    }
  }

  /// Evaluates all three rights layers independently.
  ({
    bool eligible,
    CorpusTier? textTier,
    CorpusTier? annotationTier,
    CorpusTier? metadataTier,
    CorpusTier? effectiveTier,
    List<String> reasons,
  })
  evaluate({bool forStore = false}) {
    final reasons = <String>[];
    if (discoveryReferenceOnly) {
      reasons.add(
        'Discovery reference only — not an ingestion grant; acquire independently cleared original source.',
      );
      return (
        eligible: false,
        textTier: null,
        annotationTier: null,
        metadataTier: null,
        effectiveTier: null,
        reasons: List.unmodifiable(reasons),
      );
    }

    final textLic = _parseLicence(textLicence);
    final annLic = _parseLicence(annotationLicence);
    final metaLic = _parseLicence(metadataLicence);

    if (textLic == null) {
      reasons.add(
        authorDeathYear != null
            ? 'Unverified text/edition licence (author death $authorDeathYear does not resolve edition or transcription rights).'
            : 'Missing or unreviewed text licence.',
      );
    } else if (!hasIndependentEditionClearance) {
      reasons.add(
        'Independent edition/transcription clearance not verified; author death alone is insufficient.',
      );
    }

    if (annotationLicence != null && annotationLicence!.trim().isNotEmpty && annLic == null) {
      reasons.add('Unreviewed annotation licence "$annotationLicence".');
    }
    if (metadataLicence != null && metadataLicence!.trim().isNotEmpty && metaLic == null) {
      reasons.add('Unreviewed metadata licence "$metadataLicence".');
    }

    final textTier = textLic?.corpusTier;
    final annTier = annLic?.corpusTier;
    final metaTier = metaLic?.corpusTier;

    if (textLic != null && !textLic.availableInCorpus(forStore: forStore)) {
      reasons.add(
        forStore
            ? 'Text licence ${textLic.id} is Tier B only (excluded from store build).'
            : 'Text licence ${textLic.id} is not open-corpus eligible.',
      );
    }
    if (annLic != null && !annLic.availableInCorpus(forStore: forStore)) {
      reasons.add(
        forStore
            ? 'Annotation licence ${annLic.id} is Tier B only (excluded from store build).'
            : 'Annotation licence ${annLic.id} is not open-corpus eligible.',
      );
    }

    if (textTier == CorpusTier.b) {
      reasons.add('Text licence ${textLic!.id} restricts distribution to Tier B.');
    }
    if (annTier == CorpusTier.b) {
      reasons.add('Annotation licence ${annLic!.id} restricts bundled annotations to Tier B.');
    }

    CorpusTier? effectiveTier;
    if (textTier != null && textTier != CorpusTier.excluded) {
      if (annTier == CorpusTier.excluded) {
        effectiveTier = CorpusTier.excluded;
      } else if (textTier == CorpusTier.b || annTier == CorpusTier.b) {
        effectiveTier = CorpusTier.b;
      } else {
        effectiveTier = CorpusTier.a;
      }
    }

    final eligible =
        textLic != null &&
        hasIndependentEditionClearance &&
        textLic.availableInCorpus(forStore: forStore) &&
        (annotationLicence == null ||
            annotationLicence!.trim().isEmpty ||
            (annLic != null && annLic.availableInCorpus(forStore: forStore))) &&
        (metadataLicence == null || metadataLicence!.trim().isEmpty || metaLic != null);

    return (
      eligible: eligible,
      textTier: textTier,
      annotationTier: annTier,
      metadataTier: metaTier,
      effectiveTier: effectiveTier,
      reasons: List.unmodifiable(reasons),
    );
  }

  Map<String, Object?> toJson({bool forStore = false}) {
    final res = evaluate(forStore: forStore);
    return {
      'textLicence': textLicence,
      'annotationLicence': annotationLicence,
      'metadataLicence': metadataLicence,
      'attribution': attribution,
      'sourceVersion': sourceVersion,
      'sha256': sha256,
      'authorDeathYear': authorDeathYear,
      'discoveryReferenceOnly': discoveryReferenceOnly,
      'hasIndependentEditionClearance': hasIndependentEditionClearance,
      'eligible': res.eligible,
      'textTier': res.textTier?.name,
      'annotationTier': res.annotationTier?.name,
      'metadataTier': res.metadataTier?.name,
      'effectiveTier': res.effectiveTier?.name,
      'reasons': res.reasons,
    };
  }
}

/// One record already held in a CrispFolio inventory (`CAT-11`).
class CorpusHeldRecord {
  const CorpusHeldRecord({
    required this.id,
    required this.inventory,
    required this.title,
    required this.language,
    this.author,
    this.sourceId,
    this.url,
    this.sha256,
    this.licence,
  });

  final String id;
  final String inventory;
  final String title;
  final String language;
  final String? author;
  final String? sourceId;
  final String? url;
  final String? sha256;
  final String? licence;
}

/// One external candidate record from a corpus release manifest (`CAT-11`).
class CorpusCandidateRecord {
  const CorpusCandidateRecord({
    required this.id,
    required this.sourceName,
    required this.title,
    required this.language,
    required this.rights,
    this.author,
    this.sourceId,
    this.url,
    this.kind = CorpusWitnessKind.original,
    this.completeness = CorpusCompleteness.unknown,
    this.qualityNote = '',
  });

  final String id;
  final String sourceName;
  final String title;
  final String language;
  final String? author;
  final String? sourceId;
  final String? url;
  final CorpusWitnessKind kind;
  final CorpusCompleteness completeness;
  final String qualityNote;
  final CorpusRightsAudit rights;
}

/// Per-candidate reconciliation result with explicit overlap and rights reason
/// codes (`CAT-11`).
class ReconciliationEntry {
  const ReconciliationEntry({
    required this.candidate,
    required this.status,
    required this.matchedHeldIds,
    required this.matchedInventories,
    required this.canonicalWorkId,
    required this.effectiveTier,
    required this.reasons,
  });

  final CorpusCandidateRecord candidate;
  final ReconciliationStatus status;
  final List<String> matchedHeldIds;
  final List<String> matchedInventories;
  final String? canonicalWorkId;
  final CorpusTier? effectiveTier;
  final List<String> reasons;

  Map<String, Object?> toJson({bool forStore = false}) => {
    'id': candidate.id,
    'sourceName': candidate.sourceName,
    'sourceId': candidate.sourceId,
    'author': candidate.author,
    'title': candidate.title,
    'language': candidate.language,
    'kind': candidate.kind.name,
    'completeness': candidate.completeness.name,
    'qualityNote': candidate.qualityNote,
    'status': status.name,
    'matchedHeldIds': matchedHeldIds,
    'matchedInventories': matchedInventories,
    'canonicalWorkId': canonicalWorkId,
    'effectiveTier': effectiveTier?.name,
    'reasons': reasons,
    'rights': candidate.rights.toJson(forStore: forStore),
  };
}

/// Summary and per-candidate reconciliation ledger (`CAT-11`).
class CorpusReconciliationReport {
  const CorpusReconciliationReport({
    required this.forStore,
    required this.heldCount,
    required this.entries,
  });

  final bool forStore;
  final int heldCount;
  final List<ReconciliationEntry> entries;

  int countStatus(ReconciliationStatus status) => entries.where((e) => e.status == status).length;

  int get exactOverlaps => countStatus(ReconciliationStatus.exactOverlap);
  int get normalizedOverlaps => countStatus(ReconciliationStatus.normalizedOverlap);
  int get newCandidates => countStatus(ReconciliationStatus.newCandidate);
  int get discoveryReferences => countStatus(ReconciliationStatus.discoveryReferenceOnly);
  int get rightsBlocked => countStatus(ReconciliationStatus.rightsBlocked);
  int get tierAEligible => entries
      .where(
        (e) =>
            e.effectiveTier == CorpusTier.a &&
            e.status != ReconciliationStatus.rightsBlocked &&
            e.status != ReconciliationStatus.discoveryReferenceOnly,
      )
      .length;
  int get tierBOnly => entries
      .where(
        (e) =>
            e.effectiveTier == CorpusTier.b &&
            e.status != ReconciliationStatus.rightsBlocked &&
            e.status != ReconciliationStatus.discoveryReferenceOnly,
      )
      .length;

  Map<String, Object?> toJson() => {
    'forStore': forStore,
    'heldCount': heldCount,
    'summary': {
      'totalCandidates': entries.length,
      'exactOverlaps': exactOverlaps,
      'normalizedOverlaps': normalizedOverlaps,
      'newCandidates': newCandidates,
      'discoveryReferences': discoveryReferences,
      'rightsBlocked': rightsBlocked,
      'tierAEligible': tierAEligible,
      'tierBOnly': tierBOnly,
    },
    'entries': [for (final e in entries) e.toJson(forStore: forStore)],
  };

  /// Formula-safe TSV export of the reconciliation ledger.
  String exportTsv() {
    const header = [
      'candidate_id',
      'source_name',
      'source_id',
      'author',
      'title',
      'language',
      'kind',
      'completeness',
      'status',
      'effective_tier',
      'text_licence',
      'annotation_licence',
      'metadata_licence',
      'matched_held_ids',
      'reasons',
    ];
    String cell(String v) {
      final cleaned = v.replaceAll(RegExp(r'[\t\r\n]+'), ' ').trim();
      if (cleaned.isEmpty) return '';
      final first = cleaned[0];
      if (first == '=' || first == '+' || first == '-' || first == '@') {
        return "'$cleaned";
      }
      return cleaned;
    }

    final lines = <String>[header.join('\t')];
    for (final e in entries) {
      final c = e.candidate;
      lines.add(
        [
          c.id,
          c.sourceName,
          c.sourceId ?? '',
          c.author ?? '',
          c.title,
          c.language,
          c.kind.name,
          c.completeness.name,
          e.status.name,
          e.effectiveTier?.name ?? '',
          c.rights.textLicence ?? '',
          c.rights.annotationLicence ?? '',
          c.rights.metadataLicence ?? '',
          e.matchedHeldIds.join('; '),
          e.reasons.join(' | '),
        ].map(cell).join('\t'),
      );
    }
    return '${lines.join('\n')}\n';
  }
}

final _openItiWorkPrefixRe = RegExp(r'^(\d{4}[A-Za-z]+\.[A-Za-z0-9_]+)');

String _normKey(String? author, String title, String language) {
  final a = (author ?? '').trim();
  final t = title.trim();
  final lang = language.split('-').first.toLowerCase();
  final fa = fold(a, lang).replaceAll(RegExp(r'\s+'), ' ').trim();
  final ft = fold(t, lang).replaceAll(RegExp(r'\s+'), ' ').trim();
  return '$fa::$ft';
}

String? _canonicalWorkIdFor(String? author, String title, String language) {
  final rawAuthor = (author ?? '').trim();
  if (rawAuthor.isNotEmpty && isAmbiguousShortAuthorName(rawAuthor)) return null;
  final rec = lookupScholarlyWork(title, author: rawAuthor.isEmpty ? null : rawAuthor);
  if (rec != null) return rec.id;
  if (rawAuthor.isEmpty) return null;
  final id = ScholarlyIdentity.fromPackInfo(
    PackInfo(
      id: 'reconcile-probe',
      title: title,
      author: rawAuthor,
      language: language,
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution: '',
      source: 'reconcile',
    ),
  );
  return id.workRecord?.id;
}

/// Reconciles external [candidates] against [held] CrispFolio inventory records
/// with exact overlap, normalized work overlap, and independent 3-layer rights
/// auditing (`CAT-11`).
CorpusReconciliationReport reconcileCorpusManifest(
  Iterable<CorpusCandidateRecord> candidates,
  Iterable<CorpusHeldRecord> held, {
  bool forStore = false,
}) {
  final heldList = held.toList(growable: false);
  final bySha = <String, List<CorpusHeldRecord>>{};
  final bySourceId = <String, List<CorpusHeldRecord>>{};
  final byUrl = <String, List<CorpusHeldRecord>>{};
  final byOpenItiWork = <String, List<CorpusHeldRecord>>{};
  final byCanonicalWork = <String, List<CorpusHeldRecord>>{};
  final byNormAuthorTitle = <String, List<CorpusHeldRecord>>{};

  for (final h in heldList) {
    final sha = h.sha256?.trim().toLowerCase();
    if (sha != null && sha.isNotEmpty) (bySha[sha] ??= []).add(h);

    final sid = h.sourceId?.trim().toLowerCase();
    if (sid != null && sid.isNotEmpty) {
      (bySourceId[sid] ??= []).add(h);
      final workPrefix = _openItiWorkPrefixRe.firstMatch(h.sourceId!.trim())?.group(1);
      if (workPrefix != null) {
        (byOpenItiWork[workPrefix.toLowerCase()] ??= []).add(h);
      }
    }

    final url = h.url?.trim().toLowerCase();
    if (url != null && url.isNotEmpty) (byUrl[url] ??= []).add(h);

    final cw = _canonicalWorkIdFor(h.author, h.title, h.language);
    if (cw != null) (byCanonicalWork[cw] ??= []).add(h);

    final nk = _normKey(h.author, h.title, h.language);
    if (nk != '::') (byNormAuthorTitle[nk] ??= []).add(h);
  }

  final entries = <ReconciliationEntry>[];
  for (final c in candidates) {
    final rightsEval = c.rights.evaluate(forStore: forStore);
    final reasons = <String>[...rightsEval.reasons];
    final cw = _canonicalWorkIdFor(c.author, c.title, c.language);

    final exactMatches = <CorpusHeldRecord>[];
    final sha = c.rights.sha256?.trim().toLowerCase();
    if (sha != null && sha.isNotEmpty && bySha.containsKey(sha)) {
      exactMatches.addAll(bySha[sha]!);
      reasons.add('Exact SHA-256 match.');
    }
    final sid = c.sourceId?.trim().toLowerCase();
    if (sid != null && sid.isNotEmpty && bySourceId.containsKey(sid)) {
      for (final h in bySourceId[sid]!) {
        if (!exactMatches.contains(h)) exactMatches.add(h);
      }
      reasons.add('Exact source ID match ($sid).');
    }
    final url = c.url?.trim().toLowerCase();
    if (url != null && url.isNotEmpty && byUrl.containsKey(url)) {
      for (final h in byUrl[url]!) {
        if (!exactMatches.contains(h)) exactMatches.add(h);
      }
      reasons.add('Exact source URL match.');
    }

    final normMatches = <CorpusHeldRecord>[];
    if (exactMatches.isEmpty) {
      if (c.sourceId != null) {
        final workPrefix = _openItiWorkPrefixRe.firstMatch(c.sourceId!.trim())?.group(1);
        if (workPrefix != null && byOpenItiWork.containsKey(workPrefix.toLowerCase())) {
          normMatches.addAll(byOpenItiWork[workPrefix.toLowerCase()]!);
          reasons.add('OpenITI work-level overlap ($workPrefix) — distinct witness/edition.');
        }
      }
      if (cw != null && byCanonicalWork.containsKey(cw)) {
        for (final h in byCanonicalWork[cw]!) {
          if (!normMatches.contains(h)) normMatches.add(h);
        }
        reasons.add('Canonical work overlap ($cw) — check whether distinct edition/translation.');
      }
      final nk = _normKey(c.author, c.title, c.language);
      if (nk != '::' && byNormAuthorTitle.containsKey(nk)) {
        for (final h in byNormAuthorTitle[nk]!) {
          if (!normMatches.contains(h)) normMatches.add(h);
        }
        reasons.add('Normalized author+title overlap.');
      }
    }

    final ReconciliationStatus status;
    final List<CorpusHeldRecord> matched;
    if (c.rights.discoveryReferenceOnly) {
      status = ReconciliationStatus.discoveryReferenceOnly;
      matched = exactMatches.isNotEmpty ? exactMatches : normMatches;
    } else if (!rightsEval.eligible) {
      status = ReconciliationStatus.rightsBlocked;
      matched = exactMatches.isNotEmpty ? exactMatches : normMatches;
    } else if (exactMatches.isNotEmpty) {
      status = ReconciliationStatus.exactOverlap;
      matched = exactMatches;
    } else if (normMatches.isNotEmpty) {
      status = ReconciliationStatus.normalizedOverlap;
      matched = normMatches;
    } else {
      status = ReconciliationStatus.newCandidate;
      matched = const [];
    }

    // Keep attribution/version reminder explicit when missing.
    if (c.rights.attribution.trim().isEmpty) {
      reasons.add('Attribution string missing — supply before ingestion.');
    }
    if (c.rights.sourceVersion.trim().isEmpty) {
      reasons.add('Source version/commit unpinned — pin immutable revision before ingestion.');
    }

    entries.add(
      ReconciliationEntry(
        candidate: c,
        status: status,
        matchedHeldIds: List.unmodifiable([for (final h in matched) h.id]),
        matchedInventories: List.unmodifiable(
          {for (final h in matched) h.inventory}.toList()..sort(),
        ),
        canonicalWorkId: cw,
        effectiveTier: rightsEval.effectiveTier,
        reasons: List.unmodifiable(reasons),
      ),
    );
  }

  return CorpusReconciliationReport(
    forStore: forStore,
    heldCount: heldList.length,
    entries: List.unmodifiable(entries),
  );
}
