/// Evidence-backed multilingual terminology concordance across Arabic,
/// Judaeo-Arabic, Hebrew, Ancient Greek, Latin, Persian, Classical Syriac,
/// Sanskrit, English, German, and French (`SCH-03`).
///
/// Pilots classical, medieval, and early-modern philosophical terminology
/// (starting with `العقل الفعّال` / `השכל הפועל` / `νοῦς ποιητικός` /
/// `intellectus agens`) while strictly separating reviewed concept
/// correspondences from unreviewed candidate attestations extracted from actual
/// installed [Pack] passages. Never fabricates citations.
///
/// Pure Dart, no `dart:io`.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'fold.dart';
import 'judaeo_arabic.dart';
import 'pack.dart';
import 'term_concordance_data_vm.dart'
    if (dart.library.js_interop) 'term_concordance_data_web.dart'
    as term_data;

/// Piloted classical, medieval, and early-modern philosophical terminology
/// registry across Arabic, Judaeo-Arabic, Hebrew, Ancient Greek, Latin,
/// Persian, Classical Syriac, Sanskrit, English, German, and French (`SCH-03`).
List<TermConcept> get pilotPhilosophicalTerms => term_data.pilotPhilosophicalTerms;

/// Whether the built-in philosophical terminology registry is loaded.
/// Always `true` on VM/native; becomes `true` on web once
/// [ensureTerminologyLoaded] completes.
bool get terminologyLoaded => term_data.terminologyLoaded;

/// Ensures the deferred philosophical terminology registry is loaded (no-op on VM).
Future<void> ensureTerminologyLoaded() => term_data.ensureTerminologyLoaded();

/// Review status of a terminology attestation or cross-language correspondence.
enum TermReviewStatus {
  /// Confirmed by a named human/scholarly review.
  reviewed,

  /// Directly attested in an editorial glossary or apparatus.
  editorial,

  /// Automatically matched candidate requiring scholarly review.
  candidate,
}

/// A canonical lexical expression for a concept in one language/script.
class TermExpression {
  const TermExpression({
    required this.language,
    required this.form,
    this.script = '',
    this.transliteration = '',
    this.variants = const [],
  });

  /// ISO 639 code (`ar`, `he`, `grc`, `la`, `fa`, `syc`, `sa`, `en`, `de`, `fr`).
  final String language;

  /// Canonical written form in its native script.
  final String form;

  /// Optional script code (e.g. `'Hebr'` for Judaeo-Arabic in Hebrew script).
  final String script;

  /// Optional scholarly transliteration (e.g. DMG for Arabic, IAST for Sanskrit).
  final String transliteration;

  /// Orthographic or morphological variants matched for this concept.
  final List<String> variants;

  List<String> get allForms => [form, ...variants];

  Map<String, Object?> toJson() => {
    'language': language,
    'form': form,
    if (script.isNotEmpty) 'script': script,
    if (transliteration.isNotEmpty) 'transliteration': transliteration,
    if (variants.isNotEmpty) 'variants': variants,
  };

  factory TermExpression.fromJson(Map<String, Object?> json) => TermExpression(
    language: json['language'] as String? ?? '',
    form: json['form'] as String? ?? '',
    script: json['script'] as String? ?? '',
    transliteration: json['transliteration'] as String? ?? '',
    variants: (json['variants'] as List? ?? const []).cast<String>(),
  );
}

/// A scholarly concept linking equivalent technical terms across languages.
class TermConcept {
  const TermConcept({
    required this.id,
    required this.label,
    required this.domain,
    required this.expressions,
    this.sense = '',
    this.ili = '',
    this.notes = '',
    this.loci = const [],
  });

  final String id;
  final String label;
  final String domain;
  final List<TermExpression> expressions;
  final String sense;
  final String ili;
  final String notes;

  /// Canonical primary-source loci where this concept is classically defined
  /// or debated (e.g. `Aristotle, De anima III.5`, `Ibn Sīnā, Ilāhiyyāt I.6`).
  final List<String> loci;

  /// Primary domain category before any `' / '` subdivision (e.g. `Metaphysics`).
  String get primaryDomain => domain.split('/').first.trim();

  /// Returns all expressions for [language] (normalizing `arb`→`ar`, `hbo`→`he`,
  /// `fas`→`fa`, `syr`→`syc`, `san`→`sa`, `deu`→`de`, `eng`→`en`, `fra`→`fr`).
  List<TermExpression> forLanguage(String language) {
    final norm = _normLang(language);
    return [
      for (final e in expressions)
        if (_normLang(e.language) == norm || (norm == 'jrb' && _normLang(e.language) == 'ar')) e,
    ];
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'domain': domain,
    'expressions': [for (final e in expressions) e.toJson()],
    if (sense.isNotEmpty) 'sense': sense,
    if (ili.isNotEmpty) 'ili': ili,
    if (notes.isNotEmpty) 'notes': notes,
    if (loci.isNotEmpty) 'loci': loci,
  };

  factory TermConcept.fromJson(Map<String, Object?> json) => TermConcept(
    id: json['id'] as String? ?? '',
    label: json['label'] as String? ?? '',
    domain: json['domain'] as String? ?? '',
    expressions: [
      for (final e in (json['expressions'] as List? ?? const []))
        TermExpression.fromJson((e as Map).cast<String, Object?>()),
    ],
    sense: json['sense'] as String? ?? '',
    ili: json['ili'] as String? ?? '',
    notes: json['notes'] as String? ?? '',
    loci: (json['loci'] as List? ?? const []).cast<String>(),
  );
}

/// An evidence-backed attestation of a [TermConcept] in a real passage of a
/// specific edition, carrying attribution, passage citation, review status,
/// and confidence.
class TermAttestation {
  const TermAttestation({
    required this.conceptId,
    required this.language,
    required this.matchedForm,
    required this.editionId,
    required this.editionTitle,
    required this.ref,
    required this.passageExcerpt,
    required this.attribution,
    required this.licence,
    required this.confidence,
    this.status = TermReviewStatus.candidate,
    this.sense = '',
    this.note = '',
  });

  final String conceptId;
  final String language;
  final String matchedForm;
  final String editionId;
  final String editionTitle;
  final String ref;
  final String passageExcerpt;
  final String attribution;
  final String licence;

  /// Confidence score in `[0.0, 1.0]`.
  final double confidence;
  final TermReviewStatus status;
  final String sense;
  final String note;

  Map<String, Object?> toJson() => {
    'conceptId': conceptId,
    'language': language,
    'matchedForm': matchedForm,
    'editionId': editionId,
    'editionTitle': editionTitle,
    'ref': ref,
    'passageExcerpt': passageExcerpt,
    'attribution': attribution,
    'licence': licence,
    'confidence': confidence,
    'status': status.name,
    if (sense.isNotEmpty) 'sense': sense,
    if (note.isNotEmpty) 'note': note,
  };

  factory TermAttestation.fromJson(Map<String, Object?> json) => TermAttestation(
    conceptId: json['conceptId'] as String? ?? '',
    language: json['language'] as String? ?? '',
    matchedForm: json['matchedForm'] as String? ?? '',
    editionId: json['editionId'] as String? ?? '',
    editionTitle: json['editionTitle'] as String? ?? '',
    ref: json['ref'] as String? ?? '',
    passageExcerpt: json['passageExcerpt'] as String? ?? '',
    attribution: json['attribution'] as String? ?? '',
    licence: json['licence'] as String? ?? '',
    confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
    status: TermReviewStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => TermReviewStatus.candidate,
    ),
    sense: json['sense'] as String? ?? '',
    note: json['note'] as String? ?? '',
  );
}

/// One philosophical concept matched inside a specific passage (`SCH-03`).
class PassageTermHit {
  const PassageTermHit({
    required this.concept,
    required this.matchedForm,
    required this.start,
    required this.end,
    required this.crossScript,
    this.viaLemma = false,
  });

  final TermConcept concept;
  final String matchedForm;
  final int start;
  final int end;
  final bool crossScript;

  /// True when matched through the pack's `lemma` layer rather than an exact
  /// surface spelling (e.g. inflected Greek `ἀληθείας` → lemma `ἀλήθεια`).
  final bool viaLemma;
}

/// Cross-edition terminology comparison for one philosophical concept at an
/// aligned passage reference (`SCH-03`), checking whether [targetForm] renders
/// [sourceForm] using a registered equivalent in the target language.
class TerminologyComparisonHit {
  const TerminologyComparisonHit({
    required this.conceptId,
    required this.conceptLabel,
    required this.domain,
    required this.ref,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.sourceForm,
    required this.targetForm,
    required this.sourceExcerpt,
    required this.targetExcerpt,
    required this.matched,
    this.sourceViaLemma = false,
    this.targetViaLemma = false,
  });

  final String conceptId;
  final String conceptLabel;
  final String domain;
  final String ref;
  final String sourceLanguage;
  final String targetLanguage;
  final String sourceForm;
  final String targetForm;
  final String sourceExcerpt;
  final String targetExcerpt;

  /// True when the aligned target passage attests a registered equivalent in
  /// [targetLanguage]; false when the target paraphrases, diverges, or omits it.
  final bool matched;
  final bool sourceViaLemma;
  final bool targetViaLemma;

  Map<String, Object?> toJson() => {
    'conceptId': conceptId,
    'conceptLabel': conceptLabel,
    'domain': domain,
    'ref': ref,
    'sourceLanguage': sourceLanguage,
    'targetLanguage': targetLanguage,
    'sourceForm': sourceForm,
    'targetForm': targetForm,
    'sourceExcerpt': sourceExcerpt,
    'targetExcerpt': targetExcerpt,
    'matched': matched,
    if (sourceViaLemma) 'sourceViaLemma': true,
    if (targetViaLemma) 'targetViaLemma': true,
  };
}

/// Evidence-backed multilingual terminology concordance.
class TerminologyConcordance {
  TerminologyConcordance({List<TermConcept>? concepts, List<TermAttestation>? attestations})
    : concepts = List<TermConcept>.unmodifiable(concepts ?? pilotPhilosophicalTerms),
      _attestations = List<TermAttestation>.from(attestations ?? const []);

  final List<TermConcept> concepts;
  final List<TermAttestation> _attestations;

  /// Distinct primary domains across [concepts], sorted alphabetically.
  List<String> get domains => ({
    for (final c in concepts)
      if (c.primaryDomain.isNotEmpty) c.primaryDomain,
  }.toList()..sort());

  /// Distinct normalized language codes covered across [concepts].
  List<String> get languages => [
    for (final lang in {
      for (final c in concepts)
        for (final e in c.expressions) _normLang(e.language),
    })
      lang,
  ];

  late final ({
    Map<String, Map<String, List<int>>> byLangFold,
    Map<String, List<int>> byJaKey,
    Map<String, List<int>> byMetaKey,
  })
  _lookupIndex = () {
    final byLangFold = <String, Map<String, List<int>>>{};
    final byJaKey = <String, List<int>>{};
    final byMetaKey = <String, List<int>>{};
    void addMeta(String raw, int i) {
      final k = fold(raw, 'en').trim();
      if (k.isEmpty) return;
      final list = byMetaKey[k] ??= <int>[];
      if (list.isEmpty || list.last != i) list.add(i);
    }

    for (var i = 0; i < concepts.length; i++) {
      final c = concepts[i];
      addMeta(c.id, i);
      addMeta(c.label, i);
      for (final expr in c.expressions) {
        final lang = _normLang(expr.language);
        final langMap = byLangFold[lang] ??= <String, List<int>>{};
        final isJaLang = lang == 'ar' || lang == 'he';
        if (expr.transliteration.isNotEmpty) {
          final cleaned = expr.transliteration.replaceAll(RegExp(r'\s*\([^)]*\)'), '');
          void addTranslit(String s) {
            addMeta(s, i);
            final alt = s
                .replaceAll('ǧ', 'j')
                .replaceAll('Ǧ', 'J')
                .replaceAll('š', 'sh')
                .replaceAll('Š', 'Sh')
                .replaceAll('ḫ', 'kh')
                .replaceAll('Ḫ', 'Kh')
                .replaceAll('ṛ', 'ri')
                .replaceAll('Ṛ', 'Ri')
                .replaceAll('ś', 'sh')
                .replaceAll('Ś', 'Sh')
                .replaceAll('ṣ', 'sh')
                .replaceAll('Ṣ', 'Sh');
            if (alt != s) addMeta(alt, i);
            final riOnly = s.replaceAll('ṛ', 'ri').replaceAll('Ṛ', 'Ri');
            if (riOnly != s && riOnly != alt) addMeta(riOnly, i);
          }

          addTranslit(cleaned);
          for (final part in cleaned.split(RegExp(r'\s*[/,;]\s*'))) {
            addTranslit(part);
          }
        }
        for (final form in expr.allForms) {
          final f = fold(form, lang);
          if (f.isNotEmpty) {
            final list = langMap[f] ??= <int>[];
            if (list.isEmpty || list.last != i) list.add(i);
          }
          if (isJaLang) {
            for (final key in judaeoArabicSearchKeys(form)) {
              final list = byJaKey[key] ??= <int>[];
              if (list.isEmpty || list.last != i) list.add(i);
            }
          }
        }
      }
    }
    return (byLangFold: byLangFold, byJaKey: byJaKey, byMetaKey: byMetaKey);
  }();

