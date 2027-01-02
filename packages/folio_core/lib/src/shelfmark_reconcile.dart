/// Manuscript shelfmark and early-print reference reconciliation while
/// preserving conflicting identifications and source authorities (`SCH-06`).
///
/// Pure Dart, no `dart:io`.
library;

import 'dart:convert';

import 'fold.dart';

/// Whether a witness reference denotes a manuscript shelfmark or a printed
/// bibliographic identifier (GW, ISTC, VD16, USTC, Migne PL/PG, etc.).
enum WitnessRefKind { manuscript, printReference }

/// Normalized canonical representation of a manuscript shelfmark or printed
/// bibliographic reference.
class CanonicalShelfmark {
  const CanonicalShelfmark({
    required this.kind,
    required this.repository,
    required this.collection,
    required this.identifier,
    required this.key,
    required this.raw,
  });

  final WitnessRefKind kind;

  /// Canonical library/catalogue code (e.g. `BSB`, `BnF`, `ÖNB`, `BAV`, `BL`,
  /// `Bodl`, `Leiden`, `GW`, `ISTC`, `VD16`, `USTC`, `PL`, `PG`).
  final String repository;

  /// Optional fonds/collection prefix (e.g. `Clm`, `lat.`, `Cod.`, `Or.`, `Add.`).
  final String collection;

  /// Normalized call number / catalogue number (e.g. `13501`, `15880`, `298`).
  final String identifier;

  /// Deterministic lowercase reconciliation key (e.g. `ms:bsb:clm:13501`).
  final String key;

  /// Original unmodified reference string.
  final String raw;

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'repository': repository,
    'collection': collection,
    'identifier': identifier,
    'key': key,
    'raw': raw,
  };
}

/// One authority's claim identifying a witness by shelfmark or print reference.
class WitnessClaim {
  const WitnessClaim({
    required this.authority,
    required this.reference,
    this.workId = '',
    this.author = '',
    this.title = '',
    this.folioRange = '',
    this.date = '',
    this.iiifManifest = '',
    this.note = '',
  });

  /// Naming catalogue or register (e.g. `SCTA`, `DRCS`, `PiK`, `Steinschneider`).
  final String authority;

  /// Raw shelfmark or printed reference as cited by [authority].
  final String reference;

  /// Proposed canonical work identifier (empty if unknown/anonymous).
  final String workId;

  /// Proposed author attribution.
  final String author;

  /// Proposed work title or incipit label.
  final String title;

  /// Folio or page range claimed for this work within the witness.
  final String folioRange;

  /// Proposed dating (e.g. `14th c.`, `1481`).
  final String date;

  /// Optional IIIF manifest URL.
  final String iiifManifest;

  /// Optional scholarly remark.
  final String note;

  Map<String, Object?> toJson() => {
    'authority': authority,
    'reference': reference,
    if (workId.isNotEmpty) 'workId': workId,
    if (author.isNotEmpty) 'author': author,
    if (title.isNotEmpty) 'title': title,
    if (folioRange.isNotEmpty) 'folioRange': folioRange,
    if (date.isNotEmpty) 'date': date,
    if (iiifManifest.isNotEmpty) 'iiifManifest': iiifManifest,
    if (note.isNotEmpty) 'note': note,
  };
}

/// A preserved disagreement between authorities for the same reconciled witness.
class WitnessConflict {
  const WitnessConflict({required this.field, required this.valuesByAuthority});

  /// Field on which authorities disagree (`workId`, `author`, `folioRange`, `date`).
  final String field;

  /// Distinct non-empty values grouped by authority name.
  final Map<String, String> valuesByAuthority;

  Map<String, Object?> toJson() => {'field': field, 'valuesByAuthority': valuesByAuthority};
}

/// Reconciled manuscript or printed witness preserving every raw claim and
/// surfacing any conflicting identifications without discarding them (`SCH-06`).
class ReconciledWitness {
  const ReconciledWitness({required this.canonical, required this.claims, required this.conflicts});

  final CanonicalShelfmark canonical;
  final List<WitnessClaim> claims;
  final List<WitnessConflict> conflicts;

  bool get hasConflicts => conflicts.isNotEmpty;

  /// Distinct raw reference spellings attested across [claims].
  List<String> get referenceVariants => {for (final c in claims) c.reference.trim()}.toList();

  /// Distinct non-empty IIIF manifest URLs collected across [claims].
  List<String> get manifests => {
    for (final c in claims)
      if (c.iiifManifest.trim().isNotEmpty) c.iiifManifest.trim(),
  }.toList();

  Map<String, Object?> toJson() => {
    'canonical': canonical.toJson(),
    'hasConflicts': hasConflicts,
    'referenceVariants': referenceVariants,
    if (manifests.isNotEmpty) 'manifests': manifests,
    'claims': [for (final c in claims) c.toJson()],
    if (conflicts.isNotEmpty) 'conflicts': [for (final c in conflicts) c.toJson()],
  };
}

