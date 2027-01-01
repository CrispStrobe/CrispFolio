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

/// Stable reference to a dictionary or concordance entry attached directly to
/// one [StudyTokenWitness], keeping printed headword, normalized lemma, POS,
/// source-page link, and raw OCR separate.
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
    this.sourcePageLink,
    this.citationAnchor,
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
  final String gloss;
  final String? sourcePageLink;
  final String? citationAnchor;

  /// Unedited OCR line kept separate from curated/reviewed excerpts.
  final String? ocrRaw;

  /// Distinguishes independently reviewed equivalences from provisional items.
  final bool reviewed;

  Map<String, Object?> toJson() => {
    'dictionaryId': dictionaryId,
    'entryId': entryId,
    if (senseId != null) 'senseId': senseId,
    'language': language,
    'printedHeadword': printedHeadword,
    'normalizedLemma': normalizedLemma,
    if (pos != null) 'pos': pos,
    'gloss': gloss,
    if (sourcePageLink != null) 'sourcePageLink': sourcePageLink,
    if (citationAnchor != null) 'citationAnchor': citationAnchor,
    if (ocrRaw != null) 'ocrRaw': ocrRaw,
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
      if (witness.pos != null &&
          lex.pos != null &&
          witness.pos!.trim().isNotEmpty &&
          lex.pos!.trim().isNotEmpty &&
          witness.pos!.toUpperCase() != lex.pos!.toUpperCase()) {
        issues.add(
          StudyPathIssue(
            kind: StudyPathIssueKind.homographPosMismatch,
            editionId: witness.editionId,
            verseRef: witness.verseRef,
            message:
                'Entry ${lex.dictionaryId}:${lex.entryId} (${lex.printedHeadword}, ${lex.pos}) '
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

String? _nonEmpty(String? s) {
  final t = s?.trim() ?? '';
  return t.isEmpty ? null : t;
}
