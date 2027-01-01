import 'catalogue_chronology.dart';
import 'catalogue_chronology_pilot.dart';
import 'catalogue_facet_pilot.dart';
import 'edition_citation.dart';
import 'pack.dart';
import 'scholarly_identity.dart';

/// Independently verifiable external source identifier, kept distinct from
/// CrispFolio's own pack ID (`CAT-04`).
class VerifiedSourceId {
  const VerifiedSourceId({
    required this.scheme,
    required this.value,
    required this.provenance,
    this.url,
    this.verified = true,
  });

  /// Identifier namespace, e.g. `cts`, `openiti`, `ia`, `wikisource`, `scta`,
  /// `iiif`, `hf_dataset`, `github`, `gnd`, `viaf`, or `url`.
  final String scheme;

  /// Canonical external identifier value within [scheme].
  final String value;

  /// Where this identifier was extracted or verified from.
  final String provenance;

  /// Optional resolvable reference URI.
  final String? url;

  /// `true` only when the identifier matches a recognized external scheme or
  /// reviewed authority record rather than an unverified free-text label.
  final bool verified;

  String get display => '$scheme:$value';

  Map<String, Object?> toJson() => {
    'scheme': scheme,
    'value': value,
    'provenance': provenance,
    'url': url,
    'verified': verified,
  };

  @override
  bool operator ==(Object other) =>
      other is VerifiedSourceId &&
      other.scheme == scheme &&
      other.value == value &&
      other.verified == verified;

  @override
  int get hashCode => Object.hash(scheme, value, verified);
}

/// Editorial and bibliographic imprint metadata extracted conservatively from
/// edition metadata without inventing missing fields or converting calendars
/// (`CAT-04`).
class BibliographicImprint {
  const BibliographicImprint({
    this.editionLabel,
    this.editionNumber,
    this.editors = const [],
    this.translators = const [],
    this.translatorUncertain = false,
    this.publisher,
    this.place,
    this.publicationDate,
    this.publicationCalendar,
    this.uncertaintyNotes = const [],
  });

  /// Raw edition statement verbatim from [PackInfo.edition], if supplied.
  final String? editionLabel;

  /// Parsed edition number only when unambiguously stated (e.g. `2nd ed.`).
  final String? editionNumber;

  /// Explicitly attested editors, when present in metadata.
  final List<String> editors;

  /// Explicitly attested translators, preserving attributions verbatim.
  final List<String> translators;

  /// `true` when translator attribution is anonymous, traditional, or marked uncertain.
  final bool translatorUncertain;

  /// Publisher or series imprint if explicitly present.
  final String? publisher;

  /// Publication place if explicitly present.
  final String? place;

  /// Publication year/date preserved with its original calendar intact (e.g. `1310 AH`, `1892`).
  final String? publicationDate;

  /// Calendar system when explicitly attested (`AH`, `CE`, `BCE`, `HE`), or `null` if unspecified.
  final String? publicationCalendar;

  /// Explicit publication or editorial uncertainty caveats preserved verbatim.
  final List<String> uncertaintyNotes;

  Map<String, Object?> toJson() => {
    'editionLabel': editionLabel,
    'editionNumber': editionNumber,
    'editors': editors,
    'translators': translators,
    'translatorUncertain': translatorUncertain,
    'publisher': publisher,
    'place': place,
    'publicationDate': publicationDate,
    'publicationCalendar': publicationCalendar,
    'uncertaintyNotes': uncertaintyNotes,
  };
}

/// Measured technical metrics for an edition. Uninstalled or unverified counts
/// remain explicitly `null` rather than zero or guessed (`CAT-04`).
class EditionDossierMetrics {
  const EditionDossierMetrics({
    required this.installed,
    this.tokenCount,
    this.passageCount,
    this.printedPageCount,
    this.indexedPageCount,
    this.pageEvidenceKind,
    this.layers = const [],
    this.qualityFlags = const [],
  });

  final bool installed;