/// Normalizes a raw manuscript shelfmark or printed reference string into a
/// deterministic [CanonicalShelfmark] while keeping [raw] intact.
CanonicalShelfmark normalizeShelfmark(String raw) {
  final cleaned = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (cleaned.isEmpty) {
    return CanonicalShelfmark(
      kind: WitnessRefKind.manuscript,
      repository: '',
      collection: '',
      identifier: '',
      key: '',
      raw: raw,
    );
  }

  // 1. Early-print / standard bibliography identifiers: GW, ISTC, VD16/17/18,
  // USTC, Hain, Copinger, Reichling, Migne PL / PG.
  final printMatch = _printPattern.firstMatch(cleaned);
  if (printMatch != null) {
    final repo = (printMatch[1] ?? printMatch[3])!.toUpperCase();
    final id = _compactId((printMatch[2] ?? printMatch[4])!);
    return CanonicalShelfmark(
      kind: WitnessRefKind.printReference,
      repository: repo,
      collection: '',
      identifier: id,
      key: 'print:${repo.toLowerCase()}:${id.toLowerCase()}',
      raw: raw,
    );
  }

  // 2. Strip optional city prefixes and noise words ("München, BSB, Clm 13501",
  // "Paris, BnF, MS lat. 15880", "Wien, ÖNB, Cod. 4321", "BAV, Vat. lat. 869").
  var working = cleaned;
  var repo = '';
  for (final (pattern, code) in _repoAliases) {
    final m = pattern.firstMatch(working);
    if (m != null) {
      repo = code;
      working = '${working.substring(0, m.start)} ${working.substring(m.end)}';
      break;
    }
  }
  working = working.replaceAll(RegExp(r'^[\s.,;:/-]+|[\s,;:/-]+$'), '');
  working = working.replaceAll(RegExp(r'\s*,\s*'), ' ').replaceAll(RegExp(r'\s+'), ' ');

  // Remove standalone MS/Mss/Hs. prefix before collection name.
  working = working.replaceFirst(RegExp(r'^(?:Mss?\.?|Hs\.?)\s+', caseSensitive: false), '');

  var collection = '';
  var identifier = working;

  for (final (pattern, col, impliedRepo) in _collectionAliases) {
    final m = pattern.firstMatch(working);
    if (m != null) {
      collection = col;
      if (repo.isEmpty && impliedRepo.isNotEmpty) repo = impliedRepo;
      identifier = working.substring(m.end).trim();
      break;
    }
  }

  // Generic fallback: "<Library> <collection> <number>"
  if (repo.isEmpty && collection.isEmpty) {
    final generic = _genericShelfmark.firstMatch(working);
    if (generic != null) {
      repo = generic[1]!.trim();
      collection = (generic[2] ?? '').trim();
      identifier = generic[3]!.trim();
    }
  }

  final normRepo = _keyPart(repo);
  final normCol = _keyPart(collection);
  final normId = _compactId(identifier);
  final keyParts = [
    'ms',
    if (normRepo.isNotEmpty) normRepo,
    if (normCol.isNotEmpty) normCol,
    normId.toLowerCase(),
  ];

  return CanonicalShelfmark(
    kind: WitnessRefKind.manuscript,
    repository: repo,
    collection: collection,
    identifier: normId,
    key: keyParts.join(':'),
    raw: raw,
  );
}

/// Groups [claims] referring to the same canonical manuscript shelfmark or
/// printed reference, preserving every claim and explicitly reporting any
/// conflicting work, author, folio-range, or date identifications (`SCH-06`).
List<ReconciledWitness> reconcileWitnessRecords(List<WitnessClaim> claims) {
  final groups = <String, List<WitnessClaim>>{};
  final canonicals = <String, CanonicalShelfmark>{};
  for (final claim in claims) {
    final canon = normalizeShelfmark(claim.reference);
    if (canon.key.isEmpty) continue;
    (groups[canon.key] ??= []).add(claim);
    canonicals.putIfAbsent(canon.key, () => canon);
  }

  final out = <ReconciledWitness>[];
  for (final MapEntry(key: key, value: group) in groups.entries) {
    final conflicts = <WitnessConflict>[];
    for (final (field, extract) in <(String, String Function(WitnessClaim))>[
      ('workId', (c) => c.workId),
      ('author', (c) => c.author),
      ('folioRange', (c) => c.folioRange),
      ('date', (c) => c.date),
    ]) {
      final byAuth = <String, String>{};
      final normalizedValues = <String>{};
      for (final c in group) {
        final v = extract(c).trim();
        if (v.isEmpty) continue;
        byAuth[c.authority] = v;
        normalizedValues.add(fold(v, 'en').replaceAll(RegExp(r'\s+'), ' ').trim());
      }
      if (normalizedValues.length > 1) {
        conflicts.add(WitnessConflict(field: field, valuesByAuthority: byAuth));
      }
    }
    out.add(
      ReconciledWitness(
        canonical: canonicals[key]!,
        claims: List<WitnessClaim>.unmodifiable(group),
        conflicts: List<WitnessConflict>.unmodifiable(conflicts),
      ),
    );
  }
  return out;
}

/// Summary report produced by reconciling witness claims across multiple
/// catalogues (SCTA, DRCS, PiK, Steinschneider, GW, ISTC, etc.) (`SCH-06`).
class ShelfmarkReconciliationReport {
  const ShelfmarkReconciliationReport({
    required this.totalClaims,
    required this.witnesses,
    required this.claimsByAuthority,
  });

  final int totalClaims;
  final List<ReconciledWitness> witnesses;
  final Map<String, int> claimsByAuthority;

  int get uniqueWitnessCount => witnesses.length;
  List<ReconciledWitness> get conflictingWitnesses => [
    for (final w in witnesses)
      if (w.hasConflicts) w,
  ];
  int get conflictCount => conflictingWitnesses.length;

  Map<String, Object?> toJson() => {
    'totalClaims': totalClaims,
    'uniqueWitnessCount': uniqueWitnessCount,
    'conflictCount': conflictCount,
    'claimsByAuthority': claimsByAuthority,
    'witnesses': [for (final w in witnesses) w.toJson()],
  };
}

/// Reconciles [claims] and computes aggregate counts per authority and conflict
/// totals (`SCH-06`).
ShelfmarkReconciliationReport reconcileCatalogueExports(List<WitnessClaim> claims) {
  final byAuthority = <String, int>{};
  for (final c in claims) {
    final auth = c.authority.trim().isEmpty ? 'unknown' : c.authority.trim();
    byAuthority[auth] = (byAuthority[auth] ?? 0) + 1;
  }
  final witnesses = reconcileWitnessRecords(claims);
  return ShelfmarkReconciliationReport(
    totalClaims: claims.length,
    witnesses: List<ReconciledWitness>.unmodifiable(witnesses),
    claimsByAuthority: Map<String, int>.unmodifiable(byAuthority),
  );
}

