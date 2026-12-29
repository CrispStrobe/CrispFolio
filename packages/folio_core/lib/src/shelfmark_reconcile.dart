/// Manuscript shelfmark and early-print reference reconciliation while
/// preserving conflicting identifications and source authorities (`SCH-06`).
///
/// Pure Dart, no `dart:io`.
library;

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
    'ifCollection': collection,
    'collection': collection,
    'identifier': identifier,
    'key': key,
    'raw': raw,
  }..remove('ifCollection');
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
    final repo = printMatch[1]!.toUpperCase();
    final id = _compactId(printMatch[2]!);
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
  working = working.replaceAll(RegExp(r'^[\s,;:/-]+|[\s,;:/-]+$'), '');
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

String _compactId(String raw) => raw
    .trim()
    .replaceAll(RegExp(r'^(?:no\.?|nr\.?|n\.|#)\s*', caseSensitive: false), '')
    .replaceAll(RegExp(r'\s+'), ' ');

String _keyPart(String raw) => fold(raw, 'en').replaceAll(RegExp(r'[^a-z0-9]+'), '').trim();

final _printPattern = RegExp(
  r'^(GW|ISTC|VD16|VD17|VD18|USTC|PL|PG|Hain|HC|C|R)\s*[:.,]?\s*([A-Za-z0-9./\- ]+)$',
  caseSensitive: false,
);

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
  (
    RegExp(
      r'(?:Leiden[,\s]+)?(?:Universiteitsbibliotheek|UB\s+Leiden|Leiden)\b',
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
  (RegExp(r'\bM[üu]nchen\b|\bMunich\b', caseSensitive: false), 'BSB'),
  (RegExp(r'\bWien\b|\bVienna\b', caseSensitive: false), 'ÖNB'),
  (RegExp(r'\bParis\b', caseSensitive: false), 'BnF'),
];

final List<(RegExp, String, String)> _collectionAliases = [
  (RegExp(r'^Clm\.?\s*', caseSensitive: false), 'Clm', 'BSB'),
  (RegExp(r'^Cgm\.?\s*', caseSensitive: false), 'Cgm', 'BSB'),
  (RegExp(r'^Vat\.?\s*lat\.?\s*', caseSensitive: false), 'Vat. lat.', 'BAV'),
  (RegExp(r'^Barb\.?\s*lat\.?\s*', caseSensitive: false), 'Barb. lat.', 'BAV'),
  (RegExp(r'^Ott\.?\s*lat\.?\s*', caseSensitive: false), 'Ott. lat.', 'BAV'),
  (RegExp(r'^Cod\.?\s*Cus\.?\s*', caseSensitive: false), 'Cod. Cus.', 'Kues'),
  (RegExp(r'^Amplon\.?\s*', caseSensitive: false), 'Amplon.', 'Erfurt'),
  (RegExp(r'^Cod\.?\s*', caseSensitive: false), 'Cod.', ''),
  (RegExp(r'^lat\.?\s*', caseSensitive: false), 'lat.', ''),
  (RegExp(r'^gr\.?\s*', caseSensitive: false), 'gr.', ''),
  (RegExp(r'^Or\.?\s*', caseSensitive: false), 'Or.', ''),
  (RegExp(r'^Add\.?\s*', caseSensitive: false), 'Add.', ''),
  (RegExp(r'^Ms\.?\s*lat\.?\s*', caseSensitive: false), 'lat.', ''),
  (RegExp(r'^Ms\.?\s*', caseSensitive: false), 'Ms.', ''),
];

final _genericShelfmark = RegExp(
  r'^([A-Za-zÀ-ÿ.\-]+)\s+(?:([A-Za-zÀ-ÿ.\-]+)\s+)?(\d[A-Za-z0-9./\- ]*)$',
);
