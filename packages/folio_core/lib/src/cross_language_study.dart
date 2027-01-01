import 'fold.dart';
import 'pack.dart';

/// How a cross-language token equivalence was established (`PLAN.md` cross-language study).
enum AlignmentEvidenceMethod {
  /// Explicit word-to-word link layer stored in an aligned CrispFolio pack.
  wordLinkLayer,

  /// Published concordance key scoped to a specific verse (e.g. Hatch–Redpath `5a`).
  concordanceKey,

  /// Independently reviewed verse-level lexical equivalence.
  reviewedEquivalence,

  /// Intra-language inflectional analysis (surface form → lemma + POS).
  morphologicalAnalysis,

  /// Same-verse co-occurrence only (never promoted to an automatic transitive gloss).
  verseCooccurrence,
}

/// Kind of verification issue detected while auditing a cross-language study path.
enum StudyPathIssueKind {
  verseNotFoundInPack,
  surfaceNotInVerse,
  verseMismatch,
  homographPosMismatch,
  transitiveGlossProhibited,
  missingEditionProvenance,
  missingAlignmentMethod,
}

/// One verification diagnostic on a [CrossLanguageStudyPath].
class StudyPathIssue {
  const StudyPathIssue({required this.kind, required this.message, this.editionId, this.verseRef});

  final StudyPathIssueKind kind;
  final String message;
  final String? editionId;
  final String? verseRef;

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'message': message,
    if (editionId != null) 'editionId': editionId,
    if (verseRef != null) 'verseRef': verseRef,
  };
}

/// One token witness in a specific chosen edition and verse, preserving its
/// surface form, normalized lemma, optional printed headword, POS, and passage
/// evidence separately.
class StudyTokenWitness {
  const StudyTokenWitness({
    required this.editionId,
    required this.language,
    required this.verseRef,
    required this.tokenIndex,
    required this.surfaceForm,
    required this.lemma,
    required this.passageExcerpt,
    this.printedHeadword,
    this.pos,
    this.strongNumber,
    this.morphTag,
  });

  final String editionId;
  final String language;
  final String verseRef;
  final int tokenIndex;
  final String surfaceForm;
  final String lemma;

  /// Optional printed dictionary/concordance headword (e.g. `ποιεῖν` beside
  /// normalized lemma `ποιέω`, or `crĕo` beside `creo`).
  final String? printedHeadword;

  /// Part of speech (e.g. `VERB`, `PROPN`) used to guard against homograph merges.
  final String? pos;
  final String? strongNumber;
  final String? morphTag;

  /// Exact passage text from the chosen edition serving as verse evidence.
  final String passageExcerpt;

  /// Extracts a grounded [StudyTokenWitness] directly from an open [pack] at
  /// [verseRef] for [surfaceForm], verifying token presence in the passage.
  factory StudyTokenWitness.fromPack({
    required Pack pack,
    required String verseRef,
    required String surfaceForm,
    required String lemma,
    String? printedHeadword,
    String? pos,
    String? strongNumber,
    String? morphTag,
  }) {
    final passages = pack.resolve(verseRef);
    if (passages.isEmpty) {
      throw FormatException('Verse "$verseRef" not found in edition "${pack.info.id}".');
    }
    final p = passages.first;
    final start = pack.start(p);
    final end = pack.end(p);
    final lang = pack.info.language;
    final wantFolded = fold(surfaceForm, lang);
    final textLayer = pack.layer('text');
    final lemmaLayer = pack.layer('lemma');
    final posLayer = pack.layer('pos');
    final strongLayer = pack.layer('strong');
    final morphLayer = pack.layer('morph');

    int? matchedToken;
    String? matchedSurface;
    for (var t = start; t < end; t++) {
      final tok = textLayer?.value(t) ?? '';
      if (tok == surfaceForm || fold(tok, lang) == wantFolded) {
        matchedToken = t;
        matchedSurface = tok;
        break;
      }
    }
    if (matchedToken == null || matchedSurface == null) {
      throw FormatException('Surface form "$surfaceForm" not found in ${pack.info.id} $verseRef.');
    }

    final resolvedLemma = lemma.trim().isNotEmpty
        ? lemma.trim()
        : (lemmaLayer?.value(matchedToken).trim() ?? '');
    final resolvedPos = pos ?? _nonEmpty(posLayer?.value(matchedToken));
    final resolvedStrong = strongNumber ?? _nonEmpty(strongLayer?.value(matchedToken));
    final resolvedMorph = morphTag ?? _nonEmpty(morphLayer?.value(matchedToken));

    return StudyTokenWitness(
      editionId: pack.info.id,
      language: lang,
      verseRef: pack.refs[p],
      tokenIndex: matchedToken,
      surfaceForm: matchedSurface,
      lemma: resolvedLemma,
      printedHeadword: printedHeadword,
      pos: resolvedPos,
      strongNumber: resolvedStrong,
      morphTag: resolvedMorph,
      passageExcerpt: pack.passageText(p).trim(),
    );
  }