/// Parses a JSON array (or object with a `witnesses`/`claims`/`records` array)
/// exported from SCTA, DRCS, PiK, or Steinschneider catalogues into
/// [WitnessClaim] records (`SCH-06`).
List<WitnessClaim> parseCatalogueWitnessJson(String raw, {String defaultAuthority = ''}) {
  final decoded = jsonDecode(raw);
  final List<Object?> rows;
  if (decoded is List) {
    rows = decoded.cast<Object?>();
  } else if (decoded is Map<String, Object?>) {
    final list = decoded['claims'] ?? decoded['witnesses'] ?? decoded['records'];
    if (list is! List) {
      throw const FormatException(
        'Catalogue JSON object must contain claims, witnesses, or records',
      );
    }
    rows = list.cast<Object?>();
  } else {
    throw const FormatException('Catalogue JSON root must be a list or object');
  }
  String pick(Map<String, Object?> m, List<String> keys, [String fallback = '']) {
    for (final k in keys) {
      final v = m[k];
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    return fallback;
  }

  final out = <WitnessClaim>[];
  for (final item in rows) {
    if (item is! Map) continue;
    final m = item.cast<String, Object?>();
    final ref = pick(m, const ['reference', 'shelfmark', 'siglum', 'callNumber', 'ms', 'codex']);
    if (ref.isEmpty) continue;
    out.add(
      WitnessClaim(
        authority: pick(m, const ['authority', 'catalogue', 'catalog', 'source'], defaultAuthority),
        reference: ref,
        workId: pick(m, const ['workId', 'work_id', 'work', 'sctaId', 'expressionId']),
        author: pick(m, const ['author', 'attribution']),
        title: pick(m, const ['title', 'incipit']),
        folioRange: pick(m, const ['folioRange', 'folio_range', 'folios', 'pages', 'locus']),
        date: pick(m, const ['date', 'century', 'dating']),
        iiifManifest: pick(m, const ['iiifManifest', 'iiif_manifest', 'manifest', 'iiif']),
        note: pick(m, const ['note', 'notes', 'comment']),
      ),
    );
  }
  return out;
}

/// Parses a TSV (tab-separated) catalogue export with a header row (supporting
/// SCTA, DRCS, PiK, and Steinschneider column names) into [WitnessClaim]s
/// (`SCH-06`).
List<WitnessClaim> parseCatalogueWitnessTsv(String raw, {String defaultAuthority = ''}) {
  final lines = raw
      .split(RegExp(r'\r?\n'))
      .map((l) => l.trimRight())
      .where((l) => l.trim().isNotEmpty && !l.trimLeft().startsWith('#'))
      .toList();
  if (lines.length < 2) return const [];
  final headers = lines.first.split('\t').map((h) => h.trim().toLowerCase()).toList();
  int colOf(List<String> names) {
    for (final n in names) {
      final i = headers.indexOf(n);
      if (i >= 0) return i;
    }
    return -1;
  }

  final authCol = colOf(const ['authority', 'catalogue', 'catalog', 'source']);
  final refCol = colOf(const ['reference', 'shelfmark', 'siglum', 'call_number', 'ms', 'codex']);
  if (refCol < 0) return const [];
  final workCol = colOf(const ['workid', 'work_id', 'work', 'sctaid']);
  final authorCol = colOf(const ['author', 'attribution']);
  final titleCol = colOf(const ['title', 'incipit']);
  final folioCol = colOf(const ['foliorange', 'folio_range', 'folios', 'pages', 'locus']);
  final dateCol = colOf(const ['date', 'century', 'dating']);
  final iiifCol = colOf(const ['iiifmanifest', 'iiif_manifest', 'manifest', 'iiif']);
  final noteCol = colOf(const ['note', 'notes', 'comment']);

  String cell(List<String> cols, int idx, [String fallback = '']) =>
      idx >= 0 && idx < cols.length && cols[idx].trim().isNotEmpty ? cols[idx].trim() : fallback;

  final out = <WitnessClaim>[];
  for (final line in lines.skip(1)) {
    final cols = line.split('\t');
    final ref = cell(cols, refCol);
    if (ref.isEmpty) continue;
    out.add(
      WitnessClaim(
        authority: cell(cols, authCol, defaultAuthority),
        reference: ref,
        workId: cell(cols, workCol),
        author: cell(cols, authorCol),
        title: cell(cols, titleCol),
        folioRange: cell(cols, folioCol),
        date: cell(cols, dateCol),
        iiifManifest: cell(cols, iiifCol),
        note: cell(cols, noteCol),
      ),
    );
  }
  return out;
}

String _compactId(String raw) => raw
    .trim()
    .replaceAll(RegExp(r'^(?:no\.?|nr\.?|n\.|#)\s*', caseSensitive: false), '')
    .replaceAll(RegExp(r'\s+'), ' ');

String _keyPart(String raw) => fold(raw, 'en').replaceAll(RegExp(r'[^a-z0-9]+'), '').trim();

final _printPattern = RegExp(
  r'^(?:(GW|ISTC|VD16|VD17|VD18|USTC|ESTC|EDIT16|STC|Wing|CSEL|CCSL|CCCM|CSCO|GCS|MGH|SC|PO|PL|PG|BT|OCT|Hain|HC)(?:\s*[:.,]\s*|\s+)([A-Za-z0-9./\- ]+)|(C|R)(?:\s*[:.,]\s*|\s+)(\d[A-Za-z0-9./\- ]*))$',
  caseSensitive: false,
);

/// Serializes a [ShelfmarkReconciliationReport] to a UTF-8 TSV table preserving
/// every reference variant, authority conflict, and IIIF manifest (`SCH-06`).
String exportReconciliationTsv(ShelfmarkReconciliationReport report) {
  String cell(String s) => s.replaceAll('\t', ' ').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
  final out = StringBuffer(
    'canonical_key\tkind\trepository\tcollection\tidentifier\tclaim_count\thas_conflicts\tvariants\tconflicts\tmanifests\n',
  );
  for (final w in report.witnesses) {
    final conflictsText = [
      for (final c in w.conflicts)
        '${c.field}: ${c.valuesByAuthority.entries.map((e) => '${e.key}=${e.value}').join(' vs ')}',
    ].join('; ');
    out.writeln(
      [
        cell(w.canonical.key),
        cell(w.canonical.kind.name),
        cell(w.canonical.repository),
        cell(w.canonical.collection),
        cell(w.canonical.identifier),
        '${w.claims.length}',
        w.hasConflicts ? 'yes' : 'no',
        cell(w.referenceVariants.join(' | ')),
        cell(conflictsText),
        cell(w.manifests.join(' | ')),
      ].join('\t'),
    );
  }
  return out.toString();
}

/// Aggregate summary statistics for a [ShelfmarkReconciliationReport] (`SCH-06`).
class ReconciliationSummary {
  const ReconciliationSummary({
    required this.totalClaims,
    required this.uniqueWitnesses,
    required this.reconciledMultiAuthorityWitnesses,
    required this.conflictingWitnesses,
    required this.totalConflicts,
    required this.repositories,
    required this.authorities,
  });

  final int totalClaims;
  final int uniqueWitnesses;
  final int reconciledMultiAuthorityWitnesses;
  final int conflictingWitnesses;
  final int totalConflicts;
  final Map<String, int> repositories;
  final Map<String, int> authorities;

  Map<String, Object?> toJson() => {
    'totalClaims': totalClaims,
    'uniqueWitnesses': uniqueWitnesses,
    'reconciledMultiAuthorityWitnesses': reconciledMultiAuthorityWitnesses,
    'conflictingWitnesses': conflictingWitnesses,
    'totalConflicts': totalConflicts,
    'repositories': repositories,
    'authorities': authorities,
  };
}

/// Computes aggregate statistics across a [ShelfmarkReconciliationReport] (`SCH-06`).
ReconciliationSummary summarizeReconciliation(ShelfmarkReconciliationReport report) {
  var totalClaims = 0;
  var multiAuthority = 0;
  var conflictingWitnesses = 0;
  var totalConflicts = 0;
  final repos = <String, int>{};
  final auths = <String, int>{};

  for (final w in report.witnesses) {
    totalClaims += w.claims.length;
    final distinctAuths = {
      for (final c in w.claims)
        if (c.authority.trim().isNotEmpty) c.authority.trim(),
    };
    if (distinctAuths.length >= 2) multiAuthority++;
    if (w.hasConflicts) {
      conflictingWitnesses++;
      totalConflicts += w.conflicts.length;
    }
    final repo = w.canonical.repository.isEmpty ? '(unresolved)' : w.canonical.repository;
    repos[repo] = (repos[repo] ?? 0) + 1;
    for (final c in w.claims) {
      final a = c.authority.trim().isEmpty ? '(unspecified)' : c.authority.trim();
      auths[a] = (auths[a] ?? 0) + 1;
    }
  }
  return ReconciliationSummary(
    totalClaims: totalClaims,
    uniqueWitnesses: report.witnesses.length,
    reconciledMultiAuthorityWitnesses: multiAuthority,
    conflictingWitnesses: conflictingWitnesses,
    totalConflicts: totalConflicts,
    repositories: repos,
    authorities: auths,
  );
}

/// Formats a [ShelfmarkReconciliationReport] as a human-readable Markdown table
/// with summary counts and explicit authority conflict listings (`SCH-06`).
String exportReconciliationMarkdown(
  ShelfmarkReconciliationReport report, {
  bool conflictsOnly = false,
}) {
  String esc(String s) => s.replaceAll('|', r'\|').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
  final summary = summarizeReconciliation(report);
  final rows = [
    for (final w in report.witnesses)
      if (!conflictsOnly || w.hasConflicts) w,
  ];
  final out = StringBuffer()
    ..writeln('# Shelfmark Reconciliation Report')
    ..writeln()
    ..writeln(
      '- Claims: **${summary.totalClaims}** · Unique witnesses: **${summary.uniqueWitnesses}** · '
      'Multi-authority matches: **${summary.reconciledMultiAuthorityWitnesses}** · '
      'Witnesses with conflicts: **${summary.conflictingWitnesses}** (${summary.totalConflicts} conflicts)',
    )
    ..writeln();
  if (rows.isEmpty) {
    out.writeln('_No matching witnesses._');
    return out.toString();
  }
  out
    ..writeln('| Canonical Key | Kind | Claims | Variants | Conflicts |')
    ..writeln('|---|---|---:|---|---|');
  for (final w in rows) {
    final conflicts = w.conflicts.isEmpty
        ? '—'
        : w.conflicts
              .map(
                (c) =>
                    '${c.field}: ${c.valuesByAuthority.entries.map((e) => '${e.key}=${e.value}').join(' vs ')}',
              )
              .join('; ');
    out.writeln(
      '| `${esc(w.canonical.key)}` | ${esc(w.canonical.kind.name)} | ${w.claims.length} | '
      '${esc(w.referenceVariants.join(' · '))} | ${esc(conflicts)} |',
    );
  }
  return out.toString();
}

final List<(RegExp, String)> _repoAliases = [
  (
    RegExp(
      r'(?:M[üu]nchen|Munich)[,\s]+BSB\b|Bayerische\s+Staatsbibliothek|\bBSB\b',
      caseSensitive: false,
    ),
    'BSB',
  ),
  (
    RegExp(
      r'(?:Paris[,\s]+)?(?:BnF|BN|Biblioth[èe]que\s+nationale(?:\s+de\s+France)?)\b',
      caseSensitive: false,
    ),
    'BnF',
  ),
  (
    RegExp(
      r'(?:Wien|Vienna)[,\s]+(?:ÖNB|ONB)\b|[ÖO]sterreichische\s+Nationalbibliothek|\b(?:ÖNB|ONB)\b',
      caseSensitive: false,
    ),
    'ÖNB',
  ),
  (
    RegExp(
      r'(?:Citt[àa]\s+del\s+Vaticano|Vatican|Roma)[,\s]+BAV\b|Biblioteca\s+Apostolica\s+Vaticana|\bBAV\b',
      caseSensitive: false,
    ),
    'BAV',
  ),
  (RegExp(r'(?:London[,\s]+)?(?:British\s+Library|\bBL\b)', caseSensitive: false), 'BL'),
  (RegExp(r'(?:Oxford[,\s]+)?(?:Bodleian(?:\s+Library)?|Bodl\.?)\b', caseSensitive: false), 'Bodl'),
  (RegExp(r'(?:Cambridge[,\s]+)?(?:University\s+Library|\bCUL\b)', caseSensitive: false), 'CUL'),
  (
    RegExp(
      r'(?:Leiden[,\s]+(?:Universiteitsbibliotheek|UB)|Universiteitsbibliotheek\s+Leiden|\bUB\s+Leiden\b|\bLeiden\b)',
      caseSensitive: false,
    ),
    'Leiden',
  ),
  (
    RegExp(r'(?:Karlsruhe[,\s]+)?(?:Badische\s+Landesbibliothek|\bBLB\b)', caseSensitive: false),
    'BLB',
  ),
  (
    RegExp(
      r'(?:Bernkastel-Kues|Kues|Cues)[,\s]+(?:St\.?\s*Nikolaus-Hospital|Hospitalbibliothek)\b',
      caseSensitive: false,
    ),
    'Kues',
  ),
  (
    RegExp(
      r'(?:Erfurt[,\s]+)?(?:UB\s+Erfurt|Wissenschaftliche\s+Allgemeinbibliothek)\b',
      caseSensitive: false,
    ),
    'Erfurt',
  ),
  // Additional repositories attested across SCTA, DRCS, PiK, Steinschneider, DARE, and Geniza exports.
  (
    RegExp(
      r'(?:Istanbul[,\s]+)?(?:S[üu]leymaniye(?:\s+(?:K[üu]t[üu]phanesi|Yazma\s+Eser\s+K[üu]t[üu]phanesi|Library))?)\b',
      caseSensitive: false,
    ),
    'Süleymaniye',
  ),
  (
    RegExp(
      r'(?:El\s+)?Escorial(?:[,\s]+(?:Real\s+Biblioteca|RBME))?|\bRBME\b',
      caseSensitive: false,
    ),
    'Escorial',
  ),
  (
    RegExp(
      r'(?:Jerusalem[,\s]+)?(?:National\s+Library\s+of\s+Israel|\bNLI\b|\bJNUL\b)',
      caseSensitive: false,
    ),
    'NLI',
  ),
  (
    RegExp(
      r'(?:New\s+York[,\s]+)?(?:Jewish\s+Theological\s+Seminary|\bJTS\b|\bJTSA\b)',
      caseSensitive: false,
    ),
    'JTS',
  ),
  (
    RegExp(
      r'(?:St\.?\s*Petersburg[,\s]+)?(?:National\s+Library\s+of\s+Russia|\bNLR\b|\bRNL\b)',
      caseSensitive: false,
    ),
    'NLR',
  ),
  (
    RegExp(
      r'(?:Moscow|Moskau)[,\s]+(?:Russian\s+State\s+Library|\bRSL\b|\bRGB\b)|\bRSL\b',
      caseSensitive: false,
    ),
    'RSL',
  ),
  (
    RegExp(
      r'(?:Milano|Milan|Mailand)[,\s]+(?:Biblioteca\s+Ambrosiana|Bibl\.?\s*Ambros\.?)|\bAmbrosiana\b',
      caseSensitive: false,
    ),
    'Ambrosiana',
  ),
  (
    RegExp(
      r'(?:Venezia|Venice|Venedig)[,\s]+(?:Biblioteca\s+(?:Nazionale\s+)?Marciana|BNM)|\bMarciana\b',
      caseSensitive: false,
    ),
    'Marciana',
  ),
  (
    RegExp(
      r'(?:Madrid[,\s]+)?(?:Biblioteca\s+Nacional\s+de\s+Espa[ñn]a|\bBNE\b)',
      caseSensitive: false,
    ),
    'BNE',
  ),
  (
    RegExp(
      r'(?:Heidelberg[,\s]+)?(?:Universit[äa]tsbibliothek\s+Heidelberg|UB\s+Heidelberg)\b',
      caseSensitive: false,
    ),
    'Heidelberg',
  ),
  (
    RegExp(
      r'(?:Praha|Prague|Prag)[,\s]+(?:N[áa]rodn[íi]\s+knihovna|\bNK\s*CR\b|\bNK\b)',
      caseSensitive: false,
    ),
    'Prague',
  ),
  (
    RegExp(r'(?:Gent|Ghent)[,\s]+(?:Universiteitsbibliotheek|UB\s+Gent)\b', caseSensitive: false),
    'Ghent',
  ),
  (
    RegExp(
      r'(?:Berlin[,\s]+)?(?:SBB(?:-PK)?|Staatsbibliothek\s+zu\s+Berlin)\b',
      caseSensitive: false,
    ),
    'SBB',
  ),
  (
    RegExp(
      r'(?:Wolfenb[üu]ttel[,\s]+)?(?:Herzog\s+August\s+Bibliothek|\bHAB\b)',
      caseSensitive: false,
    ),
    'HAB',
  ),
  (
    RegExp(
      r'(?:Stuttgart[,\s]+)?(?:W[üu]rttembergische\s+Landesbibliothek|\bWLB\b)',
      caseSensitive: false,
    ),
    'WLB',
  ),
  (
    RegExp(
      r'(?:Strasbourg|Stra[ßs]burg)[,\s]+(?:BNU|Biblioth[èe]que\s+nationale\s+et\s+universitaire)\b|\bBNU\b',
      caseSensitive: false,
    ),
    'BNU',
  ),
  (
    RegExp(r'(?:N[üu]rnberg|Nuremberg)[,\s]+(?:Stadtbibliothek|StB)\b', caseSensitive: false),
    'Nürnberg',
  ),
  (
    RegExp(
      r'(?:Basel[,\s]+)?(?:Universit[äa]tsbibliothek\s+Basel|UB\s+Basel)\b',
      caseSensitive: false,
    ),
    'Basel',
  ),
  (
    RegExp(r'(?:St\.?\s*Gallen|Sankt\s+Gallen)[,\s]+Stiftsbibliothek\b', caseSensitive: false),
    'StGallen',
  ),
  (
    RegExp(
      r'(?:Troyes[,\s]+)?(?:M[ée]diath[èe]que(?:\s+Jacques[- ]Chirac)?|BM\s+Troyes|Troyes[,\s]+BM)\b',
      caseSensitive: false,
    ),
    'Troyes',
  ),
  (
    RegExp(
      r'(?:Assisi[,\s]+)?(?:Biblioteca\s+Comunale(?:\s+di\s+Assisi)?|Assisi[,\s]+BC)\b',
      caseSensitive: false,
    ),
    'Assisi',
  ),
  (
    RegExp(
      r'(?:Parma[,\s]+)?(?:Biblioteca\s+Palatina(?:\s+di\s+Parma)?|Parma[,\s]+Pal\.?)\b',
      caseSensitive: false,
    ),
    'Parma',
  ),
  (
    RegExp(
      r'(?:Firenze|Florence)[,\s]+(?:BML|Biblioteca\s+Medicea\s+Laurenziana)\b|\bBML\b',
      caseSensitive: false,
    ),
    'BML',
  ),
  (
    RegExp(
      r'(?:Firenze|Florence)[,\s]+(?:BNCF|Biblioteca\s+Nazionale\s+Centrale)\b|\bBNCF\b',
      caseSensitive: false,
    ),
    'BNCF',
  ),
  (
    RegExp(
      r'(?:Krak[óo]w|Cracow)[,\s]+(?:BJ|Biblioteka\s+Jagiello[ńn]ska)\b|\bBJ\b',
      caseSensitive: false,
    ),
    'BJ',
  ),
  // Austrian manuscripta.at monastic & university libraries, Swiss e-codices, and major European repositories.
  (
    RegExp(
      r'(?:Klosterneuburg[,\s]+)?(?:Stiftsbibliothek\s+Klosterneuburg|Klosterneuburg[,\s]+Stifts(?:bibliothek|bibl\.?)|\bStiB\s+Klosterneuburg\b)',
      caseSensitive: false,
    ),
    'Klosterneuburg',
  ),
  (
    RegExp(
      r'(?:Melk[,\s]+)?(?:Stiftsbibliothek\s+Melk|Melk[,\s]+Stifts(?:bibliothek|bibl\.?)|\bStiB\s+Melk\b)',
      caseSensitive: false,
    ),
    'Melk',
  ),
  (
    RegExp(
      r'(?:Admont[,\s]+)?(?:Stiftsbibliothek\s+Admont|Admont[,\s]+Stifts(?:bibliothek|bibl\.?)|\bStiB\s+Admont\b)',
      caseSensitive: false,
    ),
    'Admont',
  ),
  (
    RegExp(
      r'(?:Kremsm[üu]nster[,\s]+)?(?:Stiftsbibliothek\s+Kremsm[üu]nster|Kremsm[üu]nster[,\s]+Stifts(?:bibliothek|bibl\.?)|\bStiB\s+Kremsm[üu]nster\b)',
      caseSensitive: false,
    ),
    'Kremsmünster',
  ),
  (
    RegExp(
      r'(?:Heiligenkreuz[,\s]+)?(?:Stiftsbibliothek\s+Heiligenkreuz|Heiligenkreuz[,\s]+Stifts(?:bibliothek|bibl\.?)|\bStiB\s+Heiligenkreuz\b)',
      caseSensitive: false,
    ),
    'Heiligenkreuz',
  ),
  (
    RegExp(
      r'(?:Zwettl[,\s]+)?(?:Stiftsbibliothek\s+Zwettl|Zwettl[,\s]+Stifts(?:bibliothek|bibl\.?)|\bStiB\s+Zwettl\b)',
      caseSensitive: false,
    ),
    'Zwettl',
  ),
  (
    RegExp(
      r'(?:Vorau[,\s]+)?(?:Stiftsbibliothek\s+Vorau|Vorau[,\s]+Stifts(?:bibliothek|bibl\.?)|\bStiB\s+Vorau\b)',
      caseSensitive: false,
    ),
    'Vorau',
  ),
  (
    RegExp(
      r'(?:G[öo]ttweig[,\s]+)?(?:Stiftsbibliothek\s+G[öo]ttweig|G[öo]ttweig[,\s]+Stifts(?:bibliothek|bibl\.?)|\bStiB\s+G[öo]ttweig\b)',
      caseSensitive: false,
    ),
    'Göttweig',
  ),
  (
    RegExp(
      r'(?:St\.?\s*Florian[,\s]+)?(?:Stiftsbibliothek\s+St\.?\s*Florian|St\.?\s*Florian[,\s]+Stifts(?:bibliothek|bibl\.?))',
      caseSensitive: false,
    ),
    'StFlorian',
  ),
  (
    RegExp(
      r'(?:Graz[,\s]+)?(?:Universit[äa]tsbibliothek\s+Graz|UB\s+Graz)|Graz[,\s]+(?:Universit[äa]tsbibliothek|UB)\b',
      caseSensitive: false,
    ),
    'Graz',
  ),
  (
    RegExp(
      r'(?:Innsbruck[,\s]+)?(?:ULB\s+Tirol|Universit[äa]ts-\s*und\s+Landesbibliothek\s+Tirol|UB\s+Innsbruck)|Innsbruck[,\s]+U(?:L)?B\b',
      caseSensitive: false,
    ),
    'Innsbruck',
  ),
  (
    RegExp(
      r'(?:Salzburg[,\s]+)?(?:Erzabtei\s+St\.?\s*Peter|Stiftsbibliothek\s+St\.?\s*Peter|Salzburg[,\s]+St\.?\s*Peter)\b',
      caseSensitive: false,
    ),
    'SalzburgStPeter',
  ),
  (
    RegExp(
      r'(?:Einsiedeln[,\s]+)?(?:Stiftsbibliothek\s+Einsiedeln|Einsiedeln[,\s]+Stifts(?:bibliothek|bibl\.?))',
      caseSensitive: false,
    ),
    'Einsiedeln',
  ),
  (
    RegExp(
      r'(?:Engelberg[,\s]+)?(?:Stiftsbibliothek\s+Engelberg|Engelberg[,\s]+Stifts(?:bibliothek|bibl\.?))',
      caseSensitive: false,
    ),
    'Engelberg',
  ),
  (
    RegExp(r'(?:Bern[,\s]+)?(?:Burgerbibliothek(?:\s+Bern)?|\bBBB\b)', caseSensitive: false),
    'Bern',
  ),
  (
    RegExp(
      r'(?:Z[üu]rich[,\s]+)?(?:Zentralbibliothek\s+Z[üu]rich|\bZB\s+Z[üu]rich\b)',
      caseSensitive: false,
    ),
    'Zürich',
  ),
  (
    RegExp(
      r'(?:Bruxelles|Brussels|Br[üu]ssel)[,\s]+(?:KBR|Biblioth[èe]que\s+royale(?:\s+de\s+Belgique)?)\b|\bKBR\b',
      caseSensitive: false,
    ),
    'KBR',
  ),
  (
    RegExp(
      r'(?:Leipzig[,\s]+)?(?:Universit[äa]tsbibliothek\s+Leipzig|UB\s+Leipzig)|Leipzig[,\s]+(?:Universit[äa]tsbibliothek|UB)\b',
      caseSensitive: false,
    ),
    'Leipzig',
  ),
  (
    RegExp(
      r'(?:G[öo]ttingen[,\s]+)?(?:SUB\s+G[öo]ttingen|Nieders[äa]chsische\s+Staats-\s*und\s+Universit[äa]tsbibliothek)\b',
      caseSensitive: false,
    ),
    'Göttingen',
  ),
  (
    RegExp(
      r'(?:Dresden[,\s]+)?(?:SLUB(?:\s+Dresden)?|S[äa]chsische\s+Landesbibliothek)\b',
      caseSensitive: false,
    ),
    'SLUB',
  ),
  (
    RegExp(
      r'(?:Bernkastel-?Kues[,\s]+)?(?:St\.?-?\s*Nikolaus-?Hospital|Bibliothek\s+des\s+St\.?-?\s*Nikolaus-?Hospitals|Cusanusstift)\b',
      caseSensitive: false,
    ),
    'Kues',
  ),
  (
    RegExp(
      r'(?:Wolfenb[üu]ttel[,\s]+)?(?:Herzog\s+August\s+Bibliothek(?:\s+Wolfenb[üu]ttel)?|\bHAB(?:\s+Wolfenb[üu]ttel)?\b)',
      caseSensitive: false,
    ),
    'HAB',
  ),
  (
    RegExp(
      r'(?:Erfurt[,\s]+)?(?:Universit[äa]tsbibliothek\s+Erfurt|UB\s+Erfurt|Wissenschaftliche\s+Allgemeinbibliothek\s+Erfurt)|Erfurt[,\s]+(?:Universit[äa]tsbibliothek|UB)\b',
      caseSensitive: false,
    ),
    'Erfurt',
  ),
  (
    RegExp(
      r'(?:Stuttgart[,\s]+)?(?:W[üu]rttembergische\s+Landesbibliothek|\bWLB(?:\s+Stuttgart)?\b)',
      caseSensitive: false,
    ),
    'WLB',
  ),
  (
    RegExp(
      r'(?:Karlsruhe[,\s]+)?(?:Badische\s+Landesbibliothek|\bBLB(?:\s+Karlsruhe)?\b)',
      caseSensitive: false,
    ),
    'BLB',
  ),
  (
    RegExp(
      r'(?:Mainz[,\s]+)?(?:Wissenschaftliche\s+)?Stadtbibliothek\s+Mainz|Mainz[,\s]+(?:Wissenschaftliche\s+)?Stadt(?:bibliothek|bibl\.?)\b',
      caseSensitive: false,
    ),
    'Mainz',
  ),
  (
    RegExp(
      r'(?:Trier[,\s]+)?(?:Wissenschaftliche\s+)?Stadtbibliothek\s+Trier|Trier[,\s]+(?:Wissenschaftliche\s+)?Stadt(?:bibliothek|bibl\.?)\b',
      caseSensitive: false,
    ),
    'Trier',
  ),
  (
    RegExp(
      r'(?:N[üu]rnberg[,\s]+)?Stadtbibliothek\s+N[üu]rnberg|N[üu]rnberg[,\s]+Stadt(?:bibliothek|bibl\.?)\b',
      caseSensitive: false,
    ),
    'Nürnberg',
  ),
  (
    RegExp(
      r'(?:K[öo]ln[,\s]+)?(?:Historisches\s+Archiv\s+der\s+Stadt\s+K[öo]ln|\bHAStK\b)',
      caseSensitive: false,
    ),
    'HAStK',
  ),
  (RegExp(r'\bBernkastel-?Kues\b|\bKues\b', caseSensitive: false), 'Kues'),
  (RegExp(r'\bWolfenb[üu]ttel\b', caseSensitive: false), 'HAB'),
  (RegExp(r'\bM[üu]nchen\b|\bMunich\b', caseSensitive: false), 'BSB'),
  (RegExp(r'\bWien\b|\bVienna\b', caseSensitive: false), 'ÖNB'),
  (RegExp(r'\bParis\b', caseSensitive: false), 'BnF'),
  (RegExp(r'\bCambridge\b', caseSensitive: false), 'CUL'),
  (RegExp(r'\bParma\b', caseSensitive: false), 'Parma'),
  (RegExp(r'\bTroyes\b', caseSensitive: false), 'Troyes'),
  (RegExp(r'\bAssisi\b', caseSensitive: false), 'Assisi'),
  (RegExp(r'\bBasel\b', caseSensitive: false), 'Basel'),
  (RegExp(r'\bHeidelberg\b', caseSensitive: false), 'Heidelberg'),
  (RegExp(r'\bKlosterneuburg\b', caseSensitive: false), 'Klosterneuburg'),
  (RegExp(r'\bMelk\b', caseSensitive: false), 'Melk'),
  (RegExp(r'\bAdmont\b', caseSensitive: false), 'Admont'),
  (RegExp(r'\bKremsm[üu]nster\b', caseSensitive: false), 'Kremsmünster'),
  (RegExp(r'\bHeiligenkreuz\b', caseSensitive: false), 'Heiligenkreuz'),
  (RegExp(r'\bZwettl\b', caseSensitive: false), 'Zwettl'),
  (RegExp(r'\bVorau\b', caseSensitive: false), 'Vorau'),
  (RegExp(r'\bEinsiedeln\b', caseSensitive: false), 'Einsiedeln'),
  (
    RegExp(
      r'(?:Utrecht[,\s]+)?(?:Universiteitsbibliotheek\s+Utrecht|\bUB\s+Utrecht\b)',
      caseSensitive: false,
    ),
    'UB Utrecht',
  ),
];

final List<(RegExp, String, String)> _collectionAliases = [
  (RegExp(r'^Clm\.?\s*', caseSensitive: false), 'Clm', 'BSB'),
  (RegExp(r'^Cgm\.?\s*', caseSensitive: false), 'Cgm', 'BSB'),
  (RegExp(r'^Cpg\.?\s*', caseSensitive: false), 'Cpg', 'Heidelberg'),
  (RegExp(r'^Cpl\.?\s*', caseSensitive: false), 'Cpl', 'Heidelberg'),
  (RegExp(r'^CCl\.?\s*', caseSensitive: false), 'CCl', 'Klosterneuburg'),
  (RegExp(r'^(?:Chm\.?|Cod\.?\s*hebr\.?)\s*', caseSensitive: false), 'Cod. hebr.', ''),
  (RegExp(r'^Vat\.?\s*lat\.?\s*', caseSensitive: false), 'Vat. lat.', 'BAV'),
  (RegExp(r'^Vat\.?\s*gr\.?\s*', caseSensitive: false), 'Vat. gr.', 'BAV'),
  (RegExp(r'^Vat\.?\s*ebr\.?\s*', caseSensitive: false), 'Vat. ebr.', 'BAV'),
  (RegExp(r'^Urb\.?\s*lat\.?\s*', caseSensitive: false), 'Urb. lat.', 'BAV'),
  (RegExp(r'^Urb\.?\s*ebr\.?\s*', caseSensitive: false), 'Urb. ebr.', 'BAV'),
  (RegExp(r'^Barb\.?\s*lat\.?\s*', caseSensitive: false), 'Barb. lat.', 'BAV'),
  (RegExp(r'^Ott\.?\s*lat\.?\s*', caseSensitive: false), 'Ott. lat.', 'BAV'),
  (RegExp(r'^Reg\.?\s*lat\.?\s*', caseSensitive: false), 'Reg. lat.', 'BAV'),
  (RegExp(r'^Pal\.?\s*lat\.?\s*', caseSensitive: false), 'Pal. lat.', 'BAV'),
  (RegExp(r'^Cod\.?\s*Cus\.?\s*', caseSensitive: false), 'Cod. Cus.', 'Kues'),
  (RegExp(r'^Cod\.?\s*Guelf\.?\s*', caseSensitive: false), 'Cod. Guelf.', 'HAB'),
  (
    RegExp(r'^(?:Dep\.?\s*Erf\.?\s*)?(?:Amplon\.?|CA)\s+', caseSensitive: false),
    'Amplon.',
    'Erfurt',
  ),
  (RegExp(r'^(?:Laur\.?\s*)?Plut\.?\s*', caseSensitive: false), 'Plut.', 'BML'),
  (RegExp(r'^Conv\.?\s*Soppr\.?\s*', caseSensitive: false), 'Conv. Soppr.', ''),
  (RegExp(r'^BPL\.?\s*', caseSensitive: false), 'BPL', 'Leiden'),
  (RegExp(r'^De\s+Rossi\.?\s*', caseSensitive: false), 'De Rossi', 'Parma'),
  (RegExp(r'^Ayasofya\.?\s*', caseSensitive: false), 'Ayasofya', 'Süleymaniye'),
  (RegExp(r'^Carullah\.?\s*', caseSensitive: false), 'Carullah', 'Süleymaniye'),
  (RegExp(r'^Feyzullah(?:\s+Efendi)?\.?\s*', caseSensitive: false), 'Feyzullah', 'Süleymaniye'),
  (RegExp(r'^Esad\s+Efendi\.?\s*', caseSensitive: false), 'Esad Efendi', 'Süleymaniye'),
  (RegExp(r'^Rag[ıi]p\s+Pa[şs]a\.?\s*', caseSensitive: false), 'Ragıp Paşa', 'Süleymaniye'),
  (RegExp(r'^Der(?:enbourg)?\.?\s*', caseSensitive: false), 'Der.', 'Escorial'),
  (RegExp(r'^T-?S\.?\s*', caseSensitive: false), 'T-S', 'CUL'),
  (RegExp(r'^(?:Guenzburg|G[üu]nzburg|Ginzburg)\.?\s*', caseSensitive: false), 'Guenzburg', 'RSL'),
  (RegExp(r'^(?:EVR|Evr|Firk(?:ovich)?)\.?\s*', caseSensitive: false), 'Evr.', 'NLR'),
  (RegExp(r'^Marc\.?\s*gr\.?\s*', caseSensitive: false), 'Marc. gr.', 'Marciana'),
  (RegExp(r'^Marc\.?\s*lat\.?\s*', caseSensitive: false), 'Marc. lat.', 'Marciana'),
  (RegExp(r'^(?:Ambros\.?|Ambr\.?)\s*', caseSensitive: false), 'Ambros.', 'Ambrosiana'),
  (RegExp(r'^suppl\.?\s*gr\.?\s*', caseSensitive: false), 'suppl. gr.', 'BnF'),
  (RegExp(r'^(?:h[ée]b(?:r(?:eu)?)?\.?|hebr\.?|Heb\.?)\s+', caseSensitive: false), 'héb.', ''),
  (RegExp(r'^(?:Ms\.?\s*)?germ\.?\s+', caseSensitive: false), 'germ.', ''),
  (RegExp(r'^(?:Ms\.?\s*)?theol\.?\s+', caseSensitive: false), 'theol.', ''),
  (RegExp(r'^Neubauer\.?\s*', caseSensitive: false), 'Neubauer', 'Bodl'),
  (RegExp(r'^Opp\.?\s*', caseSensitive: false), 'Opp.', 'Bodl'),
  (RegExp(r'^Hunt\.?\s*', caseSensitive: false), 'Hunt.', 'Bodl'),
  (RegExp(r'^Mich\.?\s*', caseSensitive: false), 'Mich.', 'Bodl'),
  (RegExp(r'^Poc\.?\s*', caseSensitive: false), 'Poc.', 'Bodl'),
  (RegExp(r'^Laud(?:\s+Misc\.?|\s+Lat\.?|\s+Or\.?)?\s*', caseSensitive: false), 'Laud', 'Bodl'),
  (RegExp(r'^Digby\.?\s*', caseSensitive: false), 'Digby', 'Bodl'),
  (RegExp(r'^Canon\.?\s*', caseSensitive: false), 'Canon.', 'Bodl'),
  (RegExp(r'^Scal\.?\s*', caseSensitive: false), 'Scal.', 'Leiden'),
  (RegExp(r'^Warn\.?\s*', caseSensitive: false), 'Warn.', 'Leiden'),
  (RegExp(r'^Harley\.?\s*', caseSensitive: false), 'Harley', 'BL'),
  (RegExp(r'^Cod(?:\.\s*|\s+)', caseSensitive: false), 'Cod.', ''),
  (RegExp(r'^lat(?:\.\s*|\s+)', caseSensitive: false), 'lat.', ''),
  (RegExp(r'^gr(?:\.\s*|\s+)', caseSensitive: false), 'gr.', ''),
  (RegExp(r'^fr(?:\.\s*|\s+)', caseSensitive: false), 'fr.', ''),
  (RegExp(r'^ar(?:\.\s*|\s+)', caseSensitive: false), 'ar.', ''),
  (RegExp(r'^syr(?:\.\s*|\s+)', caseSensitive: false), 'syr.', ''),
  (RegExp(r'^Or(?:\.\s*|\s+)', caseSensitive: false), 'Or.', ''),
  (RegExp(r'^Add(?:\.\s*|\s+)', caseSensitive: false), 'Add.', ''),
  (RegExp(r'^Ms\.?\s*lat(?:\.\s*|\s+)', caseSensitive: false), 'lat.', ''),
  (RegExp(r'^Ms(?:\.\s*|\s+)', caseSensitive: false), 'Ms.', ''),
];

final _genericShelfmark = RegExp(
  r'^([A-Za-zÀ-ÿ.\-]+)\s+(?:([A-Za-zÀ-ÿ.\-]+)\s+)?(\d[A-Za-z0-9./\- ]*)$',
);
