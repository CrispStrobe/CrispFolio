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
  TermConcept(
    id: 'necessary-existent',
    label: 'Necessary Existent',
    domain: 'Metaphysics / Avicennan tradition',
    sense: 'That whose existence is necessary through itself (Ibn Sīnā, Ilāhiyyāt I.6–7)',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'واجب الوجود',
        transliteration: 'wāǧib al-wuǧūd',
        variants: ['الواجب الوجود', 'واجب الوجود بذاته'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'ואגב אלוגוד',
        transliteration: 'wāǧib al-wuǧūd (Judaeo-Arabic)',
      ),
      TermExpression(
        language: 'he',
        form: 'מחויב המציאות',
        transliteration: 'meḥuyyav ha-meṣiʾut',
        variants: ['מחוייב המציאות', 'חיוב המציאות'],
      ),
      TermExpression(
        language: 'grc',
        form: 'τὸ ἐξ ἀνάγκης ὄν',
        transliteration: 'tò ex anánkēs ón',
        variants: ['ἀναγκαῖον εἶναι'],
      ),
      TermExpression(
        language: 'la',
        form: 'necesse esse',
        variants: ['ens necessarium', 'necesse esse per se'],
      ),
    ],
  ),
  TermConcept(
    id: 'possible-existent',
    label: 'Contingent / Possible Existent',
    domain: 'Metaphysics / Avicennan tradition',
    sense: 'That which in itself is possible of existence and requires a cause (Ibn Sīnā I.6)',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'ممكن الوجود',
        transliteration: 'mumkin al-wuǧūd',
        variants: ['الممكن الوجود', 'ممكن الوجود بذاته'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'ממכן אלוגוד',
        transliteration: 'mumkin al-wuǧūd (Judaeo-Arabic)',
      ),
      TermExpression(
        language: 'he',
        form: 'אפשר המציאות',
        transliteration: 'efshar ha-meṣiʾut',
        variants: ['אפשרי המציאות'],
      ),
      TermExpression(
        language: 'grc',
        form: 'τὸ ἐνδεχόμενον εἶναι',
        transliteration: 'tò endechómenon eînai',
        variants: ['δυνατὸν εἶναι'],
      ),
      TermExpression(
        language: 'la',
        form: 'possibile esse',
        variants: ['ens possibile', 'ens contingens'],
      ),
    ],
  ),
  TermConcept(
    id: 'being-existence',
    label: 'Being / Existence',
    domain: 'Metaphysics / Ontology',
    sense: 'Being or actual existence (esse / wuğūd / meṣiʾut)',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'الوجود',
        transliteration: 'al-wuǧūd',
        variants: ['وجود', 'الموجود'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'אלוגוד',
        transliteration: 'al-wuǧūd (Judaeo-Arabic)',
        variants: ['אלמוגוד'],
      ),
      TermExpression(
        language: 'he',
        form: 'המציאות',
        transliteration: 'ha-meṣiʾut',
        variants: ['מציאות', 'הנמצא'],
      ),
      TermExpression(
        language: 'grc',
        form: 'τὸ εἶναι',
        transliteration: 'tò eînai',
        variants: ['τὸ ὄν', 'οὐσία'],
      ),
      TermExpression(language: 'la', form: 'esse', variants: ['ens', 'entis', 'existentia']),
    ],
  ),
  TermConcept(
    id: 'essence-quiddity',
    label: 'Essence / Quiddity',
    domain: 'Metaphysics / Ontology',
    sense: 'What a thing is in itself, distinct from its existence (māhiyya / quidditas)',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'الماهية',
        transliteration: 'al-māhiyya',
        variants: ['ماهية', 'الذات'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'אלמאהיה',
        transliteration: 'al-māhiyya (Judaeo-Arabic)',
      ),
      TermExpression(
        language: 'he',
        form: 'המהות',
        transliteration: 'ha-mahut',
        variants: ['מהות'],
      ),
      TermExpression(
        language: 'grc',
        form: 'τὸ τί ἦν εἶναι',
        transliteration: 'tò tí ēn eînai',
        variants: ['τί ἐστιν'],
      ),
      TermExpression(
        language: 'la',
        form: 'quidditas',
        variants: ['essentia', 'quidditatis', 'essentiae'],
      ),
    ],
  ),
  TermConcept(
    id: 'substance',
    label: 'Substance',
    domain: 'Categories / Metaphysics',
    sense: 'Primary or secondary self-subsisting subject of predication (οὐσία / ǧawhar)',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'الجوهر',
        transliteration: 'al-ǧawhar',
        variants: ['جوهر', 'جواهر'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'אלגוהר',
        transliteration: 'al-ǧawhar (Judaeo-Arabic)',
      ),
      TermExpression(
        language: 'he',
        form: 'העצם',
        transliteration: 'ha-ʿeṣem',
        variants: ['עצם', 'עצמים'],
      ),
      TermExpression(
        language: 'grc',
        form: 'οὐσία',
        transliteration: 'ousía',
        variants: ['οὐσίας', 'οὐσίαν'],
      ),
      TermExpression(language: 'la', form: 'substantia', variants: ['substantiae', 'substantiam']),
    ],
  ),
  TermConcept(
    id: 'accident',
    label: 'Accident',
    domain: 'Categories / Metaphysics',
    sense:
        'Attribute inhering in a subject rather than subsisting independently (συμβεβηκός / ʿaraḍ)',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'العرض',
        transliteration: 'al-ʿaraḍ',
        variants: ['عرض', 'أعراض'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'אלערץ',
        transliteration: 'al-ʿaraḍ (Judaeo-Arabic)',
      ),
      TermExpression(
        language: 'he',
        form: 'המקרה',
        transliteration: 'ha-miqreh',
        variants: ['מקרה', 'מקרים'],
      ),
      TermExpression(
        language: 'grc',
        form: 'συμβεβηκός',
        transliteration: 'symbebēkós',
        variants: ['συμβεβηκότα'],
      ),
      TermExpression(language: 'la', form: 'accidens', variants: ['accidentis', 'accidentia']),
    ],
  ),
  TermConcept(
    id: 'prime-matter',
    label: 'Prime Matter',
    domain: 'Natural Philosophy / Hylomorphism',
    sense: 'Underlying pure potentiality devoid of form (πρώτη ὕλη / al-hayūlā al-ūlā)',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'الهيولى الأولى',
        transliteration: 'al-hayūlā al-ūlā',
        variants: ['الهيولى', 'المادة الأولى'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'אלהיולי אלאולי',
        transliteration: 'al-hayūlā al-ūlā (Judaeo-Arabic)',
        variants: ['אלהיולי'],
      ),
      TermExpression(
        language: 'he',
        form: 'החומר הראשון',
        transliteration: 'ha-ḥomer ha-rishon',
        variants: ['היולי', 'החומר הראשוני'],
      ),
      TermExpression(
        language: 'grc',
        form: 'πρώτη ὕλη',
        transliteration: 'prṓtē hýlē',
        variants: ['ὕλη πρώτη'],
      ),
      TermExpression(
        language: 'la',
        form: 'materia prima',
        variants: ['prima materia', 'materiae primae'],
      ),
    ],
  ),
  TermConcept(
    id: 'unity-oneness',
    label: 'Unity / Oneness',
    domain: 'Metaphysics / Transcendentals',
    sense: 'Indivisibility and metaphysical unity convertible with being (ἑνότης / waḥda / unitas)',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'الوحدة',
        transliteration: 'al-waḥda',
        variants: ['وحدة', 'التوحيد'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'אלוחדה',
        transliteration: 'al-waḥda (Judaeo-Arabic)',
      ),
      TermExpression(
        language: 'he',
        form: 'האחדות',
        transliteration: 'ha-aḥdut',
        variants: ['אחדות', 'היחוד'],
      ),
      TermExpression(
        language: 'grc',
        form: 'ἑνότης',
        transliteration: 'henótēs',
        variants: ['τὸ ἕν', 'ἑνότητος'],
      ),
      TermExpression(language: 'la', form: 'unitas', variants: ['unitatis', 'unitatem']),
    ],
  ),
  TermConcept(
    id: 'first-philosophy',
    label: 'First Philosophy / Metaphysics',
    domain: 'Metaphysics / Classification of Sciences',
    sense: 'The highest theoretical science investigating being qua being and first causes',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'الفلسفة الأولى',
        transliteration: 'al-falsafa al-ūlā',
        variants: ['فلسفة أولى', 'العلم الإلهي'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'אלפלספה אלאולי',
        transliteration: 'al-falsafa al-ūlā (Judaeo-Arabic)',
      ),
      TermExpression(
        language: 'he',
        form: 'הפילוסופיה הראשונה',
        transliteration: 'ha-filosofiyah ha-rishonah',
        variants: ['החכמה האלהית'],
      ),
      TermExpression(
        language: 'grc',
        form: 'πρώτη φιλοσοφία',
        transliteration: 'prṓtē philosophía',
        variants: ['φιλοσοφία πρώτη'],
      ),
      TermExpression(
        language: 'la',
        form: 'philosophia prima',
        variants: ['prima philosophia', 'primae philosophiae'],
      ),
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
      final matcher = _TermMatcher(exprs, packLang);
      for (var p = 0; p < pack.passageCount; p++) {
        final text = pack.passageText(p);
        final match = matcher.find(text);
        if (match == null) continue;
        final (start, end, crossScript) = match;
        found.add(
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

  (int, int, bool)? find(String text) {
    (int, int, bool)? alternative;
    final words = _words.allMatches(text).iterator;
    while (words.moveNext()) {
      final word = words.current;
      final widths = _lengths[fold(word[0]!, language)];
      if (widths == null) continue;
      // Only scan ahead after a possible first word. Punctuation between
      // terms cannot turn two separate sentences into an attestation.
      var end = word.end;
      for (var width = 1; ; width++) {
        if (widths.contains(width)) {
          final phrase = text.substring(word.start, end).replaceAll(_spaces, ' ');
          final key = fold(phrase, language);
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
