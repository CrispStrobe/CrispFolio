/// Hebrew–Greek Septuagint (MT ↔ LXX) structural divergences and evidence-backed
/// lexical correspondences (`BIB-10`).
///
/// Combines:
/// 1. A canonical register of major structural MT ↔ LXX divergences (Jeremiah,
///    Exodus 35–40, Proverbs 24–31, Psalms splits/merges, 1 Kings / 3 Kingdoms,
///    Job, Esther, and Daniel) so readers and tools can surface structural notes
///    beyond simple verse-number remapping (`Numbering.named('lxx')`).
/// 2. Bidirectional Hebrew ↔ Greek lexical correspondence extraction across
///    installed Hebrew Bible and Greek Septuagint [Pack]s, strictly separating
///    editorial/Strong's alignments (`editorialAligned`), automatic edition links
///    (`automaticAligned`), and unaligned verse co-occurrence (`verseCooccurrence`).
///    Never fabricates pairs or citations.
///
/// Pure Dart, no `dart:io`.
library;

import 'fold.dart';
import 'links.dart';
import 'numbering.dart';
import 'pack.dart';
import 'strongs.dart';

/// Category of structural divergence between the Masoretic Text (MT) and the
/// Greek Septuagint (LXX) (`BIB-10`).
enum SeptuagintDivergenceKind {
  /// Substantial chapter or section reordering between MT and LXX.
  reorderedChapters('Reordered chapters/sections'),

  /// Adjacent chapters split or merged across MT and LXX (e.g., Psalms 9–10).
  splitMerge('Split / merged chapters'),

  /// Material attested in LXX (or OG/Theodotion) without an MT counterpart.
  plusInLxx('LXX plus (absent from MT)'),

  /// Material substantially shorter or absent in Old Greek LXX relative to MT.
  minusInLxx('Shorter in LXX (MT plus)'),

  /// Parallel literary recensions with widespread transpositions and variants.
  alternateRecension('Alternate recension / transpositions');

  const SeptuagintDivergenceKind(this.label);

  final String label;
}

/// One documented structural divergence between MT and LXX (`BIB-10`).
class SeptuagintDivergence {
  const SeptuagintDivergence({
    required this.id,
    required this.book,
    required this.kind,
    required this.mtRange,
    required this.lxxRange,
    required this.summary,
    this.mtChapterStart,
    this.mtChapterEnd,
    this.lxxChapterStart,
    this.lxxChapterEnd,
  });

  final String id;

  /// USFM book code (e.g. `JER`, `PSA`, `EXO`, `PRO`, `EST`, `DAN`).
  final String book;
  final SeptuagintDivergenceKind kind;
  final String mtRange;
  final String lxxRange;
  final String summary;

  /// Inclusive MT chapter bounds when the divergence is chapter-scoped.
  final int? mtChapterStart;
  final int? mtChapterEnd;

  /// Inclusive LXX chapter bounds when the divergence is chapter-scoped.
  final int? lxxChapterStart;
  final int? lxxChapterEnd;

  bool matchesChapter(int chapter, {required bool isLxx}) {
    final start = isLxx ? lxxChapterStart : mtChapterStart;
    final end = isLxx ? lxxChapterEnd : mtChapterEnd;
    if (start == null || end == null) return true;
    return chapter >= start && chapter <= end;
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'book': book,
    'kind': kind.name,
    'mtRange': mtRange,
    'lxxRange': lxxRange,
    'summary': summary,
    if (mtChapterStart != null) 'mtChapterStart': mtChapterStart,
    if (mtChapterEnd != null) 'mtChapterEnd': mtChapterEnd,
    if (lxxChapterStart != null) 'lxxChapterStart': lxxChapterStart,
    if (lxxChapterEnd != null) 'lxxChapterEnd': lxxChapterEnd,
  };
}