  Map<String, Object?> toJson() => {
    'editionId': editionId,
    'language': language,
    'verseRef': verseRef,
    'tokenIndex': tokenIndex,
    'surfaceForm': surfaceForm,
    'lemma': lemma,
    if (printedHeadword != null) 'printedHeadword': printedHeadword,
    if (pos != null) 'pos': pos,
    if (strongNumber != null) 'strongNumber': strongNumber,
    if (morphTag != null) 'morphTag': morphTag,
    'passageExcerpt': passageExcerpt,
  };
}

/// Stable, edition-scoped identifier for a lexical entry or sense:
/// `lex:<editionId>/<entryId>` or `lex:<editionId>/<entryId>#<senseId>`.
///
/// Keeping [editionId] as the leading namespace guarantees that entries and
/// senses from distinct historical dictionaries (e.g. `georges-1843`,
/// `lewis-short`, `elementary-lewis`, `hatch-redpath`) never collide.
class LexicalSenseId {
  const LexicalSenseId({required this.editionId, required this.entryId, this.senseId});

  final String editionId;
  final String entryId;
  final String? senseId;

  static final RegExp _editionRe = RegExp(r'^[a-z0-9][a-z0-9._-]*$');
  static final RegExp _segmentRe = RegExp(r'^[^\s/#]+$');

  /// Validates that [editionId], [entryId], and optional [senseId] conform to
  /// the canonical identifier grammar.
  bool get isValid {
    if (!_editionRe.hasMatch(editionId)) return false;
    if (!_segmentRe.hasMatch(entryId)) return false;
    final s = senseId;
    if (s != null && !_segmentRe.hasMatch(s)) return false;
    return true;
  }

  /// Entry-level identifier without any sense fragment.
  LexicalSenseId get entryOnly => LexicalSenseId(editionId: editionId, entryId: entryId);

  bool sameEditionAs(LexicalSenseId other) => editionId == other.editionId;

  /// Canonical URI string (`lex:<editionId>/<entryId>[#<senseId>]`).
  String toUriString() =>
      senseId == null ? 'lex:$editionId/$entryId' : 'lex:$editionId/$entryId#$senseId';

  /// Parses a canonical [LexicalSenseId] URI string, throwing [FormatException]
  /// when malformed.
  factory LexicalSenseId.parse(String raw) {
    final parsed = tryParse(raw);
    if (parsed == null) {
      throw FormatException('Invalid LexicalSenseId: "$raw".');
    }
    return parsed;
  }

  /// Attempts to parse a canonical [LexicalSenseId] URI string, returning
  /// `null` if invalid.
  static LexicalSenseId? tryParse(String raw) {
    final s = raw.trim();
    if (!s.startsWith('lex:')) return null;
    final body = s.substring(4);
    final slash = body.indexOf('/');
    if (slash <= 0 || slash == body.length - 1) return null;
    final editionId = body.substring(0, slash);
    final rest = body.substring(slash + 1);
    final hash = rest.indexOf('#');
    final String entryId;
    final String? senseId;
    if (hash >= 0) {
      if (hash == 0 || hash == rest.length - 1) return null;
      entryId = rest.substring(0, hash);
      senseId = rest.substring(hash + 1);
    } else {
      entryId = rest;
      senseId = null;
    }
    final id = LexicalSenseId(editionId: editionId, entryId: entryId, senseId: senseId);
    return id.isValid ? id : null;
  }

  @override
  String toString() => toUriString();

  @override
  bool operator ==(Object other) =>
      other is LexicalSenseId &&
      other.editionId == editionId &&
      other.entryId == entryId &&
      other.senseId == senseId;

  @override
  int get hashCode => Object.hash(editionId, entryId, senseId);
}

/// Structured morphological metadata attached to a dictionary entry or sense.
class LexicalMorphology {
  const LexicalMorphology({
    required this.pos,
    this.inflectionClass,
    this.principalParts = const [],
    this.gender,
    this.number,
    this.tense,
    this.voice,
    this.mood,
    this.caseFeature,
    this.stem,
    this.features = const {},
  });

  final String pos;
  final String? inflectionClass;
  final List<String> principalParts;
  final String? gender;
  final String? number;
  final String? tense;
  final String? voice;
  final String? mood;
  final String? caseFeature;
  final String? stem;
  final Map<String, String> features;

  /// Whether this morphological profile conflicts with [other] on POS, gender,
  /// or Semitic/verbal stem (guarding against homograph conflation).
  bool conflictsWith(LexicalMorphology other) {
    if (pos.trim().isNotEmpty &&
        other.pos.trim().isNotEmpty &&
        pos.trim().toUpperCase() != other.pos.trim().toUpperCase()) {
      return true;
    }
    if (gender != null &&
        other.gender != null &&
        gender!.trim().isNotEmpty &&
        other.gender!.trim().isNotEmpty &&
        gender!.trim().toLowerCase() != other.gender!.trim().toLowerCase()) {
      return true;
    }
    if (stem != null &&
        other.stem != null &&
        stem!.trim().isNotEmpty &&
        other.stem!.trim().isNotEmpty &&
        stem!.trim().toLowerCase() != other.stem!.trim().toLowerCase()) {
      return true;
    }
    return false;
  }