  final Map<String, List<({TermConcept concept, _TermMatcher matcher})>> _matchersByLang = {};

  List<({TermConcept concept, _TermMatcher matcher})> _matchersFor(String language) {
    final norm = _normLang(language);
    return _matchersByLang.putIfAbsent(norm, () {
      final out = <({TermConcept concept, _TermMatcher matcher})>[];
      for (final c in concepts) {
        final exprs = c.forLanguage(norm);
        if (exprs.isEmpty) continue;
        final matcher = _TermMatcher(exprs, norm);
        if (!matcher.isEmpty) out.add((concept: c, matcher: matcher));
      }
      return out;
    });
  }

  List<TermAttestation> get attestations => List<TermAttestation>.unmodifiable(_attestations);

  /// Records a verified or candidate attestation.
  void addAttestation(TermAttestation attestation) => _attestations.add(attestation);

  /// Finds matching concepts for a query in any supported language/script,
  /// including concept IDs, labels, scholarly transliterations, and
  /// cross-script Judaeo-Arabic ↔ Arabic normalization.
  List<TermConcept> lookup(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final index = _lookupIndex;
    final hitIndices = <int>{};
    final metaFold = fold(trimmed, 'en').trim();
    if (metaFold.isNotEmpty) {
      final ids = index.byMetaKey[metaFold];
      if (ids != null) hitIndices.addAll(ids);
    }
    for (final MapEntry(key: lang, value: foldedMap) in index.byLangFold.entries) {
      final qFold = fold(trimmed, lang);
      if (qFold.isNotEmpty) {
        final ids = foldedMap[qFold];
        if (ids != null) hitIndices.addAll(ids);
      }
    }
    if (index.byJaKey.isNotEmpty) {
      for (final key in judaeoArabicSearchKeys(trimmed)) {
        final ids = index.byJaKey[key];
        if (ids != null) hitIndices.addAll(ids);
      }
    }
    if (hitIndices.isEmpty) return const [];
    if (hitIndices.length == 1) return [concepts[hitIndices.first]];
    final sorted = hitIndices.toList()..sort();
    return [for (final i in sorted) concepts[i]];
  }

  /// Detects all philosophical [TermConcept]s occurring inside [passage] of
  /// [pack] in any supported language (`SCH-03`), returning matched spans
  /// ordered by position in the passage. When [pack] carries a `lemma` layer,
  /// inflected tokens whose lemma matches a registered expression are also
  /// detected (`viaLemma: true`) with their exact surface form.
  List<PassageTermHit> conceptsInPassage(Pack pack, int passage) {
    if (passage < 0 || passage >= pack.passageCount) return const [];
    final text = pack.passageText(passage);
    if (text.trim().isEmpty) return const [];
    final matchers = _matchersFor(pack.info.language);
    final hits = <PassageTermHit>[];
    final seenIds = <String>{};
    for (final entry in matchers) {
      final match = entry.matcher.find(text);
      if (match == null) continue;
      final (start, end, crossScript) = match;
      seenIds.add(entry.concept.id);
      hits.add(
        PassageTermHit(
          concept: entry.concept,
          matchedForm: text.substring(start, end),
          start: start,
          end: end,
          crossScript: crossScript,
        ),
      );
    }
    final lemmaLayer = pack.layer('lemma');
    final textLayer = pack.layer('text');
    if (lemmaLayer != null && textLayer != null) {
      final afterLayer = pack.layer('after');
      final from = pack.start(passage);
      final to = pack.end(passage);
      var offset = 0;
      for (var t = from; t < to; t++) {
        final surface = textLayer.value(t);
        final after = afterLayer?.value(t) ?? '';
        final lemma = lemmaLayer.value(t);
        if (lemma.isNotEmpty) {
          final start = text.indexOf(surface, offset);
          final pos = start >= 0 ? start : offset;
          final end = pos + surface.length;
          for (final c in conceptsForWord(surface, pack.info.language, lemma: lemma)) {
            if (!seenIds.add(c.id)) continue;
            hits.add(
              PassageTermHit(
                concept: c,
                matchedForm: surface,
                start: pos,
                end: end <= text.length ? end : text.length,
                crossScript: false,
                viaLemma: true,
              ),
            );
          }
          offset = end;
        } else {
          final start = text.indexOf(surface, offset);
          offset = (start >= 0 ? start : offset) + surface.length;
        }
        offset += after.length;
      }
    }
    hits.sort((a, b) => a.start.compareTo(b.start));
    return hits;
  }

  /// Compares philosophical terminology usage between [source] and an aligned
  /// [target] edition across shared passage references (or a specific [ref]).
  ///
  /// For every concept detected in [source], checks whether the aligned passage
  /// in [target] attests a registered equivalent in `target.info.language`.
  List<TerminologyComparisonHit> compareTerminology(Pack source, Pack target, {String? ref}) {
    final passages = (ref == null || ref.trim().isEmpty)
        ? [for (var i = 0; i < source.passageCount; i++) i]
        : source.find(ref.trim());
    final out = <TerminologyComparisonHit>[];
    for (final p in passages) {
      final srcRef = source.refs[p];
      final targetPassages = target.find(srcRef);
      if (targetPassages.isEmpty) continue;
      final srcHits = conceptsInPassage(source, p);
      if (srcHits.isEmpty) continue;
      final srcText = source.passageText(p);
      final tgtIndex = targetPassages.first;
      final tgtText = target.passageText(tgtIndex);
      final tgtByConcept = <String, PassageTermHit>{
        for (final tp in targetPassages)
          for (final th in conceptsInPassage(target, tp)) th.concept.id: th,
      };
      for (final hit in srcHits) {
        final tgtHit = tgtByConcept[hit.concept.id];
        out.add(
          TerminologyComparisonHit(
            conceptId: hit.concept.id,
            conceptLabel: hit.concept.label,
            domain: hit.concept.primaryDomain,
            ref: srcRef,
            sourceLanguage: source.info.language,
            targetLanguage: target.info.language,
            sourceForm: hit.matchedForm,
            targetForm: tgtHit?.matchedForm ?? '',
            sourceExcerpt: _excerpt(srcText, hit.start, hit.end),
            targetExcerpt: tgtHit != null
                ? _excerpt(tgtText, tgtHit.start, tgtHit.end)
                : _excerpt(tgtText, 0, tgtText.length > 160 ? 160 : tgtText.length),
            matched: tgtHit != null,
            sourceViaLemma: hit.viaLemma,
            targetViaLemma: tgtHit?.viaLemma ?? false,
          ),
        );
      }
    }
    return out;
  }