/// Reference register of major MT ↔ LXX structural divergences (`BIB-10`).
const List<SeptuagintDivergence> septuagintDivergences = [
  SeptuagintDivergence(
    id: 'exo-tabernacle-order',
    book: 'EXO',
    kind: SeptuagintDivergenceKind.reorderedChapters,
    mtRange: 'EXO 35–40',
    lxxRange: 'EXO 35–40',
    summary:
        'LXX reorders the Tabernacle construction narrative in Exodus 36–40 relative to MT '
        '(e.g. vestments in MT 39 appear in LXX 36, and the golden altar/laver order differs).',
    mtChapterStart: 35,
    mtChapterEnd: 40,
    lxxChapterStart: 35,
    lxxChapterEnd: 40,
  ),
  SeptuagintDivergence(
    id: '1ki-3kgdms-recension',
    book: '1KI',
    kind: SeptuagintDivergenceKind.alternateRecension,
    mtRange: '1KI 2–22',
    lxxRange: '3 Kgdms 2–22',
    summary:
        'LXX 3 Kingdoms contains major transpositions (e.g. chapters 20–21 reversed relative to '
        'MT), chronological differences, and two long miscellanies after 2:35 and 2:46.',
    mtChapterStart: 2,
    mtChapterEnd: 22,
    lxxChapterStart: 2,
    lxxChapterEnd: 22,
  ),
  SeptuagintDivergence(
    id: 'job-old-greek-shorter',
    book: 'JOB',
    kind: SeptuagintDivergenceKind.minusInLxx,
    mtRange: 'JOB 1–42',
    lxxRange: 'JOB 1–42',
    summary:
        'Old Greek Job is roughly one-sixth shorter than MT; later Hexaplaric manuscripts fill '
        'the minuses with asterisked lines from Theodotion.',
    mtChapterStart: 1,
    mtChapterEnd: 42,
    lxxChapterStart: 1,
    lxxChapterEnd: 42,
  ),
  SeptuagintDivergence(
    id: 'psa-9-10-merge',
    book: 'PSA',
    kind: SeptuagintDivergenceKind.splitMerge,
    mtRange: 'PSA 9–10',
    lxxRange: 'PSA 9',
    summary: 'LXX joins MT Psalms 9 and 10 into a single Psalm 9, shifting Psalms 11–113 by one.',
    mtChapterStart: 9,
    mtChapterEnd: 10,
    lxxChapterStart: 9,
    lxxChapterEnd: 9,
  ),
  SeptuagintDivergence(
    id: 'psa-114-115-merge',
    book: 'PSA',
    kind: SeptuagintDivergenceKind.splitMerge,
    mtRange: 'PSA 114–115',
    lxxRange: 'PSA 113',
    summary: 'LXX combines MT Psalms 114 and 115 into Psalm 113.',
    mtChapterStart: 114,
    mtChapterEnd: 115,
    lxxChapterStart: 113,
    lxxChapterEnd: 113,
  ),
  SeptuagintDivergence(
    id: 'psa-116-split',
    book: 'PSA',
    kind: SeptuagintDivergenceKind.splitMerge,
    mtRange: 'PSA 116',
    lxxRange: 'PSA 114–115',
    summary: 'LXX divides MT Psalm 116 into Psalms 114 (vv. 1–9) and 115 (vv. 10–19).',
    mtChapterStart: 116,
    mtChapterEnd: 116,
    lxxChapterStart: 114,
    lxxChapterEnd: 115,
  ),
  SeptuagintDivergence(
    id: 'psa-147-split',
    book: 'PSA',
    kind: SeptuagintDivergenceKind.splitMerge,
    mtRange: 'PSA 147',
    lxxRange: 'PSA 146–147',
    summary: 'LXX divides MT Psalm 147 into Psalms 146 (vv. 1–11) and 147 (vv. 12–20).',
    mtChapterStart: 147,
    mtChapterEnd: 147,
    lxxChapterStart: 146,
    lxxChapterEnd: 147,
  ),
  SeptuagintDivergence(
    id: 'psa-151-plus',
    book: 'PSA',
    kind: SeptuagintDivergenceKind.plusInLxx,
    mtRange: '(absent in MT)',
    lxxRange: 'PSA 151',
    summary: 'LXX appends Psalm 151 (“outside the number”, paralleled in 11QPs-a).',
    lxxChapterStart: 151,
    lxxChapterEnd: 151,
  ),
  SeptuagintDivergence(
    id: 'pro-24-31-order',
    book: 'PRO',
    kind: SeptuagintDivergenceKind.reorderedChapters,
    mtRange: 'PRO 24–31',
    lxxRange: 'PRO 24–31',
    summary:
        'LXX reorders Proverbs 24:23–31:9: MT 30:1–14 follows 24:22, MT 24:23–34 follows 30:14, '
        'MT 30:15–33 and 31:1–9 precede MT 25–29.',
    mtChapterStart: 24,
    mtChapterEnd: 31,
    lxxChapterStart: 24,
    lxxChapterEnd: 31,
  ),
  SeptuagintDivergence(
    id: 'jer-oracles-reordering',
    book: 'JER',
    kind: SeptuagintDivergenceKind.reorderedChapters,
    mtRange: 'JER 46–51',
    lxxRange: 'JER 25:14–31:44',
    summary:
        'LXX places the Oracles against the Nations in the middle of the book (25:14–31:44, in a '
        'different internal order) rather than at MT 46–51, and is roughly one-eighth shorter.',
    mtChapterStart: 46,
    mtChapterEnd: 51,
    lxxChapterStart: 25,
    lxxChapterEnd: 31,
  ),
  SeptuagintDivergence(
    id: 'jer-25-45-shift',
    book: 'JER',
    kind: SeptuagintDivergenceKind.reorderedChapters,
    mtRange: 'JER 25:15–45:5',
    lxxRange: 'JER 32–51',
    summary:
        'Because the Oracles against the Nations stand at LXX 25:14–31:44, MT chapters 25:15–45:5 '
        'correspond to LXX chapters 32–51.',
    mtChapterStart: 25,
    mtChapterEnd: 45,
    lxxChapterStart: 32,
    lxxChapterEnd: 51,
  ),
  SeptuagintDivergence(
    id: 'est-greek-additions',
    book: 'EST',
    kind: SeptuagintDivergenceKind.plusInLxx,
    mtRange: 'EST 1–10',
    lxxRange: 'EST / ESG A–F',
    summary:
        'Greek Esther (LXX and Alpha-Text) integrates six major Additions (A–F: Mordecai’s dream, '
        'royal decrees, prayers of Mordecai and Esther, and court scene) not present in MT.',
    mtChapterStart: 1,
    mtChapterEnd: 10,
    lxxChapterStart: 1,
    lxxChapterEnd: 10,
  ),
  SeptuagintDivergence(
    id: 'dan-greek-additions',
    book: 'DAN',
    kind: SeptuagintDivergenceKind.plusInLxx,
    mtRange: 'DAN 1–12',
    lxxRange: 'DAN / S3Y / SUS / BEL',
    summary:
        'Greek Daniel (both Old Greek and Theodotion) includes the Prayer of Azariah and Song of '
        'the Three in chapter 3 plus Susanna and Bel and the Dragon, alongside major OG variants in '
        'chapters 4–6.',
    mtChapterStart: 1,
    mtChapterEnd: 12,
    lxxChapterStart: 1,
    lxxChapterEnd: 14,
  ),
];

