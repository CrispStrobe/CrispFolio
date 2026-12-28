/// Evidence-backed multilingual terminology concordance across Arabic,
/// Judaeo-Arabic, Hebrew, Greek, and Latin (`SCH-03`).
///
/// Pilots classical and medieval philosophical terminology (starting with
/// `العقل الفعّال` / `השכל הפועל` / `νοῦς ποιητικός` / `intellectus agens`)
/// while strictly separating reviewed concept correspondences from unreviewed
/// candidate attestations extracted from actual installed [Pack] passages.
/// Never fabricates citations.
///
/// Pure Dart, no `dart:io`.
library;

import 'fold.dart';
import 'judaeo_arabic.dart';
import 'pack.dart';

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

  /// ISO 639 code (`ar`, `he`, `grc`, `la`, `fa`, `en`, `de`, `fr`).
  final String language;

  /// Canonical written form in its native script.
  final String form;

  /// Optional script code (e.g. `'Hebr'` for Judaeo-Arabic in Hebrew script).
  final String script;

  /// Optional scholarly transliteration (e.g. DMG for Arabic).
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
  });

  final String id;
  final String label;
  final String domain;
  final List<TermExpression> expressions;
  final String sense;
  final String ili;
  final String notes;

  /// Returns all expressions for [language] (normalizing `arb`→`ar`, `hbo`→`he`).
  List<TermExpression> forLanguage(String language) {
    final norm = _normLang(language);
    return [
      for (final e in expressions)
        if (_normLang(e.language) == norm) e,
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

/// Piloted classical and medieval philosophical terminology registry (`SCH-03`).
const List<TermConcept> pilotPhilosophicalTerms = [
  TermConcept(
    id: 'active-intellect',
    label: 'Active Intellect',
    domain: 'Noetics / Aristotelian-Peripatetic philosophy',
    sense: 'The agent intellect actualizing potential intelligibles (De anima III.5 tradition)',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'العقل الفعّال',
        transliteration: 'al-ʿaql al-faʿʿāl',
        variants: ['العقل الفعال', 'عقل فعال'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'אלעקל אלפעאל',
        transliteration: 'al-ʿaql al-faʿʿāl (Judaeo-Arabic)',
      ),
      TermExpression(
        language: 'he',
        form: 'השכל הפועל',
        transliteration: 'ha-sekhel ha-poʿel',
        variants: ['שכל פועל'],
      ),
      TermExpression(
        language: 'grc',
        form: 'νοῦς ποιητικός',
        transliteration: 'noûs poiētikós',
        variants: ['νους ποιητικος'],
      ),
      TermExpression(
        language: 'la',
        form: 'intellectus agens',
        variants: ['intellectum agentem', 'intellectus agentis'],
      ),
    ],
  ),
  TermConcept(
    id: 'potential-intellect',
    label: 'Potential / Material Intellect',
    domain: 'Noetics / Aristotelian-Peripatetic philosophy',
    sense: 'The receptive intellect prior to actualizing intelligible forms',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'العقل الهيولاني',
        transliteration: 'al-ʿaql al-hayūlānī',
        variants: ['العقل بالقوة'],
      ),
      TermExpression(
        language: 'he',
        form: 'השכל ההיולאני',
        transliteration: 'ha-sekhel ha-hiyulani',
        variants: ['השכל בכח'],
      ),
      TermExpression(
        language: 'grc',
        form: 'νοῦς δυνάμει',
        transliteration: 'noûs dynámei',
        variants: ['νοῦς ὑλικός'],
      ),
      TermExpression(
        language: 'la',
        form: 'intellectus possibilis',
        variants: ['intellectus materialis'],
      ),
    ],
  ),
  TermConcept(
    id: 'first-cause',
    label: 'First Cause',
    domain: 'Metaphysics / Kalām',
    sense: 'Uncaused primary principle of being',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'العلة الأولى',
        transliteration: 'al-ʿilla al-ūlā',
        variants: ['السبب الأول'],
      ),
      TermExpression(
        language: 'he',
        form: 'הסבה הראשונה',
        transliteration: 'ha-sibbah ha-rishonah',
        variants: ['העלה הראשונה'],
      ),
      TermExpression(
        language: 'grc',
        form: 'πρώτη αἰτία',
        transliteration: 'prṓtē aitía',
        variants: ['πρῶτον αἴτιον'],
      ),
      TermExpression(language: 'la', form: 'causa prima', variants: ['prima causa']),
    ],
  ),
];