  /// Picks the canonical [TermExpression] for [langSpec] (supporting script-qualified
  /// tags like `ar-Hebr` or `jrb` as well as plain ISO codes like `ar`, `grc`, `sa`).
  static TermExpression? _expressionForSpec(TermConcept concept, String langSpec) {
    final trimmed = langSpec.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.toLowerCase() == 'jrb' || trimmed.toLowerCase() == 'ar-hebr') {
      return concept.expressions.where((e) => e.language == 'ar' && e.script == 'Hebr').firstOrNull;
    }
    final dash = trimmed.indexOf('-');
    final normLang = _normLang(dash > 0 ? trimmed.substring(0, dash) : trimmed);
    final script = dash > 0 ? trimmed.substring(dash + 1) : '';
    for (final e in concept.expressions) {
      if (_normLang(e.language) == normLang &&
          (script.isEmpty ? e.script.isEmpty : e.script.toLowerCase() == script.toLowerCase())) {
        return e;
      }
    }
    return concept.forLanguage(normLang).firstOrNull;
  }

  /// Builds cross-language study flashcards (`SCH-03` × `LEARN`) for every
  /// concept that carries both [sourceLanguage] and [targetLanguage]
  /// (accepting `ar`, `ar-Hebr`/`jrb`, `he`, `grc`, `la`, `fa`, `syc`, `sa`,
  /// `en`, `de`, `fr`), optionally filtered by [domain].
  List<TermFlashcard> buildFlashcards({
    required String sourceLanguage,
    required String targetLanguage,
    String? domain,
  }) {
    final dom = (domain ?? '').trim().toLowerCase();
    final out = <TermFlashcard>[];
    for (final c in concepts) {
      if (dom.isNotEmpty && !c.domain.toLowerCase().contains(dom)) continue;
      final src = _expressionForSpec(c, sourceLanguage);
      final tgt = _expressionForSpec(c, targetLanguage);
      if (src == null || tgt == null) continue;
      out.add(
        TermFlashcard(
          conceptId: c.id,
          label: c.label,
          domain: c.primaryDomain,
          sense: c.sense,
          loci: c.loci,
          sourceLanguage: src.language,
          sourceScript: src.script,
          sourceForm: src.form,
          sourceTransliteration: src.transliteration,
          targetLanguage: tgt.language,
          targetScript: tgt.script,
          targetForm: tgt.form,
          targetTransliteration: tgt.transliteration,
        ),
      );
    }
    return out;
  }

  /// Scans an entire [pack] and builds a ranked philosophical concept profile:
  /// total occurrences per concept, primary domain totals, and sample passage
  /// references (up to [maxRefsPerConcept] per concept).
  WorkTermProfile profileWork(Pack pack, {int maxRefsPerConcept = 5}) {
    final counts = <String, int>{};
    final conceptsById = <String, TermConcept>{};
    final refsById = <String, List<String>>{};
    final matchedForms = <String, Set<String>>{};
    var passagesWithTerms = 0;

    final pairCounts = <String, int>{};
    final pairRefs = <String, List<String>>{};
    final pairIds = <String, (String, String)>{};

    for (var p = 0; p < pack.passageCount; p++) {
      final hits = conceptsInPassage(pack, p);
      if (hits.isEmpty) continue;
      passagesWithTerms++;
      final ref = pack.refs[p];
      final uniqueIds = <String>[];
      for (final h in hits) {
        final id = h.concept.id;
        conceptsById[id] = h.concept;
        counts[id] = (counts[id] ?? 0) + 1;
        final refs = refsById.putIfAbsent(id, () => <String>[]);
        if (refs.length < maxRefsPerConcept) refs.add(ref);
        (matchedForms[id] ??= <String>{}).add(h.matchedForm);
        if (!uniqueIds.contains(id)) uniqueIds.add(id);
      }
      uniqueIds.sort();
      for (var i = 0; i < uniqueIds.length; i++) {
        for (var j = i + 1; j < uniqueIds.length; j++) {
          final a = uniqueIds[i], b = uniqueIds[j];
          final key = '$a|$b';
          pairIds[key] = (a, b);
          pairCounts[key] = (pairCounts[key] ?? 0) + 1;
          final pRefs = pairRefs.putIfAbsent(key, () => <String>[]);
          if (pRefs.length < maxRefsPerConcept) pRefs.add(ref);
        }
      }
    }

    final domainCounts = <String, int>{};
    final entries = <WorkTermProfileEntry>[];
    for (final MapEntry(key: id, value: count) in counts.entries) {
      final c = conceptsById[id]!;
      domainCounts[c.primaryDomain] = (domainCounts[c.primaryDomain] ?? 0) + count;
      entries.add(
        WorkTermProfileEntry(
          conceptId: id,
          label: c.label,
          domain: c.primaryDomain,
          passageCount: count,
          sampleRefs: refsById[id] ?? const [],
          matchedForms: (matchedForms[id] ?? const <String>{}).toList(),
        ),
      );
    }
    entries.sort((a, b) {
      final cmp = b.passageCount.compareTo(a.passageCount);
      return cmp != 0 ? cmp : a.label.compareTo(b.label);
    });
    final coOccurrences = <ConceptCoOccurrence>[
      for (final MapEntry(key: key, value: count) in pairCounts.entries)
        ConceptCoOccurrence(
          firstConceptId: pairIds[key]!.$1,
          firstLabel: conceptsById[pairIds[key]!.$1]!.label,
          secondConceptId: pairIds[key]!.$2,
          secondLabel: conceptsById[pairIds[key]!.$2]!.label,
          sharedPassageCount: count,
          sampleRefs: pairRefs[key] ?? const [],
        ),
    ];
    coOccurrences.sort((a, b) {
      final cmp = b.sharedPassageCount.compareTo(a.sharedPassageCount);
      if (cmp != 0) return cmp;
      final c1 = a.firstLabel.compareTo(b.firstLabel);
      return c1 != 0 ? c1 : a.secondLabel.compareTo(b.secondLabel);
    });
    return WorkTermProfile(
      editionId: pack.info.id,
      editionTitle: pack.info.title,
      language: pack.info.language,
      totalPassages: pack.passageCount,
      passagesWithTerms: passagesWithTerms,
      domainCounts: domainCounts,
      entries: entries,
      coOccurrences: coOccurrences.take(25).toList(),
    );
  }

  /// Returns top pairs of philosophical concepts co-occurring inside the same
  /// passages of [pack], ordered by shared passage frequency (`SCH-03`).
  List<ConceptCoOccurrence> conceptCoOccurrences(Pack pack, {int limit = 25, int maxRefs = 5}) =>
      profileWork(pack, maxRefsPerConcept: maxRefs).coOccurrences.take(limit).toList();

  /// Aggregates philosophical concept frequencies, language coverage, domain
  /// distribution, and co-occurring concept clusters across a multilingual
  /// subcorpus [packs] (`SCH-03 × CAT-07`).
  CorpusTermProfile profileCorpus(List<Pack> packs, {int maxRefsPerConcept = 5}) {
    final editionIds = <String>[];
    final languages = <String>{};
    var totalPassages = 0;
    var passagesWithTerms = 0;

    final labelById = <String, String>{};
    final domainById = <String, String>{};
    final totalByConcept = <String, int>{};
    final countByEdition = <String, Map<String, int>>{};
    final langsByConcept = <String, Set<String>>{};
    final formsByConceptLang = <String, Map<String, Set<String>>>{};
    final domainCounts = <String, int>{};

    final pairCounts = <String, int>{};
    final pairLabels = <String, (String, String, String, String)>{};
    final pairRefs = <String, List<String>>{};

    for (final pack in packs) {
      final wp = profileWork(pack, maxRefsPerConcept: maxRefsPerConcept);
      editionIds.add(wp.editionId);
      if (wp.language.isNotEmpty) languages.add(wp.language);
      totalPassages += wp.totalPassages;
      passagesWithTerms += wp.passagesWithTerms;
      for (final MapEntry(key: dom, value: count) in wp.domainCounts.entries) {
        domainCounts[dom] = (domainCounts[dom] ?? 0) + count;
      }
      for (final e in wp.entries) {
        labelById[e.conceptId] = e.label;
        domainById[e.conceptId] = e.domain;
        totalByConcept[e.conceptId] = (totalByConcept[e.conceptId] ?? 0) + e.passageCount;
        (countByEdition[e.conceptId] ??= <String, int>{})[wp.editionId] = e.passageCount;
        if (wp.language.isNotEmpty) {
          (langsByConcept[e.conceptId] ??= <String>{}).add(wp.language);
          final langForms = (formsByConceptLang[e.conceptId] ??= <String, Set<String>>{});
          (langForms[wp.language] ??= <String>{}).addAll(e.matchedForms);
        }
      }
      for (final co in wp.coOccurrences) {
        final key = '${co.firstConceptId}|${co.secondConceptId}';
        pairCounts[key] = (pairCounts[key] ?? 0) + co.sharedPassageCount;
        pairLabels[key] = (co.firstConceptId, co.firstLabel, co.secondConceptId, co.secondLabel);
        final refs = pairRefs.putIfAbsent(key, () => <String>[]);
        for (final r in co.sampleRefs) {
          if (refs.length >= maxRefsPerConcept) break;
          refs.add('${wp.editionId}:$r');
        }
      }
    }

    final entries = <CorpusTermProfileEntry>[
      for (final id in totalByConcept.keys)
        CorpusTermProfileEntry(
          conceptId: id,
          label: labelById[id]!,
          domain: domainById[id]!,
          workCount: countByEdition[id]!.length,
          totalPassageCount: totalByConcept[id]!,
          languages: (langsByConcept[id] ?? const <String>{}).toList()..sort(),
          passageCountByEdition: Map<String, int>.unmodifiable(countByEdition[id]!),
          formsByLanguage: {
            for (final MapEntry(key: l, value: fs)
                in (formsByConceptLang[id] ?? const <String, Set<String>>{}).entries)
              l: fs.toList(),
          },
        ),
    ];
    entries.sort((a, b) {
      final wCmp = b.workCount.compareTo(a.workCount);
      if (wCmp != 0) return wCmp;
      final pCmp = b.totalPassageCount.compareTo(a.totalPassageCount);
      return pCmp != 0 ? pCmp : a.label.compareTo(b.label);
    });

    final coOccurrences = <ConceptCoOccurrence>[
      for (final MapEntry(key: key, value: count) in pairCounts.entries)
        ConceptCoOccurrence(
          firstConceptId: pairLabels[key]!.$1,
          firstLabel: pairLabels[key]!.$2,
          secondConceptId: pairLabels[key]!.$3,
          secondLabel: pairLabels[key]!.$4,
          sharedPassageCount: count,
          sampleRefs: pairRefs[key] ?? const [],
        ),
    ];
    coOccurrences.sort((a, b) {
      final cmp = b.sharedPassageCount.compareTo(a.sharedPassageCount);
      if (cmp != 0) return cmp;
      final c1 = a.firstLabel.compareTo(b.firstLabel);
      return c1 != 0 ? c1 : a.secondLabel.compareTo(b.secondLabel);
    });

    final sortedLangs = languages.toList()..sort();
    return CorpusTermProfile(
      editionIds: List<String>.unmodifiable(editionIds),
      languages: List<String>.unmodifiable(sortedLangs),
      totalPassages: totalPassages,
      passagesWithTerms: passagesWithTerms,
      domainCounts: Map<String, int>.unmodifiable(domainCounts),
      entries: List<CorpusTermProfileEntry>.unmodifiable(entries),
      coOccurrences: List<ConceptCoOccurrence>.unmodifiable(coOccurrences.take(25).toList()),
    );
  }

  /// Tracks how philosophical concepts rise and fall across [bins] contiguous
  /// passage slices of [pack] (`SCH-03 × DH`).
  ///
  /// When [conceptIds] is omitted, automatically selects the top [maxConcepts]
  /// most frequent philosophical concepts in [pack].
  ConceptProgression conceptProgression(
    Pack pack, {
    int bins = 8,
    int maxConcepts = 8,
    List<String>? conceptIds,
  }) {
    final total = pack.passageCount;
    if (total == 0) {
      return ConceptProgression(
        editionId: pack.info.id,
        editionTitle: pack.info.title,
        language: pack.info.language,
        totalPassages: 0,
        binLabels: const [],
        binSizes: const [],
        series: const [],
      );
    }
    final binCount = bins.clamp(1, total);
    final binLabels = <String>[];
    final binSizes = <int>[];
    final binOfPassage = List<int>.filled(total, 0);
    for (var b = 0; b < binCount; b++) {
      final start = (b * total) ~/ binCount;
      final end = ((b + 1) * total) ~/ binCount;
      final size = end - start;
      binSizes.add(size);
      final firstRef = pack.refs[start];
      final lastRef = size > 1 ? pack.refs[end - 1] : firstRef;
      binLabels.add(firstRef == lastRef ? firstRef : '$firstRef–$lastRef');
      for (var p = start; p < end; p++) {
        binOfPassage[p] = b;
      }
    }

    final countsByConcept = <String, List<int>>{};
    final totalByConcept = <String, int>{};
    final metaByConcept = <String, TermConcept>{};
    final allowed = conceptIds == null || conceptIds.isEmpty ? null : conceptIds.toSet();
    for (var p = 0; p < total; p++) {
      final b = binOfPassage[p];
      final seen = <String>{};
      for (final hit in conceptsInPassage(pack, p)) {
        final cid = hit.concept.id;
        if (allowed != null && !allowed.contains(cid)) continue;
        if (!seen.add(cid)) continue;
        metaByConcept[cid] = hit.concept;
        final arr = countsByConcept.putIfAbsent(cid, () => List<int>.filled(binCount, 0));
        arr[b]++;
        totalByConcept[cid] = (totalByConcept[cid] ?? 0) + 1;
      }
    }

    final orderedIds = totalByConcept.keys.toList()
      ..sort((a, b) {
        final cmp = totalByConcept[b]!.compareTo(totalByConcept[a]!);
        return cmp != 0 ? cmp : metaByConcept[a]!.label.compareTo(metaByConcept[b]!.label);
      });
    final selectedIds = allowed != null ? orderedIds : orderedIds.take(maxConcepts).toList();

    final series = <ConceptProgressionSeries>[
      for (final cid in selectedIds)
        ConceptProgressionSeries(
          conceptId: cid,
          label: metaByConcept[cid]!.label,
          domain: metaByConcept[cid]!.primaryDomain,
          totalPassages: totalByConcept[cid]!,
          binCounts: List<int>.unmodifiable(countsByConcept[cid]!),
        ),
    ];

    return ConceptProgression(
      editionId: pack.info.id,
      editionTitle: pack.info.title,
      language: pack.info.language,
      totalPassages: total,
      binLabels: List<String>.unmodifiable(binLabels),
      binSizes: List<int>.unmodifiable(binSizes),
      series: List<ConceptProgressionSeries>.unmodifiable(series),
    );
  }

  /// Builds an edition × concept frequency matrix across [packs] for
  /// comparative stylometry, correspondence analysis, and Digital Humanities
  /// corpus tables (`SCH-03 × DH`).
  ///
  /// When [domain] is non-empty, restricts columns to concepts whose primary or
  /// full domain contains [domain] (case-insensitive). When [maxConcepts] > 0,
  /// retains only the top [maxConcepts] columns by corpus passage total.
  ConceptMatrix conceptMatrix(List<Pack> packs, {String? domain, int maxConcepts = 0}) {
    final domFilter = (domain ?? '').trim().toLowerCase();
    final profiles = <WorkTermProfile>[for (final p in packs) profileWork(p, maxRefsPerConcept: 1)];
    final totalByConcept = <String, int>{};
    final labelByConcept = <String, String>{};
    final domainByConcept = <String, String>{};
    final perEditionCounts = <Map<String, int>>[];

    for (final wp in profiles) {
      final counts = <String, int>{};
      for (final e in wp.entries) {
        if (domFilter.isNotEmpty && !e.domain.toLowerCase().contains(domFilter)) continue;
        counts[e.conceptId] = e.passageCount;
        totalByConcept[e.conceptId] = (totalByConcept[e.conceptId] ?? 0) + e.passageCount;
        labelByConcept[e.conceptId] = e.label;
        domainByConcept[e.conceptId] = e.domain;
      }
      perEditionCounts.add(counts);
    }

    final orderedIds = totalByConcept.keys.toList()
      ..sort((a, b) {
        final cmp = totalByConcept[b]!.compareTo(totalByConcept[a]!);
        return cmp != 0 ? cmp : labelByConcept[a]!.compareTo(labelByConcept[b]!);
      });
    final selectedIds = maxConcepts > 0 ? orderedIds.take(maxConcepts).toList() : orderedIds;

    final rows = <ConceptMatrixRow>[
      for (var i = 0; i < profiles.length; i++)
        ConceptMatrixRow(
          editionId: profiles[i].editionId,
          editionTitle: profiles[i].editionTitle,
          language: profiles[i].language,
          totalPassages: profiles[i].totalPassages,
          counts: List<int>.unmodifiable([
            for (final cid in selectedIds) perEditionCounts[i][cid] ?? 0,
          ]),
        ),
    ];

    return ConceptMatrix(
      conceptIds: List<String>.unmodifiable(selectedIds),
      conceptLabels: List<String>.unmodifiable([
        for (final cid in selectedIds) labelByConcept[cid]!,
      ]),
      conceptDomains: List<String>.unmodifiable([
        for (final cid in selectedIds) domainByConcept[cid]!,
      ]),
      rows: List<ConceptMatrixRow>.unmodifiable(rows),
    );
  }

  /// Returns all philosophical concepts matching a tapped [word] (and optional
  /// [lemma]) in [language] (`SCH-03`).
  List<TermConcept> conceptsForWord(String word, String language, {String? lemma}) {
    final norm = _normLang(language);
    final index = _lookupIndex;
    final foldedMap = index.byLangFold[norm];
    final hitIndices = <int>{};
    for (final raw in [word, if (lemma != null && lemma.isNotEmpty) lemma]) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      if (foldedMap != null) {
        final f = fold(trimmed, norm);
        if (f.isNotEmpty) {
          for (final stem in _TermMatcher._semiticStemCandidates(f, norm)) {
            final ids = foldedMap[stem];
            if (ids != null) hitIndices.addAll(ids);
          }
        }
      }
      if (norm == 'ar' || norm == 'he' || norm == 'jrb') {
        final f = fold(trimmed, norm);
        for (final stem in _TermMatcher._semiticStemCandidates(f, norm)) {
          for (final key in judaeoArabicSearchKeys(stem)) {
            final ids = index.byJaKey[key];
            if (ids != null) hitIndices.addAll(ids);
          }
        }
      }
    }
    if (hitIndices.isEmpty) return const [];
    final sorted = hitIndices.toList()..sort();
    return [for (final i in sorted) concepts[i]];
  }

  /// Scans actual installed [packs] for real passage attestations of [concept],
  /// returning candidate [TermAttestation] records with exact edition ID,
  /// reference, passage excerpt, attribution, and licence.
  List<TermAttestation> extractAttestations(List<Pack> packs, TermConcept concept) {
    final found = <TermAttestation>[];
    for (final pack in packs) {
      if (pack.passageCount == 0) continue;
      final packLang = _normLang(pack.info.language);
      final exprs = concept.forLanguage(packLang);
      if (exprs.isEmpty) continue;
      final matcher = _TermMatcher(exprs, packLang);
      if (matcher.isEmpty) continue;
      final candidates = _candidatePassages(pack, matcher);
      if (candidates != null) {
        for (final p in candidates) {
          _recordIfMatched(pack, p, concept, matcher, found);
        }
      } else {
        for (var p = 0; p < pack.passageCount; p++) {
          _recordIfMatched(pack, p, concept, matcher, found);
        }
      }
    }
    return found;
  }

  static void _recordIfMatched(
    Pack pack,
    int p,
    TermConcept concept,
    _TermMatcher matcher,
    List<TermAttestation> out,
  ) {
    final text = pack.passageText(p);
    final match = matcher.find(text);
    if (match == null) return;
    final (start, end, crossScript) = match;
    out.add(
      TermAttestation(
        conceptId: concept.id,
        language: pack.info.language,
        matchedForm: text.substring(start, end),
        editionId: pack.info.id,
        editionTitle: pack.info.title,
        ref: pack.refs[p],
        passageExcerpt: _excerpt(text, start, end),
        attribution: pack.info.attribution,
        licence: pack.info.licence.id,
        confidence: crossScript ? 0.75 : 0.9,
        status: TermReviewStatus.candidate,
        sense: concept.sense,
        note: crossScript ? 'Matched via reversible Judaeo-Arabic script key' : '',
      ),
    );
  }

  /// Returns all recorded attestations for [conceptId], optionally filtered by
  /// [language] or [status].
  List<TermAttestation> attestationsFor(
    String conceptId, {
    String? language,
    TermReviewStatus? status,
  }) {
    final norm = language == null ? null : _normLang(language);
    return [
      for (final a in _attestations)
        if (a.conceptId == conceptId &&
            (norm == null || _normLang(a.language) == norm) &&
            (status == null || a.status == status))
          a,
    ];
  }

  Map<String, Object?> toJson() => {
    'concepts': [for (final c in concepts) c.toJson()],
    'attestations': [for (final a in _attestations) a.toJson()],
  };

  factory TerminologyConcordance.fromJson(Map<String, Object?> json) => TerminologyConcordance(
    concepts: [
      for (final c in (json['concepts'] as List? ?? const []))
        TermConcept.fromJson((c as Map).cast<String, Object?>()),
    ],
    attestations: [
      for (final a in (json['attestations'] as List? ?? const []))
        TermAttestation.fromJson((a as Map).cast<String, Object?>()),
    ],
  );
}