/// Returns all documented MT ↔ LXX structural divergences for USFM [book] code.
List<SeptuagintDivergence> septuagintDivergencesForBook(String book) {
  final upper = book.trim().toUpperCase();
  if (upper.isEmpty) return const [];
  return [
    for (final d in septuagintDivergences)
      if (d.book == upper) d,
  ];
}

/// Returns structural MT ↔ LXX divergences affecting [ref] (e.g. `JER.46.1` or
/// `PSA.9.1`). Pass [isLxx] = `true` when [ref] uses LXX chapter numbering.
List<SeptuagintDivergence> septuagintDivergencesForRef(String ref, {bool isLxx = false}) {
  final parts = ref.trim().split('.');
  if (parts.isEmpty || parts.first.isEmpty) return const [];
  final book = parts.first.toUpperCase();
  final chapter = parts.length > 1 ? int.tryParse(parts[1]) : null;
  final forBook = septuagintDivergencesForBook(book);
  if (chapter == null) return forBook;
  return [
    for (final d in forBook)
      if (d.matchesChapter(chapter, isLxx: isLxx)) d,
  ];
}

/// Query direction for Hebrew–Greek Septuagint lexical correspondence lookup.
enum SeptuagintDirection { hebrewToGreek, greekToHebrew }

/// Provenance of a Hebrew ↔ Greek lexical correspondence (`BIB-10`).
enum SeptuagintEvidenceKind {
  /// Backed by a human/editorial link layer or shared Strong's concordance IDs.
  editorialAligned,

