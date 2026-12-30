/// Combined cross-edition lemma concordance, verbatim quotation, and
/// lemma-based paraphrase search for evidence of textual dependence (`MED-33`).
///
/// Unifies:
/// 1. Cross-edition lemma/surface concordances ([searchLemmaConcordance]),
/// 2. Contiguous verbatim quotation extraction ([extractQuotationCandidates]),
/// 3. Non-contiguous content-lemma paraphrase detection with IDF-weighted
///    overlap ([extractParaphraseCandidates]), strictly marked as unreviewed
///    candidates ([QuotationReviewStatus.candidate]) distinct from editorial
///    or human-verified dependence.
///
/// Pure Dart, no `dart:io`.
library;

import 'dart:math' as math;

import 'fold.dart';
import 'pack.dart';
import 'quotation_candidates.dart';

/// Evidence tier for a proposed cross-edition textual dependence (`MED-33`).
enum DependenceEvidenceKind {
  /// Contiguous normalized token span matching a source passage verbatim.
  verbatimQuotation('Verbatim quotation'),

  /// Non-contiguous shared content-lemma overlap indicating a possible
  /// scholastic paraphrase or loose adaptation (unreviewed candidate).
  paraphraseCandidate('Paraphrase candidate (unreviewed)'),

  /// Explicit citation recorded in an edition's apparatus or human review.
  editorialCitation('Editorial citation');

  const DependenceEvidenceKind(this.label);

  final String label;
}

/// One cross-edition lemma concordance hit (`MED-33`).
class LemmaConcordanceHit {
  const LemmaConcordanceHit({
    required this.editionId,
    required this.editionTitle,
    required this.author,
    required this.language,
    required this.ref,
    required this.passageIndex,
    required this.matchedForms,
    required this.matchedLemmas,
    required this.excerpt,
    required this.attribution,
    required this.licence,
  });

  final String editionId;
  final String editionTitle;
  final String author;
  final String language;
  final String ref;
  final int passageIndex;
  final List<String> matchedForms;
  final List<String> matchedLemmas;
  final String excerpt;
  final String attribution;
  final String licence;

  Map<String, Object?> toJson() => {
    'editionId': editionId,
    'editionTitle': editionTitle,
    'author': author,
    'language': language,
    'ref': ref,
    'passageIndex': passageIndex,
    'matchedForms': matchedForms,
    'matchedLemmas': matchedLemmas,
    'excerpt': excerpt,
    'attribution': attribution,
    'licence': licence,
  };
}

/// A non-contiguous lemma-overlap paraphrase candidate connecting a citing
/// passage to a source passage (`MED-33`).
class ParaphraseCandidate {
  const ParaphraseCandidate({
    required this.citingEditionId,
    required this.citingRef,
    required this.citingExcerpt,
    required this.sourceEditionId,
    required this.sourceRef,
    required this.sourceExcerpt,
    required this.sharedLemmas,
    required this.containmentScore,
    required this.jaccardScore,
    required this.weightedScore,
    required this.citingAttribution,
    required this.sourceAttribution,
    required this.sourceLicence,
    this.evidenceKind = DependenceEvidenceKind.paraphraseCandidate,
    this.status = QuotationReviewStatus.candidate,
  });

  final String citingEditionId;
  final String citingRef;
  final String citingExcerpt;
  final String sourceEditionId;
  final String sourceRef;
  final String sourceExcerpt;
  final List<String> sharedLemmas;
  final double containmentScore;
  final double jaccardScore;
  final double weightedScore;
  final String citingAttribution;
  final String sourceAttribution;
  final String sourceLicence;
  final DependenceEvidenceKind evidenceKind;
  final QuotationReviewStatus status;

  int get sharedLemmaCount => sharedLemmas.length;

  String get pairKey => '$citingEditionId:$citingRef->$sourceEditionId:$sourceRef';

  ParaphraseCandidate copyWith({
    DependenceEvidenceKind? evidenceKind,
    QuotationReviewStatus? status,
  }) => ParaphraseCandidate(
    citingEditionId: citingEditionId,
    citingRef: citingRef,
    citingExcerpt: citingExcerpt,
    sourceEditionId: sourceEditionId,
    sourceRef: sourceRef,
    sourceExcerpt: sourceExcerpt,
    sharedLemmas: sharedLemmas,
    containmentScore: containmentScore,
    jaccardScore: jaccardScore,
    weightedScore: weightedScore,
    citingAttribution: citingAttribution,
    sourceAttribution: sourceAttribution,
    sourceLicence: sourceLicence,
    evidenceKind: evidenceKind ?? this.evidenceKind,
    status: status ?? this.status,
  );