  /// Exact token count measured from an installed [Pack], or `null` if uninstalled.
  final int? tokenCount;

  /// Exact passage count measured from an installed [Pack], or `null` if uninstalled.
  final int? passageCount;

  /// Count of distinct verified printed-edition `page` markers, or `null` when
  /// uninstalled or when the edition has no verified print pagination.
  final int? printedPageCount;

  /// Count of indexed page/scan/canvas locator markers in an installed [Pack],
  /// or `null` if uninstalled.
  final int? indexedPageCount;

  /// Classification of pagination evidence when installed.
  final CitationLocationKind? pageEvidenceKind;

  /// Installed annotation/token layers (e.g. `lemma`, `root`, `edition`).
  final List<String> layers;

  /// Verification and quality caveats extracted from pack metadata and structure.
  final List<String> qualityFlags;

  Map<String, Object?> toJson() => {
    'installed': installed,
    'tokenCount': tokenCount,
    'passageCount': passageCount,
    'printedPageCount': printedPageCount,
    'indexedPageCount': indexedPageCount,
    'pageEvidenceKind': pageEvidenceKind?.name,
    'layers': layers,
    'qualityFlags': qualityFlags,
  };
}

/// Enriched scholarly and technical dossier for a single edition (`CAT-04`).
class EditionDossier {
  const EditionDossier({
    required this.packId,
    required this.canonicalIds,
    required this.verifiedSourceIds,
    required this.sourceUrl,
    required this.sourceRelease,
    required this.title,
    required this.originalTitle,
    required this.titleAliases,
    required this.author,
    required this.language,
    required this.licence,
    required this.attribution,
    required this.references,
    required this.imprint,
    required this.isTranslation,
    required this.isExcerpt,
    required this.metrics,
    required this.deepLink,
    this.firstPassageDeepLink,
  });

  final String packId;
  final ScholarlyIdentity canonicalIds;

  /// Independently verified external source IDs (never merely [packId]).
  final List<VerifiedSourceId> verifiedSourceIds;
  final String sourceUrl;
  final String? sourceRelease;
  final String title;

  /// Native/original-script canonical title when resolved from reviewed authority data.
  final String? originalTitle;

  /// Reviewed multilingual script/title aliases grouped by BCP-47 language tag.
  final Map<String, List<String>> titleAliases;
  final String? author;
  final String language;
  final String licence;
  final String attribution;
  final String references;
  final BibliographicImprint imprint;
  final bool isTranslation;
  final bool isExcerpt;
  final EditionDossierMetrics metrics;

  /// Stable app deep link to open this edition.
  final String deepLink;

  /// Stable passage-level deep link when installed and at least one passage exists.
  final String? firstPassageDeepLink;

  bool get hasVerifiedExternalSourceId => verifiedSourceIds.any((id) => id.verified);

  Map<String, Object?> toJson() => {
    'packId': packId,
    'workId': canonicalIds.workId,
    'authorId': canonicalIds.authorId,
    'translationId': canonicalIds.translationId,
    'editionId': canonicalIds.editionId,
    'authorAmbiguous': canonicalIds.ambiguousAuthor,
    'verifiedSourceIds': [for (final id in verifiedSourceIds) id.toJson()],
    'hasVerifiedExternalSourceId': hasVerifiedExternalSourceId,
    'sourceUrl': sourceUrl,
    'sourceRelease': sourceRelease,
    'title': title,
    'originalTitle': originalTitle,
    'titleAliases': titleAliases,
    'author': author,
    'language': language,
    'licence': licence,
    'attribution': attribution,
    'references': references,
    'imprint': imprint.toJson(),
    'isTranslation': isTranslation,
    'isExcerpt': isExcerpt,
    'metrics': metrics.toJson(),
    'deepLink': deepLink,
    'firstPassageDeepLink': firstPassageDeepLink,
  };
}

/// Reviewed historical region claim with explicit provenance (`CAT-04`).
/// Never inferred automatically from edition language or collection.
class AuthorRegionClaim {
  const AuthorRegionClaim({required this.region, required this.provenance});