  Map<String, Object?> toJson() => {
    'pos': pos,
    if (inflectionClass != null) 'inflectionClass': inflectionClass,
    if (principalParts.isNotEmpty) 'principalParts': principalParts,
    if (gender != null) 'gender': gender,
    if (number != null) 'number': number,
    if (tense != null) 'tense': tense,
    if (voice != null) 'voice': voice,
    if (mood != null) 'mood': mood,
    if (caseFeature != null) 'case': caseFeature,
    if (stem != null) 'stem': stem,
    if (features.isNotEmpty) 'features': features,
  };

  factory LexicalMorphology.fromJson(Map<String, Object?> json) => LexicalMorphology(
    pos: (json['pos'] as String? ?? '').trim(),
    inflectionClass: _nonEmpty(json['inflectionClass'] as String?),
    principalParts: [
      for (final p in (json['principalParts'] as List? ?? const <Object?>[]))
        if (p is String && p.trim().isNotEmpty) p.trim(),
    ],
    gender: _nonEmpty(json['gender'] as String?),
    number: _nonEmpty(json['number'] as String?),
    tense: _nonEmpty(json['tense'] as String?),
    voice: _nonEmpty(json['voice'] as String?),
    mood: _nonEmpty(json['mood'] as String?),
    caseFeature: _nonEmpty(json['case'] as String?),
    stem: _nonEmpty(json['stem'] as String?),
    features: {
      for (final e in (json['features'] as Map? ?? const <Object?, Object?>{}).entries)
        if (e.key is String && e.value is String) e.key as String: e.value as String,
    },
  );
}

/// Edition-scoped source-page link and citation anchor pointing to the exact
/// scan canvas, column, folio, line range, and raw OCR line without blending
/// unverified OCR into reviewed glosses.
class LexicalSourceAnchor {
  const LexicalSourceAnchor({
    required this.editionId,
    required this.pageUrl,
    required this.citationAnchor,
    this.volume,
    this.page,
    this.column,
    this.lineRange,
    this.iiifRegion,
    this.sourceSha256,
    this.ocrRaw,
  });

  final String editionId;
  final String pageUrl;
  final String citationAnchor;
  final String? volume;
  final String? page;
  final String? column;
  final String? lineRange;
  final String? iiifRegion;
  final String? sourceSha256;
  final String? ocrRaw;

  Map<String, Object?> toJson() => {
    'editionId': editionId,
    'pageUrl': pageUrl,
    'citationAnchor': citationAnchor,
    if (volume != null) 'volume': volume,
    if (page != null) 'page': page,
    if (column != null) 'column': column,
    if (lineRange != null) 'lineRange': lineRange,
    if (iiifRegion != null) 'iiifRegion': iiifRegion,
    if (sourceSha256 != null) 'sourceSha256': sourceSha256,
    if (ocrRaw != null) 'ocrRaw': ocrRaw,
  };

  factory LexicalSourceAnchor.fromJson(Map<String, Object?> json) => LexicalSourceAnchor(
    editionId: (json['editionId'] as String? ?? '').trim(),
    pageUrl: (json['pageUrl'] as String? ?? '').trim(),
    citationAnchor: (json['citationAnchor'] as String? ?? '').trim(),
    volume: _nonEmpty(json['volume'] as String?),
    page: _nonEmpty(json['page'] as String?),
    column: _nonEmpty(json['column'] as String?),
    lineRange: _nonEmpty(json['lineRange'] as String?),
    iiifRegion: _nonEmpty(json['iiifRegion'] as String?),
    sourceSha256: _nonEmpty(json['sourceSha256'] as String?),
    ocrRaw: _nonEmpty(json['ocrRaw'] as String?),
  );
}

/// Stable reference to a dictionary or concordance entry attached directly to
/// one [StudyTokenWitness], keeping printed headword, normalized lemma, POS,
/// morphology, source-page link, citation anchor, and raw OCR separate.
class LexicalEntryRef {
  const LexicalEntryRef({
    required this.dictionaryId,
    required this.entryId,
    required this.language,
    required this.printedHeadword,
    required this.normalizedLemma,
    required this.gloss,
    this.senseId,
    this.pos,
    this.morphology,
    this.sourcePageLink,
    this.citationAnchor,
    this.sourceAnchor,
    this.ocrRaw,
    this.reviewed = true,
  });

  final String dictionaryId;
  final String entryId;
  final String? senseId;
  final String language;
  final String printedHeadword;
  final String normalizedLemma;
  final String? pos;
  final LexicalMorphology? morphology;
  final String gloss;
  final String? sourcePageLink;
  final String? citationAnchor;
  final LexicalSourceAnchor? sourceAnchor;

  /// Unedited OCR line kept separate from curated/reviewed excerpts.
  final String? ocrRaw;

  /// Distinguishes independently reviewed equivalences from provisional items.
  final bool reviewed;

  /// Canonical edition-scoped entry/sense identifier (`lex:<dict>/<entry>[#<sense>]`).
  LexicalSenseId get stableId =>
      LexicalSenseId(editionId: dictionaryId, entryId: entryId, senseId: senseId);

  /// Effective part of speech from [pos] or structured [morphology].
  String? get effectivePos => _nonEmpty(pos) ?? _nonEmpty(morphology?.pos);