  Map<String, Object?> toJson() => {
    'citingEditionId': citingEditionId,
    'citingRef': citingRef,
    'citingExcerpt': citingExcerpt,
    'sourceEditionId': sourceEditionId,
    'sourceRef': sourceRef,
    'sourceExcerpt': sourceExcerpt,
    'sharedLemmas': sharedLemmas,
    'sharedLemmaCount': sharedLemmaCount,
    'containmentScore': containmentScore,
    'jaccardScore': jaccardScore,
    'weightedScore': weightedScore,
    'citingAttribution': citingAttribution,
    'sourceAttribution': sourceAttribution,
    'sourceLicence': sourceLicence,
    'evidenceKind': evidenceKind.name,
    'status': status.name,
  };
}

/// Unified result combining cross-edition lemma concordances, verbatim
/// quotation candidates, and non-contiguous paraphrase candidates (`MED-33`).
class CombinedDependenceSearchResult {
  const CombinedDependenceSearchResult({
    required this.queries,
    required this.editionsSearched,
    required this.concordanceHits,
    required this.quotations,
    required this.paraphrases,
  });

  final List<String> queries;
  final int editionsSearched;
  final List<LemmaConcordanceHit> concordanceHits;
  final List<QuotationCandidate> quotations;
  final List<ParaphraseCandidate> paraphrases;

  Map<String, Object?> toJson() => {
    'queries': queries,
    'editionsSearched': editionsSearched,
    'concordanceHits': [for (final h in concordanceHits) h.toJson()],
    'quotations': [for (final q in quotations) q.toJson()],
    'paraphrases': [for (final p in paraphrases) p.toJson()],
  };
}

/// Searches across [editions] for passages matching [queries] by folded lemma
/// (`lemma~` / `lemma`) or folded surface form (`MED-33`).
///
/// When [matchAll] is `true`, a passage must match every non-empty query in
/// [queries]; when `false`, matching any query is sufficient.
List<LemmaConcordanceHit> searchLemmaConcordance(
  List<Pack> editions,
  List<String> queries, {
  bool matchAll = false,
  int maxHitsPerEdition = 100,
}) {
  final cleaned = [
    for (final q in queries)
      if (q.trim().isNotEmpty) q.trim(),
  ];
  if (cleaned.isEmpty || editions.isEmpty || maxHitsPerEdition <= 0) {
    return const [];
  }

  final hits = <LemmaConcordanceHit>[];
  for (final pack in editions) {
    final lang = pack.info.language;
    final wanted = [
      for (final q in cleaned)
        if (_cleanFold(q, lang).isNotEmpty) _cleanFold(q, lang),
    ];
    if (wanted.isEmpty) continue;
    final wantedSet = wanted.toSet();
    final forms = pack.layer('text');
    if (forms == null) continue;
    final lemmas = pack.layer('lemma~') ?? pack.layer('lemma');
    final normCache = <String, String>{};
    String norm(String v) => normCache[v] ??= _cleanFold(v, lang);

    var editionHits = 0;
    for (var p = 0; p < pack.refs.length && editionHits < maxHitsPerEdition; p++) {
      final matchedQueries = <String>{};
      final matchedForms = <String>{};
      final matchedLemmas = <String>{};
      for (var t = pack.start(p); t < pack.end(p); t++) {
        final form = forms.value(t);
        final lemma = lemmas?.value(t) ?? '';
        final nf = form.isNotEmpty ? norm(form) : '';
        final nl = lemma.isNotEmpty ? norm(lemma) : '';
        if (nl.isNotEmpty && wantedSet.contains(nl)) {
          matchedQueries.add(nl);
          if (form.isNotEmpty) matchedForms.add(form);
          matchedLemmas.add(lemma);
        } else if (nf.isNotEmpty && wantedSet.contains(nf)) {
          matchedQueries.add(nf);
          matchedForms.add(form);
          if (lemma.isNotEmpty) matchedLemmas.add(lemma);
        }
      }
      final ok = matchAll ? wantedSet.every(matchedQueries.contains) : matchedQueries.isNotEmpty;
      if (!ok) continue;
      editionHits++;
      hits.add(
        LemmaConcordanceHit(
          editionId: pack.info.id,
          editionTitle: pack.info.title,
          author: pack.info.author ?? '',
          language: lang,
          ref: pack.refs[p],
          passageIndex: p,
          matchedForms: List<String>.unmodifiable(matchedForms),
          matchedLemmas: List<String>.unmodifiable(matchedLemmas),
          excerpt: pack.passageText(p).trim(),
          attribution: pack.info.attribution.isNotEmpty ? pack.info.attribution : pack.info.title,
          licence: pack.info.licence.id,
        ),
      );
    }
  }
  return List<LemmaConcordanceHit>.unmodifiable(hits);
}