  final String region;
  final String provenance;

  Map<String, Object?> toJson() => {'region': region, 'provenance': provenance};
}

/// Measured, non-double-counting aggregation across an author's visible editions
/// (`CAT-04`). Translations and excerpts are tracked separately so they never
/// inflate [distinctWorkCount] or [originalEditionCount].
class AuthorWorkAggregation {
  const AuthorWorkAggregation({
    required this.distinctWorkCount,
    required this.totalEditionCount,
    required this.originalEditionCount,
    required this.translationEditionCount,
    required this.excerptEditionCount,
    required this.installedEditionCount,
    required this.uninstalledEditionCount,
    required this.measuredTokenCount,
    required this.tokenCountPartial,
    required this.indexPartial,
    required this.languages,
    required this.licences,
  });

  final int distinctWorkCount;
  final int totalEditionCount;
  final int originalEditionCount;
  final int translationEditionCount;
  final int excerptEditionCount;
  final int installedEditionCount;
  final int uninstalledEditionCount;

  /// Sum of measured tokens across installed editions only, or `null` when zero
  /// editions are installed.
  final int? measuredTokenCount;

  /// `true` whenever at least one edition in the dossier is uninstalled or
  /// [indexPartial] is `true`, so [measuredTokenCount] is not corpus-complete.
  final bool tokenCountPartial;

  /// `true` when built from a partial/filtered catalogue snapshot.
  final bool indexPartial;
  final List<String> languages;
  final List<String> licences;

  Map<String, Object?> toJson() => {
    'distinctWorkCount': distinctWorkCount,
    'totalEditionCount': totalEditionCount,
    'originalEditionCount': originalEditionCount,
    'translationEditionCount': translationEditionCount,
    'excerptEditionCount': excerptEditionCount,
    'installedEditionCount': installedEditionCount,
    'uninstalledEditionCount': uninstalledEditionCount,
    'measuredTokenCount': measuredTokenCount,
    'tokenCountPartial': tokenCountPartial,
    'indexPartial': indexPartial,
    'languages': languages,
    'licences': licences,
  };
}

/// Enriched scholarly and technical dossier for an author (`CAT-04`).
class AuthorDossier {
  const AuthorDossier({
    required this.authorId,
    required this.displayName,
    required this.canonicalName,
    required this.authorAmbiguous,
    required this.scriptAliases,
    required this.lifeDates,
    required this.regions,
    required this.verifiedSourceIds,
    required this.aggregation,
    required this.editions,
    required this.deepLink,
  });

  final String authorId;
  final String displayName;
  final String? canonicalName;
  final bool authorAmbiguous;
  final Map<String, List<String>> scriptAliases;
  final List<AuthorDateClaim> lifeDates;
  final List<AuthorRegionClaim> regions;
  final List<VerifiedSourceId> verifiedSourceIds;
  final AuthorWorkAggregation aggregation;
  final List<EditionDossier> editions;
  final String deepLink;

  Map<String, Object?> toJson() => {
    'authorId': authorId,
    'displayName': displayName,
    'canonicalName': canonicalName,
    'authorAmbiguous': authorAmbiguous,
    'scriptAliases': scriptAliases,
    'lifeDates': [for (final d in lifeDates) d.toJson()],
    'regions': [for (final r in regions) r.toJson()],
    'verifiedSourceIds': [for (final id in verifiedSourceIds) id.toJson()],
    'aggregation': aggregation.toJson(),
    'editions': [for (final e in editions) e.toJson()],
    'deepLink': deepLink,
  };
}