  /// Effective source-page URL from [sourcePageLink] or structured [sourceAnchor].
  String? get effectiveSourcePageLink =>
      _nonEmpty(sourcePageLink) ?? _nonEmpty(sourceAnchor?.pageUrl);

  /// Effective citation anchor from [citationAnchor] or structured [sourceAnchor].
  String? get effectiveCitationAnchor =>
      _nonEmpty(citationAnchor) ?? _nonEmpty(sourceAnchor?.citationAnchor);

  /// Effective raw OCR line from [ocrRaw] or structured [sourceAnchor].
  String? get effectiveOcrRaw => _nonEmpty(ocrRaw) ?? _nonEmpty(sourceAnchor?.ocrRaw);

  Map<String, Object?> toJson() => {
    'stableId': stableId.toUriString(),
    'dictionaryId': dictionaryId,
    'entryId': entryId,
    if (senseId != null) 'senseId': senseId,
    'language': language,
    'printedHeadword': printedHeadword,
    'normalizedLemma': normalizedLemma,
    if (effectivePos != null) 'pos': effectivePos,
    if (morphology != null) 'morphology': morphology!.toJson(),
    'gloss': gloss,
    if (effectiveSourcePageLink != null) 'sourcePageLink': effectiveSourcePageLink,
    if (effectiveCitationAnchor != null) 'citationAnchor': effectiveCitationAnchor,
    if (sourceAnchor != null) 'sourceAnchor': sourceAnchor!.toJson(),
    if (effectiveOcrRaw != null) 'ocrRaw': effectiveOcrRaw,
    'reviewed': reviewed,
  };
}

/// One direct, verse-scoped alignment link between two [StudyTokenWitness]es.
///
/// Links must be checked against their exact [verseRef] and never used to
/// fabricate automatic transitive glosses across languages.
class VerseAlignmentLink {
  const VerseAlignmentLink({
    required this.fromEditionId,
    required this.toEditionId,
    required this.verseRef,
    required this.method,
    required this.sourceAuthority,
    this.concordanceKey,
    this.stem,
    this.transitive = false,
  });

  final String fromEditionId;
  final String toEditionId;
  final String verseRef;
  final AlignmentEvidenceMethod method;
  final String sourceAuthority;
  final String? concordanceKey;
  final String? stem;

  /// `true` only if an unverified transitive hop was proposed; strict
  /// verification rejects automatic transitive gloss promotion.
  final bool transitive;

  Map<String, Object?> toJson() => {
    'fromEditionId': fromEditionId,
    'toEditionId': toEditionId,
    'verseRef': verseRef,
    'method': method.name,
    'sourceAuthority': sourceAuthority,
    if (concordanceKey != null) 'concordanceKey': concordanceKey,
    if (stem != null) 'stem': stem,
    'transitive': transitive,
  };
}

/// Verified cross-language study path anchored to a single verse (e.g.
/// Genesis 1:1: `creavit` → `creo`, `ברא`, `ἐποίησεν`).
class CrossLanguageStudyPath {
  const CrossLanguageStudyPath({
    required this.verseRef,
    required this.anchorEditionId,
    required this.witnesses,
    required this.links,
    required this.directEntriesByEdition,
    this.excludedHomographs = const [],
    this.issues = const [],
  });

  final String verseRef;
  final String anchorEditionId;
  final List<StudyTokenWitness> witnesses;
  final List<VerseAlignmentLink> links;

  /// Direct lexical entries keyed by the witness's `editionId`. Entries are
  /// strictly direct to that witness's own language and lemma — never copied
  /// transitively across languages.
  final Map<String, List<LexicalEntryRef>> directEntriesByEdition;

  /// Homograph entries intentionally excluded (e.g. proper noun `Crĕo od. Crĕon`
  /// when studying the verb `creavit` → `crĕo`).
  final List<LexicalEntryRef> excludedHomographs;

  final List<StudyPathIssue> issues;

  bool get isValid => issues.isEmpty;

  StudyTokenWitness? witnessFor(String editionId) =>
      witnesses.where((w) => w.editionId == editionId).firstOrNull;

  /// Returns only direct dictionary entries for [editionId]; never projects
  /// transitive glosses from linked languages.
  List<LexicalEntryRef> directEntriesFor(String editionId) =>
      directEntriesByEdition[editionId] ?? const [];

  Map<String, Object?> toJson() => {
    'verseRef': verseRef,
    'anchorEditionId': anchorEditionId,
    'valid': isValid,
    'witnesses': [for (final w in witnesses) w.toJson()],
    'links': [for (final l in links) l.toJson()],
    'directEntriesByEdition': {
      for (final e in directEntriesByEdition.entries)
        e.key: [for (final ref in e.value) ref.toJson()],
    },
    'excludedHomographs': [for (final h in excludedHomographs) h.toJson()],
    'issues': [for (final i in issues) i.toJson()],
  };
}