final _langSep = RegExp(r'[-_]');

// A non-empty `after` gap can alter or bridge `_TermMatcher._words` matches
// only if it contains a letter/mark/digit or consists purely of word-internal
// joiners (`'`, `’`, `\u05be`) that connect directly to the next token.
final _afterCanJoin = RegExp(r"[\p{L}\p{M}\p{N}]|^['’\u05be]+$", unicode: true);

/// Returns sorted, deduplicated candidate passages in [pack] that could match
/// [matcher] using the indexed `text` (and `word`, if split clitics exist)
/// vocabulary, or `null` if a safe fallback to scanning every passage is needed.
List<int>? _candidatePassages(Pack pack, _TermMatcher matcher) {
  final textLayer = pack.layer('text');
  final afterLayer = pack.layer('after');
  if (textLayer == null || !textLayer.indexed || afterLayer == null) return null;

  final afterTerms = afterLayer.terms;
  for (var i = 0; i < afterTerms.length; i++) {
    final gap = afterTerms[i];
    if (gap.isNotEmpty && _afterCanJoin.hasMatch(gap)) return null;
  }

  Layer? wordLayer;
  if (pack.hasLayer('word')) {
    if (pack.info.references == 'lexicon' ||
        familyOf(pack.info.language) != familyOf(matcher.language)) {
      return null;
    }
    wordLayer = pack.layer('word');
    if (wordLayer == null || !wordLayer.indexed) return null;
  }

  final candidates = <int>{};
  void collectFrom(Layer layer) {
    final terms = layer.terms;
    final matchedIds = <int>[];
    var maxCount = 0;
    for (var id = 0; id < terms.length; id++) {
      if (!matcher.termMatchesFirstWord(terms[id])) continue;
      final c = layer.count(id);
      if (c <= 0) continue;
      matchedIds.add(id);
      if (c > maxCount) maxCount = c;
    }
    if (matchedIds.isEmpty) return;
    final buf = Uint32List(maxCount);
    for (final id in matchedIds) {
      final written = layer.positions(id, buf, 0);
      var lastEnd = -1;
      for (var i = 0; i < written; i++) {
        final tok = buf[i];
        if (tok < lastEnd) continue;
        final p = pack.passageOf(tok);
        lastEnd = pack.end(p);
        candidates.add(p);
      }
      if (candidates.length == pack.passageCount) return;
    }
  }

  collectFrom(textLayer);
  if (wordLayer != null && candidates.length < pack.passageCount) {
    collectFrom(wordLayer);
  }
  if (candidates.isEmpty) return const [];
  if (candidates.length == 1) return [candidates.first];
  return candidates.toList()..sort();
}

String _normLang(String raw) {
  final base = raw.trim().toLowerCase().split(_langSep).first;
  return switch (base) {
    'arb' || 'ara' => 'ar',
    'hbo' || 'heb' => 'he',
    'lat' => 'la',
    'ell' || 'gre' => 'grc',
    'fas' || 'per' => 'fa',
    'syr' => 'syc',
    'san' => 'sa',
    'deu' || 'ger' || 'gmh' => 'de',
    'eng' || 'enm' => 'en',
    'fra' || 'fre' || 'frm' || 'fro' => 'fr',
    _ => base,
  };
}

/// Precompute variants for the expression only. Each hit retains offsets into
/// the unmodified source, even when folding removed marks or expanded ligatures.
class _TermMatcher {
  _TermMatcher(List<TermExpression> expressions, this.language) {
    for (final expression in expressions) {
      for (final form in expression.allForms) {
        final phrase = form.trim().replaceAll(_spaces, ' ');
        if (phrase.isEmpty) continue;
        final keys = judaeoArabicSearchForms(phrase, targetLanguage: language);
        for (final key in keys) {
          if (key.isEmpty) continue;
          final words = key.split(' ');
          final widths = _lengths[words.first] ??= {};
          widths.add(words.length);
          if (key == keys.first) {
            _direct.add(key);
          } else {
            _converted.add(key);
          }
        }
      }
    }
  }

  final String language;
  final _direct = <String>{};
  final _converted = <String>{};
  final _lengths = <String, Set<int>>{};
  static final _spaces = RegExp(r'\s+');
  static final _words = RegExp(
    r"[\p{L}\p{M}\p{N}]+(?:['’\u05be][\p{L}\p{M}\p{N}]+)*",
    unicode: true,
  );

  bool get isEmpty => _lengths.isEmpty;

  static Iterable<String> _semiticStemCandidates(String folded, String language) sync* {
    yield folded;
    if (folded.length < 3) return;
    final seen = <String>{folded};
    bool ok(String s) => s.length >= 2 && seen.add(s);
    if (language == 'ar' || language == 'jrb') {
      const singles = {'و', 'ف', 'ب', 'ك', 'ل'};
      const doubles = {'وب', 'وك', 'ول', 'فب', 'فك', 'فل'};
      if (folded.startsWith('لل') && folded.length >= 4) {
        final al = 'ال${folded.substring(2)}';
        if (ok(al)) yield al;
      }
      if (folded.length >= 4 && singles.contains(folded[0])) {
        final s = folded.substring(1);
        if (s.length >= 3 && ok(s)) yield s;
      }
      if (folded.length >= 5 && doubles.contains(folded.substring(0, 2))) {
        final s = folded.substring(2);
        if (s.length >= 3 && ok(s)) yield s;
      }
    }
    if (language == 'he' || language == 'jrb') {
      const singles = {'ו', 'ב', 'כ', 'ל', 'מ', 'ה', 'ש'};
      const doubles = {'וב', 'וכ', 'ול', 'ומ', 'וה', 'וש', 'שב', 'שכ', 'של', 'שמ', 'שה'};
      if (folded.length >= 3 && singles.contains(folded[0])) {
        final s = folded.substring(1);
        if (ok(s)) yield s;
      }
      if (folded.length >= 4 && doubles.contains(folded.substring(0, 2))) {
        final s = folded.substring(2);
        if (ok(s)) yield s;
      }
    }
    if (language == 'syc') {
      const singles = {'ܘ', 'ܒ', 'ܕ', 'ܠ'};
      const doubles = {'ܘܒ', 'ܘܕ', 'ܘܠ'};
      if (folded.length >= 3 && singles.contains(folded[0])) {
        final s = folded.substring(1);
        if (ok(s)) yield s;
      }
      if (folded.length >= 4 && doubles.contains(folded.substring(0, 2))) {
        final s = folded.substring(2);
        if (ok(s)) yield s;
      }
    }
  }

  /// Whether [term] contains any word matching a possible phrase start.
  bool termMatchesFirstWord(String term) {
    if (term.isEmpty) return false;
    var asciiAlnum = true;
    for (var i = 0; i < term.length; i++) {
      final c = term.codeUnitAt(i);
      if (!((c >= 0x61 && c <= 0x7A) || (c >= 0x41 && c <= 0x5A) || (c >= 0x30 && c <= 0x39))) {
        asciiAlnum = false;
        break;
      }
    }
    if (asciiAlnum) return _lengths.containsKey(fold(term, language));
    for (final m in _words.allMatches(term)) {
      for (final stem in _semiticStemCandidates(fold(m[0]!, language), language)) {
        if (_lengths.containsKey(stem)) return true;
      }
    }
    return false;
  }

  (int, int, bool)? find(String text) {
    (int, int, bool)? alternative;
    final words = _words.allMatches(text).iterator;
    while (words.moveNext()) {
      final word = words.current;
      final firstFolded = fold(word[0]!, language);
      for (final stem in _semiticStemCandidates(firstFolded, language)) {
        final widths = _lengths[stem];
        if (widths == null) continue;
        // Only scan ahead after a possible first word. Punctuation between
        // terms cannot turn two separate sentences into an attestation.
        var end = word.end;
        for (var width = 1; ; width++) {
          if (widths.contains(width)) {
            final key = width == 1
                ? stem
                : '$stem ${fold(text.substring(word.end, end).trim().replaceAll(_spaces, ' '), language)}';
            if (_direct.contains(key)) return (word.start, end, false);
            if (_converted.contains(key)) alternative ??= (word.start, end, true);
          }
          if (!widths.any((n) => n > width)) break;
          final gap = _spaces.matchAsPrefix(text, end);
          if (gap == null) break;
          final next = _words.matchAsPrefix(text, gap.end);
          if (next == null) break;
          end = next.end;
        }
      }
    }
    return alternative;
  }
}