final _ctsUrnRe = RegExp(r'urn:cts:[A-Za-z0-9._:-]+');
final _openItiUriRe = RegExp(r'\b\d{4}[A-Za-z]+\.[A-Za-z0-9_]+\.[A-Za-z0-9_-]+\b');
final _iaUrlRe = RegExp(r'https?://(?:www\.)?archive\.org/details/([A-Za-z0-9._-]+)');
final _githubUrlRe = RegExp(
  r'https?://(?:www\.)?github\.com/([A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)(?:/[^\s)]*)?',
);
final _hfDatasetRe = RegExp(
  r'https?://huggingface\.co/datasets/([A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)(?:/[^\s)]*)?',
);
final _wikisourceRe = RegExp(r'https?://([a-z-]+)\.wikisource\.org/wiki/([^\s)]+)');
final _sctaRe = RegExp(r'https?://scta\.info/resource/([A-Za-z0-9._/-]+)');
final _iiifRe = RegExp(r'https?://[^\s)]*(?:iiif|manifest\.json)[^\s)]*', caseSensitive: false);
final _editionNumberRe = RegExp(
  r'\b(\d+(?:st|nd|rd|th)\s+ed\.?|ed\.\s*\d+|Aufl\.\s*\d+|\d+\.\s*Aufl\.?)',
  caseSensitive: false,
);
final _editorRe = RegExp(
  r'\b(?:ed\.|eds\.|edited by|hrsg\.|herausgegeben von|éd\.)\s+([A-ZÄÖÜÉÈÀ][^,;()\[\]\n]{2,60})',
  caseSensitive: false,
);
final _placePublisherRe = RegExp(
  r'\b([A-ZÄÖÜ][A-Za-zÄÖÜäöüß\s.-]{2,30}):\s*([A-ZÄÖÜ][^,;\n()]{2,50})(?:,\s*([^,;\n()]{3,24}))?',
);
final _datedCalendarRe = RegExp(
  r'\b((?:c\.\s*|ca\.\s*)?\d{3,4}(?:\s*[–-]\s*\d{2,4})?\s*(?:AH|H\.|CE|BCE|BC|AD|HE))\b',
  caseSensitive: false,
);
final _bareYearRe = RegExp(r'\b((?:c\.\s*|ca\.\s*)?(?:1[4-9]\d{2}|20[0-2]\d)\??)\b');
final _excerptCueRe = RegExp(
  r'\b(excerpt|excerpts|selection|selections|extract|extracts|fragment|fragments|auszug|auszüge|extrait|extraits|sample)\b',
  caseSensitive: false,
);

/// Extracts independently verifiable external source IDs from [info] without
/// ever treating [PackInfo.id] as an external source ID (`CAT-04`).
List<VerifiedSourceId> extractVerifiedSourceIds(
  PackInfo info, {
  Iterable<VerifiedSourceId> extra = const [],
}) {
  final out = <VerifiedSourceId>[];
  void add(VerifiedSourceId id) {
    if (!out.contains(id)) out.add(id);
  }

  for (final id in extra) {
    add(id);
  }

  final haystacks = <({String text, String provenance})>[
    (text: info.source, provenance: 'pack.source'),
    for (final note in info.notes) (text: note, provenance: 'pack.notes'),
  ];

  for (final entry in haystacks) {
    final text = entry.text.trim();
    if (text.isEmpty) continue;
    for (final m in _ctsUrnRe.allMatches(text)) {
      add(VerifiedSourceId(scheme: 'cts', value: m.group(0)!, provenance: entry.provenance));
    }
    for (final m in _openItiUriRe.allMatches(text)) {
      add(VerifiedSourceId(scheme: 'openiti', value: m.group(0)!, provenance: entry.provenance));
    }
    for (final m in _iaUrlRe.allMatches(text)) {
      add(
        VerifiedSourceId(
          scheme: 'ia',
          value: m.group(1)!,
          url: m.group(0),
          provenance: entry.provenance,
        ),
      );
    }
    for (final m in _hfDatasetRe.allMatches(text)) {
      add(
        VerifiedSourceId(
          scheme: 'hf_dataset',
          value: m.group(1)!,
          url: m.group(0),
          provenance: entry.provenance,
        ),
      );
    }
    for (final m in _githubUrlRe.allMatches(text)) {
      add(
        VerifiedSourceId(
          scheme: 'github',
          value: m.group(1)!,
          url: m.group(0),
          provenance: entry.provenance,
        ),
      );
    }
    for (final m in _wikisourceRe.allMatches(text)) {
      add(
        VerifiedSourceId(
          scheme: 'wikisource',
          value: '${m.group(1)}:${Uri.decodeComponent(m.group(2)!)}',
          url: m.group(0),
          provenance: entry.provenance,
        ),
      );
    }
    for (final m in _sctaRe.allMatches(text)) {
      add(
        VerifiedSourceId(
          scheme: 'scta',
          value: m.group(1)!,
          url: m.group(0),
          provenance: entry.provenance,
        ),
      );
    }
    for (final m in _iiifRe.allMatches(text)) {
      add(
        VerifiedSourceId(
          scheme: 'iiif',
          value: m.group(0)!,
          url: m.group(0),
          provenance: entry.provenance,
        ),
      );
    }
  }

  return List.unmodifiable(out);
}