/// Verifies a [CrossLanguageStudyPath] against the actual open [packs] for each
/// chosen edition, enforcing:
/// 1. Every witness's surface form occurs in its exact verse in its chosen pack.
/// 2. Every alignment link matches the study path's verse and connects two
///    present witnesses with a non-empty authority.
/// 3. Homograph dictionary entries with conflicting POS are rejected rather than
///    silently merged.
/// 4. Automatic transitive glosses (`transitive: true` or cross-language entries
///    attached directly to a witness of another language) are prohibited.
CrossLanguageStudyPath verifyCrossLanguageStudyPath({
  required String verseRef,
  required String anchorEditionId,
  required Map<String, Pack> packsByEdition,
  required List<StudyTokenWitness> witnesses,
  required List<VerseAlignmentLink> links,
  required Map<String, List<LexicalEntryRef>> directEntriesByEdition,
  List<LexicalEntryRef> excludedHomographs = const [],
}) {
  final issues = <StudyPathIssue>[];
  final witnessMap = <String, StudyTokenWitness>{};

  for (final w in witnesses) {
    witnessMap[w.editionId] = w;
    if (w.editionId.trim().isEmpty) {
      issues.add(
        const StudyPathIssue(
          kind: StudyPathIssueKind.missingEditionProvenance,
          message: 'Witness is missing editionId provenance.',
        ),
      );
      continue;
    }
    if (w.verseRef != verseRef) {
      issues.add(
        StudyPathIssue(
          kind: StudyPathIssueKind.verseMismatch,
          editionId: w.editionId,
          verseRef: w.verseRef,
          message: 'Witness verse "${w.verseRef}" does not match study path verse "$verseRef".',
        ),
      );
    }
    final pack = packsByEdition[w.editionId];
    if (pack == null) {
      issues.add(
        StudyPathIssue(
          kind: StudyPathIssueKind.missingEditionProvenance,
          editionId: w.editionId,
          verseRef: w.verseRef,
          message: 'Chosen edition "${w.editionId}" was not supplied for verification.',
        ),
      );
      continue;
    }
    final resolved = pack.resolve(w.verseRef);
    if (resolved.isEmpty) {
      issues.add(
        StudyPathIssue(
          kind: StudyPathIssueKind.verseNotFoundInPack,
          editionId: w.editionId,
          verseRef: w.verseRef,
          message: 'Verse "${w.verseRef}" does not exist in "${w.editionId}".',
        ),
      );
      continue;
    }
    final p = resolved.first;
    final start = pack.start(p);
    final end = pack.end(p);
    final textLayer = pack.layer('text');
    final wantFolded = fold(w.surfaceForm, pack.info.language);
    var foundSurface = false;
    for (var t = start; t < end; t++) {
      final tok = textLayer?.value(t) ?? '';
      if (tok == w.surfaceForm || fold(tok, pack.info.language) == wantFolded) {
        foundSurface = true;
        break;
      }
    }
    if (!foundSurface) {
      issues.add(
        StudyPathIssue(
          kind: StudyPathIssueKind.surfaceNotInVerse,
          editionId: w.editionId,
          verseRef: w.verseRef,
          message: 'Surface form "${w.surfaceForm}" not attested in ${w.editionId} ${w.verseRef}.',
        ),
      );
    }
  }

  for (final link in links) {
    if (link.verseRef != verseRef) {
      issues.add(
        StudyPathIssue(
          kind: StudyPathIssueKind.verseMismatch,
          verseRef: link.verseRef,
          message:
              'Alignment link (${link.fromEditionId} → ${link.toEditionId}) cites "${link.verseRef}" '
              'instead of "$verseRef".',
        ),
      );
    }
    if (link.sourceAuthority.trim().isEmpty) {
      issues.add(
        StudyPathIssue(
          kind: StudyPathIssueKind.missingAlignmentMethod,
          verseRef: link.verseRef,
          message: 'Alignment link (${link.fromEditionId} → ${link.toEditionId}) lacks authority.',
        ),
      );
    }
    if (link.transitive) {
      issues.add(
        StudyPathIssue(
          kind: StudyPathIssueKind.transitiveGlossProhibited,
          verseRef: link.verseRef,
          message:
              'Automatic transitive link (${link.fromEditionId} → ${link.toEditionId}) is prohibited; '
              'verify each language pair directly against the verse.',
        ),
      );
    }
    if (!witnessMap.containsKey(link.fromEditionId) || !witnessMap.containsKey(link.toEditionId)) {
      issues.add(
        StudyPathIssue(
          kind: StudyPathIssueKind.missingEditionProvenance,
          verseRef: link.verseRef,
          message:
              'Alignment link (${link.fromEditionId} → ${link.toEditionId}) references an edition '
              'missing from witnesses.',
        ),
      );
    }
  }

  // Enforce direct-language and POS-safe lexical attachments.
  for (final entry in directEntriesByEdition.entries) {
    final witness = witnessMap[entry.key];
    if (witness == null) {
      issues.add(
        StudyPathIssue(
          kind: StudyPathIssueKind.missingEditionProvenance,
          editionId: entry.key,
          message: 'Lexical entries attached to unknown edition "${entry.key}".',
        ),
      );
      continue;
    }
    for (final lex in entry.value) {
      final wLang = witness.language.split('-').first.toLowerCase();
      final lLang = lex.language.split('-').first.toLowerCase();
      final sameFamily =
          wLang == lLang ||
          (const {'he', 'hbo', 'arc'}.contains(wLang) &&
              const {'he', 'hbo', 'arc'}.contains(lLang));
      if (!sameFamily) {
        issues.add(
          StudyPathIssue(
            kind: StudyPathIssueKind.transitiveGlossProhibited,
            editionId: witness.editionId,
            verseRef: witness.verseRef,
            message:
                'Entry ${lex.dictionaryId}:${lex.entryId} (${lex.language}) cannot be attached '
                'directly as a gloss for ${witness.editionId} (${witness.language}); avoid '
                'automatic transitive glosses.',
          ),
        );
      }
      if (!lex.stableId.isValid) {
        issues.add(
          StudyPathIssue(
            kind: StudyPathIssueKind.missingEditionProvenance,
            editionId: witness.editionId,
            verseRef: witness.verseRef,
            message: 'Entry "${lex.stableId.toUriString()}" has an invalid stable sense ID.',
          ),
        );
      }
      final lexPos = lex.effectivePos;
      if (witness.pos != null &&
          lexPos != null &&
          witness.pos!.trim().isNotEmpty &&
          witness.pos!.toUpperCase() != lexPos.toUpperCase()) {
        issues.add(
          StudyPathIssue(
            kind: StudyPathIssueKind.homographPosMismatch,
            editionId: witness.editionId,
            verseRef: witness.verseRef,
            message:
                'Entry ${lex.stableId.toUriString()} (${lex.printedHeadword}, $lexPos) '
                'conflicts with witness ${witness.surfaceForm} (${witness.pos}).',
          ),
        );
      }
    }
  }

  return CrossLanguageStudyPath(
    verseRef: verseRef,
    anchorEditionId: anchorEditionId,
    witnesses: List.unmodifiable(witnesses),
    links: List.unmodifiable(links),
    directEntriesByEdition: Map<String, List<LexicalEntryRef>>.unmodifiable({
      for (final e in directEntriesByEdition.entries)
        e.key: List<LexicalEntryRef>.unmodifiable(e.value),
    }),
    excludedHomographs: List.unmodifiable(excludedHomographs),
    issues: List.unmodifiable(issues),
  );
}