  /// Backed by an automatic word-alignment layer (`link:<id>`).
  automaticAligned,

  /// Unaligned parallel-verse co-occurrence (neither edition carries word links).
  verseCooccurrence,
}

/// One attested Hebrew ↔ Greek correspondence in an aligned MT/LXX verse pair.
class SeptuagintAttestation {
  const SeptuagintAttestation({
    required this.mtRef,
    required this.lxxRef,
    required this.hebrewForm,
    required this.hebrewLemma,
    required this.greekForm,
    required this.greekLemma,
    required this.mtExcerpt,
    required this.lxxExcerpt,
    required this.evidenceKind,
    required this.sure,
    this.strongNumber = '',
    this.divergences = const [],
  });

  final String mtRef;
  final String lxxRef;
  final String hebrewForm;
  final String hebrewLemma;
  final String greekForm;
  final String greekLemma;
  final String strongNumber;
  final String mtExcerpt;
  final String lxxExcerpt;
  final SeptuagintEvidenceKind evidenceKind;
  final bool sure;
  final List<SeptuagintDivergence> divergences;

  Map<String, Object?> toJson() => {
    'mtRef': mtRef,
    'lxxRef': lxxRef,
    'hebrewForm': hebrewForm,
    'hebrewLemma': hebrewLemma,
    'greekForm': greekForm,
    'greekLemma': greekLemma,
    if (strongNumber.isNotEmpty) 'strongNumber': strongNumber,
    'mtExcerpt': mtExcerpt,
    'lxxExcerpt': lxxExcerpt,
    'evidenceKind': evidenceKind.name,
    'sure': sure,
    if (divergences.isNotEmpty) 'divergences': [for (final d in divergences) d.id],
  };
}

/// Aggregated Greek rendering of a Hebrew query (or Hebrew equivalent of a
/// Greek LXX query) with provenance counts and sample attestations (`BIB-10`).
class SeptuagintRenderingGroup {
  const SeptuagintRenderingGroup({
    required this.targetForm,
    required this.targetLemma,
    required this.count,
    required this.share,
    required this.editorialCount,
    required this.automaticCount,
    required this.cooccurrenceCount,
    required this.attestations,
  });

  final String targetForm;
  final String targetLemma;
  final int count;

  /// Fraction of total attestations in `[0.0, 1.0]`.
  final double share;
  final int editorialCount;
  final int automaticCount;
  final int cooccurrenceCount;
  final List<SeptuagintAttestation> attestations;

  Map<String, Object?> toJson() => {
    'targetForm': targetForm,
    'targetLemma': targetLemma,
    'count': count,
    'share': share,
    'editorialCount': editorialCount,
    'automaticCount': automaticCount,
    'cooccurrenceCount': cooccurrenceCount,
    'attestations': [for (final a in attestations) a.toJson()],
  };
}

/// Complete bidirectional Hebrew–Greek Septuagint correspondence summary for
/// one query across an installed MT [Pack] and LXX [Pack] (`BIB-10`).
class SeptuagintCorrespondenceResult {
  const SeptuagintCorrespondenceResult({
    required this.query,
    required this.direction,
    required this.hebrewEditionId,
    required this.greekEditionId,
    required this.hebrewAttribution,
    required this.greekAttribution,
    required this.hebrewLicence,
    required this.greekLicence,
    required this.totalMatchedPassages,
    required this.alignedPassages,
    required this.unmatchedPassages,
    required this.divergentPassages,
    required this.renderings,
  });