/// Parses conservative bibliographic imprint metadata from [info], leaving
/// unknown fields `null`, preserving calendar markers intact, and flagging
/// editorial or attribution uncertainty (`CAT-04`).
BibliographicImprint parseBibliographicImprint(PackInfo info) {
  final editionLabel = info.edition?.trim().isEmpty ?? true ? null : info.edition!.trim();
  final rawTranslator = info.translator?.trim() ?? '';
  final translators = rawTranslator.isEmpty
      ? const <String>[]
      : [
          for (final part in rawTranslator.split(','))
            if (part.trim().isNotEmpty) part.trim(),
        ];
  final uncertaintyNotes = <String>[];
  var translatorUncertain = false;
  if (translators.any(
    (t) =>
        t == unknownTranslator ||
        t.contains(attributedTranslator) ||
        t.contains('?') ||
        t.toLowerCase().contains('pseudo') ||
        t.toLowerCase().contains('uncertain'),
  )) {
    translatorUncertain = true;
    uncertaintyNotes.add('Translator attribution is anonymous, traditional, or uncertain.');
  }

  final combined = [?editionLabel, info.attribution, ...info.notes].join(' ; ');

  final editionNumber = _editionNumberRe.firstMatch(combined)?.group(1)?.trim();
  final editors = <String>[];
  for (final m in _editorRe.allMatches(combined)) {
    final name = m.group(1)!.trim().replaceFirst(RegExp(r'[.\s]+$'), '');
    if (name.isNotEmpty && !editors.contains(name)) editors.add(name);
  }

  String? place;
  String? publisher;
  String? imprintDate;
  if (editionLabel != null) {
    final pp = _placePublisherRe.firstMatch(editionLabel);
    if (pp != null) {
      place = pp.group(1)!.trim();
      publisher = pp.group(2)!.trim();
      imprintDate = pp.group(3)?.trim();
    }
  }

  String? publicationDate;
  String? publicationCalendar;
  final calMatch = _datedCalendarRe.firstMatch(imprintDate ?? combined);
  if (calMatch != null) {
    publicationDate = calMatch.group(1)!.trim();
    final upper = publicationDate.toUpperCase();
    if (upper.contains('AH') || upper.contains('H.')) {
      publicationCalendar = 'AH';
    } else if (upper.contains('BCE') || upper.contains('BC')) {
      publicationCalendar = 'BCE';
    } else if (upper.contains('HE')) {
      publicationCalendar = 'HE';
    } else if (upper.contains('CE') || upper.contains('AD')) {
      publicationCalendar = 'CE';
    }
  } else {
    final bare = _bareYearRe.firstMatch(imprintDate ?? editionLabel ?? '');
    if (bare != null) {
      publicationDate = bare.group(1)!.trim();
    }
  }

  if (publicationDate != null &&
      (publicationDate.contains('?') ||
          publicationDate.toLowerCase().startsWith('c.') ||
          publicationDate.toLowerCase().startsWith('ca.'))) {
    uncertaintyNotes.add('Publication date is approximate or uncertain ($publicationDate).');
  }
  if (editionLabel != null &&
      (editionLabel.contains('?') || editionLabel.toLowerCase().contains('n.d.'))) {
    uncertaintyNotes.add('Edition metadata records publication uncertainty.');
  }
  for (final note in info.notes) {
    final lower = note.toLowerCase();
    if (lower.contains('uncertain') ||
        lower.contains('attributed') ||
        lower.contains('provisional') ||
        lower.contains('approximate')) {
      if (!uncertaintyNotes.contains(note.trim())) uncertaintyNotes.add(note.trim());
    }
  }

  return BibliographicImprint(
    editionLabel: editionLabel,
    editionNumber: editionNumber,
    editors: List.unmodifiable(editors),
    translators: List.unmodifiable(translators),
    translatorUncertain: translatorUncertain,
    publisher: publisher,
    place: place,
    publicationDate: publicationDate,
    publicationCalendar: publicationCalendar,
    uncertaintyNotes: List.unmodifiable(uncertaintyNotes),
  );
}