/// Detects non-contiguous content-lemma paraphrase candidates from [citing]
/// against [source] using IDF-weighted lemma overlap (`MED-33`).
///
/// Always labels candidates with [QuotationReviewStatus.candidate] and
/// [DependenceEvidenceKind.paraphraseCandidate] so automatic paraphrase
/// proposals remain strictly separated from verified citations.
List<ParaphraseCandidate> extractParaphraseCandidates(
  Pack citing,
  Pack source, {
  int minSharedLemmas = 3,
  double minContainment = 0.35,
  int minLemmaLength = 3,
  int maxCandidates = 200,
  Set<int>? restrictCitingPassages,
  Set<int>? restrictSourcePassages,
}) {
  if (minSharedLemmas <= 0 || maxCandidates <= 0) return const [];
  if (citing.refs.length == 0 || source.refs.length == 0) return const [];

  final citingBags = <int, Set<String>>{};
  for (var p = 0; p < citing.refs.length; p++) {
    if (restrictCitingPassages != null && !restrictCitingPassages.contains(p)) continue;
    final bag = _contentLemmas(citing, p, minLength: minLemmaLength);
    if (bag.length >= minSharedLemmas) citingBags[p] = bag;
  }
  if (citingBags.isEmpty) return const [];

  final sourceBags = <int, Set<String>>{};
  final sourceIndex = <String, List<int>>{};
  for (var p = 0; p < source.refs.length; p++) {
    if (restrictSourcePassages != null && !restrictSourcePassages.contains(p)) continue;
    final bag = _contentLemmas(source, p, minLength: minLemmaLength);
    if (bag.length < minSharedLemmas) continue;
    sourceBags[p] = bag;
    for (final lemma in bag) {
      (sourceIndex[lemma] ??= []).add(p);
    }
  }
  if (sourceBags.isEmpty) return const [];

  // Inverse document frequency over both editions so rare technical terms
  // outweigh ubiquitous content verbs.
  final docFreq = <String, int>{};
  for (final bag in citingBags.values) {
    for (final lemma in bag) {
      docFreq[lemma] = (docFreq[lemma] ?? 0) + 1;
    }
  }
  for (final bag in sourceBags.values) {
    for (final lemma in bag) {
      docFreq[lemma] = (docFreq[lemma] ?? 0) + 1;
    }
  }
  final totalDocs = citingBags.length + sourceBags.length;
  double idf(String lemma) => math.log((totalDocs + 1) / ((docFreq[lemma] ?? 0) + 1)) + 1.0;

  final citingAttr = citing.info.attribution.isNotEmpty
      ? citing.info.attribution
      : citing.info.title;
  final sourceAttr = source.info.attribution.isNotEmpty
      ? source.info.attribution
      : source.info.title;
  final sourceLic = source.info.licence.id;

  final candidates = <ParaphraseCandidate>[];
  for (final entry in citingBags.entries) {
    final cp = entry.key;
    final cBag = entry.value;
    final overlapCounts = <int, int>{};
    for (final lemma in cBag) {
      final postings = sourceIndex[lemma];
      if (postings == null) continue;
      for (final sp in postings) {
        if (identical(citing, source) && cp == sp) continue;
        overlapCounts[sp] = (overlapCounts[sp] ?? 0) + 1;
      }
    }
    if (overlapCounts.isEmpty) continue;

    for (final spEntry in overlapCounts.entries) {
      final sp = spEntry.key;
      final sharedCount = spEntry.value;
      if (sharedCount < minSharedLemmas) continue;
      final sBag = sourceBags[sp]!;
      final smaller = math.min(cBag.length, sBag.length);
      final containment = sharedCount / smaller;
      if (containment < minContainment) continue;

      final shared = [
        for (final lemma in cBag)
          if (sBag.contains(lemma)) lemma,
      ]..sort();
      final union = cBag.length + sBag.length - shared.length;
      final jaccard = union == 0 ? 0.0 : shared.length / union;

      var sharedWeight = 0.0;
      for (final lemma in shared) {
        sharedWeight += idf(lemma);
      }
      var cWeight = 0.0;
      for (final lemma in cBag) {
        cWeight += idf(lemma);
      }
      var sWeight = 0.0;
      for (final lemma in sBag) {
        sWeight += idf(lemma);
      }
      final minWeight = math.min(cWeight, sWeight);
      final weighted = minWeight == 0 ? 0.0 : (sharedWeight / minWeight).clamp(0.0, 1.0);

      candidates.add(
        ParaphraseCandidate(
          citingEditionId: citing.info.id,
          citingRef: citing.refs[cp],
          citingExcerpt: citing.passageText(cp).trim(),
          sourceEditionId: source.info.id,
          sourceRef: source.refs[sp],
          sourceExcerpt: source.passageText(sp).trim(),
          sharedLemmas: List<String>.unmodifiable(shared),
          containmentScore: containment,
          jaccardScore: jaccard,
          weightedScore: weighted,
          citingAttribution: citingAttr,
          sourceAttribution: sourceAttr,
          sourceLicence: sourceLic,
        ),
      );
    }
  }

  candidates.sort((a, b) {
    final byWeighted = b.weightedScore.compareTo(a.weightedScore);
    if (byWeighted != 0) return byWeighted;
    final byCount = b.sharedLemmaCount.compareTo(a.sharedLemmaCount);
    if (byCount != 0) return byCount;
    return a.pairKey.compareTo(b.pairKey);
  });

  if (candidates.length > maxCandidates) {
    return List<ParaphraseCandidate>.unmodifiable(candidates.sublist(0, maxCandidates));
  }
  return List<ParaphraseCandidate>.unmodifiable(candidates);
}