  final String query;
  final SeptuagintDirection direction;
  final String hebrewEditionId;
  final String greekEditionId;
  final String hebrewAttribution;
  final String greekAttribution;
  final String hebrewLicence;
  final String greekLicence;
  final int totalMatchedPassages;
  final int alignedPassages;
  final int unmatchedPassages;
  final int divergentPassages;
  final List<SeptuagintRenderingGroup> renderings;

  int get totalAttestations => renderings.fold(0, (sum, r) => sum + r.count);

  Map<String, Object?> toJson() => {
    'query': query,
    'direction': direction.name,
    'hebrewEditionId': hebrewEditionId,
    'greekEditionId': greekEditionId,
    'hebrewAttribution': hebrewAttribution,
    'greekAttribution': greekAttribution,
    'hebrewLicence': hebrewLicence,
    'greekLicence': greekLicence,
    'totalMatchedPassages': totalMatchedPassages,
    'alignedPassages': alignedPassages,
    'unmatchedPassages': unmatchedPassages,
    'divergentPassages': divergentPassages,
    'totalAttestations': totalAttestations,
    'renderings': [for (final r in renderings) r.toJson()],
  };
}

/// Extracts evidence-backed Hebrew ↔ Greek Septuagint correspondences for
/// [query] (a surface form, lemma, or Strong's number such as `H2617` / `G1656`)
/// across installed [hebrew] (MT) and [greek] (LXX) [Pack]s (`BIB-10`).
///
/// Honors biblical verse-numbering differences via [alongside] (including LXX
/// Psalm shifts and superscriptions), attaches any matching structural
/// [SeptuagintDivergence] notices, and never fabricates equivalents when a
/// verse is absent from the parallel edition.
SeptuagintCorrespondenceResult extractSeptuagintCorrespondences({
  required Pack hebrew,
  required Pack greek,
  required String query,
  SeptuagintDirection direction = SeptuagintDirection.hebrewToGreek,
  bool includeDoubtful = true,
  bool allowVerseCooccurrenceFallback = true,
  int maxAttestationsPerRendering = 20,
}) {
  final trimmed = query.trim();
  if (trimmed.isEmpty) {
    return _emptyResult(trimmed, direction, hebrew, greek);
  }

  final source = direction == SeptuagintDirection.hebrewToGreek ? hebrew : greek;
  final target = direction == SeptuagintDirection.hebrewToGreek ? greek : hebrew;
  final sourceMatches = _matchingTokensByPassage(source, trimmed);
  if (sourceMatches.isEmpty) {
    return _emptyResult(trimmed, direction, hebrew, greek);
  }

  final sourceText = source.layer('text');
  final targetText = target.layer('text');
  if (sourceText == null || targetText == null) {
    return _emptyResult(trimmed, direction, hebrew, greek);
  }
  final sourceLemmas = source.layer('lemma~') ?? source.layer('lemma');
  final targetLemmas = target.layer('lemma~') ?? target.layer('lemma');
  final sourceStrongs = source.layer('strong');
  final targetStrongs = target.layer('strong');

  final linksAvailable = hasLinks(source, target);
  final editorialLinks = linkedByPeople(source, target) || linkedByPeople(target, source);

  var alignedPassages = 0;
  var unmatchedPassages = 0;
  var divergentPassages = 0;

  final grouped = <String, _RenderingAccumulator>{};
  var totalAttestations = 0;

  for (final entry in sourceMatches.entries) {
    final p = entry.key;
    final matchedTokens = entry.value;
    final parallelPassages = alongside(source, p, target);
    if (parallelPassages.isEmpty) {
      unmatchedPassages++;
      continue;
    }
    alignedPassages++;

    final sourceRef = source.refs[p];
    final sourceExcerpt = source.passageText(p).trim();
    final pLinks = linksAvailable ? concordanceLinksOf(source, p, target) : const <TextLink>[];

    var passageHadDivergence = false;

    if (linksAvailable) {
      final linksBySource = <int, List<TextLink>>{};
      for (final l in pLinks) {
        if (!matchedTokens.contains(l.source) || (!includeDoubtful && !l.sure)) continue;
        (linksBySource[l.source] ??= []).add(l);
      }
      for (final linkEntry in linksBySource.entries) {
        final sTok = linkEntry.key;
        final tLinks = linkEntry.value..sort((a, b) => a.word.compareTo(b.word));
        final byTargetPassage = <int, List<TextLink>>{};
        for (final l in tLinks) {
          (byTargetPassage[target.passageOf(l.word)] ??= []).add(l);
        }
        final sForm = sourceText.value(sTok);
        final sLemmaRaw = sourceLemmas?.value(sTok);
        final sLemma = (sLemmaRaw != null && sLemmaRaw.isNotEmpty) ? sLemmaRaw : sForm;
        final sStrong = sourceStrongs?.value(sTok) ?? '';

        for (final tpEntry in byTargetPassage.entries) {
          final tp = tpEntry.key;
          final ws = tpEntry.value;
          final targetRef = target.refs[tp];
          final targetExcerpt = target.passageText(tp).trim();
          final tForm = [for (final l in ws) targetText.value(l.word)].join(' ');
          final headTokens = targetStrongs == null
              ? ws
              : () {
                  final srcMatcher = sStrong.isNotEmpty ? strongMatcher(sStrong) : null;
                  if (srcMatcher != null) {
                    final exact = [
                      for (final l in ws)
                        if (srcMatcher(targetStrongs.value(l.word))) l,
                    ];
                    if (exact.isNotEmpty) return exact;
                  }
                  final numbered = [
                    for (final l in ws)
                      if (targetStrongs.value(l.word).isNotEmpty) l,
                  ];
                  return numbered.isNotEmpty ? numbered : ws;
                }();
          final tLemma = [
            for (final l in headTokens)
              switch (targetLemmas?.value(l.word)) {
                final String lem when lem.isNotEmpty => lem,
                _ => targetText.value(l.word),
              },
          ].join(' ');
          final tStrong = ws
              .map((l) => targetStrongs?.value(l.word) ?? '')
              .firstWhere((v) => v.isNotEmpty, orElse: () => '');
          final strong = sStrong.isNotEmpty ? sStrong : tStrong;
          final sure = ws.every((l) => l.sure);
          final evidenceKind = editorialLinks
              ? SeptuagintEvidenceKind.editorialAligned
              : SeptuagintEvidenceKind.automaticAligned;

          final mtRef = direction == SeptuagintDirection.hebrewToGreek ? sourceRef : targetRef;
          final lxxRef = direction == SeptuagintDirection.hebrewToGreek ? targetRef : sourceRef;
          final divergences = _combinedDivergences(mtRef, lxxRef);
          if (divergences.isNotEmpty) passageHadDivergence = true;

          final attestation = SeptuagintAttestation(
            mtRef: mtRef,
            lxxRef: lxxRef,
            hebrewForm: direction == SeptuagintDirection.hebrewToGreek ? sForm : tForm,
            hebrewLemma: direction == SeptuagintDirection.hebrewToGreek ? sLemma : tLemma,
            greekForm: direction == SeptuagintDirection.hebrewToGreek ? tForm : sForm,
            greekLemma: direction == SeptuagintDirection.hebrewToGreek ? tLemma : sLemma,
            strongNumber: strong,
            mtExcerpt: direction == SeptuagintDirection.hebrewToGreek
                ? sourceExcerpt
                : targetExcerpt,
            lxxExcerpt: direction == SeptuagintDirection.hebrewToGreek
                ? targetExcerpt
                : sourceExcerpt,
            evidenceKind: evidenceKind,
            sure: sure,
            divergences: divergences,
          );

          final key = fold(tLemma, target.info.language);
          if (key.isEmpty) continue;
          final acc = grouped.putIfAbsent(
            key,
            () => _RenderingAccumulator(targetForm: tForm, targetLemma: tLemma),
          );
          acc.add(attestation, maxAttestations: maxAttestationsPerRendering);
          totalAttestations++;
        }
      }
    } else if (allowVerseCooccurrenceFallback) {
      final sTok = matchedTokens.first;
      final sForm = sourceText.value(sTok);
      final sLemmaRaw = sourceLemmas?.value(sTok);
      final sLemma = (sLemmaRaw != null && sLemmaRaw.isNotEmpty) ? sLemmaRaw : sForm;
      final sStrong = sourceStrongs?.value(sTok) ?? '';

      for (final tp in parallelPassages) {
        final targetRef = target.refs[tp];
        final targetExcerpt = target.passageText(tp).trim();
        final mtRef = direction == SeptuagintDirection.hebrewToGreek ? sourceRef : targetRef;
        final lxxRef = direction == SeptuagintDirection.hebrewToGreek ? targetRef : sourceRef;
        final divergences = _combinedDivergences(mtRef, lxxRef);
        if (divergences.isNotEmpty) passageHadDivergence = true;

        final seenKeysInVerse = <String>{};
        for (var w = target.start(tp); w < target.end(tp); w++) {
          final tForm = targetText.value(w);
          final tLemmaRaw = targetLemmas?.value(w);
          final tLemma = (tLemmaRaw != null && tLemmaRaw.isNotEmpty) ? tLemmaRaw : tForm;
          final key = fold(tLemma, target.info.language);
          if (key.isEmpty || !seenKeysInVerse.add(key)) continue;

          final attestation = SeptuagintAttestation(
            mtRef: mtRef,
            lxxRef: lxxRef,
            hebrewForm: direction == SeptuagintDirection.hebrewToGreek ? sForm : tForm,
            hebrewLemma: direction == SeptuagintDirection.hebrewToGreek ? sLemma : tLemma,
            greekForm: direction == SeptuagintDirection.hebrewToGreek ? tForm : sForm,
            greekLemma: direction == SeptuagintDirection.hebrewToGreek ? tLemma : sLemma,
            strongNumber: sStrong,
            mtExcerpt: direction == SeptuagintDirection.hebrewToGreek
                ? sourceExcerpt
                : targetExcerpt,
            lxxExcerpt: direction == SeptuagintDirection.hebrewToGreek
                ? targetExcerpt
                : sourceExcerpt,
            evidenceKind: SeptuagintEvidenceKind.verseCooccurrence,
            sure: false,
            divergences: divergences,
          );
          final acc = grouped.putIfAbsent(
            key,
            () => _RenderingAccumulator(targetForm: tForm, targetLemma: tLemma),
          );
          acc.add(attestation, maxAttestations: maxAttestationsPerRendering);
          totalAttestations++;
        }
      }
    }

    if (passageHadDivergence) divergentPassages++;
  }

  final sorted = grouped.values.toList()
    ..sort((a, b) {
      final byCount = b.count.compareTo(a.count);
      if (byCount != 0) return byCount;
      return a.targetLemma.compareTo(b.targetLemma);
    });

  final renderings = [
    for (final acc in sorted)
      SeptuagintRenderingGroup(
        targetForm: acc.targetForm,
        targetLemma: acc.targetLemma,
        count: acc.count,
        share: totalAttestations == 0 ? 0.0 : acc.count / totalAttestations,
        editorialCount: acc.editorialCount,
        automaticCount: acc.automaticCount,
        cooccurrenceCount: acc.cooccurrenceCount,
        attestations: List<SeptuagintAttestation>.unmodifiable(acc.attestations),
      ),
  ];

  return SeptuagintCorrespondenceResult(
    query: trimmed,
    direction: direction,
    hebrewEditionId: hebrew.info.id,
    greekEditionId: greek.info.id,
    hebrewAttribution: hebrew.info.attribution.isNotEmpty
        ? hebrew.info.attribution
        : hebrew.info.title,
    greekAttribution: greek.info.attribution.isNotEmpty ? greek.info.attribution : greek.info.title,
    hebrewLicence: hebrew.info.licence.id,
    greekLicence: greek.info.licence.id,
    totalMatchedPassages: sourceMatches.length,
    alignedPassages: alignedPassages,
    unmatchedPassages: unmatchedPassages,
    divergentPassages: divergentPassages,
    renderings: List<SeptuagintRenderingGroup>.unmodifiable(renderings),
  );
}