bool _isExcerptInfo(PackInfo info) {
  final haystack = [info.title, info.edition ?? '', ...info.notes].join(' ');
  return _excerptCueRe.hasMatch(haystack);
}

bool _isTranslationInfo(PackInfo info, ScholarlyWorkRecord? workRecord) {
  if ((info.translator?.trim() ?? '').isNotEmpty) return true;
  if (workRecord != null && workRecord.originalLanguage.isNotEmpty) {
    final editionLang = info.language.split('-').first.toLowerCase();
    final origLang = workRecord.originalLanguage.split('-').first.toLowerCase();
    if (editionLang.isNotEmpty && origLang.isNotEmpty && editionLang != origLang) {
      return true;
    }
  }
  return false;
}

EditionDossierMetrics _measureEditionMetrics(PackInfo info, Pack? pack) {
  final flags = <String>[];
  for (final note in info.notes) {
    final trimmed = note.trim();
    if (trimmed.isNotEmpty) flags.add(trimmed);
  }
  if (pack == null) {
    return EditionDossierMetrics(installed: false, qualityFlags: List.unmodifiable(flags));
  }

  final printPages = <String>{};
  final indexedPages = <String>{};
  for (final a in pack.annotations) {
    if (a.type == 'page') {
      final page = pageAnnotationLocator(a.data);
      if (page == null) continue;
      final canvas = a.data['canvas']?.trim() ?? '';
      indexedPages.add(canvas.isEmpty ? page.label : canvas);
      if (page.printedLabel case final printed?) printPages.add(printed);
    } else if (a.type == 'scan' || a.type == 'canvas' || a.type == 'facsimile') {
      final n = a.data['n']?.trim() ?? a.data['id']?.trim() ?? '';
      if (n.isNotEmpty) indexedPages.add(n);
    }
  }

  CitationLocationKind? evidenceKind;
  if (pack.passageCount > 0) {
    evidenceKind = EditionCitation.passages(pack, 0, pack.passageCount - 1).pageEvidence.kind;
  }
  if (printPages.isEmpty && indexedPages.isNotEmpty) {
    flags.add('Indexed scan/canvas locators only — no verified printed-edition pagination.');
  } else if (printPages.isEmpty && indexedPages.isEmpty) {
    flags.add('No verified printed-edition pagination indexed.');
  }

  final layers = pack.searchLayers.where((l) => l != 'text' && l != 'after').toList()..sort();

  return EditionDossierMetrics(
    installed: true,
    tokenCount: pack.tokenCount,
    passageCount: pack.passageCount,
    printedPageCount: printPages.isEmpty ? null : printPages.length,
    indexedPageCount: indexedPages.length,
    pageEvidenceKind: evidenceKind,
    layers: List.unmodifiable(layers),
    qualityFlags: List.unmodifiable(flags),
  );
}