/// Ranking backend evaluated strictly separately from human-reviewed
/// cross-language equivalences (`PLAN.md` scan extraction & cross-language study).
enum SenseRankerKind { crispNlp, crispEmbed, hybrid, baseline }

/// One ranked sense candidate emitted by a sense-ranking backend.
///
/// Predicted candidates MUST remain unreviewed (`promotedToReviewed == false`)
/// so automatic ranking never mutates or overwrites reviewed equivalences.
class SenseRankingCandidate {
  const SenseRankingCandidate({
    required this.senseId,
    required this.score,
    required this.rank,
    this.morphology,
    this.rationale,
    this.promotedToReviewed = false,
  });

  final LexicalSenseId senseId;
  final double score;
  final int rank;
  final LexicalMorphology? morphology;
  final String? rationale;

  /// Must remain `false` for automatic ranker outputs; `true` triggers a
  /// provenance violation in [evaluateSenseRankingSeparately].
  final bool promotedToReviewed;

  Map<String, Object?> toJson() => {
    'senseId': senseId.toUriString(),
    'score': score,
    'rank': rank,
    if (morphology != null) 'morphology': morphology!.toJson(),
    if (rationale != null) 'rationale': rationale,
    'promotedToReviewed': promotedToReviewed,
  };
}

/// One independently reviewed evaluation case comparing human-reviewed sense
/// equivalences against unreviewed ranker outputs (e.g. CrispNLP vs CrispEmbed).
class SenseRankingEvaluationCase {
  const SenseRankingEvaluationCase({
    required this.caseId,
    required this.verseRef,
    required this.editionId,
    required this.surfaceForm,
    required this.lemma,
    required this.reviewedSenseIds,
    required this.rankingsByBackend,
    this.expectedMorphology,
    this.excludedHomographIds = const [],
  });

  final String caseId;
  final String verseRef;
  final String editionId;
  final String surfaceForm;
  final String lemma;
  final LexicalMorphology? expectedMorphology;

  /// Immutable human-reviewed ground-truth sense IDs for this token occurrence.
  final List<LexicalSenseId> reviewedSenseIds;

  /// Homograph sense/entry IDs that a ranker must NOT place at rank 1.
  final List<LexicalSenseId> excludedHomographIds;

  /// Ranked candidates per backend, scored separately from [reviewedSenseIds].
  final Map<SenseRankerKind, List<SenseRankingCandidate>> rankingsByBackend;
}

/// One case where a backend's top-1 sense differs from the human-reviewed
/// equivalence or triggers a homograph/edition/provenance violation.
class SenseRankingDisagreement {
  const SenseRankingDisagreement({
    required this.caseId,
    required this.verseRef,
    required this.backend,
    required this.reviewedSenseIds,
    required this.reason,
    this.predictedTop1,
    this.reciprocalRank = 0.0,
  });

  final String caseId;
  final String verseRef;
  final SenseRankerKind backend;
  final List<LexicalSenseId> reviewedSenseIds;
  final LexicalSenseId? predictedTop1;
  final double reciprocalRank;
  final String reason;