String _excerpt(String text, int start, int end) {
  const size = 240;
  if (text.length <= size) return text;
  final context = (size - (end - start)).clamp(0, size) ~/ 2;
  final left = (start - context).clamp(0, text.length - size);
  final right = (left + size).clamp(end, text.length);
  // Trim only at word boundaries, including for non-BMP letters.
  final from = left == 0 ? 0 : text.indexOf(_TermMatcher._spaces, left);
  final to = right == text.length ? right : text.lastIndexOf(_TermMatcher._spaces, right);
  final a = from < 0 || from > start ? start : from;
  final b = to < end ? end : to;
  return '${a == 0 ? '' : '…'}${text.substring(a, b).trim()}${b == text.length ? '' : '…'}';
}

String _tsvCell(String s) => s.replaceAll('\t', ' ').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();

/// Serializes [concepts] to a human-editable UTF-8 TSV table (`SCH-03`):
/// `id\tlabel\tdomain\tsense\tloci\texpressions`.
///
/// Expressions are formatted as `lang: form` or `lang-Script: form` (with
/// optional `|variant1|variant2`), separated by `; `.
String exportTermsTsv(List<TermConcept> concepts) {
  final out = StringBuffer('id\tlabel\tdomain\tsense\tloci\texpressions\n');
  for (final c in concepts) {
    final exprs = [
      for (final e in c.expressions)
        '${e.script.isEmpty ? e.language : '${e.language}-${e.script}'}: '
            '${[e.form, ...e.variants].join('|')}',
    ].join('; ');
    out.writeln(
      [
        _tsvCell(c.id),
        _tsvCell(c.label),
        _tsvCell(c.domain),
        _tsvCell(c.sense),
        _tsvCell(c.loci.join('; ')),
        _tsvCell(exprs),
      ].join('\t'),
    );
  }
  return out.toString();
}

/// Parses concepts from a UTF-8 TSV glossary created by [exportTermsTsv] or a
/// spreadsheet (`id\tlabel\tdomain\tsense\tloci\texpressions`, or compact 4-column
/// `id\tlabel\tdomain\texpressions`).
List<TermConcept> parseTermsTsv(String tsv) {
  final out = <TermConcept>[];
  final lines = const LineSplitter().convert(tsv);
  var first = true;
  for (final raw in lines) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final cols = raw.split('\t');
    if (first &&
        cols.isNotEmpty &&
        cols[0].trim().toLowerCase() == 'id' &&
        cols.length >= 2 &&
        cols[1].trim().toLowerCase() == 'label') {
      first = false;
      continue;
    }
    first = false;
    if (cols.length < 4) continue;
    final id = cols[0].trim();
    final label = cols[1].trim();
    final domain = cols[2].trim();
    final String sense;
    final List<String> loci;
    final String exprCol;
    if (cols.length >= 6) {
      sense = cols[3].trim();
      loci = [
        for (final l in cols[4].split(';'))
          if (l.trim().isNotEmpty) l.trim(),
      ];
      exprCol = cols[5];
    } else if (cols.length == 5) {
      sense = cols[3].trim();
      loci = const [];
      exprCol = cols[4];
    } else {
      sense = '';
      loci = const [];
      exprCol = cols[3];
    }
    final exprs = <TermExpression>[];
    for (final part in exprCol.split(';')) {
      final idx = part.indexOf(':');
      if (idx <= 0) continue;
      final langRaw = part.substring(0, idx).trim();
      final formsRaw = part.substring(idx + 1).trim();
      if (langRaw.isEmpty || formsRaw.isEmpty) continue;
      final forms = [
        for (final f in formsRaw.split('|'))
          if (f.trim().isNotEmpty) f.trim(),
      ];
      if (forms.isEmpty) continue;
      final dash = langRaw.indexOf('-');
      final language = dash > 0 ? langRaw.substring(0, dash).trim() : langRaw;
      final script = dash > 0 ? langRaw.substring(dash + 1).trim() : '';
      exprs.add(
        TermExpression(
          language: language,
          script: script,
          form: forms.first,
          variants: forms.length > 1 ? forms.sublist(1) : const [],
        ),
      );
    }
    if (id.isEmpty || label.isEmpty || exprs.isEmpty) continue;
    out.add(
      TermConcept(
        id: id,
        label: label,
        domain: domain.isEmpty ? 'Custom' : domain,
        sense: sense,
        loci: loci,
        expressions: exprs,
      ),
    );
  }
  return out;
}

/// Serializes [concepts] to full-fidelity pretty JSON (`SCH-03`).
String exportTermsJson(List<TermConcept> concepts) => const JsonEncoder.withIndent('  ').convert({
  'concepts': [for (final c in concepts) c.toJson()],
});

/// Parses concepts from JSON (`{"concepts": [...]}` or a bare JSON list `[...]`).
List<TermConcept> parseTermsJson(String source) {
  final decoded = jsonDecode(source);
  final List<Object?> items;
  if (decoded is List<Object?>) {
    items = decoded;
  } else if (decoded is Map<Object?, Object?> && decoded['concepts'] is List<Object?>) {
    items = decoded['concepts']! as List<Object?>;
  } else {
    throw const FormatException('Expected a JSON list or {"concepts": [...]} object.');
  }
  final out = <TermConcept>[];
  for (final item in items) {
    if (item is! Map<Object?, Object?>) continue;
    final c = TermConcept.fromJson(item.cast<String, Object?>());
    if (c.id.isNotEmpty && c.label.isNotEmpty && c.expressions.isNotEmpty) {
      out.add(c);
    }
  }
  return out;
}

/// Auto-detects JSON vs. TSV glossary text and parses [TermConcept] entries.
List<TermConcept> parseTermsAuto(String raw) {
  final trimmed = raw.trimLeft();
  if (trimmed.isEmpty) return const [];
  if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
    return parseTermsJson(trimmed);
  }
  return parseTermsTsv(raw);
}

/// Serializes cross-edition terminology comparison results to UTF-8 TSV.
String exportComparisonTsv(List<TerminologyComparisonHit> hits) {
  final out = StringBuffer(
    'ref\tconcept_id\tconcept\tdomain\tstatus\tsource_lang\tsource_form\ttarget_lang\ttarget_form\tsource_excerpt\ttarget_excerpt\n',
  );
  for (final h in hits) {
    out.writeln(
      [
        _tsvCell(h.ref),
        _tsvCell(h.conceptId),
        _tsvCell(h.conceptLabel),
        _tsvCell(h.domain),
        h.matched ? 'matched' : 'unmatched',
        _tsvCell(h.sourceLanguage),
        _tsvCell(h.sourceForm),
        _tsvCell(h.targetLanguage),
        _tsvCell(h.targetForm),
        _tsvCell(h.sourceExcerpt),
        _tsvCell(h.targetExcerpt),
      ].join('\t'),
    );
  }
  return out.toString();
}

/// One cross-language study flashcard generated from a [TermConcept] (`SCH-03` × `LEARN`).
class TermFlashcard {
  const TermFlashcard({
    required this.conceptId,
    required this.label,
    required this.domain,
    required this.sense,
    required this.loci,
    required this.sourceLanguage,
    required this.sourceScript,
    required this.sourceForm,
    required this.sourceTransliteration,
    required this.targetLanguage,
    required this.targetScript,
    required this.targetForm,
    required this.targetTransliteration,
  });

  final String conceptId;
  final String label;
  final String domain;
  final String sense;
  final List<String> loci;
  final String sourceLanguage;
  final String sourceScript;
  final String sourceForm;
  final String sourceTransliteration;
  final String targetLanguage;
  final String targetScript;
  final String targetForm;
  final String targetTransliteration;

  Map<String, Object?> toJson() => {
    'conceptId': conceptId,
    'label': label,
    'domain': domain,
    if (sense.isNotEmpty) 'sense': sense,
    if (loci.isNotEmpty) 'loci': loci,
    'sourceLanguage': sourceLanguage,
    if (sourceScript.isNotEmpty) 'sourceScript': sourceScript,
    'sourceForm': sourceForm,
    if (sourceTransliteration.isNotEmpty) 'sourceTransliteration': sourceTransliteration,
    'targetLanguage': targetLanguage,
    if (targetScript.isNotEmpty) 'targetScript': targetScript,
    'targetForm': targetForm,
    if (targetTransliteration.isNotEmpty) 'targetTransliteration': targetTransliteration,
  };
}

/// Frequency and sample passages for one philosophical concept inside a work.
class WorkTermProfileEntry {
  const WorkTermProfileEntry({
    required this.conceptId,
    required this.label,
    required this.domain,
    required this.passageCount,
    required this.sampleRefs,
    required this.matchedForms,
  });

  final String conceptId;
  final String label;
  final String domain;
  final int passageCount;
  final List<String> sampleRefs;
  final List<String> matchedForms;

  Map<String, Object?> toJson() => {
    'conceptId': conceptId,
    'label': label,
    'domain': domain,
    'passageCount': passageCount,
    'sampleRefs': sampleRefs,
    'matchedForms': matchedForms,
  };
}

/// Pair of philosophical concepts co-occurring in the same passages of a work
/// (`SCH-03`).
class ConceptCoOccurrence {
  const ConceptCoOccurrence({
    required this.firstConceptId,
    required this.firstLabel,
    required this.secondConceptId,
    required this.secondLabel,
    required this.sharedPassageCount,
    required this.sampleRefs,
  });

  final String firstConceptId;
  final String firstLabel;
  final String secondConceptId;
  final String secondLabel;
  final int sharedPassageCount;
  final List<String> sampleRefs;

  Map<String, Object?> toJson() => {
    'firstConceptId': firstConceptId,
    'firstLabel': firstLabel,
    'secondConceptId': secondConceptId,
    'secondLabel': secondLabel,
    'sharedPassageCount': sharedPassageCount,
    'sampleRefs': sampleRefs,
  };
}

/// Ranked philosophical concept index for an entire installed edition (`SCH-03`).
class WorkTermProfile {
  const WorkTermProfile({
    required this.editionId,
    required this.editionTitle,
    required this.language,
    required this.totalPassages,
    required this.passagesWithTerms,
    required this.domainCounts,
    required this.entries,
    this.coOccurrences = const [],
  });

  final String editionId;
  final String editionTitle;
  final String language;
  final int totalPassages;
  final int passagesWithTerms;
  final Map<String, int> domainCounts;
  final List<WorkTermProfileEntry> entries;
  final List<ConceptCoOccurrence> coOccurrences;

  Map<String, Object?> toJson() => {
    'editionId': editionId,
    'editionTitle': editionTitle,
    'language': language,
    'totalPassages': totalPassages,
    'passagesWithTerms': passagesWithTerms,
    'domainCounts': domainCounts,
    'entries': [for (final e in entries) e.toJson()],
    if (coOccurrences.isNotEmpty) 'coOccurrences': [for (final c in coOccurrences) c.toJson()],
  };
}

/// One shared philosophical concept appearing across two compared works,
/// potentially in completely different languages (`SCH-03`).
class SharedConceptEntry {
  const SharedConceptEntry({
    required this.conceptId,
    required this.label,
    required this.domain,
    required this.firstPassageCount,
    required this.secondPassageCount,
    required this.firstForms,
    required this.secondForms,
  });

  final String conceptId;
  final String label;
  final String domain;
  final int firstPassageCount;
  final int secondPassageCount;
  final List<String> firstForms;
  final List<String> secondForms;

  Map<String, Object?> toJson() => {
    'conceptId': conceptId,
    'label': label,
    'domain': domain,
    'firstPassageCount': firstPassageCount,
    'secondPassageCount': secondPassageCount,
    'firstForms': firstForms,
    'secondForms': secondForms,
  };
}

/// Cross-work philosophical vocabulary comparison between two [WorkTermProfile]s,
/// working across any pair of the 11 supported languages (`SCH-03`).
class WorkTermProfileComparison {
  const WorkTermProfileComparison({
    required this.firstEditionId,
    required this.firstTitle,
    required this.firstLanguage,
    required this.secondEditionId,
    required this.secondTitle,
    required this.secondLanguage,
    required this.jaccardSimilarity,
    required this.shared,
    required this.onlyInFirst,
    required this.onlyInSecond,
  });