/// Builds an [EditionDossier] for [info], measuring token/passage/page counts
/// strictly when [pack] is installed and never fabricating external IDs or
/// printed pagination (`CAT-04`).
///
/// Applies catalogue licence eligibility by default. Local inspection of an
/// explicitly selected installed pack can opt in with [includeLocalPack].
/// Store eligibility takes precedence.
EditionDossier? buildEditionDossier(
  PackInfo info, {
  Pack? pack,
  Iterable<VerifiedSourceId> extraSourceIds = const [],
  bool forStore = false,
  bool includeLocalPack = false,
}) {
  final localInspection = includeLocalPack && pack != null && !forStore;
  if (!localInspection && !info.licence.availableInCorpus(forStore: forStore)) return null;
  final canonicalIds = ScholarlyIdentity.fromPackInfo(info);
  final workRecord =
      canonicalIds.workRecord ?? lookupScholarlyWork(info.title, author: info.author);
  final originalLang = workRecord?.originalLanguage ?? '';
  final originalTitle = (workRecord != null && originalLang.isNotEmpty)
      ? workRecord.titleVariants[originalLang]?.firstOrNull
      : null;
  final titleAliases = workRecord == null
      ? const <String, List<String>>{}
      : {
          for (final e in workRecord.titleVariants.entries)
            e.key: List<String>.unmodifiable(e.value),
        };

  final deepLink = '/read/${Uri.encodeComponent(info.id)}';
  final firstPassageDeepLink = (pack != null && pack.passageCount > 0)
      ? '/read/${Uri.encodeComponent(info.id)}/${Uri.encodeComponent(pack.refs[0])}'
      : null;

  return EditionDossier(
    packId: info.id,
    canonicalIds: canonicalIds,
    verifiedSourceIds: extractVerifiedSourceIds(info, extra: extraSourceIds),
    sourceUrl: info.source,
    sourceRelease: info.revision?.trim().isEmpty ?? true ? null : info.revision!.trim(),
    title: info.title,
    originalTitle: originalTitle,
    titleAliases: Map.unmodifiable(titleAliases),
    author: info.author,
    language: info.language,
    licence: info.licence.id,
    attribution: info.attribution,
    references: info.references,
    imprint: parseBibliographicImprint(info),
    isTranslation: _isTranslationInfo(info, workRecord),
    isExcerpt: _isExcerptInfo(info),
    metrics: _measureEditionMetrics(info, pack),
    deepLink: deepLink,
    firstPassageDeepLink: firstPassageDeepLink,
  );
}