  Map<String, Object?> toJson() => {
    'caseId': caseId,
    'verseRef': verseRef,
    'backend': backend.name,
    'reviewedSenseIds': [for (final s in reviewedSenseIds) s.toUriString()],
    if (predictedTop1 != null) 'predictedTop1': predictedTop1!.toUriString(),
    'reciprocalRank': reciprocalRank,
    'reason': reason,
  };
}

/// Per-backend evaluation metrics measured strictly separately from reviewed
/// equivalences.
class SenseRankingBackendReport {
  const SenseRankingBackendReport({
    required this.backend,
    required this.totalCases,
    required this.top1Hits,
    required this.top3Hits,
    required this.mrr,
    required this.homographCollisions,
    required this.crossEditionLeaks,
    required this.provenanceViolations,
    required this.disagreements,
  });

  final SenseRankerKind backend;
  final int totalCases;
  final int top1Hits;
  final int top3Hits;
  final double mrr;
  final int homographCollisions;
  final int crossEditionLeaks;
  final int provenanceViolations;
  final List<SenseRankingDisagreement> disagreements;

  double get top1Accuracy => totalCases == 0 ? 0.0 : top1Hits / totalCases;
  double get top3Recall => totalCases == 0 ? 0.0 : top3Hits / totalCases;

  Map<String, Object?> toJson() => {
    'backend': backend.name,
    'totalCases': totalCases,
    'top1Hits': top1Hits,
    'top3Hits': top3Hits,
    'top1Accuracy': top1Accuracy,
    'top3Recall': top3Recall,
    'mrr': mrr,
    'homographCollisions': homographCollisions,
    'crossEditionLeaks': crossEditionLeaks,
    'provenanceViolations': provenanceViolations,
    'disagreements': [for (final d in disagreements) d.toJson()],
  };
}

/// Direct comparison between two sense-ranking backends (e.g. CrispNLP vs
/// CrispEmbed) on shared cases.
class SenseRankingPairwiseAgreement {
  const SenseRankingPairwiseAgreement({
    required this.backendA,
    required this.backendB,
    required this.sharedCases,
    required this.top1Agreements,
    required this.disagreementCaseIds,
  });

  final SenseRankerKind backendA;
  final SenseRankerKind backendB;
  final int sharedCases;
  final int top1Agreements;
  final List<String> disagreementCaseIds;

  double get agreementRate => sharedCases == 0 ? 0.0 : top1Agreements / sharedCases;

  Map<String, Object?> toJson() => {
    'backendA': backendA.name,
    'backendB': backendB.name,
    'sharedCases': sharedCases,
    'top1Agreements': top1Agreements,
    'agreementRate': agreementRate,
    'disagreementCaseIds': disagreementCaseIds,
  };
}

/// Combined offline evaluation report keeping each sense-ranking backend
/// strictly separated from human-reviewed equivalences.
class SenseRankingComparisonReport {
  const SenseRankingComparisonReport({
    required this.caseCount,
    required this.reviewedEquivalencesUntouched,
    required this.backendReports,
    required this.pairwiseAgreements,
  });

  final int caseCount;

  /// `true` iff zero ranker candidates attempted to mark themselves as reviewed.
  final bool reviewedEquivalencesUntouched;
  final Map<SenseRankerKind, SenseRankingBackendReport> backendReports;
  final List<SenseRankingPairwiseAgreement> pairwiseAgreements;

  Map<String, Object?> toJson() => {
    'caseCount': caseCount,
    'reviewedEquivalencesUntouched': reviewedEquivalencesUntouched,
    'backends': {for (final e in backendReports.entries) e.key.name: e.value.toJson()},
    'pairwiseAgreements': [for (final p in pairwiseAgreements) p.toJson()],
  };
}