  final String firstEditionId;
  final String firstTitle;
  final String firstLanguage;
  final String secondEditionId;
  final String secondTitle;
  final String secondLanguage;
  final double jaccardSimilarity;
  final List<SharedConceptEntry> shared;
  final List<WorkTermProfileEntry> onlyInFirst;
  final List<WorkTermProfileEntry> onlyInSecond;

  Map<String, Object?> toJson() => {
    'firstEditionId': firstEditionId,
    'firstTitle': firstTitle,
    'firstLanguage': firstLanguage,
    'secondEditionId': secondEditionId,
    'secondTitle': secondTitle,
    'secondLanguage': secondLanguage,
    'jaccardSimilarity': jaccardSimilarity,
    'sharedCount': shared.length,
    'onlyInFirstCount': onlyInFirst.length,
    'onlyInSecondCount': onlyInSecond.length,
    'shared': [for (final s in shared) s.toJson()],
    'onlyInFirst': [for (final e in onlyInFirst) e.toJson()],
    'onlyInSecond': [for (final e in onlyInSecond) e.toJson()],
  };
}

/// Compares the philosophical concept profiles of two works (in the same or
/// different languages) (`SCH-03`).
WorkTermProfileComparison compareWorkProfiles(WorkTermProfile first, WorkTermProfile second) {
  final firstById = {for (final e in first.entries) e.conceptId: e};
  final secondById = {for (final e in second.entries) e.conceptId: e};
  final shared = <SharedConceptEntry>[];
  final onlyInFirst = <WorkTermProfileEntry>[];
  final onlyInSecond = <WorkTermProfileEntry>[];

  for (final e in first.entries) {
    final other = secondById[e.conceptId];
    if (other != null) {
      shared.add(
        SharedConceptEntry(
          conceptId: e.conceptId,
          label: e.label,
          domain: e.domain,
          firstPassageCount: e.passageCount,
          secondPassageCount: other.passageCount,
          firstForms: e.matchedForms,
          secondForms: other.matchedForms,
        ),
      );
    } else {
      onlyInFirst.add(e);
    }
  }
  for (final e in second.entries) {
    if (!firstById.containsKey(e.conceptId)) {
      onlyInSecond.add(e);
    }
  }
  shared.sort((a, b) {
    final sumCmp = (b.firstPassageCount + b.secondPassageCount).compareTo(
      a.firstPassageCount + a.secondPassageCount,
    );
    return sumCmp != 0 ? sumCmp : a.label.compareTo(b.label);
  });
  final unionSize = firstById.length + onlyInSecond.length;
  final jaccard = unionSize == 0 ? 0.0 : shared.length / unionSize;
  return WorkTermProfileComparison(
    firstEditionId: first.editionId,
    firstTitle: first.editionTitle,
    firstLanguage: first.language,
    secondEditionId: second.editionId,
    secondTitle: second.editionTitle,
    secondLanguage: second.language,
    jaccardSimilarity: jaccard,
    shared: shared,
    onlyInFirst: onlyInFirst,
    onlyInSecond: onlyInSecond,
  );
}

/// Serializes a [WorkTermProfile] to UTF-8 TSV (`SCH-03`).
String exportWorkProfileTsv(WorkTermProfile profile) {
  final out = StringBuffer(
    'concept_id\tlabel\tdomain\tpassage_count\tmatched_forms\tsample_refs\n',
  );
  for (final e in profile.entries) {
    out.writeln(
      [
        _tsvCell(e.conceptId),
        _tsvCell(e.label),
        _tsvCell(e.domain),
        '${e.passageCount}',
        _tsvCell(e.matchedForms.join('; ')),
        _tsvCell(e.sampleRefs.join(', ')),
      ].join('\t'),
    );
  }
  return out.toString();
}

String _termMdEsc(String raw) =>
    raw.replaceAll('|', r'\|').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();

/// Formats a [WorkTermProfile] as a readable Markdown scholarly report with
/// domain breakdown, attested forms, and sample passage references (`SCH-03`).
String exportWorkProfileMarkdown(WorkTermProfile profile, {int? limit}) {
  final out = StringBuffer()
    ..writeln('# Philosophical Concept Profile: ${_termMdEsc(profile.editionTitle)}')
    ..writeln()
    ..writeln(
      '- Edition: `${profile.editionId}` (${profile.language}) · '
      'Passages with terms: **${profile.passagesWithTerms}/${profile.totalPassages}** · '
      'Concepts attested: **${profile.entries.length}**',
    );
  if (profile.domainCounts.isNotEmpty) {
    final sortedDomains = profile.domainCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    out.writeln('- Domains: ${sortedDomains.map((e) => '${e.key} (${e.value})').join(' · ')}');
  }
  out.writeln();
  final rows = limit != null && limit > 0
      ? profile.entries.take(limit).toList(growable: false)
      : profile.entries;
  if (rows.isEmpty) {
    out.writeln('_No attested philosophical concepts found._');
    return out.toString();
  }
  out
    ..writeln('| Concept | Domain | Passages | Matched Forms | Sample Refs |')
    ..writeln('|---|---|---:|---|---|');
  for (final e in rows) {
    out.writeln(
      '| ${_termMdEsc(e.label)} (`${_termMdEsc(e.conceptId)}`) | '
      '${_termMdEsc(e.domain)} | ${e.passageCount} | '
      '${_termMdEsc(e.matchedForms.join(', '))} | '
      '${_termMdEsc(e.sampleRefs.join(', '))} |',
    );
  }
  if (profile.coOccurrences.isNotEmpty) {
    out
      ..writeln()
      ..writeln('## Top Concept Co-Occurrences')
      ..writeln()
      ..writeln('| Concept A | Concept B | Shared Passages | Sample Refs |')
      ..writeln('|---|---|---:|---|');
    for (final c in profile.coOccurrences.take(15)) {
      out.writeln(
        '| ${_termMdEsc(c.firstLabel)} | ${_termMdEsc(c.secondLabel)} | '
        '${c.sharedPassageCount} | ${_termMdEsc(c.sampleRefs.join(', '))} |',
      );
    }
  }
  return out.toString();
}

/// Serializes a [WorkTermProfileComparison] to UTF-8 TSV (`SCH-03`).
String exportWorkComparisonTsv(WorkTermProfileComparison cmp) {
  final out = StringBuffer(
    'status\tconcept_id\tlabel\tdomain\tfirst_count\tsecond_count\tfirst_forms\tsecond_forms\n',
  );
  for (final s in cmp.shared) {
    out.writeln(
      [
        'shared',
        _tsvCell(s.conceptId),
        _tsvCell(s.label),
        _tsvCell(s.domain),
        '${s.firstPassageCount}',
        '${s.secondPassageCount}',
        _tsvCell(s.firstForms.join('; ')),
        _tsvCell(s.secondForms.join('; ')),
      ].join('\t'),
    );
  }
  for (final e in cmp.onlyInFirst) {
    out.writeln(
      [
        'only_first',
        _tsvCell(e.conceptId),
        _tsvCell(e.label),
        _tsvCell(e.domain),
        '${e.passageCount}',
        '0',
        _tsvCell(e.matchedForms.join('; ')),
        '',
      ].join('\t'),
    );
  }
  for (final e in cmp.onlyInSecond) {
    out.writeln(
      [
        'only_second',
        _tsvCell(e.conceptId),
        _tsvCell(e.label),
        _tsvCell(e.domain),
        '0',
        '${e.passageCount}',
        '',
        _tsvCell(e.matchedForms.join('; ')),
      ].join('\t'),
    );
  }
  return out.toString();
}

/// Formats a cross-work [WorkTermProfileComparison] as a scholarly Markdown
/// report showing Jaccard overlap, shared concepts across languages, and
/// concepts distinctive to each work (`SCH-03`).
String exportWorkComparisonMarkdown(WorkTermProfileComparison cmp, {int? limit}) {
  final out = StringBuffer()
    ..writeln(
      '# Cross-Work Concept Comparison: ${_termMdEsc(cmp.firstTitle)} ↔ ${_termMdEsc(cmp.secondTitle)}',
    )
    ..writeln()
    ..writeln(
      '- First: `${cmp.firstEditionId}` (${cmp.firstLanguage}) · '
      'Second: `${cmp.secondEditionId}` (${cmp.secondLanguage}) · '
      'Jaccard overlap: **${(cmp.jaccardSimilarity * 100).toStringAsFixed(1)}%** · '
      'Shared: **${cmp.shared.length}** · '
      'Only in first: **${cmp.onlyInFirst.length}** · '
      'Only in second: **${cmp.onlyInSecond.length}**',
    )
    ..writeln();
  final sharedRows = limit != null && limit > 0
      ? cmp.shared.take(limit).toList(growable: false)
      : cmp.shared;
  if (sharedRows.isNotEmpty) {
    out
      ..writeln('## Shared Concepts')
      ..writeln()
      ..writeln(
        '| Concept | Domain | ${cmp.firstLanguage} Passages | ${cmp.secondLanguage} Passages | '
        '${cmp.firstLanguage} Forms | ${cmp.secondLanguage} Forms |',
      )
      ..writeln('|---|---|---:|---:|---|---|');
    for (final s in sharedRows) {
      out.writeln(
        '| ${_termMdEsc(s.label)} (`${_termMdEsc(s.conceptId)}`) | ${_termMdEsc(s.domain)} | '
        '${s.firstPassageCount} | ${s.secondPassageCount} | '
        '${_termMdEsc(s.firstForms.join(', '))} | ${_termMdEsc(s.secondForms.join(', '))} |',
      );
    }
    out.writeln();
  }
  if (cmp.onlyInFirst.isNotEmpty) {
    final firstRows = limit != null && limit > 0
        ? cmp.onlyInFirst.take(limit).toList(growable: false)
        : cmp.onlyInFirst;
    out.writeln(
      '- **Distinct to `${cmp.firstEditionId}`:** '
      '${firstRows.map((e) => '${_termMdEsc(e.label)} (${e.passageCount})').join(', ')}',
    );
  }
  if (cmp.onlyInSecond.isNotEmpty) {
    final secondRows = limit != null && limit > 0
        ? cmp.onlyInSecond.take(limit).toList(growable: false)
        : cmp.onlyInSecond;
    out.writeln(
      '- **Distinct to `${cmp.secondEditionId}`:** '
      '${secondRows.map((e) => '${_termMdEsc(e.label)} (${e.passageCount})').join(', ')}',
    );
  }
  return out.toString();
}

/// Aggregated statistics for one philosophical concept across a multilingual
/// subcorpus (`SCH-03 × CAT-07`).
class CorpusTermProfileEntry {
  const CorpusTermProfileEntry({
    required this.conceptId,
    required this.label,
    required this.domain,
    required this.workCount,
    required this.totalPassageCount,
    required this.languages,
    required this.passageCountByEdition,
    required this.formsByLanguage,
  });

  final String conceptId;
  final String label;
  final String domain;
  final int workCount;
  final int totalPassageCount;
  final List<String> languages;
  final Map<String, int> passageCountByEdition;
  final Map<String, List<String>> formsByLanguage;

  Map<String, Object?> toJson() => {
    'conceptId': conceptId,
    'label': label,
    'domain': domain,
    'workCount': workCount,
    'totalPassageCount': totalPassageCount,
    'languages': languages,
    'passageCountByEdition': passageCountByEdition,
    'formsByLanguage': formsByLanguage,
  };
}

/// Cross-corpus philosophical concept profile spanning multiple editions and
/// languages (`SCH-03 × CAT-07`).
class CorpusTermProfile {
  const CorpusTermProfile({
    required this.editionIds,
    required this.languages,
    required this.totalPassages,
    required this.passagesWithTerms,
    required this.domainCounts,
    required this.entries,
    this.coOccurrences = const [],
  });

  final List<String> editionIds;
  final List<String> languages;
  final int totalPassages;
  final int passagesWithTerms;
  final Map<String, int> domainCounts;
  final List<CorpusTermProfileEntry> entries;
  final List<ConceptCoOccurrence> coOccurrences;

  Map<String, Object?> toJson() => {
    'editionIds': editionIds,
    'editionCount': editionIds.length,
    'languages': languages,
    'totalPassages': totalPassages,
    'passagesWithTerms': passagesWithTerms,
    'domainCounts': domainCounts,
    'entries': [for (final e in entries) e.toJson()],
    if (coOccurrences.isNotEmpty) 'coOccurrences': [for (final c in coOccurrences) c.toJson()],
  };
}