SeptuagintCorrespondenceResult _emptyResult(
  String query,
  SeptuagintDirection direction,
  Pack hebrew,
  Pack greek,
) => SeptuagintCorrespondenceResult(
  query: query,
  direction: direction,
  hebrewEditionId: hebrew.info.id,
  greekEditionId: greek.info.id,
  hebrewAttribution: hebrew.info.attribution.isNotEmpty
      ? hebrew.info.attribution
      : hebrew.info.title,
  greekAttribution: greek.info.attribution.isNotEmpty ? greek.info.attribution : greek.info.title,
  hebrewLicence: hebrew.info.licence.id,
  greekLicence: greek.info.licence.id,
  totalMatchedPassages: 0,
  alignedPassages: 0,
  unmatchedPassages: 0,
  divergentPassages: 0,
  renderings: const [],
);

Map<int, Set<int>> _matchingTokensByPassage(Pack pack, String query) {
  final matches = <int, Set<int>>{};
  if (isStrongNumber(query)) {
    final matcher = strongMatcher(query);
    final strongs = pack.layer('strong');
    if (matcher != null && strongs != null) {
      for (var t = 0; t < pack.tokenCount; t++) {
        final value = strongs.value(t);
        if (value.isNotEmpty && matcher(value)) {
          (matches[pack.passageOf(t)] ??= {}).add(t);
        }
      }
      return matches;
    }
  }

  final lang = pack.info.language;
  final wanted = fold(query, lang);
  if (wanted.isEmpty) return matches;

  final forms = pack.layer('text');
  final lemmas = pack.layer('lemma~') ?? pack.layer('lemma');
  final foldedCache = <String, String>{};
  String norm(String value) => foldedCache[value] ??= fold(value, lang);

  for (var t = 0; t < pack.tokenCount; t++) {
    final form = forms?.value(t) ?? '';
    final lemma = lemmas?.value(t) ?? '';
    if ((lemma.isNotEmpty && norm(lemma) == wanted) || (form.isNotEmpty && norm(form) == wanted)) {
      (matches[pack.passageOf(t)] ??= {}).add(t);
    }
  }
  return matches;
}