/// Evidence-backed multilingual terminology concordance.
class TerminologyConcordance {
  TerminologyConcordance({List<TermConcept>? concepts, List<TermAttestation>? attestations})
    : concepts = List<TermConcept>.unmodifiable(concepts ?? pilotPhilosophicalTerms),
      _attestations = List<TermAttestation>.from(attestations ?? const []);

  final List<TermConcept> concepts;
  final List<TermAttestation> _attestations;

  List<TermAttestation> get attestations => List<TermAttestation>.unmodifiable(_attestations);

  /// Records a verified or candidate attestation.
  void addAttestation(TermAttestation attestation) => _attestations.add(attestation);

  /// Finds matching concepts for a query in any supported language/script,
  /// including cross-script Judaeo-Arabic ↔ Arabic normalization.
  List<TermConcept> lookup(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final jaKeys = judaeoArabicSearchKeys(trimmed);
    final out = <TermConcept>[];
    for (final c in concepts) {
      var matched = false;
      for (final expr in c.expressions) {
        final lang = _normLang(expr.language);
        final qFold = fold(trimmed, lang);
        for (final form in expr.allForms) {
          if (qFold.isNotEmpty && fold(form, lang) == qFold) {
            matched = true;
            break;
          }
          if (lang == 'ar' || lang == 'he') {
            final exprKeys = judaeoArabicSearchKeys(form);
            if (exprKeys.any(jaKeys.contains)) {
              matched = true;
              break;
            }
          }
        }
        if (matched) break;
      }
      if (matched) out.add(c);
    }
    return out;
  }

  /// Scans actual installed [packs] for real passage attestations of [concept],
  /// returning candidate [TermAttestation] records with exact edition ID,
  /// reference, passage excerpt, attribution, and licence.
  List<TermAttestation> extractAttestations(List<Pack> packs, TermConcept concept) {
    final found = <TermAttestation>[];
    for (final pack in packs) {
      final packLang = _normLang(pack.info.language);
      final exprs = concept.forLanguage(packLang);
      if (exprs.isEmpty) continue;
      final targets = <(String form, String folded, Set<String> jaKeys)>[
        for (final expr in exprs)
          for (final form in expr.allForms)
            (
              form,
              fold(form, packLang),
              (packLang == 'ar' || packLang == 'he') ? judaeoArabicSearchKeys(form) : const {},
            ),
      ];
      for (var p = 0; p < pack.passageCount; p++) {
        final text = pack.passageText(p);
        final foldedText = fold(text, packLang);
        final jaTextKeys = (packLang == 'ar' || packLang == 'he')
            ? judaeoArabicSearchKeys(text)
            : const <String>{};
        for (final (form, foldedForm, jaKeys) in targets) {
          final exact = foldedForm.isNotEmpty && foldedText.contains(foldedForm);
          final crossScript =
              !exact &&
              jaKeys.isNotEmpty &&
              jaKeys.any((k) => jaTextKeys.any((tk) => tk.contains(k)));
          if (exact || crossScript) {
            found.add(
              TermAttestation(
                conceptId: concept.id,
                language: pack.info.language,
                matchedForm: form,
                editionId: pack.info.id,
                editionTitle: pack.info.title,
                ref: pack.refs[p],
                passageExcerpt: text.length > 240 ? '${text.substring(0, 240)}…' : text,
                attribution: pack.info.attribution,
                licence: pack.info.licence.id,
                confidence: exact ? 0.9 : 0.75,
                status: TermReviewStatus.candidate,
                sense: concept.sense,
                note: crossScript ? 'Matched via reversible Judaeo-Arabic script key' : '',
              ),
            );
            break;
          }
        }
      }
    }
    return found;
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

String _normLang(String raw) {
  final base = raw.trim().toLowerCase().split(RegExp(r'[-_]')).first;
  return switch (base) {
    'arb' || 'ara' => 'ar',
    'hbo' || 'heb' => 'he',
    'lat' => 'la',
    'ell' || 'gre' => 'grc',
    _ => base,
  };
}