/// Serializes a [CorpusTermProfile] to UTF-8 TSV (`SCH-03 × CAT-07`).
String exportCorpusProfileTsv(CorpusTermProfile profile) {
  final out = StringBuffer(
    'concept_id\tlabel\tdomain\twork_count\ttotal_passages\tlanguages\tcounts_by_edition\tforms_by_language\n',
  );
  for (final e in profile.entries) {
    final byEd = e.passageCountByEdition.entries.map((kv) => '${kv.key}=${kv.value}').join('; ');
    final byLang = e.formsByLanguage.entries
        .map((kv) => '${kv.key}: ${kv.value.join(', ')}')
        .join(' | ');
    out.writeln(
      [
        _tsvCell(e.conceptId),
        _tsvCell(e.label),
        _tsvCell(e.domain),
        '${e.workCount}',
        '${e.totalPassageCount}',
        _tsvCell(e.languages.join(', ')),
        _tsvCell(byEd),
        _tsvCell(byLang),
      ].join('\t'),
    );
  }
  return out.toString();
}

/// Formats a multilingual subcorpus [CorpusTermProfile] as a readable Markdown
/// report with domain distribution, cross-language attested forms, and top
/// co-occurring concepts (`SCH-03 × CAT-07`).
String exportCorpusProfileMarkdown(CorpusTermProfile profile, {String title = '', int? limit}) {
  final heading = title.trim().isEmpty
      ? 'Multilingual Subcorpus Concept Profile'
      : 'Subcorpus Concept Profile: ${_termMdEsc(title)}';
  final out = StringBuffer()
    ..writeln('# $heading')
    ..writeln()
    ..writeln(
      '- Editions: **${profile.editionIds.length}** (${profile.languages.join(', ')}) · '
      'Passages with terms: **${profile.passagesWithTerms}/${profile.totalPassages}** · '
      'Concepts attested: **${profile.entries.length}**',
    );
  if (profile.domainCounts.isNotEmpty) {
    final sortedDomains = profile.domainCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    out.writeln('- Domains: ${sortedDomains.map((e) => '${e.key} (${e.value})').join(' · ')}');
  }
  out.writeln();
  final rows = limit != null && limit > 0
      ? profile.entries.take(limit).toList(growable: false)
      : profile.entries;
  if (rows.isEmpty) {
    out.writeln('_No attested philosophical concepts found across this subcorpus._');
    return out.toString();
  }
  out
    ..writeln('| Concept | Domain | Works | Passages | Languages | Attested Forms |')
    ..writeln('|---|---|---:|---:|---|---|');
  for (final e in rows) {
    final forms = e.formsByLanguage.entries
        .map((kv) => '${kv.key}: ${kv.value.join(', ')}')
        .join('; ');
    out.writeln(
      '| ${_termMdEsc(e.label)} (`${_termMdEsc(e.conceptId)}`) | ${_termMdEsc(e.domain)} | '
      '${e.workCount} | ${e.totalPassageCount} | ${_termMdEsc(e.languages.join(', '))} | '
      '${_termMdEsc(forms)} |',
    );
  }
  if (profile.coOccurrences.isNotEmpty) {
    out
      ..writeln()
      ..writeln('## Top Co-Occurring Concepts')
      ..writeln()
      ..writeln('| Concept A | Concept B | Shared Passages |')
      ..writeln('|---|---|---:|');
    for (final c in profile.coOccurrences.take(15)) {
      out.writeln(
        '| ${_termMdEsc(c.firstLabel)} | ${_termMdEsc(c.secondLabel)} | ${c.sharedPassageCount} |',
      );
    }
  }
  return out.toString();
}

/// Serializes cross-language terminology flashcards to Anki-ready UTF-8 TSV
/// (`Front\tBack\tTransliteration\tSense\tLoci\tTags`).
String exportTerminologyAnkiTsv(List<TermFlashcard> cards) {
  final out = StringBuffer('#separator:tab\n#html:false\n#tags column:6\n');
  for (final c in cards) {
    final translits = [
      if (c.sourceTransliteration.isNotEmpty) c.sourceTransliteration,
      if (c.targetTransliteration.isNotEmpty) c.targetTransliteration,
    ].join(' → ');
    final domTag = c.domain.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final tags = 'crispfolio terminology $domTag ${c.sourceLanguage}-${c.targetLanguage}';
    out.writeln(
      [
        _tsvCell(c.sourceForm),
        _tsvCell(c.targetForm),
        _tsvCell(translits),
        _tsvCell(c.sense.isNotEmpty ? '${c.label}: ${c.sense}' : c.label),
        _tsvCell(c.loci.join('; ')),
        _tsvCell(tags),
      ].join('\t'),
    );
  }
  return out.toString();
}

/// One philosophical concept’s binned occurrence trajectory across a work
/// (`SCH-03 × DH`).
class ConceptProgressionSeries {
  const ConceptProgressionSeries({
    required this.conceptId,
    required this.label,
    required this.domain,
    required this.totalPassages,
    required this.binCounts,
  });

  final String conceptId;
  final String label;
  final String domain;
  final int totalPassages;
  final List<int> binCounts;

  Map<String, Object?> toJson() => {
    'conceptId': conceptId,
    'label': label,
    'domain': domain,
    'totalPassages': totalPassages,
    'binCounts': binCounts,
  };
}

/// Binned conceptual progression across a single work (`SCH-03 × DH`).
class ConceptProgression {
  const ConceptProgression({
    required this.editionId,
    required this.editionTitle,
    required this.language,
    required this.totalPassages,
    required this.binLabels,
    required this.binSizes,
    required this.series,
  });

  final String editionId;
  final String editionTitle;
  final String language;
  final int totalPassages;
  final List<String> binLabels;
  final List<int> binSizes;
  final List<ConceptProgressionSeries> series;

  Map<String, Object?> toJson() => {
    'editionId': editionId,
    'editionTitle': editionTitle,
    'language': language,
    'totalPassages': totalPassages,
    'binLabels': binLabels,
    'binSizes': binSizes,
    'series': [for (final s in series) s.toJson()],
  };
}

/// Serializes a [ConceptProgression] matrix to UTF-8 TSV (`SCH-03 × DH`).
String exportConceptProgressionTsv(ConceptProgression progression) {
  final header = [
    'concept_id',
    'label',
    'domain',
    'total_passages',
    for (final b in progression.binLabels) _tsvCell(b),
  ].join('\t');
  final out = StringBuffer('$header\n');
  for (final s in progression.series) {
    out.writeln(
      [
        _tsvCell(s.conceptId),
        _tsvCell(s.label),
        _tsvCell(s.domain),
        '${s.totalPassages}',
        for (final c in s.binCounts) '$c',
      ].join('\t'),
    );
  }
  return out.toString();
}