/// Builds an [AuthorDossier] for [authorName] over [editions], honoring
/// [forStore] rights filtering, separating translations/excerpts from distinct
/// works, and marking token totals as partial whenever any edition is
/// uninstalled or [indexPartial] is `true` (`CAT-04`).
AuthorDossier buildAuthorDossier({
  required String authorName,
  required Iterable<PackInfo> editions,
  Map<String, Pack> installedPacks = const {},
  Iterable<AuthorRegionClaim> regions = const [],
  Iterable<VerifiedSourceId> extraSourceIds = const [],
  bool indexPartial = false,
  bool forStore = false,
  CatalogueAuthorChronology? chronology,
}) {
  final trimmed = authorName.trim();
  final ambiguous = isAmbiguousShortAuthorName(trimmed);
  final authorRecord = ambiguous ? null : lookupScholarlyAuthor(trimmed);
  final chrono = chronology ?? CatalogueAuthorChronology(forStore: forStore);
  final chronoId = authorRecord?.id ?? chrono.authorIdForName(trimmed);
  final lifeDates = ambiguous ? const <AuthorDateClaim>[] : chrono.claimsFor(chronoId);

  final seenPackIds = <String>{};
  final editionDossiers = <EditionDossier>[];
  for (final info in editions) {
    if (!seenPackIds.add(info.id)) continue;
    final dossier = buildEditionDossier(info, pack: installedPacks[info.id], forStore: forStore);
    if (dossier != null) editionDossiers.add(dossier);
  }

  final distinctWorks = <String>{};
  var originalCount = 0;
  var translationCount = 0;
  var excerptCount = 0;
  var installedCount = 0;
  var uninstalledCount = 0;
  var tokenSum = 0;
  final languages = <String>{};
  final licences = <String>{};
  final sourceIds = <VerifiedSourceId>[...extraSourceIds];

  if (authorRecord != null) {
    for (final e in authorRecord.externalIds.entries) {
      final id = VerifiedSourceId(
        scheme: e.key.name,
        value: e.value,
        provenance: 'scholarly_identity:${authorRecord.id}',
      );
      if (!sourceIds.contains(id)) sourceIds.add(id);
    }
    final urlRe = RegExp(r'https?://[^\s)]+');
    for (final claim in lifeDates) {
      final url = urlRe.firstMatch(claim.source)?.group(0);
      if (url != null) {
        final id = VerifiedSourceId(
          scheme: 'authority_url',
          value: url,
          url: url,
          provenance: claim.source,
        );
        if (!sourceIds.contains(id)) sourceIds.add(id);
      }
    }
  }

  for (final ed in editionDossiers) {
    distinctWorks.add(ed.canonicalIds.workId);
    if (ed.isExcerpt) {
      excerptCount++;
    } else if (ed.isTranslation) {
      translationCount++;
    } else {
      originalCount++;
    }
    if (ed.metrics.installed) {
      installedCount++;
      tokenSum += ed.metrics.tokenCount ?? 0;
    } else {
      uninstalledCount++;
    }
    languages.add(ed.language);
    licences.add(ed.licence);
    for (final sid in ed.verifiedSourceIds) {
      if (!sourceIds.contains(sid)) sourceIds.add(sid);
    }
  }

  final sortedLanguages = languages.toList()..sort();
  final sortedLicences = licences.toList()..sort();
  final authorId =
      authorRecord?.id ??
      (editionDossiers.isNotEmpty
          ? editionDossiers.first.canonicalIds.authorId
          : 'author:unverified:${trimmed.toLowerCase().replaceAll(RegExp(r'\s+'), '-')}');

  final resolvedRegions = regions.isNotEmpty
      ? regions.toList()
      : [
          if (authorRecord != null)
            for (final claim in catalogueAuthorRegionClaims)
              if (claim.targetId == authorRecord.id &&
                  claim.path != null &&
                  claim.licence.availableInCorpus(forStore: forStore))
                AuthorRegionClaim(region: claim.path!, provenance: claim.source),
        ];

  return AuthorDossier(
    authorId: authorId,
    displayName: trimmed,
    canonicalName: authorRecord?.preferredName,
    authorAmbiguous: ambiguous,
    scriptAliases: authorRecord == null
        ? const {}
        : {
            for (final e in authorRecord.scriptVariants.entries)
              e.key: List<String>.unmodifiable(e.value),
          },
    lifeDates: List.unmodifiable(lifeDates),
    regions: List.unmodifiable(resolvedRegions),
    verifiedSourceIds: List.unmodifiable(sourceIds),
    aggregation: AuthorWorkAggregation(
      distinctWorkCount: distinctWorks.length,
      totalEditionCount: editionDossiers.length,
      originalEditionCount: originalCount,
      translationEditionCount: translationCount,
      excerptEditionCount: excerptCount,
      installedEditionCount: installedCount,
      uninstalledEditionCount: uninstalledCount,
      measuredTokenCount: installedCount == 0 ? null : tokenSum,
      tokenCountPartial: indexPartial || uninstalledCount > 0,
      indexPartial: indexPartial,
      languages: List.unmodifiable(sortedLanguages),
      licences: List.unmodifiable(sortedLicences),
    ),
    editions: List.unmodifiable(editionDossiers),
    deepLink: Uri(path: '/search', queryParameters: {'q': trimmed}).toString(),
  );
}
