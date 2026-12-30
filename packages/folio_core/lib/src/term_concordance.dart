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

import 'dart:typed_data';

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
  TermConcept(
    id: 'form-hylomorphism',
    label: 'Form (Hylomorphic)',
    domain: 'Metaphysics / Natural Philosophy',
    sense:
        'The intelligible, determining principle of a hylomorphic composite as opposed to matter',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'صورة',
        transliteration: 'ṣūra',
        variants: ['الصورة', 'صورة جوهرية'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'צורה',
        transliteration: 'ṣūra (Judaeo-Arabic)',
        variants: ['אלצורה'],
      ),
      TermExpression(
        language: 'he',
        form: 'צורה',
        transliteration: 'tzurah',
        variants: ['הצורה', 'צורה עצמית'],
      ),
      TermExpression(
        language: 'grc',
        form: 'εἶδος',
        transliteration: 'eîdos',
        variants: ['μορφή', 'εἴδους', 'μορφῆς'],
      ),
      TermExpression(
        language: 'la',
        form: 'forma',
        variants: ['forma substantialis', 'formae', 'formam'],
      ),
    ],
  ),
  TermConcept(
    id: 'actuality-entelechy',
    label: 'Actuality / Perfection',
    domain: 'Metaphysics',
    sense: 'Realized being or activity as opposed to mere capacity or potentiality',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'بالفعل',
        transliteration: 'bi-l-fiʿl',
        variants: ['فعل', 'الفعل', 'كمال', 'الكمال'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'באלפעל',
        transliteration: 'bi-l-fiʿl (Judaeo-Arabic)',
        variants: ['אלפעל', 'אלכמאל'],
      ),
      TermExpression(
        language: 'he',
        form: 'בפועל',
        transliteration: 'ba-poʿal',
        variants: ['הפועל', 'שלמות'],
      ),
      TermExpression(
        language: 'grc',
        form: 'ἐνέργεια',
        transliteration: 'enérgeia',
        variants: ['ἐντελέχεια', 'ἐνεργείᾳ', 'ἐντελεχείᾳ'],
      ),
      TermExpression(language: 'la', form: 'actus', variants: ['in actu', 'actu', 'actus purus']),
    ],
  ),
  TermConcept(
    id: 'potentiality',
    label: 'Potentiality / Power',
    domain: 'Metaphysics',
    sense: 'Capacity to become or undergo change prior to actualization',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'بالقوة',
        transliteration: 'bi-l-quwwa',
        variants: ['قوة', 'القوة'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'באלקוה',
        transliteration: 'bi-l-quwwa (Judaeo-Arabic)',
        variants: ['אלקוה'],
      ),
      TermExpression(
        language: 'he',
        form: 'בכח',
        transliteration: 'ba-koach',
        variants: ['בכוח', 'כח', 'הכח'],
      ),
      TermExpression(
        language: 'grc',
        form: 'δύναμις',
        transliteration: 'dýnamis',
        variants: ['δυνάμει', 'δυνάμεως'],
      ),
      TermExpression(
        language: 'la',
        form: 'potentia',
        variants: ['in potentia', 'potentiae', 'potentiam'],
      ),
    ],
  ),
  TermConcept(
    id: 'final-cause',
    label: 'Final Cause / End',
    domain: 'Metaphysics / Causality',
    sense: 'That for the sake of which a thing exists or an action occurs',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'العلة الغائية',
        transliteration: 'al-ʿilla al-ġāʾiyya',
        variants: ['علة غائية', 'الغاية', 'السبب الغائي'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'אלעלה אלגאייה',
        transliteration: 'al-ʿilla al-ġāʾiyya (Judaeo-Arabic)',
        variants: ['אלגאיה'],
      ),
      TermExpression(
        language: 'he',
        form: 'הסבה התכליתית',
        transliteration: 'ha-sibbah ha-takhlitit',
        variants: ['סיבה תכליתית', 'תכלית'],
      ),
      TermExpression(
        language: 'grc',
        form: 'τέλος',
        transliteration: 'télos',
        variants: ['τὸ οὗ ἕνεκα', 'οὗ ἕνεκα'],
      ),
      TermExpression(language: 'la', form: 'causa finalis', variants: ['finis', 'causae finalis']),
    ],
  ),
  TermConcept(
    id: 'efficient-cause',
    label: 'Efficient Cause / Agent',
    domain: 'Metaphysics / Causality',
    sense: 'The primary source of motion, rest, or coming-to-be',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'العلة الفاعلة',
        transliteration: 'al-ʿilla al-fāʿila',
        variants: ['علة فاعلة', 'الفاعل', 'السبب الفاعل'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'אלעלה אלפאעלה',
        transliteration: 'al-ʿilla al-fāʿila (Judaeo-Arabic)',
        variants: ['אלפאעל'],
      ),
      TermExpression(
        language: 'he',
        form: 'הסבה הפועלת',
        transliteration: 'ha-sibbah ha-poʿelet',
        variants: ['סיבה פועלת', 'הפועל'],
      ),
      TermExpression(
        language: 'grc',
        form: 'ποιητικὸν αἴτιον',
        transliteration: 'poiētikòn aítion',
        variants: ['ἀρχὴ τῆς κινήσεως', 'αἴτιον ποιητικόν'],
      ),
      TermExpression(
        language: 'la',
        form: 'causa efficiens',
        variants: ['causa agens', 'causae efficientis'],
      ),
    ],
  ),
  TermConcept(
    id: 'demonstration-proof',
    label: 'Demonstration (Apodeictic Proof)',
    domain: 'Logic / Epistemology',
    sense:
        'Scientific syllogism from true, primary, and necessary premises producing certain knowledge',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'برهان',
        transliteration: 'burhān',
        variants: ['البرهان', 'براهين'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'ברהאן',
        transliteration: 'burhān (Judaeo-Arabic)',
        variants: ['אלברהאן'],
      ),
      TermExpression(
        language: 'he',
        form: 'מופת',
        transliteration: 'mofet',
        variants: ['המופת', 'מופת חותך'],
      ),
      TermExpression(
        language: 'grc',
        form: 'ἀπόδειξις',
        transliteration: 'apódeixis',
        variants: ['ἀποδείξεως', 'ἀπόδειξιν'],
      ),
      TermExpression(
        language: 'la',
        form: 'demonstratio',
        variants: ['demonstrationis', 'demonstrationem'],
      ),
    ],
  ),
  TermConcept(
    id: 'syllogism',
    label: 'Syllogism',
    domain: 'Logic',
    sense: 'Deductive argument in which a conclusion follows necessarily from stated premises',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'قياس',
        transliteration: 'qiyās',
        variants: ['القياس', 'القياس البرهاني'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'קיאס',
        transliteration: 'qiyās (Judaeo-Arabic)',
        variants: ['אלקיאס'],
      ),
      TermExpression(
        language: 'he',
        form: 'הקש',
        transliteration: 'heqqesh',
        variants: ['ההקש', 'היקש'],
      ),
      TermExpression(
        language: 'grc',
        form: 'συλλογισμός',
        transliteration: 'syllogismós',
        variants: ['συλλογισμοῦ', 'συλλογισμόν'],
      ),
      TermExpression(language: 'la', form: 'syllogismus', variants: ['syllogismi', 'syllogismum']),
    ],
  ),
  TermConcept(
    id: 'soul-psyche',
    label: 'Soul',
    domain: 'Psychology / Natural Philosophy',
    sense: 'First actuality of a natural body having life potentially',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'نفس',
        transliteration: 'nafs',
        variants: ['النفس', 'النفوس'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'נפס',
        transliteration: 'nafs (Judaeo-Arabic)',
        variants: ['אלנפס'],
      ),
      TermExpression(
        language: 'he',
        form: 'נפש',
        transliteration: 'nefesh',
        variants: ['הנפש', 'נשמה'],
      ),
      TermExpression(
        language: 'grc',
        form: 'ψυχή',
        transliteration: 'psychḗ',
        variants: ['ψυχῆς', 'ψυχήν'],
      ),
      TermExpression(language: 'la', form: 'anima', variants: ['animae', 'animam']),
    ],
  ),
  TermConcept(
    id: 'rational-soul',
    label: 'Rational Soul',
    domain: 'Psychology / Noetics',
    sense: 'The intellectual faculty of the human soul capable of grasping universals',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'النفس الناطقة',
        transliteration: 'al-nafs al-nāṭiqa',
        variants: ['نفس ناطقة'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'אלנפס אלנאטקה',
        transliteration: 'al-nafs al-nāṭiqa (Judaeo-Arabic)',
      ),
      TermExpression(
        language: 'he',
        form: 'הנפש המדברת',
        transliteration: 'ha-nefesh ha-medabberet',
        variants: ['הנפש המשכלת', 'נפש מדברת'],
      ),
      TermExpression(
        language: 'grc',
        form: 'ψυχὴ λογική',
        transliteration: 'psychḕ logikḗ',
        variants: ['νοητικὴ ψυχή', 'λογικὸν μέρος'],
      ),
      TermExpression(
        language: 'la',
        form: 'anima rationalis',
        variants: ['anima intellectiva', 'animae rationalis'],
      ),
    ],
  ),
  TermConcept(
    id: 'emanation-overflow',
    label: 'Emanation / Overflow',
    domain: 'Neoplatonic & Medieval Cosmology',
    sense: 'Non-temporal derivation of intellects and forms from the First Principle',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'فيض',
        transliteration: 'fayḍ',
        variants: ['الفيض', 'الفيض الإلهي'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'פיץ',
        transliteration: 'fayḍ (Judaeo-Arabic)',
        variants: ['אלפיץ'],
      ),
      TermExpression(
        language: 'he',
        form: 'שפע',
        transliteration: 'shefaʿ',
        variants: ['השפע', 'השפע האלהי'],
      ),
      TermExpression(
        language: 'grc',
        form: 'πρόοδος',
        transliteration: 'próodos',
        variants: ['ἀπόρροια', 'ἔκλαμψις'],
      ),
      TermExpression(
        language: 'la',
        form: 'emanatio',
        variants: ['fluxus', 'influentia', 'emanationis'],
      ),
    ],
  ),
  TermConcept(
    id: 'eternity-of-world',
    label: 'Eternity of the World',
    domain: 'Cosmology / Kalām / Scholasticism',
    sense: 'Debate over whether the cosmos is pre-eternal or created after non-existence',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'قدم العالم',
        transliteration: 'qidam al-ʿālam',
        variants: ['أزلية العالم'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'קדם אלעאלם',
        transliteration: 'qidam al-ʿālam (Judaeo-Arabic)',
      ),
      TermExpression(
        language: 'he',
        form: 'קדמות העולם',
        transliteration: 'qadmut ha-ʿolam',
        variants: ['קדמות'],
      ),
      TermExpression(
        language: 'grc',
        form: 'ἀϊδιότης τοῦ κόσμου',
        transliteration: 'aïdiótēs toû kósmou',
        variants: ['ἀΐδιος ὁ κόσμος'],
      ),
      TermExpression(
        language: 'la',
        form: 'aeternitas mundi',
        variants: ['de aeternitate mundi', 'mundus aeternus'],
      ),
    ],
  ),
  TermConcept(
    id: 'divine-attributes',
    label: 'Divine Attributes',
    domain: 'Theology / Kalām / Metaphysics',
    sense: 'Predicates attributed to God (essential, relational, or via negation)',
    expressions: [
      TermExpression(
        language: 'ar',
        form: 'صفات الله',
        transliteration: 'ṣifāt Allāh',
        variants: ['الصفات الإلهية', 'الصفات'],
      ),
      TermExpression(
        language: 'ar',
        script: 'Hebr',
        form: 'צפאת אללה',
        transliteration: 'ṣifāt Allāh (Judaeo-Arabic)',
        variants: ['אלצפאת'],
      ),
      TermExpression(
        language: 'he',
        form: 'תוארי האל',
        transliteration: 'toʾarei ha-El',
        variants: ['התארים', 'תארי השלילה'],
      ),
      TermExpression(
        language: 'grc',
        form: 'θεῖα ὀνόματα',
        transliteration: 'theîa onómata',
        variants: ['θεῖαι ἰδιότητες'],
      ),
      TermExpression(
        language: 'la',
        form: 'attributa divina',
        variants: ['nomina divina', 'divina attributa'],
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

  late final ({Map<String, Map<String, List<int>>> byLangFold, Map<String, List<int>> byJaKey})
  _lookupIndex = () {
    final byLangFold = <String, Map<String, List<int>>>{};
    final byJaKey = <String, List<int>>{};
    for (var i = 0; i < concepts.length; i++) {
      for (final expr in concepts[i].expressions) {
        final lang = _normLang(expr.language);
        final langMap = byLangFold[lang] ??= <String, List<int>>{};
        final isJaLang = lang == 'ar' || lang == 'he';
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
    return (byLangFold: byLangFold, byJaKey: byJaKey);
  }();

  List<TermAttestation> get attestations => List<TermAttestation>.unmodifiable(_attestations);

  /// Records a verified or candidate attestation.
  void addAttestation(TermAttestation attestation) => _attestations.add(attestation);

  /// Finds matching concepts for a query in any supported language/script,
  /// including cross-script Judaeo-Arabic ↔ Arabic normalization.
  List<TermConcept> lookup(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final index = _lookupIndex;
    final hitIndices = <int>{};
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
      if (_lengths.containsKey(fold(m[0]!, language))) return true;
    }
    return false;
  }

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