/// Combines cross-edition lemma concordance search with verbatim quotation and
/// paraphrase detection across [citingEditions] and [sourceEditions] (`MED-33`).
///
/// 1. Finds all lemma concordance hits for [queries] across all editions.
/// 2. Extracts contiguous verbatim quotations ([extractQuotationCandidates])
///    restricted to concordance-matched citing/source passages.
/// 3. Extracts non-contiguous lemma-overlap paraphrase candidates
///    ([extractParaphraseCandidates]) restricted to those passages, excluding
///    pairs already captured as verbatim quotations so each evidence tier stays
///    distinct and non-redundant.
CombinedDependenceSearchResult searchLemmaQuotationsAndParaphrases({
  required List<Pack> citingEditions,
  required List<Pack> sourceEditions,
  required List<String> queries,
  bool matchAllQueries = false,
  int minQuotationTokens = 4,
  int minParaphraseLemmas = 3,
  double minParaphraseContainment = 0.35,
  int minLemmaLength = 3,
  int maxHitsPerEdition = 100,
  int maxQuotationsPerPair = 100,
  int maxParaphrasesPerPair = 100,
}) {
  final allUnique = <String, Pack>{};
  for (final pack in [...citingEditions, ...sourceEditions]) {
    allUnique[pack.info.id] = pack;
  }
  final hits = searchLemmaConcordance(
    allUnique.values.toList(),
    queries,
    matchAll: matchAllQueries,
    maxHitsPerEdition: maxHitsPerEdition,
  );

  final passagesByEdition = <String, Set<int>>{};
  final refsByEdition = <String, Set<String>>{};
  for (final hit in hits) {
    (passagesByEdition[hit.editionId] ??= {}).add(hit.passageIndex);
    (refsByEdition[hit.editionId] ??= {}).add(hit.ref);
  }

  final quotations = <QuotationCandidate>[];
  final quotationPairs = <String>{};
  final paraphrases = <ParaphraseCandidate>[];

  for (final citing in citingEditions) {
    final citingPassages = passagesByEdition[citing.info.id];
    final citingRefs = refsByEdition[citing.info.id];
    if (citingPassages == null || citingPassages.isEmpty || citingRefs == null) continue;

    for (final source in sourceEditions) {
      if (citing.info.id == source.info.id) continue;
      final sourcePassages = passagesByEdition[source.info.id];
      final sourceRefs = refsByEdition[source.info.id];
      if (sourcePassages == null || sourcePassages.isEmpty || sourceRefs == null) continue;

      final pairQuotes = extractQuotationCandidates(
        citing,
        source,
        minSharedTokens: minQuotationTokens,
        maxCandidates: maxQuotationsPerPair,
      );
      for (final q in pairQuotes) {
        if (citingRefs.contains(q.citingRef) && sourceRefs.contains(q.sourceRef)) {
          quotations.add(q);
          quotationPairs.add(q.pairKey);
        }
      }

      final pairParaphrases = extractParaphraseCandidates(
        citing,
        source,
        minSharedLemmas: minParaphraseLemmas,
        minContainment: minParaphraseContainment,
        minLemmaLength: minLemmaLength,
        maxCandidates: maxParaphrasesPerPair,
        restrictCitingPassages: citingPassages,
        restrictSourcePassages: sourcePassages,
      );
      for (final p in pairParaphrases) {
        if (!quotationPairs.contains(p.pairKey)) {
          paraphrases.add(p);
        }
      }
    }
  }

  return CombinedDependenceSearchResult(
    queries: List<String>.unmodifiable(queries),
    editionsSearched: allUnique.length,
    concordanceHits: hits,
    quotations: List<QuotationCandidate>.unmodifiable(quotations),
    paraphrases: List<ParaphraseCandidate>.unmodifiable(paraphrases),
  );
}