/// Evaluates CrispNLP, CrispEmbed, and any other supplied sense-ranking
/// backends strictly separately against immutable human-reviewed equivalences.
///
/// Enforces:
/// 1. Reviewed sense IDs are never mutated or conflated with predictions.
/// 2. Matching is exact on edition + entry + sense (`LexicalSenseId`), so an
///    entry from a different dictionary edition is counted as a cross-edition
///    leak rather than a hit.
/// 3. Placing an excluded homograph or a morphologically conflicting candidate
///    at rank 1 is counted separately as a homograph collision.
SenseRankingComparisonReport evaluateSenseRankingSeparately(
  List<SenseRankingEvaluationCase> cases,
) {
  final backends = <SenseRankerKind>{for (final c in cases) ...c.rankingsByBackend.keys}.toList()
    ..sort((a, b) => a.index.compareTo(b.index));

  final reports = <SenseRankerKind, SenseRankingBackendReport>{};
  var allUntouched = true;

  for (final backend in backends) {
    var total = 0;
    var top1Hits = 0;
    var top3Hits = 0;
    var rrSum = 0.0;
    var homographCollisions = 0;
    var crossEditionLeaks = 0;
    var provenanceViolations = 0;
    final disagreements = <SenseRankingDisagreement>[];

    for (final c in cases) {
      final rawCandidates = c.rankingsByBackend[backend];
      if (rawCandidates == null) continue;
      total++;

      final sorted = List<SenseRankingCandidate>.from(rawCandidates)
        ..sort((a, b) {
          final cmp = a.rank.compareTo(b.rank);
          return cmp != 0 ? cmp : b.score.compareTo(a.score);
        });

      final reviewedSet = c.reviewedSenseIds.toSet();
      final reviewedEditions = {for (final s in c.reviewedSenseIds) s.editionId};
      final excludedSet = c.excludedHomographIds.toSet();
      final excludedEntrySet = {for (final e in c.excludedHomographIds) e.entryOnly};

      var caseProvenanceViolation = false;
      for (final cand in sorted) {
        if (cand.promotedToReviewed) {
          provenanceViolations++;
          caseProvenanceViolation = true;
          allUntouched = false;
        }
        if (reviewedEditions.isNotEmpty && !reviewedEditions.contains(cand.senseId.editionId)) {
          crossEditionLeaks++;
        }
      }

      int? firstHitRank;
      for (var i = 0; i < sorted.length; i++) {
        if (reviewedSet.contains(sorted[i].senseId)) {
          firstHitRank = i + 1;
          break;
        }
      }
      final rr = firstHitRank == null ? 0.0 : 1.0 / firstHitRank;
      rrSum += rr;
      if (firstHitRank == 1) top1Hits++;
      if (firstHitRank != null && firstHitRank <= 3) top3Hits++;

      final top1 = sorted.isEmpty ? null : sorted.first;
      final isHomographCollision =
          top1 != null &&
          (excludedSet.contains(top1.senseId) ||
              excludedEntrySet.contains(top1.senseId.entryOnly) ||
              (c.expectedMorphology != null &&
                  top1.morphology != null &&
                  c.expectedMorphology!.conflictsWith(top1.morphology!)));
      if (isHomographCollision) {
        homographCollisions++;
      }

      if (firstHitRank != 1 || isHomographCollision || caseProvenanceViolation) {
        final reasons = <String>[];
        if (caseProvenanceViolation) reasons.add('promoted_to_reviewed_violation');
        if (isHomographCollision) reasons.add('homograph_or_morphology_collision');
        if (top1 == null) {
          reasons.add('no_candidates');
        } else if (reviewedEditions.isNotEmpty &&
            !reviewedEditions.contains(top1.senseId.editionId)) {
          reasons.add('cross_edition_top1');
        } else if (firstHitRank != 1) {
          reasons.add(firstHitRank == null ? 'reviewed_sense_absent' : 'ranked_at_$firstHitRank');
        }
        disagreements.add(
          SenseRankingDisagreement(
            caseId: c.caseId,
            verseRef: c.verseRef,
            backend: backend,
            reviewedSenseIds: List<LexicalSenseId>.unmodifiable(c.reviewedSenseIds),
            predictedTop1: top1?.senseId,
            reciprocalRank: rr,
            reason: reasons.join(', '),
          ),
        );
      }
    }

    reports[backend] = SenseRankingBackendReport(
      backend: backend,
      totalCases: total,
      top1Hits: top1Hits,
      top3Hits: top3Hits,
      mrr: total == 0 ? 0.0 : rrSum / total,
      homographCollisions: homographCollisions,
      crossEditionLeaks: crossEditionLeaks,
      provenanceViolations: provenanceViolations,
      disagreements: List<SenseRankingDisagreement>.unmodifiable(disagreements),
    );
  }

  final pairwise = <SenseRankingPairwiseAgreement>[];
  for (var i = 0; i < backends.length; i++) {
    for (var j = i + 1; j < backends.length; j++) {
      final a = backends[i];
      final b = backends[j];
      var shared = 0;
      var agree = 0;
      final diffCases = <String>[];
      for (final c in cases) {
        final listA = c.rankingsByBackend[a];
        final listB = c.rankingsByBackend[b];
        if (listA == null || listB == null || listA.isEmpty || listB.isEmpty) continue;
        shared++;
        final topA = (List<SenseRankingCandidate>.from(
          listA,
        )..sort((x, y) => x.rank.compareTo(y.rank))).first.senseId;
        final topB = (List<SenseRankingCandidate>.from(
          listB,
        )..sort((x, y) => x.rank.compareTo(y.rank))).first.senseId;
        if (topA == topB) {
          agree++;
        } else {
          diffCases.add(c.caseId);
        }
      }
      pairwise.add(
        SenseRankingPairwiseAgreement(
          backendA: a,
          backendB: b,
          sharedCases: shared,
          top1Agreements: agree,
          disagreementCaseIds: List<String>.unmodifiable(diffCases),
        ),
      );
    }
  }

  return SenseRankingComparisonReport(
    caseCount: cases.length,
    reviewedEquivalencesUntouched: allUntouched,
    backendReports: Map<SenseRankerKind, SenseRankingBackendReport>.unmodifiable(reports),
    pairwiseAgreements: List<SenseRankingPairwiseAgreement>.unmodifiable(pairwise),
  );
}

String? _nonEmpty(String? s) {
  final t = s?.trim() ?? '';
  return t.isEmpty ? null : t;
}