List<SeptuagintDivergence> _combinedDivergences(String mtRef, String lxxRef) {
  final byId = <String, SeptuagintDivergence>{};
  for (final d in septuagintDivergencesForRef(mtRef, isLxx: false)) {
    byId[d.id] = d;
  }
  for (final d in septuagintDivergencesForRef(lxxRef, isLxx: true)) {
    byId[d.id] = d;
  }
  return List<SeptuagintDivergence>.unmodifiable(byId.values);
}

class _RenderingAccumulator {
  _RenderingAccumulator({required this.targetForm, required this.targetLemma});

  final String targetForm;
  final String targetLemma;
  int count = 0;
  int editorialCount = 0;
  int automaticCount = 0;
  int cooccurrenceCount = 0;
  final List<SeptuagintAttestation> attestations = [];

  void add(SeptuagintAttestation attestation, {required int maxAttestations}) {
    count++;
    switch (attestation.evidenceKind) {
      case SeptuagintEvidenceKind.editorialAligned:
        editorialCount++;
      case SeptuagintEvidenceKind.automaticAligned:
        automaticCount++;
      case SeptuagintEvidenceKind.verseCooccurrence:
        cooccurrenceCount++;
    }
    if (attestations.length < maxAttestations) {
      attestations.add(attestation);
    }
  }
}