Set<String> _contentLemmas(Pack pack, int passage, {required int minLength}) {
  final lang = pack.info.language;
  final forms = pack.layer('text');
  if (forms == null) return const {};
  final lemmas = pack.layer('lemma~') ?? pack.layer('lemma');
  final stops = _stopLemmasFor(lang);
  final out = <String>{};
  for (var t = pack.start(passage); t < pack.end(passage); t++) {
    final raw = switch (lemmas?.value(t)) {
      final String l when l.isNotEmpty => l,
      _ => forms.value(t),
    };
    final norm = _cleanFold(raw, lang);
    if (norm.length < minLength || stops.contains(norm)) continue;
    out.add(norm);
  }
  return out;
}

String _cleanFold(String value, String lang) => fold(value.replaceAll(_nonWord, ''), lang).trim();

final _nonWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

Set<String> _stopLemmasFor(String language) => switch (language) {
  'la' => _latinStopLemmas,
  'grc' => _greekStopLemmas,
  'en' => _englishStopLemmas,
  'ar' || 'arb' => _arabicStopLemmas,
  'he' || 'hbo' => _hebrewStopLemmas,
  _ => const {},
};

const Set<String> _latinStopLemmas = {
  'est',
  'sunt',
  'esse',
  'non',
  'cum',
  'per',
  'sed',
  'vel',
  'aut',
  'nec',
  'hoc',
  'haec',
  'hic',
  'ille',
  'illa',
  'illud',
  'qui',
  'quae',
  'quod',
  'quam',
  'quia',
  'quidem',
  'autem',
  'enim',
  'ergo',
  'igitur',
  'etiam',
  'tamen',
  'sicut',
  'unde',
  'vero',
  'pro',
  'sub',
  'inter',
};

const Set<String> _greekStopLemmas = {
  'και',
  'γαρ',
  'μεν',
  'ουν',
  'εισ',
  'την',
  'τον',
  'του',
  'τησ',
  'των',
  'τοισ',
  'ταισ',
  'αλλα',
  'ουκ',
  'ουχ',
  'οτι',
  'ειναι',
  'αυτοσ',
  'ουτοσ',
  'εκεινοσ',
  'δια',
  'κατα',
  'μετα',
  'παρα',
  'περι',
  'προσ',
  'υπο',
};

const Set<String> _englishStopLemmas = {
  'the',
  'and',
  'for',
  'that',
  'with',
  'this',
  'from',
  'not',
  'but',
  'are',
  'was',
  'were',
  'have',
  'has',
  'had',
  'which',
  'also',
  'into',
  'unto',
  'upon',
  'they',
  'their',
};

const Set<String> _arabicStopLemmas = {
  'علي',
  'الي',
  'عن',
  'التي',
  'الذي',
  'هذا',
  'هذه',
  'ذلك',
  'كان',
};

const Set<String> _hebrewStopLemmas = {'אשר', 'אתה', 'הוא', 'היא', 'אלה', 'הזה', 'הזאת', 'אמר'};