String _xmlEscape(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

String _dotEscape(String s) => s.replaceAll('\\', '\\\\').replaceAll('"', '\\"');

/// Exports philosophical concept co-occurrence pairs from a single work or
/// multilingual subcorpus to standard GraphML XML for Gephi / Cytoscape / yEd
/// (`SCH-03 × DH`).
String exportConceptNetworkGraphMl(List<ConceptCoOccurrence> coOccurrences, {String title = ''}) {
  final nodes = <String, String>{};
  for (final co in coOccurrences) {
    nodes[co.firstConceptId] = co.firstLabel;
    nodes[co.secondConceptId] = co.secondLabel;
  }
  final out = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln('<graphml xmlns="http://graphml.graphdrawing.org/xmlns">')
    ..writeln('  <key id="label" for="node" attr.name="label" attr.type="string"/>')
    ..writeln('  <key id="weight" for="edge" attr.name="weight" attr.type="int"/>')
    ..writeln('  <key id="refs" for="edge" attr.name="refs" attr.type="string"/>')
    ..writeln(
      '  <graph id="${_xmlEscape(title.isEmpty ? 'concept_network' : title)}" edgedefault="undirected">',
    );
  final sortedNodeIds = nodes.keys.toList()..sort();
  for (final id in sortedNodeIds) {
    out
      ..writeln('    <node id="${_xmlEscape(id)}">')
      ..writeln('      <data key="label">${_xmlEscape(nodes[id]!)}</data>')
      ..writeln('    </node>');
  }
  for (var i = 0; i < coOccurrences.length; i++) {
    final co = coOccurrences[i];
    out
      ..writeln(
        '    <edge id="e$i" source="${_xmlEscape(co.firstConceptId)}" target="${_xmlEscape(co.secondConceptId)}">',
      )
      ..writeln('      <data key="weight">${co.sharedPassageCount}</data>')
      ..writeln('      <data key="refs">${_xmlEscape(co.sampleRefs.join('; '))}</data>')
      ..writeln('    </edge>');
  }
  out
    ..writeln('  </graph>')
    ..writeln('</graphml>');
  return out.toString();
}

/// Exports philosophical concept co-occurrence pairs to Graphviz DOT
/// (`SCH-03 × DH`).
String exportConceptNetworkDot(List<ConceptCoOccurrence> coOccurrences, {String title = ''}) {
  final nodes = <String, String>{};
  for (final co in coOccurrences) {
    nodes[co.firstConceptId] = co.firstLabel;
    nodes[co.secondConceptId] = co.secondLabel;
  }
  final out = StringBuffer()
    ..writeln('graph "${_dotEscape(title.isEmpty ? 'concept_network' : title)}" {');
  final sortedNodeIds = nodes.keys.toList()..sort();
  for (final id in sortedNodeIds) {
    out.writeln('  "${_dotEscape(id)}" [label="${_dotEscape(nodes[id]!)}"];');
  }
  for (final co in coOccurrences) {
    out.writeln(
      '  "${_dotEscape(co.firstConceptId)}" -- "${_dotEscape(co.secondConceptId)}" '
      '[weight=${co.sharedPassageCount}, label="${co.sharedPassageCount}"];',
    );
  }
  out.writeln('}');
  return out.toString();
}

/// One edition row in an edition × concept frequency matrix (`SCH-03 × DH`).
class ConceptMatrixRow {
  const ConceptMatrixRow({
    required this.editionId,
    required this.editionTitle,
    required this.language,
    required this.totalPassages,
    required this.counts,
  });

  final String editionId;
  final String editionTitle;
  final String language;
  final int totalPassages;

  /// Passage counts aligned with [ConceptMatrix.conceptIds].
  final List<int> counts;

  /// Sum of concept passage counts in this edition row.
  int get totalConceptHits => counts.fold<int>(0, (a, b) => a + b);

  /// Normalized passage frequency per 1,000 passages for column [conceptIndex].
  double ratePerThousand(int conceptIndex) =>
      totalPassages <= 0 ? 0.0 : (counts[conceptIndex] * 1000.0) / totalPassages;

  Map<String, Object?> toJson() => {
    'editionId': editionId,
    'editionTitle': editionTitle,
    'language': language,
    'totalPassages': totalPassages,
    'totalConceptHits': totalConceptHits,
    'counts': counts,
  };
}

/// Edition × philosophical-concept frequency matrix across a multilingual
/// subcorpus, ready for R/Python stylometry, correspondence analysis, or
/// comparative corpus heatmaps (`SCH-03 × DH`).
class ConceptMatrix {
  const ConceptMatrix({
    required this.conceptIds,
    required this.conceptLabels,
    required this.conceptDomains,
    required this.rows,
  });

  final List<String> conceptIds;
  final List<String> conceptLabels;
  final List<String> conceptDomains;
  final List<ConceptMatrixRow> rows;

  /// Column totals across all edition rows.
  List<int> get columnTotals => [
    for (var j = 0; j < conceptIds.length; j++) rows.fold<int>(0, (sum, r) => sum + r.counts[j]),
  ];

  Map<String, Object?> toJson() => {
    'editionCount': rows.length,
    'conceptCount': conceptIds.length,
    'conceptIds': conceptIds,
    'conceptLabels': conceptLabels,
    'conceptDomains': conceptDomains,
    'columnTotals': columnTotals,
    'rows': [for (final r in rows) r.toJson()],
  };
}

String _csvCell(String s) {
  final cleaned = s.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
  if (cleaned.contains(',') || cleaned.contains('"')) {
    return '"${cleaned.replaceAll('"', '""')}"';
  }
  return cleaned;
}

/// Serializes a [ConceptMatrix] to UTF-8 TSV (`edition_id`, `title`,
/// `language`, `total_passages`, followed by one column per concept ID).
/// When [perThousand] is true, emits passage rates per 1,000 passages rounded
/// to 2 decimal places instead of raw passage counts (`SCH-03 × DH`).
String exportConceptMatrixTsv(ConceptMatrix matrix, {bool perThousand = false}) {
  final header = [
    'edition_id',
    'title',
    'language',
    'total_passages',
    for (final cid in matrix.conceptIds) _tsvCell(cid),
  ].join('\t');
  final out = StringBuffer('$header\n');
  for (final r in matrix.rows) {
    out.writeln(
      [
        _tsvCell(r.editionId),
        _tsvCell(r.editionTitle),
        _tsvCell(r.language),
        '${r.totalPassages}',
        for (var j = 0; j < r.counts.length; j++)
          perThousand ? r.ratePerThousand(j).toStringAsFixed(2) : '${r.counts[j]}',
      ].join('\t'),
    );
  }
  return out.toString();
}

/// Serializes a [ConceptMatrix] to RFC 4180 UTF-8 CSV for R/Python/pandas
/// (`SCH-03 × DH`).
String exportConceptMatrixCsv(ConceptMatrix matrix, {bool perThousand = false}) {
  final header = [
    'edition_id',
    'title',
    'language',
    'total_passages',
    for (final cid in matrix.conceptIds) _csvCell(cid),
  ].join(',');
  final out = StringBuffer('$header\n');
  for (final r in matrix.rows) {
    out.writeln(
      [
        _csvCell(r.editionId),
        _csvCell(r.editionTitle),
        _csvCell(r.language),
        '${r.totalPassages}',
        for (var j = 0; j < r.counts.length; j++)
          perThousand ? r.ratePerThousand(j).toStringAsFixed(2) : '${r.counts[j]}',
      ].join(','),
    );
  }
  return out.toString();
}

/// Pairwise language-independent conceptual similarity between two editions
/// computed from their [ConceptMatrix] rows (`SCH-03 × DH`).
class ConceptMatrixSimilarity {
  const ConceptMatrixSimilarity({
    required this.firstEditionId,
    required this.firstTitle,
    required this.firstLanguage,
    required this.secondEditionId,
    required this.secondTitle,
    required this.secondLanguage,
    required this.cosineSimilarity,
    required this.sharedConceptCount,
    required this.topSharedLabels,
  });

  final String firstEditionId;
  final String firstTitle;
  final String firstLanguage;
  final String secondEditionId;
  final String secondTitle;
  final String secondLanguage;
  final double cosineSimilarity;
  final int sharedConceptCount;
  final List<String> topSharedLabels;

  Map<String, Object?> toJson() => {
    'firstEditionId': firstEditionId,
    'firstTitle': firstTitle,
    'firstLanguage': firstLanguage,
    'secondEditionId': secondEditionId,
    'secondTitle': secondTitle,
    'secondLanguage': secondLanguage,
    'cosineSimilarity': double.parse(cosineSimilarity.toStringAsFixed(4)),
    'sharedConceptCount': sharedConceptCount,
    'topSharedLabels': topSharedLabels,
  };
}

/// Computes pairwise cosine similarity across all edition rows of [matrix]
/// using per-1,000-passage concept vectors, ranking pairs from most to least
/// conceptually similar even across different languages (`SCH-03 × DH`).
List<ConceptMatrixSimilarity> compareConceptMatrixRows(
  ConceptMatrix matrix, {
  int topSharedLimit = 5,
}) {
  final rows = matrix.rows;
  final cols = matrix.conceptIds.length;
  if (rows.length < 2 || cols == 0) return const [];

  final vecs = <List<double>>[
    for (final r in rows) [for (var j = 0; j < cols; j++) r.ratePerThousand(j)],
  ];
  final norms = <double>[for (final v in vecs) math.sqrt(v.fold<double>(0.0, (s, x) => s + x * x))];

  final out = <ConceptMatrixSimilarity>[];
  for (var i = 0; i < rows.length; i++) {
    for (var k = i + 1; k < rows.length; k++) {
      var dot = 0.0;
      final shared = <(double weight, String label)>[];
      for (var j = 0; j < cols; j++) {
        final a = vecs[i][j];
        final b = vecs[k][j];
        if (a > 0 && b > 0) {
          final prod = a * b;
          dot += prod;
          shared.add((prod, matrix.conceptLabels[j]));
        }
      }
      final denom = norms[i] * norms[k];
      final cos = denom <= 0 ? 0.0 : (dot / denom).clamp(0.0, 1.0);
      shared.sort((x, y) => y.$1.compareTo(x.$1));
      out.add(
        ConceptMatrixSimilarity(
          firstEditionId: rows[i].editionId,
          firstTitle: rows[i].editionTitle,
          firstLanguage: rows[i].language,
          secondEditionId: rows[k].editionId,
          secondTitle: rows[k].editionTitle,
          secondLanguage: rows[k].language,
          cosineSimilarity: cos,
          sharedConceptCount: shared.length,
          topSharedLabels: List<String>.unmodifiable([
            for (final s in shared.take(topSharedLimit)) s.$2,
          ]),
        ),
      );
    }
  }
  out.sort((a, b) {
    final c = b.cosineSimilarity.compareTo(a.cosineSimilarity);
    return c != 0 ? c : b.sharedConceptCount.compareTo(a.sharedConceptCount);
  });
  return out;
}

/// Serializes pairwise [ConceptMatrixSimilarity] scores to UTF-8 TSV
/// (`SCH-03 × DH`).
String exportConceptSimilarityTsv(List<ConceptMatrixSimilarity> pairs) {
  final out = StringBuffer(
    'first_edition\tfirst_language\tsecond_edition\tsecond_language\t'
    'cosine_similarity\tshared_concepts\ttop_shared_labels\n',
  );
  for (final p in pairs) {
    out.writeln(
      [
        _tsvCell(p.firstEditionId),
        _tsvCell(p.firstLanguage),
        _tsvCell(p.secondEditionId),
        _tsvCell(p.secondLanguage),
        p.cosineSimilarity.toStringAsFixed(4),
        '${p.sharedConceptCount}',
        _tsvCell(p.topSharedLabels.join('; ')),
      ].join('\t'),
    );
  }
  return out.toString();
}

/// Formats one or more [TermConcept] entries (`SCH-03`) as a publication-ready
/// Markdown report preserving domains, definitions, canonical primary-source
/// loci, and all multilingual script/transliteration equivalents.
String exportTermsMarkdown(List<TermConcept> concepts, {String title = ''}) {
  final heading = title.trim().isNotEmpty
      ? '# ${_termMdEsc(title)}'
      : concepts.length == 1
      ? '# ${_termMdEsc(concepts.single.label)} (`${concepts.single.id}`)'
      : '# Philosophical Terminology Registry (${concepts.length})';
  final out = StringBuffer()..writeln(heading);
  if (concepts.isEmpty) {
    out
      ..writeln()
      ..writeln('_No matching philosophical concepts._');
    return out.toString();
  }
  for (final c in concepts) {
    out.writeln();
    if (concepts.length > 1 || title.trim().isNotEmpty) {
      out.writeln('## ${_termMdEsc(c.label)} (`${c.id}`)');
      out.writeln();
    }
    out.writeln('- **Domain:** ${_termMdEsc(c.domain)}');
    if (c.sense.isNotEmpty) {
      out.writeln('- **Sense:** ${_termMdEsc(c.sense)}');
    }
    if (c.loci.isNotEmpty) {
      out.writeln('- **Canonical loci:** ${c.loci.map(_termMdEsc).join('; ')}');
    }
    out
      ..writeln()
      ..writeln('| Language | Form | Transliteration | Variants |')
      ..writeln('|---|---|---|---|');
    for (final e in c.expressions) {
      final langTag = e.script.isNotEmpty ? '${e.language}-${e.script}' : e.language;
      out.writeln(
        '| ${_termMdEsc(langTag)} | ${_termMdEsc(e.form)} | '
        '${_termMdEsc(e.transliteration)} | ${_termMdEsc(e.variants.join(', '))} |',
      );
    }
  }
  return out.toString();
}

/// Formats cross-edition terminology audit hits (`SCH-03`) as a Markdown report
/// with matched/unmatched counts and per-passage source/target renderings.
String exportComparisonMarkdown(
  List<TerminologyComparisonHit> hits, {
  String sourceLabel = '',
  String targetLabel = '',
}) {
  final matched = hits.where((h) => h.matched).length;
  final unmatched = hits.length - matched;
  final heading = sourceLabel.isNotEmpty && targetLabel.isNotEmpty
      ? '# Terminology Translation Audit: ${_termMdEsc(sourceLabel)} → ${_termMdEsc(targetLabel)}'
      : '# Terminology Translation Audit';
  final out = StringBuffer()
    ..writeln(heading)
    ..writeln()
    ..writeln('- **Total checks:** ${hits.length} ($matched matched, $unmatched unmatched)');
  if (hits.isEmpty) {
    out
      ..writeln()
      ..writeln('_No terminology comparison entries._');
    return out.toString();
  }
  out
    ..writeln()
    ..writeln('| Ref | Concept | Domain | Status | Source | Target |')
    ..writeln('|---|---|---|---|---|---|');
  for (final h in hits) {
    final src = h.sourceForm.isNotEmpty ? '${h.sourceForm} (`${h.sourceLanguage}`)' : '—';
    final tgt = h.targetForm.isNotEmpty ? '${h.targetForm} (`${h.targetLanguage}`)' : '—';
    out.writeln(
      '| ${_termMdEsc(h.ref)} | ${_termMdEsc(h.conceptLabel)} (`${h.conceptId}`) | '
      '${_termMdEsc(h.domain)} | ${h.matched ? 'matched' : 'unmatched'} | '
      '${_termMdEsc(src)} | ${_termMdEsc(tgt)} |',
    );
  }
  return out.toString();
}

/// Formats a binned [ConceptProgression] across a work (`SCH-03 × DH`) as a
/// publication-ready Markdown table showing concept frequency across bins.
String exportConceptProgressionMarkdown(ConceptProgression progression) {
  final title = progression.editionTitle.isNotEmpty
      ? progression.editionTitle
      : progression.editionId;
  final out = StringBuffer()
    ..writeln('# Conceptual Progression: ${_termMdEsc(title)} (`${progression.editionId}`)')
    ..writeln()
    ..writeln(
      '- **Language:** `${progression.language}` · **Passages:** ${progression.totalPassages} '
      '· **Bins:** ${progression.binLabels.length}',
    );
  if (progression.series.isEmpty) {
    out
      ..writeln()
      ..writeln('_No philosophical concepts detected across bins._');
    return out.toString();
  }
  out
    ..writeln()
    ..writeln('| Concept | Domain | Total | ${progression.binLabels.map(_termMdEsc).join(' | ')} |')
    ..writeln('|---|---|---:|${List.filled(progression.binLabels.length, '---:').join('|')}|');
  for (final s in progression.series) {
    out.writeln(
      '| ${_termMdEsc(s.label)} (`${s.conceptId}`) | ${_termMdEsc(s.domain)} | '
      '${s.totalPassages} | ${s.binCounts.join(' | ')} |',
    );
  }
  return out.toString();
}

/// Formats pairwise cross-edition [ConceptMatrixSimilarity] scores (`SCH-03 × DH`)
/// as a Markdown ranking table.
String exportConceptSimilarityMarkdown(List<ConceptMatrixSimilarity> pairs, {String title = ''}) {
  final heading = title.trim().isNotEmpty
      ? '# Cross-Edition Conceptual Similarity: ${_termMdEsc(title)}'
      : '# Cross-Edition Conceptual Similarity';
  final out = StringBuffer()..writeln(heading);
  if (pairs.isEmpty) {
    out
      ..writeln()
      ..writeln('_No comparable edition pairs found._');
    return out.toString();
  }
  out
    ..writeln()
    ..writeln('| Edition A | Edition B | Cosine | Shared Concepts | Top Shared |')
    ..writeln('|---|---|---:|---:|---|');
  for (final p in pairs) {
    out.writeln(
      '| `${_termMdEsc(p.firstEditionId)}` (`${p.firstLanguage}`) | '
      '`${_termMdEsc(p.secondEditionId)}` (`${p.secondLanguage}`) | '
      '${p.cosineSimilarity.toStringAsFixed(4)} | ${p.sharedConceptCount} | '
      '${_termMdEsc(p.topSharedLabels.join(', '))} |',
    );
  }
  return out.toString();
}
