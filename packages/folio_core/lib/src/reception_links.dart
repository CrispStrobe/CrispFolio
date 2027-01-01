/// Reviewed, citable translation and reception links tracing intellectual
/// transmission across languages, works, and editions (`SCH-10`).
///
/// Links reference canonical [ScholarlyWorkRecord.id] (`work:<author>/<work>`)
/// identifiers from `scholarly_identity.dart` and keep reviewed scholarly links
/// strictly distinct from editorial notes and unreviewed automatic candidates.
///
/// Pure Dart, no `dart:io`.
library;

import 'pack.dart';
import 'scholarly_identity.dart';
import 'search_scopes.dart';
import 'term_concordance.dart';

/// Scholarly relationship between a source work/passage and a receiving work,
/// translation, commentary, gloss, abridgement, verse adaptation, continuation,
/// or refutation (`SCH-10` / `CAT-06`).
enum ReceptionRelationKind {
  /// Direct translation from one language/script into another (kept under the
  /// established work grouping rather than counted as an independent work).
  translation,

  /// Running or thematic commentary on the source work.
  commentary,

  /// Marginal, interlinear, or supercommentary gloss (ḥāshiya / glossa).
  gloss,

  /// Epitome, paraphrase, or abridgement.
  abridgement,

  /// Versified didactic or poetic adaptation (manẓūma / urjūza / hexameter).
  verseAdaptation,

  /// Explicit sequel, supplement, or continuation (dhayl / takmila / supplementum).
  continuation,

  /// Explicit quotation or cited passage dependence.
  quotation,

  /// Explicit philosophical or theological refutation / response.
  refutation,

  /// Documented conceptual or textual reception without full commentary.
  reception,
}

/// Verification status of a translation or reception link (`SCH-10`).
enum ReceptionReviewStatus {
  /// Confirmed by scholarly review with citable bibliographic evidence.
  reviewed,

  /// Explicitly attested in an edition's apparatus, preface, or colophon.
  editorial,

  /// Automatically proposed link awaiting scholarly verification.
  candidate,
}

/// One citable translation or reception link between two works/passages.
class ReceptionLink {
  const ReceptionLink({
    required this.id,
    required this.sourceWorkId,
    required this.targetWorkId,
    required this.relation,
    required this.status,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.evidence,
    this.sourceRef = '',
    this.targetRef = '',
    this.sourceEditionId = '',
    this.targetEditionId = '',
    this.externalSourceTitle = '',
    this.externalTargetTitle = '',
    this.agent = '',
    this.date = '',
    this.citation = '',
  });

  final String id;

  /// Canonical source work ID (`work:<author>/<work>`, or `external:<slug>`
  /// when referencing an unresolved external base work).
  final String sourceWorkId;

  /// Canonical receiving work ID (`work:<author>/<work>`, same work ID for
  /// a translation into a new target language, or `external:<slug>`).
  final String targetWorkId;

  final ReceptionRelationKind relation;
  final ReceptionReviewStatus status;
  final String sourceLanguage;
  final String targetLanguage;

  /// Concise summary of the scholarly basis for this link.
  final String evidence;

  final String sourceRef;
  final String targetRef;
  final String sourceEditionId;
  final String targetEditionId;

  /// Human-readable title for an unresolved external base work when
  /// [sourceWorkId] is not in the canonical work registry.
  final String externalSourceTitle;

  /// Human-readable title for an unresolved external derivative work when
  /// [targetWorkId] is not in the canonical work registry.
  final String externalTargetTitle;

  /// Translator, commentator, or intermediary (e.g. `Samuel ibn Tibbon`).
  final String agent;

  /// Historical date or century of transmission (e.g. `1204`, `c. 1246–1247`).
  final String date;

  /// Citable scholarly or primary-source reference.
  final String citation;

  Map<String, Object?> toJson() => {
    'id': id,
    'sourceWorkId': sourceWorkId,
    'targetWorkId': targetWorkId,
    'relation': relation.name,
    'status': status.name,
    'sourceLanguage': sourceLanguage,
    'targetLanguage': targetLanguage,
    'evidence': evidence,
    if (sourceRef.isNotEmpty) 'sourceRef': sourceRef,
    if (targetRef.isNotEmpty) 'targetRef': targetRef,
    if (sourceEditionId.isNotEmpty) 'sourceEditionId': sourceEditionId,
    if (targetEditionId.isNotEmpty) 'targetEditionId': targetEditionId,
    if (externalSourceTitle.isNotEmpty) 'externalSourceTitle': externalSourceTitle,
    if (externalTargetTitle.isNotEmpty) 'externalTargetTitle': externalTargetTitle,
    if (agent.isNotEmpty) 'agent': agent,
    if (date.isNotEmpty) 'date': date,
    if (citation.isNotEmpty) 'citation': citation,
  };

  factory ReceptionLink.fromJson(Map<String, Object?> json) => ReceptionLink(
    id: json['id'] as String? ?? '',
    sourceWorkId: json['sourceWorkId'] as String? ?? '',
    targetWorkId: json['targetWorkId'] as String? ?? '',
    relation: ReceptionRelationKind.values.firstWhere(
      (r) => r.name == json['relation'],
      orElse: () => ReceptionRelationKind.reception,
    ),
    status: ReceptionReviewStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => ReceptionReviewStatus.candidate,
    ),
    sourceLanguage: json['sourceLanguage'] as String? ?? '',
    targetLanguage: json['targetLanguage'] as String? ?? '',
    evidence: json['evidence'] as String? ?? '',
    sourceRef: json['sourceRef'] as String? ?? '',
    targetRef: json['targetRef'] as String? ?? '',
    sourceEditionId: json['sourceEditionId'] as String? ?? '',
    targetEditionId: json['targetEditionId'] as String? ?? '',
    externalSourceTitle: json['externalSourceTitle'] as String? ?? '',
    externalTargetTitle: json['externalTargetTitle'] as String? ?? '',
    agent: json['agent'] as String? ?? '',
    date: json['date'] as String? ?? '',
    citation: json['citation'] as String? ?? '',
  );
}

/// Reviewed pilot register of citable classical & medieval translation and
/// reception links aligned with [ScholarlyIdentity] canonical work IDs (`SCH-10`).
const List<ReceptionLink> pilotReceptionLinks = [
  ReceptionLink(
    id: 'rec-aristotle-metaphysics-shifa',
    sourceWorkId: 'work:aristotle/metaphysics',
    targetWorkId: 'work:ibn-sina/kitab-al-shifa',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'ar',
    agent: 'Ibn Sīnā',
    date: 'c. 1020–1027',
    evidence:
        'Ilāhiyyāt of al-Šifāʾ restructures Aristotelian metaphysics around being qua being and the Necessary Existent.',
    citation: 'Ibn Sīnā, al-Šifāʾ: al-Ilāhiyyāt I.1–7',
  ),
  ReceptionLink(
    id: 'rec-shifa-de-ente',
    sourceWorkId: 'work:ibn-sina/kitab-al-shifa',
    targetWorkId: 'work:thomas-aquinas/de-ente-et-essentia',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'la',
    agent: 'Dominicus Gundissalinus / Thomas Aquinas',
    date: 'c. 1252–1256',
    evidence:
        'Aquinas cites Avicenna’s Metaphysics (Latin trans.) in the opening distinction of ens, essentia, and quidditas.',
    citation: 'Thomas Aquinas, De ente et essentia, prooem. & c. 1–4',
  ),
  ReceptionLink(
    id: 'rec-shifa-tahafut-ghazali',
    sourceWorkId: 'work:ibn-sina/kitab-al-shifa',
    targetWorkId: 'work:al-ghazali/tahafut-al-falasifa',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'ar',
    agent: 'Abū Ḥāmid al-Ġazālī',
    date: '1095',
    evidence:
        'Twenty philosophical discussions critiquing Ibn Sīnā and al-Fārābī on eternity of the world, divine knowledge, and causality.',
    citation: 'al-Ġazālī, Tahāfut al-falāsifa, Discussions 1–20',
  ),
  ReceptionLink(
    id: 'rec-tahafut-ghazali-rushd',
    sourceWorkId: 'work:al-ghazali/tahafut-al-falasifa',
    targetWorkId: 'work:ibn-rushd/tahafut-al-tahafut',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'ar',
    agent: 'Ibn Rušd (Averroes)',
    date: 'c. 1180',
    evidence:
        'Point-by-point lemma quotation and philosophical reply to al-Ġazālī’s Tahāfut al-falāsifa.',
    citation: 'Ibn Rušd, Tahāfut al-tahāfut, Discussions 1–20',
  ),
  ReceptionLink(
    id: 'rec-aristotle-de-anima-summa',
    sourceWorkId: 'work:aristotle/de-anima',
    targetWorkId: 'work:thomas-aquinas/summa-theologiae',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'William of Moerbeke / Thomas Aquinas',
    date: 'c. 1266–1268',
    sourceRef: 'III.5',
    targetRef: 'I, q. 79, a. 3–4',
    evidence:
        'Noetics of the active and possible intellect in ST I, q. 79 draws directly on De anima III.4–5.',
    citation: 'Thomas Aquinas, Summa theologiae I, q. 79, a. 3–4',
  ),
  ReceptionLink(
    id: 'rec-aristotle-ne-summa',
    sourceWorkId: 'work:aristotle/nicomachean-ethics',
    targetWorkId: 'work:thomas-aquinas/summa-theologiae',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Robert Grosseteste / Thomas Aquinas',
    date: 'c. 1271–1272',
    evidence:
        'Virtue ethics and beatitude structure of ST I-II & II-II cite Grosseteste’s Latin Nicomachean Ethics throughout.',
    citation: 'Thomas Aquinas, Summa theologiae I-II, qq. 1–5, 55–67',
  ),
  ReceptionLink(
    id: 'rec-guide-ibn-tibbon',
    sourceWorkId: 'work:maimonides/guide-for-the-perplexed',
    targetWorkId: 'work:maimonides/guide-for-the-perplexed',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'jrb',
    targetLanguage: 'he',
    agent: 'Samuel ibn Tibbon',
    date: '1204',
    evidence:
        'Authorized medieval Hebrew translation (Moreh Nevukhim) from Maimonides’ Judaeo-Arabic Dalālat al-ḥāʾirīn.',
    citation: 'Maimonides, Letter to Samuel ibn Tibbon (1199); Moreh Nevukhim (1204)',
  ),
  ReceptionLink(
    id: 'rec-guide-dux-neutrorum',
    sourceWorkId: 'work:maimonides/guide-for-the-perplexed',
    targetWorkId: 'work:maimonides/guide-for-the-perplexed',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'he',
    targetLanguage: 'la',
    agent: 'Anonymous (via al-Ḥarīzī Hebrew version)',
    date: 'c. 1230–1240',
    evidence:
        'Medieval Latin translation (Dux neutrorum) transmitting Maimonides to Albert the Great, Aquinas, and Meister Eckhart.',
    citation: 'Dux seu Director dubitantium aut perplexorum (Paris, 1520)',
  ),
  ReceptionLink(
    id: 'rec-guide-summa-contra-gentiles',
    sourceWorkId: 'work:maimonides/guide-for-the-perplexed',
    targetWorkId: 'work:thomas-aquinas/summa-contra-gentiles',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'la',
    agent: 'Thomas Aquinas',
    date: 'c. 1259–1265',
    evidence:
        'Engages Rabbi Moyses (via Dux neutrorum) on divine attributes, creation, and prophecy.',
    citation: 'Thomas Aquinas, Summa contra Gentiles I.22, I.30–34, II.38',
  ),
  ReceptionLink(
    id: 'rec-kuzari-judah-ibn-tibbon',
    sourceWorkId: 'work:judah-halevi/kuzari',
    targetWorkId: 'work:judah-halevi/kuzari',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'jrb',
    targetLanguage: 'he',
    agent: 'Judah ibn Tibbon',
    date: '1167',
    evidence:
        'Classical medieval Hebrew translation (Sefer ha-Kuzari) from Judah Halevi’s Judaeo-Arabic original.',
    citation: 'Judah ibn Tibbon, Sefer ha-Kuzari (Lunel, 1167)',
  ),
  ReceptionLink(
    id: 'rec-duties-judah-ibn-tibbon',
    sourceWorkId: 'work:bahya-ibn-paquda/duties-of-the-heart',
    targetWorkId: 'work:bahya-ibn-paquda/duties-of-the-heart',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'jrb',
    targetLanguage: 'he',
    agent: 'Judah ibn Tibbon',
    date: '1161',
    evidence:
        'Standard Hebrew translation (Ḥovot ha-Levavot) from Baḥya ibn Paqūda’s Judaeo-Arabic Kitāb al-hidāya ilā farāʾiḍ al-qulūb.',
    citation: 'Judah ibn Tibbon, Ḥovot ha-Levavot (Lunel, 1161)',
  ),
  ReceptionLink(
    id: 'rec-amanat-judah-ibn-tibbon',
    sourceWorkId: 'work:saadia-gaon/kitab-al-amanat-wa-l-itiqadat',
    targetWorkId: 'work:saadia-gaon/kitab-al-amanat-wa-l-itiqadat',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'jrb',
    targetLanguage: 'he',
    agent: 'Judah ibn Tibbon',
    date: '1186',
    evidence:
        'Standard Hebrew translation (Sefer ha-Emunot ve-ha-Deʿot) from Saadia Gaon’s Judaeo-Arabic original.',
    citation: 'Judah ibn Tibbon, Sefer ha-Emunot ve-ha-Deʿot (1186)',
  ),
  ReceptionLink(
    id: 'rec-augustine-trinity-itinerarium',
    sourceWorkId: 'work:augustine/de-trinitate',
    targetWorkId: 'work:bonaventure/itinerarium-mentis-in-deum',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'la',
    agent: 'Bonaventure',
    date: '1259',
    evidence:
        'Memory–intellect–will Trinitarian vestige and image psychology in Itinerarium c. 3 draws directly on Augustine’s De Trinitate.',
    citation: 'Bonaventure, Itinerarium mentis in Deum, c. 3',
  ),
  ReceptionLink(
    id: 'rec-plato-timaeus-calcidius',
    sourceWorkId: 'work:plato/timaeus',
    targetWorkId: 'work:plato/timaeus',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Calcidius',
    date: '4th c. CE',
    sourceRef: '17a–53c',
    evidence:
        'Late-antique Latin translation and commentary transmitting Plato’s Timaeus to the School of Chartres.',
    citation: 'Calcidius, Timaeus a Calcidio translatus commentarioque instructus',
  ),
  ReceptionLink(
    id: 'rec-aristotle-categories-boethius',
    sourceWorkId: 'work:aristotle/categories',
    targetWorkId: 'work:aristotle/categories',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Boethius',
    date: 'c. 510 CE',
    evidence:
        'Boethius’s Latin translation and commentary on the Categories formed a cornerstone of the medieval logica vetus.',
    citation: 'Boethius, In Categorias Aristotelis libri quattuor (PL 64, 159–294)',
  ),
  ReceptionLink(
    id: 'rec-aristotle-de-anima-shifa',
    sourceWorkId: 'work:aristotle/de-anima',
    targetWorkId: 'work:ibn-sina/kitab-al-shifa',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'ar',
    agent: 'Ibn Sīnā',
    date: 'c. 1020–1027',
    evidence:
        'Kitāb al-Nafs of al-Šifāʾ systematically develops Aristotelian psychology and the intellect doctrines of De anima III.',
    citation: 'Ibn Sīnā, al-Šifāʾ: al-Ṭabīʿiyyāt: al-Nafs I.1–V.7',
  ),
  ReceptionLink(
    id: 'rec-aristotle-metaphysics-scg',
    sourceWorkId: 'work:aristotle/metaphysics',
    targetWorkId: 'work:thomas-aquinas/summa-contra-gentiles',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Thomas Aquinas',
    date: 'c. 1259–1265',
    sourceRef: 'XII.6–7',
    targetRef: 'I.13–28',
    evidence:
        'Aquinas builds the unmoved-mover and pure-act arguments of Summa contra Gentiles I directly on Metaphysics XII.',
    citation: 'Thomas Aquinas, Summa contra Gentiles I.13, I.16, I.28',
  ),
  ReceptionLink(
    id: 'rec-shifa-isharat',
    sourceWorkId: 'work:ibn-sina/kitab-al-shifa',
    targetWorkId: 'work:ibn-sina/al-isharat-wa-l-tanbihat',
    relation: ReceptionRelationKind.abridgement,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'ar',
    agent: 'Ibn Sīnā',
    date: 'c. 1030–1034',
    evidence:
        'Late compressed synthesis of Avicennian logic, natural philosophy, and metaphysics from al-Šifāʾ in pointers and reminders.',
    citation: 'Ibn Sīnā, al-Išārāt wa-l-tanbīhāt, Namaṭ IV–VI',
  ),
  ReceptionLink(
    id: 'rec-ghazali-ihya-munqidh',
    sourceWorkId: 'work:al-ghazali/ihya-ulum-al-din',
    targetWorkId: 'work:al-ghazali/al-munqidh-min-al-dalal',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'ar',
    agent: 'Abū Ḥāmid al-Ġazālī',
    date: 'c. 1106–1109',
    evidence:
        'Autobiographical epistemology explicitly refers readers to Iḥyāʾ ʿulūm al-dīn and Tahāfut al-falāsifa for full expositions.',
    citation: 'al-Ġazālī, al-Munqiḏ min al-ḍalāl',
  ),
  ReceptionLink(
    id: 'rec-saadia-amanat-duties',
    sourceWorkId: 'work:saadia-gaon/kitab-al-amanat-wa-l-itiqadat',
    targetWorkId: 'work:bahya-ibn-paquda/duties-of-the-heart',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'jrb',
    targetLanguage: 'jrb',
    agent: 'Baḥya ibn Paqūda',
    date: 'c. 1080',
    evidence:
        'Baḥya explicitly cites Saadia Gaon’s Kitāb al-amānāt in the introduction and builds on his kalām proofs of divine unity.',
    citation: 'Baḥya ibn Paqūda, Kitāb al-hidāya ilā farāʾiḍ al-qulūb, Intro. & Gate I',
  ),
  ReceptionLink(
    id: 'rec-saadia-amanat-guide',
    sourceWorkId: 'work:saadia-gaon/kitab-al-amanat-wa-l-itiqadat',
    targetWorkId: 'work:maimonides/guide-for-the-perplexed',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'jrb',
    targetLanguage: 'jrb',
    agent: 'Moses Maimonides',
    date: 'c. 1190',
    targetRef: 'I.71–76',
    evidence:
        'Maimonides critically surveys Geonic and kalām arguments on creation and unity in Guide I.71–76.',
    citation: 'Maimonides, Dalālat al-ḥāʾirīn I.71, I.73–76',
  ),
  ReceptionLink(
    id: 'rec-guide-summa-theologiae',
    sourceWorkId: 'work:maimonides/guide-for-the-perplexed',
    targetWorkId: 'work:thomas-aquinas/summa-theologiae',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'la',
    agent: 'Thomas Aquinas',
    date: 'c. 1266–1273',
    sourceRef: 'I.51–60',
    targetRef: 'I, q. 13, a. 2–5',
    evidence:
        'Aquinas explicitly engages Rabbi Moyses (via Dux neutrorum) on negative theology, divine names, and demonstrable eternity of the world.',
    citation: 'Thomas Aquinas, Summa theologiae I, q. 13, a. 2; I, q. 46, a. 1–2',
  ),
  ReceptionLink(
    id: 'rec-plato-republic-civitate',
    sourceWorkId: 'work:plato/republic',
    targetWorkId: 'work:augustine/de-civitate-dei',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Augustine of Hippo',
    date: '413–426 CE',
    evidence:
        'Augustine directly engages Plato’s Republic on civic justice, poets, and Platonic theology across Books II and VIII.',
    citation: 'Augustine, De civitate Dei II.14, VIII.4–12',
  ),
  ReceptionLink(
    id: 'rec-augustine-confessiones-itinerarium',
    sourceWorkId: 'work:augustine/confessiones',
    targetWorkId: 'work:bonaventure/itinerarium-mentis-in-deum',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'la',
    agent: 'Bonaventure',
    date: '1259',
    evidence:
        'Interior ascent through memory and illumination in Itinerarium draws directly on Augustine’s Confessiones Book X.',
    citation: 'Bonaventure, Itinerarium mentis in Deum, c. 1 & c. 3',
  ),
  ReceptionLink(
    id: 'rec-plato-republic-farabi-virtuous-city',
    sourceWorkId: 'work:plato/republic',
    targetWorkId: 'work:al-farabi/virtuous-city',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'ar',
    agent: 'Abū Naṣr al-Fārābī',
    date: 'c. 942–948',
    evidence:
        'Al-Fārābī recasts the Platonic philosopher-ruler and ideal politeia within an emanationist cosmology in Ārāʾ ahl al-madīna al-fāḍila.',
    citation: 'al-Fārābī, Ārāʾ ahl al-madīna al-fāḍila, ch. 15–19',
  ),
  ReceptionLink(
    id: 'rec-aristotle-de-anima-farabi-intellect',
    sourceWorkId: 'work:aristotle/de-anima',
    targetWorkId: 'work:al-farabi/on-the-intellect',
    relation: ReceptionRelationKind.commentary,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'ar',
    agent: 'Abū Naṣr al-Fārābī',
    date: 'c. 930–945',
    sourceRef: 'III.4–5',
    evidence:
        'Systematizes six senses of ʿaql (intellect), distinguishing potential, actual, acquired, and Active Intellect from De anima III.',
    citation: 'al-Fārābī, Risāla fī l-ʿaql (ed. Bouyges, pp. 12–36)',
  ),
  ReceptionLink(
    id: 'rec-farabi-intellect-latin',
    sourceWorkId: 'work:al-farabi/on-the-intellect',
    targetWorkId: 'work:al-farabi/on-the-intellect',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'la',
    agent: 'Dominicus Gundissalinus (attrib.)',
    date: '12th c.',
    evidence:
        'Toledo Latin translation (De intellectu et intellecto) transmitting Farabian intellect taxonomy to Latin scholastic psychology.',
    citation: 'De intellectu et intellecto (ed. Gilson, AHDLMA 4, 1929)',
  ),
  ReceptionLink(
    id: 'rec-farabi-intellect-guide',
    sourceWorkId: 'work:al-farabi/on-the-intellect',
    targetWorkId: 'work:maimonides/guide-for-the-perplexed',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'jrb',
    agent: 'Moses Maimonides',
    date: 'c. 1190',
    targetRef: 'I.68; II.4',
    evidence:
        'Maimonides adopts Farabian intellect doctrine (intellect, intelligizing subject, and intelligible object) and commends al-Fārābī in his letter to Ibn Tibbon.',
    citation: 'Maimonides, Dalālat al-ḥāʾirīn I.68, II.4',
  ),
  ReceptionLink(
    id: 'rec-aristotle-categories-farabi-sciences',
    sourceWorkId: 'work:aristotle/categories',
    targetWorkId: 'work:al-farabi/enumeration-of-sciences',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'ar',
    agent: 'Abū Naṣr al-Fārābī',
    date: 'c. 940',
    evidence:
        'Places Aristotelian logic and the Categories at the foundation of the curriculum in Iḥṣāʾ al-ʿulūm ch. 2.',
    citation: 'al-Fārābī, Iḥṣāʾ al-ʿulūm, ch. 2',
  ),
  ReceptionLink(
    id: 'rec-farabi-sciences-gerard-latin',
    sourceWorkId: 'work:al-farabi/enumeration-of-sciences',
    targetWorkId: 'work:al-farabi/enumeration-of-sciences',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'la',
    agent: 'Gerard of Cremona',
    date: 'c. 1170–1187',
    evidence:
        'Complete Toledo Latin translation (De scientiis) alongside Gundissalinus’s adaptation shaping Latin university classifications of knowledge.',
    citation: 'Gerard of Cremona, De scientiis (ed. González Palencia, 1953)',
  ),
  ReceptionLink(
    id: 'rec-shifa-latin-philosophia-prima',
    sourceWorkId: 'work:ibn-sina/kitab-al-shifa',
    targetWorkId: 'work:ibn-sina/kitab-al-shifa',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'la',
    agent: 'Dominicus Gundissalinus & Avendauth',
    date: 'c. 1150–1180',
    evidence:
        'Toledo Latin translation of al-Šifāʾ Metaphysics (Liber de philosophia prima) and Psychology (Liber de anima).',
    citation: 'Avicenna Latinus, Liber de philosophia prima sive scientia divina (ed. Van Riet)',
  ),
  ReceptionLink(
    id: 'rec-shifa-kuzari-critique',
    sourceWorkId: 'work:ibn-sina/kitab-al-shifa',
    targetWorkId: 'work:judah-halevi/kuzari',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'jrb',
    agent: 'Judah Halevi',
    date: 'c. 1140',
    targetRef: 'V.12–14',
    evidence:
        'Kuzari V.12 summarizes and critiques Avicennian psychology and intellect theory against prophetic experience.',
    citation: 'Judah Halevi, Kitāb al-radd wa-l-dalīl (Kuzari) V.12–14',
  ),
  ReceptionLink(
    id: 'rec-ghazali-tahafut-fasl-al-maqal',
    sourceWorkId: 'work:al-ghazali/tahafut-al-falasifa',
    targetWorkId: 'work:ibn-rushd/fasl-al-maqal',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'ar',
    agent: 'Ibn Rušd (Averroes)',
    date: 'c. 1179',
    evidence:
        'Juridical-philosophical rebuttal answering al-Ġazālī’s takfīr of the philosophers on eternity, divine knowledge of particulars, and bodily resurrection.',
    citation: 'Ibn Rušd, Faṣl al-maqāl (ed. Hourani / Butterworth)',
  ),
  ReceptionLink(
    id: 'rec-tahafut-rushd-latin-calonymos',
    sourceWorkId: 'work:ibn-rushd/tahafut-al-tahafut',
    targetWorkId: 'work:ibn-rushd/tahafut-al-tahafut',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'la',
    agent: 'Calo Calonymos (via Hebrew of Kalonymos ben David)',
    date: '1527',
    evidence:
        'Complete Renaissance Latin translation (Destructio destructionum) printed in Venice, superseding Calonymos ben Calonymos’s partial 1328 version.',
    citation: 'Averroes, Destructio destructionum philosophiae Algazelis (Venice, 1527)',
  ),
  ReceptionLink(
    id: 'rec-aristotle-metaphysics-guide',
    sourceWorkId: 'work:aristotle/metaphysics',
    targetWorkId: 'work:maimonides/guide-for-the-perplexed',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'jrb',
    agent: 'Moses Maimonides',
    date: 'c. 1190',
    sourceRef: 'XII.6–10',
    targetRef: 'II.Intro–2',
    evidence:
        'Maimonides’ twenty-five Aristotelian premises and proofs of the First Mover draw on Metaphysics XII and Physics VIII.',
    citation: 'Maimonides, Dalālat al-ḥāʾirīn II, Introduction & II.1–2',
  ),
  ReceptionLink(
    id: 'rec-aristotle-ne-mishneh-torah',
    sourceWorkId: 'work:aristotle/nicomachean-ethics',
    targetWorkId: 'work:maimonides/mishneh-torah',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'he',
    agent: 'Moses Maimonides',
    date: 'c. 1170–1180',
    sourceRef: 'II.6–9',
    targetRef: 'Hilkhot Deʿot 1.4',
    evidence:
        'Codifies the Aristotelian doctrine of the virtuous mean (derekh ha-emṣaʿit) as halakhic character ethics in Hilkhot Deʿot.',
    citation: 'Maimonides, Mishneh Torah, Sefer ha-Madda, Hilkhot Deʿot 1.4–5',
  ),
  ReceptionLink(
    id: 'rec-mishneh-torah-guide',
    sourceWorkId: 'work:maimonides/mishneh-torah',
    targetWorkId: 'work:maimonides/guide-for-the-perplexed',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'he',
    targetLanguage: 'jrb',
    agent: 'Moses Maimonides',
    date: 'c. 1190',
    sourceRef: 'Hilkhot Yesodei ha-Torah 1–4',
    targetRef: 'I.35; II.30',
    evidence:
        'The Guide explicitly cross-references Sefer ha-Madda on divine incorporeality, Maʿaseh Bereshit, and Maʿaseh Merkavah.',
    citation: 'Maimonides, Dalālat al-ḥāʾirīn I.35, I.71, III.Intro',
  ),
  ReceptionLink(
    id: 'rec-guide-buxtorf-latin',
    sourceWorkId: 'work:maimonides/guide-for-the-perplexed',
    targetWorkId: 'work:maimonides/guide-for-the-perplexed',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'he',
    targetLanguage: 'la',
    agent: 'Johannes Buxtorf the Younger',
    date: '1629',
    evidence:
        'Early-modern Latin translation (Doctor perplexorum) from Samuel ibn Tibbon’s Hebrew, read by Leibniz and Spinoza.',
    citation: 'J. Buxtorf, Rabbi Mosis Majemonidis liber Doctor perplexorum (Basel, 1629)',
  ),
  ReceptionLink(
    id: 'rec-guide-munk-french',
    sourceWorkId: 'work:maimonides/guide-for-the-perplexed',
    targetWorkId: 'work:maimonides/guide-for-the-perplexed',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'jrb',
    targetLanguage: 'fr',
    agent: 'Salomon Munk',
    date: '1856–1866',
    evidence:
        'Critical Judaeo-Arabic edition and annotated French translation (Le Guide des Égarés) in three volumes.',
    citation: 'S. Munk, Le Guide des Égarés, vols. I–III (Paris, 1856–1866)',
  ),
  ReceptionLink(
    id: 'rec-plato-phaedo-aristippus-latin',
    sourceWorkId: 'work:plato/phaedo',
    targetWorkId: 'work:plato/phaedo',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Henricus Aristippus',
    date: '1156',
    evidence:
        'Sicilian Greek-to-Latin translation giving medieval Western scholastics direct access to Plato’s Phaedo.',
    citation: 'Plato Latinus II: Phaedo interprete Henrico Aristippo (ed. Minio-Paluello, 1950)',
  ),
  ReceptionLink(
    id: 'rec-aristotle-ne-grosseteste-latin',
    sourceWorkId: 'work:aristotle/nicomachean-ethics',
    targetWorkId: 'work:aristotle/nicomachean-ethics',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Robert Grosseteste',
    date: 'c. 1246–1247',
    evidence:
        'First complete Greek-to-Latin translation of all ten books of the Nicomachean Ethics together with Greek commentaries.',
    citation: 'Aristoteles Latinus XXVI 1–3: Ethica Nicomachea, Translatio Roberti Grosseteste',
  ),
  ReceptionLink(
    id: 'rec-augustine-trinity-summa',
    sourceWorkId: 'work:augustine/de-trinitate',
    targetWorkId: 'work:thomas-aquinas/summa-theologiae',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'la',
    agent: 'Thomas Aquinas',
    date: 'c. 1266–1268',
    targetRef: 'I, qq. 27–43',
    evidence:
        'Aquinas’s treatise on the Trinity (processions, relations, persons, and psychological analogy) systematically synthesizes Augustine’s De Trinitate.',
    citation: 'Thomas Aquinas, Summa theologiae I, qq. 27–43',
  ),
  ReceptionLink(
    id: 'rec-porphyry-isagoge-boethius-latin',
    sourceWorkId: 'work:porphyry/isagoge',
    targetWorkId: 'work:porphyry/isagoge',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Boethius',
    date: 'c. 509',
    evidence:
        'Boethius’s Latin translation and dual commentary on Porphyry’s Isagoge framed the medieval Western debate over universals (genus, species, differentia).',
    citation:
        'Aristoteles Latinus I 6–7: Categoriarum Supplementa, Porphyrii Isagoge (ed. Minio-Paluello, 1966)',
  ),
  ReceptionLink(
    id: 'rec-porphyry-isagoge-syriac-athanasius',
    sourceWorkId: 'work:porphyry/isagoge',
    targetWorkId: 'work:porphyry/isagoge',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'syc',
    agent: 'Athanasius of Balad',
    date: '645',
    evidence:
        'Revised Syriac translation of Porphyry’s Isagoge used across West Syriac schools as the opening treatise of the Organon curriculum.',
    citation:
        'S. Brock, “The Syriac Commentary Tradition”, in Glosses and Commentaries on Aristotelian Logical Texts (1993)',
  ),
  ReceptionLink(
    id: 'rec-porphyry-isagoge-arabic-dimashqi',
    sourceWorkId: 'work:porphyry/isagoge',
    targetWorkId: 'work:porphyry/isagoge',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'ar',
    agent: 'Abū ʿUthmān al-Dimashqī',
    date: 'c. 900',
    evidence:
        'Standard Baghdad Arabic translation of Porphyry’s Isagoge preserved in the Paris Organon manuscript (BnF arabe 2346).',
    citation: 'ʿA. Badawī, Manṭiq Arisṭū, vol. III (Cairo, 1952), pp. 1021–1068',
  ),
  ReceptionLink(
    id: 'rec-porphyry-isagoge-hebrew-anatoli',
    sourceWorkId: 'work:porphyry/isagoge',
    targetWorkId: 'work:porphyry/isagoge',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'he',
    agent: 'Jacob Anatoli',
    date: '1232',
    evidence:
        'Hebrew translation of Averroes’s Middle Commentary on Porphyry’s Isagoge prepared in Naples, establishing standard Hebrew logical vocabulary.',
    citation:
        'H. A. Davidson, Averroes: Middle Commentary on Porphyry’s Isagoge (CCAA Hebrew, 1969)',
  ),
  ReceptionLink(
    id: 'rec-aristotle-de-int-boethius-latin',
    sourceWorkId: 'work:aristotle/de-interpretatione',
    targetWorkId: 'work:aristotle/de-interpretatione',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Boethius',
    date: 'c. 510–516',
    evidence:
        'Boethius’s Latin rendering of Peri hermeneias transmitted Aristotelian semantics, contradiction, and future contingents to Latin scholasticism.',
    citation:
        'Aristoteles Latinus II 1–2: De interpretatione vel Periermenias (ed. Minio-Paluello, 1965)',
  ),
  ReceptionLink(
    id: 'rec-aristotle-post-an-matta-arabic',
    sourceWorkId: 'work:aristotle/posterior-analytics',
    targetWorkId: 'work:aristotle/posterior-analytics',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'syc',
    targetLanguage: 'ar',
    agent: 'Abū Bishr Mattā ibn Yūnus',
    date: 'c. 910',
    evidence:
        'Arabic translation of the Posterior Analytics from Isḥāq ibn Ḥunayn’s Syriac version, foundational for al-Fārābī’s and Avicenna’s theory of demonstration (burhān).',
    citation: 'ʿA. Badawī, Manṭiq Arisṭū, vol. II (Cairo, 1949), pp. 309–465',
  ),
  ReceptionLink(
    id: 'rec-plotinus-enneads-kindi-arabic',
    sourceWorkId: 'work:plotinus/enneads',
    targetWorkId: 'work:al-kindi/on-first-philosophy',
    relation: ReceptionRelationKind.abridgement,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'ar',
    agent: 'Ibn Nāʿima al-Ḥimṣī / al-Kindī',
    date: 'c. 840',
    evidence:
        'Arabic adaptation of Enneads IV–VI (the Theology of Aristotle) produced in al-Kindī’s Baghdad circle informed On First Philosophy’s metaphysics of the True One.',
    citation: 'P. Adamson, The Arabic Plotinus (London, 2002)',
  ),
  ReceptionLink(
    id: 'rec-proclus-elements-aquinas',
    sourceWorkId: 'work:proclus/elements-of-theology',
    targetWorkId: 'work:thomas-aquinas/summa-theologiae',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'William of Moerbeke / Thomas Aquinas',
    date: '1268',
    evidence:
        'William of Moerbeke’s 1268 Latin translation of Proclus’s Elementatio theologica allowed Aquinas to identify the Liber de causis as an Arabic excerpt of Proclus.',
    citation: 'Thomas Aquinas, Super Librum de causis expositio (ed. Saffrey, 1954)',
  ),
  ReceptionLink(
    id: 'rec-pseudo-dionysius-eriugena-latin',
    sourceWorkId: 'work:pseudo-dionysius/de-divinis-nominibus',
    targetWorkId: 'work:pseudo-dionysius/de-divinis-nominibus',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'John Scotus Eriugena',
    date: 'c. 862',
    evidence:
        'Latin translation of the Corpus Dionysiacum for Charles the Bald, shaping Latin negative theology and Neoplatonic divine-names exegesis.',
    citation: 'P. Chevallier, Dionysiaca, vols. I–II (Bruges, 1937–1950)',
  ),
  ReceptionLink(
    id: 'rec-pseudo-dionysius-cusanus',
    sourceWorkId: 'work:pseudo-dionysius/de-divinis-nominibus',
    targetWorkId: 'work:nicholas-of-cusa/de-docta-ignorantia',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Nicholas of Cusa',
    date: '1440',
    sourceRef: 'De div. nom. 7.3',
    targetRef: 'I.16–26',
    evidence:
        'Nicholas of Cusa explicitly appeals to Pseudo-Dionysius’s apophatic theology in articulating learned ignorance and the coincidence of opposites.',
    citation: 'Nicolai de Cusa Opera Omnia I: De docta ignorantia (ed. Hoffmann & Klibansky, 1932)',
  ),
  ReceptionLink(
    id: 'rec-ibn-gabirol-fons-vitae-latin',
    sourceWorkId: 'work:solomon-ibn-gabirol/fons-vitae',
    targetWorkId: 'work:solomon-ibn-gabirol/fons-vitae',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'la',
    agent: 'Dominicus Gundissalinus & Johannes Hispanus',
    date: 'c. 1150',
    evidence:
        'Toledan Arabic-to-Latin translation preserving Ibn Gabirol’s (Avicebron’s) Fons vitae in full and transmitting universal hylomorphism to Bonaventure and Franciscan scholasticism.',
    citation: 'C. Baeumker, Avencebrolis (Ibn Gebirol) Fons Vitae (Münster, 1892–1895)',
  ),
  ReceptionLink(
    id: 'rec-ibn-rushd-long-da-scot-latin',
    sourceWorkId: 'work:ibn-rushd/long-commentary-de-anima',
    targetWorkId: 'work:ibn-rushd/long-commentary-de-anima',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'la',
    agent: 'Michael Scot',
    date: 'c. 1220–1230',
    evidence:
        'Complete Latin translation of Averroes’s Long Commentary on De anima (whose Arabic original is largely lost), sparking the 13th-century Latin Averroist intellect controversies.',
    citation:
        'F. S. Crawford, Averrois Cordubensis Commentarium Magnum in Aristotelis De Anima Libros (CCAA, 1953)',
  ),
  ReceptionLink(
    id: 'rec-ibn-sina-shifa-bar-hebraeus',
    sourceWorkId: 'work:ibn-sina/kitab-al-shifa',
    targetWorkId: 'work:bar-hebraeus/cream-of-wisdom',
    relation: ReceptionRelationKind.abridgement,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'syc',
    agent: 'Bar Hebraeus',
    date: 'c. 1285',
    evidence:
        'Bar Hebraeus’s Syriac encyclopaedia Ḥēwat Ḥekmtā (Cream of Wisdom) closely adapts the structure and philosophical terminology of Avicenna’s Kitāb al-Shifāʾ into Classical Syriac.',
    citation:
        'H. Takahashi, Aristotelian Meteorology in Syriac: Barhebraeus, Butyrum Sapientiae (Leiden, 2004)',
  ),
  ReceptionLink(
    id: 'rec-suhrawardi-ishraq-mulla-sadra',
    sourceWorkId: 'work:suhrawardi/hikmat-al-ishraq',
    targetWorkId: 'work:mulla-sadra/al-asfar-al-arbaa',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'ar',
    agent: 'Mullā Ṣadrā',
    date: 'c. 1606–1628',
    evidence:
        'Mullā Ṣadrā systematically synthesizes and critiques Suhrawardī’s Illuminationist metaphysics of light, inverting essence-primacy (aṣālat al-māhiyya) into primacy of existence (aṣālat al-wujūd).',
    citation: 'S. H. Rizvi, Mullā Ṣadrā and Metaphysics: Modulation of Being (London, 2009)',
  ),
  ReceptionLink(
    id: 'rec-maimonides-guide-gersonides',
    sourceWorkId: 'work:maimonides/guide-for-the-perplexed',
    targetWorkId: 'work:gersonides/milhamot-hashem',
    relation: ReceptionRelationKind.commentary,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'he',
    targetLanguage: 'he',
    agent: 'Gersonides',
    date: '1329',
    evidence:
        'Gersonides’s Milḥamot ha-Shem critically revises Maimonides’s positions on divine knowledge, providence, prophecy, and creation on Averroist Aristotelian grounds.',
    citation:
        'S. Feldman, Levi ben Gershom (Gersonides): The Wars of the Lord, vols. I–III (JPS, 1984–1999)',
  ),
  ReceptionLink(
    id: 'rec-gersonides-crescas-or-hashem',
    sourceWorkId: 'work:gersonides/milhamot-hashem',
    targetWorkId: 'work:hasdai-crescas/or-hashem',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'he',
    targetLanguage: 'he',
    agent: 'Hasdai Crescas',
    date: '1410',
    evidence:
        'Hasdai Crescas’s Or ha-Shem dismantles the Aristotelian physics presupposed by Maimonides and Gersonides (defending actual infinity, void, and continuous time).',
    citation: 'H. A. Wolfson, Crescas’ Critique of Aristotle (Harvard University Press, 1929)',
  ),
  ReceptionLink(
    id: 'rec-crescas-or-hashem-spinoza',
    sourceWorkId: 'work:hasdai-crescas/or-hashem',
    targetWorkId: 'work:spinoza/ethica',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'he',
    targetLanguage: 'la',
    agent: 'Baruch Spinoza',
    date: '1677',
    targetRef: 'Ep. 12; Ethica I, prop. 15 schol.',
    evidence:
        'Spinoza explicitly cites Rabbi Hasdai Crescas in Letter 12 on infinite magnitude and substance, building on Crescas’s critique of Aristotelian finitism.',
    citation:
        'B. Spinoza, Epistola XII (to Lodewijk Meyer, 20 April 1663); H. A. Wolfson, The Philosophy of Spinoza (1934)',
  ),
  ReceptionLink(
    id: 'rec-anselm-proslogion-descartes',
    sourceWorkId: 'work:anselm-of-canterbury/proslogion',
    targetWorkId: 'work:descartes/meditationes',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'la',
    agent: 'René Descartes',
    date: '1641',
    sourceRef: 'Proslogion II–III',
    targetRef: 'Meditatio V',
    evidence:
        'Descartes’s Fifth Meditation a priori proof of God’s existence from the idea of a supremely perfect being revives and transforms Anselm’s Proslogion argument.',
    citation:
        'R. Descartes, Meditationes de prima philosophia (AT VII, pp. 65–69; Objectiones I & Responsiones I)',
  ),
  ReceptionLink(
    id: 'rec-descartes-meditationes-kant',
    sourceWorkId: 'work:descartes/meditationes',
    targetWorkId: 'work:kant/kritik-der-reinen-vernunft',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'de',
    agent: 'Immanuel Kant',
    date: '1781',
    sourceRef: 'Meditatio V',
    targetRef: 'A592/B620–A602/B630',
    evidence:
        'Kant’s critique of the Cartesian ontological proof in the Transcendental Dialectic argues that “being” (Sein) is not a real predicate.',
    citation: 'I. Kant, Kritik der reinen Vernunft, A592/B620–A602/B630',
  ),
  ReceptionLink(
    id: 'rec-nagarjuna-mmk-shankara',
    sourceWorkId: 'work:nagarjuna/mulamadhyamakakarika',
    targetWorkId: 'work:shankara/brahmasutrabhashya',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'sa',
    targetLanguage: 'sa',
    agent: 'Śaṅkara',
    date: 'c. 700–750',
    targetRef: 'BSB II.2.28–32',
    evidence:
        'Śaṅkara’s Tarkapāda refutation of Buddhist Śūnyavāda and Vijñānavāda distinguishes Advaita Vedānta’s non-dual Brahman from Madhyamaka emptiness.',
    citation: 'Śaṅkara, Brahmasūtrabhāṣya II.2.28–32 (ed. J. L. Shastri)',
  ),
  ReceptionLink(
    id: 'rec-aristotle-poetics-matta-arabic',
    sourceWorkId: 'work:aristotle/poetics',
    targetWorkId: 'work:aristotle/poetics',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'syc',
    targetLanguage: 'ar',
    agent: 'Abū Bishr Mattā ibn Yūnus',
    date: 'c. 932',
    evidence:
        'Baghdad Syriac-to-Arabic translation of Aristotle’s Poetics (Kitāb al-Shiʿr) preserved in BnF arabe 2346 and commented on by al-Fārābī, Ibn Sīnā, and Ibn Rushd.',
    citation: 'Aristoteles Semitico-Latinus: Poetics (ed. J. Tkatsch, 1928–1932; D. Gutas, 2012)',
  ),
  ReceptionLink(
    id: 'rec-aristotle-poetics-hermannus-latin',
    sourceWorkId: 'work:aristotle/poetics',
    targetWorkId: 'work:aristotle/poetics',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'la',
    agent: 'Hermannus Alemannus',
    date: '1256',
    evidence:
        'Toledo Arabic-to-Latin translation of Ibn Rushd’s Middle Commentary on the Poetics, the principal medieval Latin access to Aristotle’s Poetics before Moerbeke.',
    citation: 'Aristoteles Latinus XXXIII: De arte poetica (ed. L. Minio-Paluello, 1968)',
  ),
  ReceptionLink(
    id: 'rec-aristotle-rhetoric-arabic',
    sourceWorkId: 'work:aristotle/rhetoric',
    targetWorkId: 'work:aristotle/rhetoric',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'ar',
    agent: 'Early Abbasid translator (BnF arabe 2346)',
    date: '9th c.',
    evidence:
        'Old Arabic translation of Aristotle’s Rhetoric (Kitāb al-Khaṭāba) transmitted inside the Baghdad Organon tradition.',
    citation: 'M. C. Lyons, Aristotle’s Ars Rhetorica: The Arabic Version (Cambridge, 1982)',
  ),
  ReceptionLink(
    id: 'rec-aristotle-de-caelo-ibn-bitriq-arabic',
    sourceWorkId: 'work:aristotle/de-caelo',
    targetWorkId: 'work:aristotle/de-caelo',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'ar',
    agent: 'Yaḥyā ibn al-Biṭrīq',
    date: 'early 9th c.',
    evidence:
        'Foundational Arabic translation of Aristotle’s De caelo (Kitāb al-Samāʾ wa-l-ʿālam), later revised by Ḥunayn ibn Isḥāq and rendered into Latin by Gerard of Cremona.',
    citation: 'G. Endress, Die arabischen Übersetzungen von Aristoteles’ Schrift De Caelo (1966)',
  ),
  ReceptionLink(
    id: 'rec-aristotle-de-caelo-gerard-latin',
    sourceWorkId: 'work:aristotle/de-caelo',
    targetWorkId: 'work:aristotle/de-caelo',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'la',
    agent: 'Gerard of Cremona',
    date: 'c. 1170',
    evidence:
        'Toledo Arabic-to-Latin translation of De caelo et mundo, standard in 13th-century Paris natural philosophy prior to Moerbeke.',
    citation: 'I. Opelt, “Zur Übersetzungstechnik des Gerhard von Cremona”, Glotta 38 (1959)',
  ),
  ReceptionLink(
    id: 'rec-aristotle-gc-ishaq-arabic',
    sourceWorkId: 'work:aristotle/de-generatione-et-corruptione',
    targetWorkId: 'work:aristotle/de-generatione-et-corruptione',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'syc',
    targetLanguage: 'ar',
    agent: 'Isḥāq ibn Ḥunayn',
    date: 'late 9th c.',
    evidence:
        'Arabic translation of De generatione et corruptione (Kitāb al-Kawn wa-l-fasād), underlying Ibn Rushd’s Middle Commentary and its Hebrew/Latin versions.',
    citation:
        'H. Eichner, Averroes’ Mittlerer Kommentar zu Aristoteles’ De generatione et corruptione (2005)',
  ),
  ReceptionLink(
    id: 'rec-plato-sophist-plotinus-enneads',
    sourceWorkId: 'work:plato/sophist',
    targetWorkId: 'work:plotinus/enneads',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'grc',
    agent: 'Plotinus',
    date: 'c. 263–268',
    sourceRef: 'Sophist 254d–259e',
    targetRef: 'Enn. VI.2',
    evidence:
        'Plotinus adopts Plato’s five megista genē from the Sophist (being, rest, motion, sameness, difference) as the primary genera of the intelligible world.',
    citation: 'Plotinus, Enneads VI.2.7–8 (ed. P. Henry & H.-R. Schwyzer)',
  ),
  ReceptionLink(
    id: 'rec-maimonides-millot-moses-ibn-tibbon',
    sourceWorkId: 'work:maimonides/millot-ha-higgayon',
    targetWorkId: 'work:maimonides/millot-ha-higgayon',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'jrb',
    targetLanguage: 'he',
    agent: 'Moses ibn Tibbon',
    date: '1254',
    evidence:
        'Standard medieval Hebrew translation of Maimonides’s Treatise on the Art of Logic (Millot ha-Higgayon), shaping Hebrew philosophical terminology across Europe.',
    citation: 'I. Efros, Maimonides’ Treatise on Logic (Makālah fi-Ṣināʿat al-Manṭik) (AAJR, 1938)',
  ),
  ReceptionLink(
    id: 'rec-leibniz-theodicee-kant-krv',
    sourceWorkId: 'work:leibniz/theodicee',
    targetWorkId: 'work:kant/kritik-der-reinen-vernunft',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'fr',
    targetLanguage: 'de',
    agent: 'Immanuel Kant',
    date: '1781',
    targetRef: 'A260/B316–A292/B349',
    evidence:
        'Kant’s Amphiboly of Concepts of Reflection and subsequent essay Über das Mißlingen aller philosophischen Versuche in der Theodicee (1791) critically reassess Leibnizian optimism and principle of sufficient reason.',
    citation: 'I. Kant, Kritik der reinen Vernunft (1781); AA VIII, pp. 253–271',
  ),
  ReceptionLink(
    id: 'rec-kant-krv-hegel-logik',
    sourceWorkId: 'work:kant/kritik-der-reinen-vernunft',
    targetWorkId: 'work:hegel/wissenschaft-der-logik',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'de',
    targetLanguage: 'de',
    agent: 'G. W. F. Hegel',
    date: '1812–1816',
    evidence:
        'Hegel’s Science of Logic systematically transforms Kant’s transcendental logic, antinomies, and categories into a dialectical ontology of Being, Essence, and Concept.',
    citation: 'G. W. F. Hegel, Wissenschaft der Logik (GW 11–12, 1812–1816)',
  ),
  ReceptionLink(
    id: 'rec-patanjali-yogasutra-al-biruni',
    sourceWorkId: 'work:patanjali/yogasutra',
    targetWorkId: 'work:al-biruni/india',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'sa',
    targetLanguage: 'ar',
    agent: 'Abū al-Rayḥān al-Bīrūnī',
    date: 'c. 1030',
    evidence:
        'Al-Bīrūnī’s Taḥqīq mā li-l-Hind repeatedly quotes and synthesizes his Arabic translation of Patañjali’s Yogasūtra alongside Sāṃkhya and Vedānta sources.',
    citation:
        'E. C. Sachau, Alberuni’s India (London, 1888); S. Pines & T. Gelblum, BSOAS 29 (1966)',
  ),
  ReceptionLink(
    id: 'rec-galen-natural-faculties-hunayn-arabic',
    sourceWorkId: 'work:galen/on-the-natural-faculties',
    targetWorkId: 'work:galen/on-the-natural-faculties',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'ar',
    agent: 'Ḥunayn ibn Isḥāq',
    date: 'c. 860',
    evidence:
        'Ḥunayn ibn Isḥāq’s Risāla records his Syriac and Arabic translations of Galen’s De naturalibus facultatibus (Kitāb al-Quwā al-ṭabīʿiyya), foundational for Arabic natural philosophy and medicine.',
    citation:
        'G. Bergsträsser, Ḥunain ibn Isḥāq über die syrischen und arabischen Galen-Übersetzungen (1925), no. 14',
  ),
  ReceptionLink(
    id: 'rec-plato-meno-aristotle-post-an',
    sourceWorkId: 'work:plato/meno',
    targetWorkId: 'work:aristotle/posterior-analytics',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'grc',
    agent: 'Aristotle',
    date: 'c. 340 BCE',
    sourceRef: '80d–81d',
    targetRef: 'I.1 71a29',
    evidence:
        'Aristotle explicitly cites the paradox of inquiry from Plato’s Meno at Posterior Analytics I.1 71a29 to distinguish prior universal knowledge from actualized particular demonstration.',
    citation: 'Aristotle, Analytica Posteriora I.1 71a29 (ed. W. D. Ross, OCT, 1964)',
  ),
  ReceptionLink(
    id: 'rec-aristotle-topics-dimashqi-arabic',
    sourceWorkId: 'work:aristotle/topics',
    targetWorkId: 'work:aristotle/topics',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'ar',
    agent: 'Abū ʿUthmān al-Dimashqī & Ibrāhīm ibn ʿAbd Allāh',
    date: 'c. 910',
    evidence:
        'Baghdad Organon Arabic translation of Aristotle’s Topics (Kitāb al-Ǧadal) preserved in BnF arabe 2346 and commented on by al-Fārābī and Ibn Rushd.',
    citation: 'ʿA. Badawī, Manṭiq Arisṭū II–III (Cairo, 1949–1952)',
  ),
  ReceptionLink(
    id: 'rec-ibn-sina-najat-ghazali-tahafut',
    sourceWorkId: 'work:ibn-sina/kitab-al-najat',
    targetWorkId: 'work:al-ghazali/tahafut-al-falasifa',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'ar',
    agent: 'Abū Ḥāmid al-Ghazālī',
    date: '1095',
    evidence:
        'Al-Ghazālī’s Tahāfut al-falāsifa systematically targets Avicenna’s concise doctrinal formulations in Kitāb al-Najāt alongside al-Shifāʾ across twenty metaphysical and physical questions.',
    citation:
        'M. E. Marmura, Al-Ghazālī: The Incoherence of the Philosophers (Brigham Young UP, 2000)',
  ),
  ReceptionLink(
    id: 'rec-maimonides-guide-spinoza-ttp',
    sourceWorkId: 'work:maimonides/guide-for-the-perplexed',
    targetWorkId: 'work:spinoza/tractatus-theologico-politicus',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'he',
    targetLanguage: 'la',
    agent: 'Baruch Spinoza',
    date: '1670',
    sourceRef: 'Guide II.25',
    targetRef: 'TTP ch. 7',
    evidence:
        'In Chapter 7 of the Tractatus Theologico-Politicus, Spinoza directly critiques Maimonides’s allegorical method of reconciling Scripture with philosophical reason.',
    citation:
        'B. Spinoza, Tractatus Theologico-Politicus, ch. VII (Opera III, ed. C. Gebhardt, 1925)',
  ),
  ReceptionLink(
    id: 'rec-locke-essay-hume-treatise',
    sourceWorkId: 'work:john-locke/essay-concerning-human-understanding',
    targetWorkId: 'work:david-hume/treatise-of-human-nature',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'en',
    targetLanguage: 'en',
    agent: 'David Hume',
    date: '1739–1740',
    sourceRef: 'Essay II.1; II.21',
    targetRef: 'Treatise I.1; I.3',
    evidence:
        'Hume’s distinction between impressions and ideas and his critique of substance and necessary causal power radicalize Locke’s empiricist epistemology.',
    citation: 'D. Hume, A Treatise of Human Nature (ed. D. F. Norton & M. J. Norton, OUP, 2000)',
  ),
  ReceptionLink(
    id: 'rec-hume-treatise-kant-krv',
    sourceWorkId: 'work:david-hume/treatise-of-human-nature',
    targetWorkId: 'work:kant/kritik-der-reinen-vernunft',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'en',
    targetLanguage: 'de',
    agent: 'Immanuel Kant',
    date: '1781',
    sourceRef: 'Treatise I.3.14',
    targetRef: 'KrV B19–20; A189/B232',
    evidence:
        'Kant’s Second Analogy of Experience and Transcendental Deduction directly answer Hume’s skeptical challenge to necessary causal connection.',
    citation: 'I. Kant, Kritik der reinen Vernunft (B19–20, A189/B232); Prolegomena AA IV, p. 260',
  ),
  ReceptionLink(
    id: 'rec-aristotle-da-alexander-da',
    sourceWorkId: 'work:aristotle/de-anima',
    targetWorkId: 'work:alexander-of-aphrodisias/de-anima',
    relation: ReceptionRelationKind.commentary,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'grc',
    agent: 'Alexander of Aphrodisias',
    date: 'c. 200 CE',
    sourceRef: 'De anima III.4–5',
    targetRef: 'De anima 80–91',
    evidence:
        'Alexander systematizes Aristotle’s noetics into the material, habitual, and productive intellects, shaping all later Arabic, Hebrew, and Latin theories of intellect.',
    citation: 'Alexander of Aphrodisias, De anima (ed. I. Bruns, CAG Suppl. II.1, 1887)',
  ),
  ReceptionLink(
    id: 'rec-alexander-da-farabi-intellect',
    sourceWorkId: 'work:alexander-of-aphrodisias/de-anima',
    targetWorkId: 'work:al-farabi/on-the-intellect',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'ar',
    agent: 'Abū Naṣr al-Fārābī',
    date: '10th c.',
    sourceRef: 'De anima 81–89',
    targetRef: 'Risāla fī l-ʿaql',
    evidence:
        'Al-Fārābī adopts Alexander’s multi-stage taxonomy of the potential, actual, and acquired intellect mediated via Isḥāq ibn Ḥunayn’s Arabic translation of Alexander’s De intellectu.',
    citation: 'Al-Fārābī, Risāla fī l-ʿaql (ed. M. Bouyges, 1938); Geoffroy (2002)',
  ),
  ReceptionLink(
    id: 'rec-aristotle-phys-philoponus',
    sourceWorkId: 'work:aristotle/physics',
    targetWorkId: 'work:john-philoponus/in-physica',
    relation: ReceptionRelationKind.commentary,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'grc',
    agent: 'John Philoponus',
    date: '517 CE',
    sourceRef: 'Physics IV.8; VIII.10',
    targetRef: 'In Physica 641–644',
    evidence:
        'Philoponus critiques Aristotle’s projectile-motion account and introduces impressed incorporeal motive force (impetus), transmitted into Arabic mayl and Latin impetus theories.',
    citation: 'Ioannes Philoponus, In Aristotelis Physicorum libros (ed. H. Vitelli, CAG XVI–XVII)',
  ),
  ReceptionLink(
    id: 'rec-philoponus-sina-shifa-physics',
    sourceWorkId: 'work:john-philoponus/in-physica',
    targetWorkId: 'work:ibn-sina/kitab-al-shifa',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'ar',
    agent: 'Ibn Sīnā (Avicenna)',
    date: 'c. 1020–1027',
    sourceRef: 'In Physica 642',
    targetRef: 'Shifāʾ al-Samāʿ al-ṭabīʿī IV.14',
    evidence:
        'Ibn Sīnā develops the concept of acquired inclination (mayl qasrī) in direct dialogue with Yaḥyā al-Naḥwī’s (Philoponus’s) Arabic Physics commentary.',
    citation: 'Avicenna, The Physics of The Healing IV.14 (ed. & trans. J. McGinnis, 2009)',
  ),
  ReceptionLink(
    id: 'rec-aristotle-en-miskawayh',
    sourceWorkId: 'work:aristotle/nicomachean-ethics',
    targetWorkId: 'work:miskawayh/tahdhib-al-akhlaq',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'ar',
    agent: 'Abū ʿAlī Miskawayh',
    date: 'c. 1000',
    sourceRef: 'EN II.6; VIII–IX',
    targetRef: 'Tahdhīb al-akhlāq I–V',
    evidence:
        'Miskawayh integrates Aristotle’s doctrine of the ethical mean and friendship from the Arabic Nicomachean Ethics with Platonic tripartition of the soul.',
    citation: 'Miskawayh, Tahdhīb al-akhlāq (ed. C. K. Zurayk, Beirut, 1966)',
  ),
  ReceptionLink(
    id: 'rec-miskawayh-tusi-akhlaq',
    sourceWorkId: 'work:miskawayh/tahdhib-al-akhlaq',
    targetWorkId: 'work:nasir-al-din-al-tusi/akhlaq-i-nasiri',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'fa',
    agent: 'Naṣīr al-Dīn al-Ṭūsī',
    date: '1235',
    sourceRef: 'Tahdhīb al-akhlāq I–VI',
    targetRef: 'Akhlāq-i Nāṣirī Discourse I',
    evidence:
        'Al-Ṭūsī explicitly bases the first discourse of the Persian Akhlāq-i Nāṣirī on Miskawayh’s Tahdhīb al-akhlāq while adding economics and Farabian politics.',
    citation: 'Naṣīr al-Dīn al-Ṭūsī, The Nasirean Ethics (trans. G. M. Wickens, 1964)',
  ),
  ReceptionLink(
    id: 'rec-sina-shifa-razi-mabahith',
    sourceWorkId: 'work:ibn-sina/kitab-al-shifa',
    targetWorkId: 'work:fakhr-al-din-al-razi/al-mabahith-al-mashriqiyya',
    relation: ReceptionRelationKind.commentary,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'ar',
    agent: 'Fakhr al-Dīn al-Rāzī',
    date: 'c. 1180',
    sourceRef: 'Shifāʾ Ilāhiyyāt I–IV',
    targetRef: 'al-Mabāḥith al-mashriqiyya I',
    evidence:
        'Al-Rāzī systematically reorganizes and critically evaluates Avicennan ontology, essence–existence distinctions, and semantics in post-classical Islamic philosophy.',
    citation: 'Fakhr al-Dīn al-Rāzī, al-Mabāḥith al-mashriqiyya (ed. M. M. al-Baghdādī, 1990)',
  ),
  ReceptionLink(
    id: 'rec-dignaga-dharmakirti-pv',
    sourceWorkId: 'work:dignaga/pramanasamuccaya',
    targetWorkId: 'work:dharmakirti/pramanavarttika',
    relation: ReceptionRelationKind.commentary,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'sa',
    targetLanguage: 'sa',
    agent: 'Dharmakīrti',
    date: '7th c.',
    sourceRef: 'Pramāṇasamuccaya I–V',
    targetRef: 'Pramāṇavārttika I–IV',
    evidence:
        'Dharmakīrti composes the Pramāṇavārttika as an expansive verse commentary developing Dignāga’s theories of direct perception (pratyakṣa), inference (anumāna), and svasaṃvedana.',
    citation: 'Dharmakīrti, Pramāṇavārttika (ed. Y. Miyasaka, 1971/72); Dunne (2004)',
  ),
  ReceptionLink(
    id: 'rec-aristotle-en-maimonides-eight-chapters',
    sourceWorkId: 'work:aristotle/nicomachean-ethics',
    targetWorkId: 'work:maimonides/eight-chapters',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'jrb',
    agent: 'Moses Maimonides',
    date: 'c. 1168',
    sourceRef: 'EN II.6–9',
    targetRef: 'Eight Chapters ch. 4',
    evidence:
        'Maimonides adopts Aristotle’s doctrine of the golden mean and ethical dispositions (via al-Fārābī’s Fuṣūl al-madanī) as the philosophical introduction to Mishnah Avot.',
    citation: 'Maimonides, Eight Chapters (Shemonah Peraqim), ch. 4; H. A. Davidson (2005)',
  ),
  ReceptionLink(
    id: 'rec-ashari-luma-rushd-kashf',
    sourceWorkId: 'work:al-ashari/kitab-al-luma',
    targetWorkId: 'work:ibn-rushd/kashf-an-manahij-al-adilla',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'ar',
    agent: 'Ibn Rushd (Averroes)',
    date: '1179–1180',
    sourceRef: 'Kitāb al-Lumaʿ ch. 1',
    targetRef: 'al-Kashf ʿan manāhij al-adilla ch. 1',
    evidence:
        'Ibn Rushd critiques the Ashʿarite kalām proof from temporal origination (dalīl al-ḥudūth) and proposes the Qurʾanic proofs from providence (ʿināya) and invention (ikhtirāʿ).',
    citation: 'Ibn Rushd, al-Kashf ʿan manāhij al-adilla (ed. M. ʿĀ. al-Jābirī, Beirut, 1998)',
  ),
  ReceptionLink(
    id: 'rec-parmenides-plato-sophist',
    sourceWorkId: 'work:parmenides/on-nature',
    targetWorkId: 'work:plato/sophist',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'grc',
    agent: 'Plato',
    date: 'c. 360 BCE',
    sourceRef: 'DK 28 B7',
    targetRef: 'Sophist 237a–259e',
    evidence:
        'The Eleatic Stranger quotes Parmenides B7 verbatim and argues that non-being must exist as difference (θάτερον) to make falsehood and predication possible.',
    citation: 'Plato, Sophist 237a, 241d, 258d (OCT ed. Duke et al.)',
  ),
  ReceptionLink(
    id: 'rec-heraclitus-plato-theaetetus',
    sourceWorkId: 'work:heraclitus/fragments',
    targetWorkId: 'work:plato/theaetetus',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'grc',
    agent: 'Plato',
    date: 'c. 369 BCE',
    sourceRef: 'DK 22 B12 / B91',
    targetRef: 'Theaetetus 152d–183c',
    evidence:
        'Plato links Protagorean relativism with Heraclitean universal flux to test and refute the thesis that knowledge is perception.',
    citation: 'Plato, Theaetetus 152d–160e, 179d–183c (OCT)',
  ),
  ReceptionLink(
    id: 'rec-epicurus-lucretius-drn',
    sourceWorkId: 'work:epicurus/letter-to-menoeceus',
    targetWorkId: 'work:lucretius/de-rerum-natura',
    relation: ReceptionRelationKind.verseAdaptation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Titus Lucretius Carus',
    date: 'c. 55 BCE',
    sourceRef: 'Epistula ad Menoeceum 124–127',
    targetRef: 'De rerum natura III.830–1094',
    evidence:
        'Lucretius renders Epicurean atomism and the symmetry argument against fear of death into Latin didactic hexameter.',
    citation: 'Lucretius, De rerum natura III.830–869 (ed. Bailey, Oxford, 1947)',
  ),
  ReceptionLink(
    id: 'rec-dionysius-eriugena-periphyseon',
    sourceWorkId: 'work:pseudo-dionysius/de-divinis-nominibus',
    targetWorkId: 'work:john-scottus-eriugena/periphyseon',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'John Scottus Eriugena',
    date: 'c. 862–866',
    sourceRef: 'De divinis nominibus I–XIII',
    targetRef: 'Periphyseon I.458A–462D',
    evidence:
        'Eriugena translated the Corpus Dionysiacum from Greek to Latin for Charles the Bald and built the Periphyseon’s kataphatic/apophatic dialectic directly upon it.',
    citation: 'Eriugena, Periphyseon (ed. É. Jeauneau, CCCM 161–165)',
  ),
  ReceptionLink(
    id: 'rec-eriugena-cusa-docta-ignorantia',
    sourceWorkId: 'work:john-scottus-eriugena/periphyseon',
    targetWorkId: 'work:nicholas-of-cusa/de-docta-ignorantia',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'la',
    agent: 'Nicholas of Cusa',
    date: '1440',
    sourceRef: 'Periphyseon I.441A–442B',
    targetRef: 'De docta ignorantia I.16–26',
    evidence:
        'Nicholas of Cusa closely annotated Eriugena’s Periphyseon (BL Add. MS 11035) and drew upon its fourfold division of nature and negative theology in De docta ignorantia.',
    citation:
        'W. Beierwaltes, Eriugena: Grundzüge seines Denkens (1994); Cusanus, Apologia doctae ignorantiae',
  ),
  ReceptionLink(
    id: 'rec-bhartrhari-dignaga-ps',
    sourceWorkId: 'work:bhartrhari/vakyapadiya',
    targetWorkId: 'work:dignaga/pramanasamuccaya',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'sa',
    targetLanguage: 'sa',
    agent: 'Dignāga',
    date: 'c. 510',
    sourceRef: 'Vākyapadīya II–III',
    targetRef: 'Pramāṇasamuccaya V (Apohaparīkṣā)',
    evidence:
        'Dignāga directly quotes and adapts verses from Bhartṛhari’s Vākyapadīya while formulating his Buddhist exclusion theory of meaning (anyāpoha).',
    citation:
        'M. Hattori, Dignāga, On Perception (1968); R. P. Hayes, Dignāga on the Interpretation of Signs (1988)',
  ),
  ReceptionLink(
    id: 'rec-shankara-ramanuja-sribhashya',
    sourceWorkId: 'work:shankara/brahmasutrabhashya',
    targetWorkId: 'work:ramanuja/sribhashya',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'sa',
    targetLanguage: 'sa',
    agent: 'Rāmānuja',
    date: 'c. 1100',
    sourceRef: 'Brahmasūtrabhāṣya I.1.1 (Adhyāsabhāṣya)',
    targetRef: 'Śrībhāṣya I.1.1 (Mahāsiddhānta)',
    evidence:
        'Rāmānuja’s sevenfold critique (saptavidha-anupapatti) refutes Śaṅkara’s Advaita doctrine of indeterminable cosmic illusion (avidyā/māyā) and establishes Viśiṣṭādvaita.',
    citation: 'Rāmānuja, Śrībhāṣya I.1.1 (trans. G. Thibaut, SBE 48, 1904)',
  ),
  ReceptionLink(
    id: 'rec-descartes-husserl-ideen',
    sourceWorkId: 'work:descartes/meditationes',
    targetWorkId: 'work:edmund-husserl/ideen',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'de',
    agent: 'Edmund Husserl',
    date: '1913',
    sourceRef: 'Meditationes I–II',
    targetRef: 'Ideen I §§31–32',
    evidence:
        'Husserl explicitly invokes Descartes’s universal attempt at doubt (dubitatio universalis) as the historical point of departure for the phenomenological epochē.',
    citation: 'E. Husserl, Ideen zu einer reinen Phänomenologie I, §§31–32 (Hua III/1)',
  ),
  ReceptionLink(
    id: 'rec-aristotle-poan-ghazali-mustasfa',
    sourceWorkId: 'work:aristotle/posterior-analytics',
    targetWorkId: 'work:al-ghazali/al-mustasfa',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'ar',
    agent: 'Abū Ḥāmid al-Ghazālī',
    date: '1109',
    sourceRef: 'Posterior Analytics I.1–4',
    targetRef: 'al-Mustaṣfā, Muqaddima',
    evidence:
        'Al-Ghazālī prefixes a treatise on Avicennan–Aristotelian logic (definition and syllogistic demonstration) to his summa of Islamic legal theory, declaring it the indispensable criterion of all sciences.',
    citation:
        'Al-Ghazālī, al-Mustaṣfā min ʿilm al-uṣūl, Introduction (Būlāq, 1904); W. B. Hallaq (1990)',
  ),
  ReceptionLink(
    id: 'rec-maimonides-guide-weiss-german',
    sourceWorkId: 'work:maimonides/guide-for-the-perplexed',
    targetWorkId: 'work:maimonides/guide-for-the-perplexed',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'jrb',
    targetLanguage: 'de',
    agent: 'Adolf Weiss',
    date: '1923–1924',
    sourceRef: 'Dalālat al-ḥāʾirīn I–III',
    targetRef: 'Führer der Unschlüssigen I–III',
    evidence:
        'Annotated German translation of Maimonides’ Guide directly from the Judaeo-Arabic (Munk/Joel) with philosophical commentary.',
    citation:
        'Mose ben Maimon, Führer der Unschlüssigen, trans. Adolf Weiss (Meiner, Leipzig, 1923–1924)',
  ),
  ReceptionLink(
    id: 'plato-timaeus->alcinous-didaskalikos-compendium',
    sourceWorkId: 'work:plato/timaeus',
    targetWorkId: 'work:alcinous/didaskalikos',
    relation: ReceptionRelationKind.commentary,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'grc',
    agent: 'Alcinous',
    date: '2nd c. CE',
    sourceRef: 'Tim. 27d–52d',
    targetRef: 'Didaskalikos 8–14',
    evidence:
        'Middle Platonic handbook systematically summarizing Plato’s Timaeus physics, Forms as thoughts of God, and three principles (God, Forms, matter).',
    citation: 'Alcinous, The Handbook of Platonism, trans. John Dillon (Oxford, 1993)',
  ),
  ReceptionLink(
    id: 'plato-republic->cicero-de-re-publica-reception',
    sourceWorkId: 'work:plato/republic',
    targetWorkId: 'work:cicero/de-re-publica',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Marcus Tullius Cicero',
    date: '54–51 BCE',
    sourceRef: 'Resp. IV–X',
    targetRef: 'De re publica I–VI (Somnium Scipionis)',
    evidence:
        'Direct Roman political-philosophical transposition of Plato’s Republic culminating in the Dream of Scipio and Stoic-informed natural law (III.22).',
    citation: 'Cicero, De re publica, ed. K. Ziegler (Teubner, 1969)',
  ),
  ReceptionLink(
    id: 'cicero-de-re-publica->augustine-de-civitate-dei-reception',
    sourceWorkId: 'work:cicero/de-re-publica',
    targetWorkId: 'work:augustine/de-civitate-dei',
    relation: ReceptionRelationKind.quotation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'la',
    agent: 'Augustine of Hippo',
    date: '413–426',
    sourceRef: 'De re publica II.42, III.22',
    targetRef: 'De civitate Dei II.21, XIX.21–24',
    evidence:
        'Augustine preserves and critically debates Scipio’s definition of res publica and true justice from Cicero’s De re publica.',
    citation: 'Augustine, De civitate Dei XIX.21 (CCSL 48)',
  ),
  ReceptionLink(
    id: 'epicurus-menoeceus->seneca-epistulae-morales-reception',
    sourceWorkId: 'work:epicurus/letter-to-menoeceus',
    targetWorkId: 'work:seneca/epistulae-morales',
    relation: ReceptionRelationKind.quotation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Lucius Annaeus Seneca',
    date: 'c. 62–65 CE',
    sourceRef: 'Ep. Men. 122–135',
    targetRef: 'Epistulae morales 2–29',
    evidence:
        'Seneca systematically cites Epicurean maxims in the early Moral Letters while defending Stoic virtue as the sole intrinsic good.',
    citation: 'Seneca, Ad Lucilium epistulae morales, ed. L. D. Reynolds (OCT, 1965)',
  ),
  ReceptionLink(
    id: 'plotinus-enneads->ficino-theologia-platonica-reception',
    sourceWorkId: 'work:plotinus/enneads',
    targetWorkId: 'work:marsilio-ficino/theologia-platonica',
    relation: ReceptionRelationKind.commentary,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Marsilio Ficino',
    date: '1482',
    sourceRef: 'Enn. IV.7, V.1',
    targetRef: 'Theologia Platonica I–XVIII',
    evidence:
        'Ficino synthesizes Plotinus’s metaphysics of soul and intellect with Christian theology before publishing the first complete Latin Enneads (1492).',
    citation:
        'Marsilio Ficino, Platonic Theology, ed. J. Hankins & trans. M. J. B. Allen (I Tatti, 2001–2006)',
  ),
  ReceptionLink(
    id: 'cusanus-docta-ignorantia->pico-oratio-reception',
    sourceWorkId: 'work:nicholas-of-cusa/de-docta-ignorantia',
    targetWorkId: 'work:pico-della-mirandola/oratio-de-hominis-dignitate',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'la',
    agent: 'Giovanni Pico della Mirandola',
    date: '1486',
    sourceRef: 'De docta ignorantia III.3',
    targetRef: 'Oratio de hominis dignitate §§1–7',
    evidence:
        'Renaissance anthropology of the human being as microcosm and chameleon-like mediator draws on Cusanus’s contractum maximum and Platonic-Hermetic syncretism.',
    citation:
        'Giovanni Pico della Mirandola, Oration on the Dignity of Man, ed. F. Borghesi et al. (Cambridge, 2012)',
  ),
  ReceptionLink(
    id: 'augustine-confessions->erasmus-de-libero-arbitrio-reception',
    sourceWorkId: 'work:augustine/confessiones',
    targetWorkId: 'work:erasmus/de-libero-arbitrio',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'la',
    agent: 'Desiderius Erasmus',
    date: '1524',
    sourceRef: 'Conf. VIII.8–10',
    targetRef: 'De libero arbitrio diatribe',
    evidence:
        'Erasmus engages Patristic exegesis (Origen, Jerome, Augustine) to defend cooperative free choice against Luther’s necessitarian reading.',
    citation: 'Desiderius Erasmus, De libero arbitrio διατριβή sive collatio (Basel, 1524)',
  ),
  ReceptionLink(
    id: 'augustine-confessions->kant-religion-radical-evil',
    sourceWorkId: 'work:augustine/confessiones',
    targetWorkId: 'work:kant/religion-within-boundaries',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'de',
    agent: 'Immanuel Kant',
    date: '1793',
    sourceRef: 'Conf. VII.3–5, VIII.5',
    targetRef: 'Die Religion innerhalb der Grenzen der bloßen Vernunft I',
    evidence:
        'Kant critically reconstructs the Augustinian doctrine of original sin as a rational propensity to radical evil grounded in freedom of the will.',
    citation: 'Immanuel Kant, Die Religion innerhalb der Grenzen der bloßen Vernunft (AA VI, 1793)',
  ),
  ReceptionLink(
    id: 'rousseau-social-contract->hegel-philosophy-of-right-reception',
    sourceWorkId: 'work:rousseau/social-contract',
    targetWorkId: 'work:hegel/philosophy-of-right',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'fr',
    targetLanguage: 'de',
    agent: 'Georg Wilhelm Friedrich Hegel',
    date: '1820',
    sourceRef: 'Du contrat social I.6–8, II.3',
    targetRef: 'Grundlinien der Philosophie des Rechts §§258, 273',
    evidence:
        'Hegel credits Rousseau with making the will the principle of the state while criticizing contractualism for conflating the general will with arbitrary common will.',
    citation: 'G. W. F. Hegel, Grundlinien der Philosophie des Rechts §258 (Berlin, 1821)',
  ),
  ReceptionLink(
    id: 'aristotle-de-int->frege-sinn-und-bedeutung-reception',
    sourceWorkId: 'work:aristotle/de-interpretatione',
    targetWorkId: 'work:gottlob-frege/uber-sinn-und-bedeutung',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'de',
    agent: 'Gottlob Frege',
    date: '1892',
    sourceRef: 'De int. 1 16a3–18',
    targetRef: 'Über Sinn und Bedeutung (ZfPhK 100)',
    evidence:
        'Frege replaces the classical Aristotelian-psychologistic sign–idea–thing triangle with an objective triad of sign, sense (Sinn), and reference (Bedeutung).',
    citation:
        'Gottlob Frege, “Über Sinn und Bedeutung”, Zeitschrift für Philosophie und philosophische Kritik 100 (1892), 25–50',
  ),
  ReceptionLink(
    id: 'al-farabi-virtuous-city->ibn-bajja-tadbir-reception',
    sourceWorkId: 'work:al-farabi/virtuous-city',
    targetWorkId: 'work:ibn-bajja/tadbir-al-mutawahhid',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'ar',
    agent: 'Ibn Bājja (Avempace)',
    date: 'c. 1118–1138',
    sourceRef: 'Ārāʾ ahl al-madīna al-fāḍila V',
    targetRef: 'Tadbīr al-mutawaḥḥid I–VIII',
    evidence:
        'Ibn Bājja adapts al-Fārābī’s political psychology of the virtuous city to the solitary philosopher (“weeds”, nawābit) living in imperfect regimes.',
    citation: 'Ibn Bājja, Tadbīr al-mutawaḥḥid, ed. M. Asín Palacios (Madrid, 1946)',
  ),
  ReceptionLink(
    id: 'ibn-bajja-tadbir->ibn-tufayl-hayy-reception',
    sourceWorkId: 'work:ibn-bajja/tadbir-al-mutawahhid',
    targetWorkId: 'work:ibn-tufayl/hayy-ibn-yaqzan',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'ar',
    targetLanguage: 'ar',
    agent: 'Ibn Ṭufayl',
    date: 'c. 1160–1185',
    sourceRef: 'Tadbīr al-mutawaḥḥid',
    targetRef: 'Ḥayy ibn Yaqẓān, Introduction',
    evidence:
        'Ibn Ṭufayl explicitly reviews and critiques Ibn Bājja’s account of intellectual conjunction (ittiṣāl) in the preface to Ḥayy ibn Yaqẓān.',
    citation: 'Ibn Ṭufayl, Ḥayy ibn Yaqẓān, ed. L. Gauthier (Beirut, 1936)',
  ),
  ReceptionLink(
    id: 'pseudo-dionysius-dn->grosseteste-de-luce-reception',
    sourceWorkId: 'work:pseudo-dionysius/de-divinis-nominibus',
    targetWorkId: 'work:robert-grosseteste/de-luce',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Robert Grosseteste',
    date: 'c. 1225',
    sourceRef: 'De div. nom. IV.4–6',
    targetRef: 'De luce seu de inchoatione formarum',
    evidence:
        'Grosseteste fuses Dionysian light-metaphysics (which he translated and commented on) with Aristotelian cosmology to make lux the first corporeal form.',
    citation: 'Robert Grosseteste, De luce, ed. L. Baur (BGPhMA 9, Münster, 1912)',
  ),
  ReceptionLink(
    id: 'augustine-de-trinitate->abelard-sic-et-non-reception',
    sourceWorkId: 'work:augustine/de-trinitate',
    targetWorkId: 'work:peter-abelard/sic-et-non',
    relation: ReceptionRelationKind.quotation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'la',
    agent: 'Peter Abelard',
    date: 'c. 1121–1126',
    sourceRef: 'De trinitate I–XV',
    targetRef: 'Sic et Non, Prologus & qq. 1–30',
    evidence:
        'Abelard juxtaposes apparently conflicting patristic passages from Augustine’s De trinitate to establish dialectical rules of scholastic disputation.',
    citation: 'Peter Abailard, Sic et Non, ed. B. B. Boyer & R. McKeon (Chicago, 1976–1977)',
  ),
  ReceptionLink(
    id: 'pseudo-dionysius-dn->eckhart-deutsche-predigten-reception',
    sourceWorkId: 'work:pseudo-dionysius/de-divinis-nominibus',
    targetWorkId: 'work:meister-eckhart/deutsche-predigten',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'de',
    agent: 'Meister Eckhart',
    date: 'c. 1300–1328',
    sourceRef: 'De div. nom. I, VII',
    targetRef: 'Deutsche Predigten (DW I–III)',
    evidence:
        'Eckhart repeatedly cites “Dionysius” in his Middle High German sermons on divine darkness, apophatic naming, and the ground of the soul.',
    citation: 'Meister Eckhart, Die deutschen Werke, ed. J. Quint & G. Steer (Kohlhammer, 1958–)',
  ),
  ReceptionLink(
    id: 'descartes-meditationes->malebranche-recherche-reception',
    sourceWorkId: 'work:descartes/meditationes',
    targetWorkId: 'work:malebranche/de-la-recherche-de-la-verite',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'fr',
    agent: 'Nicolas Malebranche',
    date: '1674–1675',
    sourceRef: 'Meditationes III, VI',
    targetRef: 'De la recherche de la vérité III.2, VI.2.3',
    evidence:
        'Malebranche radicalizes Cartesian mind–body dualism into occasionalism and vision of all ideas in God.',
    citation:
        'Nicolas Malebranche, De la recherche de la vérité, Œuvres complètes I–III (Vrin, 1962)',
  ),
  ReceptionLink(
    id: 'husserl-ideen->heidegger-sein-und-zeit-reception',
    sourceWorkId: 'work:edmund-husserl/ideen',
    targetWorkId: 'work:martin-heidegger/sein-und-zeit',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'de',
    targetLanguage: 'de',
    agent: 'Martin Heidegger',
    date: '1927',
    sourceRef: 'Ideen I §§27–32',
    targetRef: 'Sein und Zeit §§7, 12–13',
    evidence:
        'Dedicated to Husserl, Sein und Zeit transforms transcendental phenomenology into hermeneutic fundamental ontology of Dasein’s being-in-the-world.',
    citation: 'Martin Heidegger, Sein und Zeit (Niemeyer, Halle, 1927)',
  ),
  ReceptionLink(
    id: 'heidegger-sein-und-zeit->gadamer-wahrheit-und-methode-reception',
    sourceWorkId: 'work:martin-heidegger/sein-und-zeit',
    targetWorkId: 'work:hans-georg-gadamer/wahrheit-und-methode',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'de',
    targetLanguage: 'de',
    agent: 'Hans-Georg Gadamer',
    date: '1960',
    sourceRef: 'Sein und Zeit §§31–32',
    targetRef: 'Wahrheit und Methode II.2.1',
    evidence:
        'Gadamer develops Heidegger’s ontological fore-structure of understanding into philosophical hermeneutics, effective history, and fusion of horizons.',
    citation: 'Hans-Georg Gadamer, Wahrheit und Methode (Mohr Siebeck, Tübingen, 1960)',
  ),
  ReceptionLink(
    id: 'frege-sinn-und-bedeutung->wittgenstein-investigations-reception',
    sourceWorkId: 'work:gottlob-frege/uber-sinn-und-bedeutung',
    targetWorkId: 'work:ludwig-wittgenstein/philosophical-investigations',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'de',
    targetLanguage: 'de',
    agent: 'Ludwig Wittgenstein',
    date: '1953',
    sourceRef: 'Über Sinn und Bedeutung',
    targetRef: 'Philosophische Untersuchungen §§40–79',
    evidence:
        'Wittgenstein critically revisits Frege’s strict determinacy of sense and reference, introducing meaning-as-use, language-games, and family resemblance.',
    citation:
        'Ludwig Wittgenstein, Philosophische Untersuchungen / Philosophical Investigations (Blackwell, 1953)',
  ),
  ReceptionLink(
    id: 'kant-grundlegung->rawls-theory-of-justice-reception',
    sourceWorkId: 'work:kant/grundlegung',
    targetWorkId: 'work:john-rawls/a-theory-of-justice',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'de',
    targetLanguage: 'en',
    agent: 'John Rawls',
    date: '1971',
    sourceRef: 'Grundlegung II (AA IV.421–433)',
    targetRef: 'A Theory of Justice §40 (“The Kantian Interpretation”)',
    evidence:
        'Rawls explicitly constructs the original position and veil of ignorance as a procedural Kantian interpretation of autonomy and the categorical imperative.',
    citation: 'John Rawls, A Theory of Justice §40 (Harvard University Press, 1971)',
  ),
  ReceptionLink(
    id: 'dionysius-dn->maximus-ambigua-commentary',
    sourceWorkId: 'work:pseudo-dionysius/de-divinis-nominibus',
    targetWorkId: 'work:maximus-confessor/ambigua',
    relation: ReceptionRelationKind.commentary,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'grc',
    agent: 'Maximus the Confessor',
    date: 'c. 628–634',
    sourceRef: 'De divinis nominibus I.4–V',
    targetRef: 'Ambigua ad Iohannem 7, 10, 41',
    evidence:
        'Maximus systematically integrates Pseudo-Dionysian apophaticism and divine logoi into his Christological doctrine of theōsis.',
    citation:
        'Maximus the Confessor, On Difficulties in the Church Fathers: The Ambigua, ed. Constas (DOML, 2014)',
  ),
  ReceptionLink(
    id: 'maximus-ambigua->eriugena-periphyseon-translation',
    sourceWorkId: 'work:maximus-confessor/ambigua',
    targetWorkId: 'work:john-scottus-eriugena/periphyseon',
    relation: ReceptionRelationKind.translation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'John Scottus Eriugena',
    date: 'c. 862–866',
    sourceRef: 'Ambigua ad Iohannem 7, 41',
    targetRef: 'Periphyseon II–V',
    evidence:
        'Eriugena translated the Ambigua into Latin for Charles the Bald and structured Periphyseon’s exitus–reditus and fivefold divisions of being directly upon Maximus.',
    citation:
        'É. Jeauneau, Maximi Confessoris Ambigua ad Iohannem iuxta Iohannis Scotti Eriugenae Latinam interpretationem (CCSG 18, 1988)',
  ),
  ReceptionLink(
    id: 'erasmus-libero-arbitrio->luther-servo-arbitrio-refutation',
    sourceWorkId: 'work:erasmus/de-libero-arbitrio',
    targetWorkId: 'work:martin-luther/de-servo-arbitrio',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'la',
    agent: 'Martin Luther',
    date: '1525',
    sourceRef: 'De libero arbitrio diatribe (1524)',
    targetRef: 'De servo arbitrio (WA 18.600–787)',
    evidence:
        'Luther wrote De servo arbitrio as a section-by-section refutation of Erasmus’s humanist defense of free choice in salvation.',
    citation: 'Martin Luther, De servo arbitrio (Wittenberg, 1525; WA 18)',
  ),
  ReceptionLink(
    id: 'aristotle-post-an->bacon-novum-organum-refutation',
    sourceWorkId: 'work:aristotle/posterior-analytics',
    targetWorkId: 'work:francis-bacon/novum-organum',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Francis Bacon',
    date: '1620',
    sourceRef: 'Analytica Posteriora I–II',
    targetRef: 'Novum Organum I, Aph. 11–22',
    evidence:
        'Bacon explicitly frames the Novum Organum as an inductive replacement for the Aristotelian syllogistic Organon in natural philosophy.',
    citation: 'Francis Bacon, Novum Organum (London, 1620; Oxford Francis Bacon XI)',
  ),
  ReceptionLink(
    id: 'locke-essay->berkeley-principles-refutation',
    sourceWorkId: 'work:john-locke/essay-concerning-human-understanding',
    targetWorkId: 'work:george-berkeley/principles-of-human-knowledge',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'en',
    targetLanguage: 'en',
    agent: 'George Berkeley',
    date: '1710',
    sourceRef: 'Essay II.8, II.23, IV.7',
    targetRef: 'Principles Introduction §§6–20; Part I §§1–24',
    evidence:
        'Berkeley directly refutes Locke’s doctrine of abstract general ideas, primary/secondary quality distinction, and unperceived material substratum.',
    citation:
        'George Berkeley, A Treatise Concerning the Principles of Human Knowledge (Dublin, 1710)',
  ),
  ReceptionLink(
    id: 'aristotle-politics->montesquieu-esprit-des-lois-reception',
    sourceWorkId: 'work:aristotle/politics',
    targetWorkId: 'work:montesquieu/esprit-des-lois',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'fr',
    agent: 'Montesquieu',
    date: '1748',
    sourceRef: 'Politics III–IV, VI',
    targetRef: 'De l’esprit des lois II–III, XI.6',
    evidence:
        'Montesquieu reworks Aristotle’s constitutional typology and mixed-regime theory into the modern doctrine of republican virtue and separation of powers.',
    citation: 'Montesquieu, De l’esprit des lois (Geneva, 1748)',
  ),
  ReceptionLink(
    id: 'schopenhauer-wwv->nietzsche-zarathustra-refutation',
    sourceWorkId: 'work:schopenhauer/world-as-will-and-representation',
    targetWorkId: 'work:nietzsche/zarathustra',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'de',
    targetLanguage: 'de',
    agent: 'Friedrich Nietzsche',
    date: '1883–1885',
    sourceRef: 'Die Welt als Wille und Vorstellung IV',
    targetRef: 'Also sprach Zarathustra II (“Von der Selbst-Überwindung”)',
    evidence:
        'Nietzsche explicitly opposes Schopenhauer’s ascetic negation of the “will to live”, transforming it into life-affirming will to power and eternal recurrence.',
    citation: 'Friedrich Nietzsche, Also sprach Zarathustra (KSA 4, 1883–1885)',
  ),
  ReceptionLink(
    id: 'heidegger-sz->sartre-etre-et-neant-reception',
    sourceWorkId: 'work:martin-heidegger/sein-und-zeit',
    targetWorkId: 'work:sartre/etre-et-neant',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'de',
    targetLanguage: 'fr',
    agent: 'Jean-Paul Sartre',
    date: '1943',
    sourceRef: 'Sein und Zeit §§9, 40–45',
    targetRef: 'L’Être et le Néant I–II',
    evidence:
        'Sartre adapts Heidegger’s analytic of Dasein, angst, and ecstases of temporality into phenomenological ontology of being-for-itself and bad faith.',
    citation: 'Jean-Paul Sartre, L’Être et le Néant (Gallimard, 1943)',
  ),
  ReceptionLink(
    id: 'aristotle-en->arendt-human-condition-reception',
    sourceWorkId: 'work:aristotle/nicomachean-ethics',
    targetWorkId: 'work:arendt/human-condition',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'en',
    agent: 'Hannah Arendt',
    date: '1958',
    sourceRef: 'Nicomachean Ethics I.5, VI.4–5',
    targetRef: 'The Human Condition §§1–5, 24–27',
    evidence:
        'Arendt retrieves Aristotle’s distinction between poiēsis (fabrication) and praxis (political action) to ground her triad of labor, work, and action.',
    citation: 'Hannah Arendt, The Human Condition (University of Chicago Press, 1958)',
  ),
  ReceptionLink(
    id: 'heidegger-sz->derrida-grammatologie-reception',
    sourceWorkId: 'work:martin-heidegger/sein-und-zeit',
    targetWorkId: 'work:derrida/de-la-grammatologie',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'de',
    targetLanguage: 'fr',
    agent: 'Jacques Derrida',
    date: '1967',
    sourceRef: 'Sein und Zeit §6',
    targetRef: 'De la grammatologie I.1–2',
    evidence:
        'Derrida radicalizes Heidegger’s Destruktion of the metaphysics of presence into deconstruction of logocentrism and trace/différance.',
    citation: 'Jacques Derrida, De la grammatologie (Éditions de Minuit, 1967)',
  ),
  ReceptionLink(
    id: 'eckhart-predigten->cusa-apologia-reception',
    sourceWorkId: 'work:meister-eckhart/deutsche-predigten',
    targetWorkId: 'work:nicholas-of-cusa/apologia-doctae-ignorantiae',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'de',
    targetLanguage: 'la',
    agent: 'Nicholas of Cusa',
    date: '1449',
    sourceRef: 'Opus tripartitum & Deutsche Predigten (Cod. Cus. 21)',
    targetRef: 'Apologia doctae ignorantiae (h II, 24–25)',
    evidence:
        'Cusa explicitly defends Meister Eckhart’s subtle genius against Johannes Wenck’s charges of heresy, praising Eckhart’s Latin and vernacular works while recommending discretion for untutored readers.',
    citation: 'Nicholas of Cusa, Apologia doctae ignorantiae, ed. R. Klibansky (h II, 1932)',
  ),
  ReceptionLink(
    id: 'cusa-docta-ignorantia->cusa-de-coniecturis-continuation',
    sourceWorkId: 'work:nicholas-of-cusa/de-docta-ignorantia',
    targetWorkId: 'work:nicholas-of-cusa/de-coniecturis',
    relation: ReceptionRelationKind.continuation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'la',
    agent: 'Nicholas of Cusa',
    date: 'c. 1441–1442',
    sourceRef: 'De docta ignorantia I–III (1440)',
    targetRef: 'De coniecturis I.1–11',
    evidence:
        'Cusa explicitly writes De coniecturis as the positive epistemological sequel to De docta ignorantia, showing how finite intellect participates in truth through symbolic conjecture.',
    citation: 'Nicholas of Cusa, De coniecturis, ed. J. Koch & K. Bormann (h III, 1972)',
  ),
  ReceptionLink(
    id: 'cusa-docta-ignorantia->cusa-apologia-continuation',
    sourceWorkId: 'work:nicholas-of-cusa/de-docta-ignorantia',
    targetWorkId: 'work:nicholas-of-cusa/apologia-doctae-ignorantiae',
    relation: ReceptionRelationKind.continuation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'la',
    agent: 'Nicholas of Cusa',
    date: '1449',
    sourceRef: 'De docta ignorantia I.4–26',
    targetRef: 'Apologia doctae ignorantiae (h II)',
    evidence:
        'Cusa defends the principle of coincidentia oppositorum in De docta ignorantia against Heidelberg scholastic Johannes Wenck’s De ignota litteratura.',
    citation: 'Nicholas of Cusa, Apologia doctae ignorantiae, ed. R. Klibansky (h II, 1932)',
  ),
  ReceptionLink(
    id: 'dionysius-dn->cusa-de-li-non-aliud-reception',
    sourceWorkId: 'work:pseudo-dionysius/de-divinis-nominibus',
    targetWorkId: 'work:nicholas-of-cusa/de-li-non-aliud',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Nicholas of Cusa',
    date: '1462',
    sourceRef: 'De divinis nominibus I–XIII (tr. Traversari)',
    targetRef: 'De li non aliud ch. 14',
    evidence:
        'Cusa devotes an entire chapter of De li non aliud to quoting Pseudo-Dionysius in Ambrogio Traversari’s Latin translation to ground the self-defining first principle.',
    citation:
        'Nicholas of Cusa, Directio speculantis seu de li non aliud, ed. L. Baur & P. Wilpert (h XIII, 1944)',
  ),
  ReceptionLink(
    id: 'dionysius-dn->cusa-de-visione-dei-reception',
    sourceWorkId: 'work:pseudo-dionysius/de-divinis-nominibus',
    targetWorkId: 'work:nicholas-of-cusa/de-visione-dei',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Nicholas of Cusa',
    date: '1453',
    sourceRef: 'De divinis nominibus VII & Mystica Theologia',
    targetRef: 'De visione Dei ch. 6–13',
    evidence:
        'Cusa addresses the Benedictine monks of Tegernsee, uniting Dionysian divine darkness (caligo) with the icon of the all-seeing gaze behind the wall of coincidence.',
    citation: 'Nicholas of Cusa, De visione Dei, ed. A. D. Riemann (h VI, 2000)',
  ),
  ReceptionLink(
    id: 'cusa-docta-ignorantia->bruno-de-la-causa-reception',
    sourceWorkId: 'work:nicholas-of-cusa/de-docta-ignorantia',
    targetWorkId: 'work:giordano-bruno/de-la-causa',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'it',
    agent: 'Giordano Bruno',
    date: '1584',
    sourceRef: 'De docta ignorantia I.16, II.11–12',
    targetRef: 'De la causa, principio et uno Dialogue V',
    evidence:
        'Bruno praises “the divine Cusanus” and adopts coincidentia oppositorum, complicatio/explicatio, and the centerless infinite universe into his Nolan cosmology.',
    citation: 'Giordano Bruno, De la causa, principio et uno (London/Venice, 1584)',
  ),
  ReceptionLink(
    id: 'maximus-ambigua->palamas-triads-reception',
    sourceWorkId: 'work:maximus-confessor/ambigua',
    targetWorkId: 'work:gregory-palamas/triads',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'grc',
    agent: 'Gregory Palamas',
    date: '1338–1341',
    sourceRef: 'Ambigua ad Iohannem 7, 10, 22',
    targetRef: 'Triads III.1–2',
    evidence:
        'Palamas anchors his defense of hesychast participation in God’s uncreated energies (energeiai) in Maximus the Confessor’s theology of theōsis and divine logoi.',
    citation: 'Gregory Palamas, Défense des saints hésychastes (Triads), ed. J. Meyendorff (1959)',
  ),
  ReceptionLink(
    id: 'plato-parmenides->cusa-de-li-non-aliud-reception',
    sourceWorkId: 'work:plato/parmenides',
    targetWorkId: 'work:nicholas-of-cusa/de-li-non-aliud',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Nicholas of Cusa',
    date: '1462',
    sourceRef: 'Parmenides 137c–142b (via Proclus In Parmenidem)',
    targetRef: 'De li non aliud ch. 20',
    evidence:
        'Cusa engages Plato’s Parmenides (read through William of Moerbeke’s Latin translation of Proclus) to show how Non-Aliud precedes even the One and Being.',
    citation: 'Nicholas of Cusa, De li non aliud ch. 20 (h XIII, 1944)',
  ),
  ReceptionLink(
    id: 'proclus-et->cusa-de-coniecturis-reception',
    sourceWorkId: 'work:proclus/elements-of-theology',
    targetWorkId: 'work:nicholas-of-cusa/de-coniecturis',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Nicholas of Cusa',
    date: 'c. 1441–1442',
    sourceRef: 'Elements of Theology Props. 1–20, 103',
    targetRef: 'De coniecturis I.4–9',
    evidence:
        'Cusa adapts Proclus’s henological hierarchy and “all things in all things in a manner appropriate to each” into his fourfold unities of De coniecturis.',
    citation: 'Nicholas of Cusa, De coniecturis (h III, 1972)',
  ),
  ReceptionLink(
    id: 'husserl-ideen->levinas-totalite-et-infini-reception',
    sourceWorkId: 'work:edmund-husserl/ideen',
    targetWorkId: 'work:emmanuel-levinas/totalite-et-infini',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'de',
    targetLanguage: 'fr',
    agent: 'Emmanuel Levinas',
    date: '1961',
    sourceRef: 'Ideen I & Cartesianische Meditationen V',
    targetRef: 'Totalité et Infini Section I–III',
    evidence:
        'Levinas employs phenomenological method while overturning Husserlian intentional constitution by placing the irreducible face of the Other (ethics) as first philosophy.',
    citation: 'Emmanuel Levinas, Totalité et Infini (Martinus Nijhoff, 1961)',
  ),
  ReceptionLink(
    id: 'philoponus-in-physica->buridan-quaestiones-in-physicam-reception',
    sourceWorkId: 'work:john-philoponus/in-physica',
    targetWorkId: 'work:jean-buridan/quaestiones-in-physicam',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Jean Buridan',
    date: 'c. 1350',
    sourceRef: 'In Physica 641–642 (impetus / kinetic force)',
    targetRef: 'Quaestiones super octo libros Physicorum VIII q.12',
    evidence:
        'Buridan develops the scholastic impetus theory of projectile motion along the anti-Aristotelian trajectory initiated by Philoponus and Avicenna’s mayl.',
    citation:
        'Jean Buridan, Quaestiones super octo libros Physicorum (Paris, 1509; ed. Streijger & Bakker)',
  ),
  ReceptionLink(
    id: 'aristotle-topics->cicero-topica-reception',
    sourceWorkId: 'work:aristotle/topics',
    targetWorkId: 'work:cicero/topica',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    agent: 'Marcus Tullius Cicero',
    date: '44 BCE',
    sourceRef: 'Topics I–VIII',
    targetRef: 'Topica 1–8',
    evidence:
        'Cicero composes his Latin Topica for the jurist Trebatius as an explicit Roman adaptation of Aristotelian topical invention.',
    citation: 'Cicero, Topica (ed. T. Reinhardt, Oxford University Press, 2003)',
  ),
  ReceptionLink(
    id: 'aquinas-st->grotius-de-iure-belli-reception',
    sourceWorkId: 'work:thomas-aquinas/summa-theologiae',
    targetWorkId: 'work:hugo-grotius/de-iure-belli-ac-pacis',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'la',
    agent: 'Hugo Grotius',
    date: '1625',
    sourceRef: 'ST I-II qq.90–94 & II-II q.40 (lex naturalis, just war)',
    targetRef: 'De iure belli ac pacis Prolegomena §11 & I.1.10',
    evidence:
        'Grotius restructures Thomistic natural law and just-war doctrine into an international ius gentium valid even etiamsi daremus non esse Deum.',
    citation: 'Hugo Grotius, De iure belli ac pacis (Paris, 1625; ed. Molhuysen, 1919)',
  ),
  ReceptionLink(
    id: 'augustine-civ->descartes-discours-reception',
    sourceWorkId: 'work:augustine/de-civitate-dei',
    targetWorkId: 'work:descartes/discours-de-la-methode',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'la',
    targetLanguage: 'fr',
    agent: 'René Descartes',
    date: '1637',
    sourceRef: 'De civitate Dei XI.26 (si fallor, sum)',
    targetRef: 'Discours de la méthode IV (je pense, donc je suis)',
    evidence:
        'Descartes’s foundational cogito in Discours IV echoes Augustine’s refutation of Academic skepticism in De civitate Dei XI.26, as noted by Arnauld and Colvius.',
    citation: 'René Descartes, Discours de la méthode (Leiden, 1637; AT VI)',
  ),
  ReceptionLink(
    id: 'hobbes-leviathan->locke-two-treatises-refutation',
    sourceWorkId: 'work:thomas-hobbes/leviathan',
    targetWorkId: 'work:john-locke/two-treatises-of-government',
    relation: ReceptionRelationKind.refutation,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'en',
    targetLanguage: 'en',
    agent: 'John Locke',
    date: '1689',
    sourceRef: 'Leviathan XIII–XVIII (state of nature & absolute sovereignty)',
    targetRef: 'Second Treatise of Government II–XII',
    evidence:
        'Locke reworks the social-contract tradition against absolutist sovereignty, grounding political legitimacy in natural rights, consent, and separated legislative/executive powers.',
    citation: 'John Locke, Two Treatises of Government (ed. P. Laslett, Cambridge, 1988)',
  ),
  ReceptionLink(
    id: 'locke-two-treatises->montesquieu-esprit-des-lois-reception',
    sourceWorkId: 'work:john-locke/two-treatises-of-government',
    targetWorkId: 'work:montesquieu/esprit-des-lois',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'en',
    targetLanguage: 'fr',
    agent: 'Montesquieu',
    date: '1748',
    sourceRef: 'Second Treatise XII §§143–148',
    targetRef: 'De l’esprit des lois XI.6',
    evidence:
        'Montesquieu extends Locke’s distinction between legislative and executive power into the classical tripartite separation of legislative, executive, and judicial powers.',
    citation: 'Montesquieu, De l’esprit des lois (Geneva, 1748)',
  ),
  ReceptionLink(
    id: 'locke-two-treatises->rousseau-social-contract-reception',
    sourceWorkId: 'work:john-locke/two-treatises-of-government',
    targetWorkId: 'work:rousseau/social-contract',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'en',
    targetLanguage: 'fr',
    agent: 'Jean-Jacques Rousseau',
    date: '1762',
    sourceRef: 'Second Treatise VIII §§95–99',
    targetRef: 'Du contrat social I.6 & II.3',
    evidence:
        'Rousseau transforms Lockean consent theory into the inalienable popular sovereignty of the general will (volonté générale).',
    citation: 'Jean-Jacques Rousseau, Du contrat social (Amsterdam, 1762)',
  ),
  ReceptionLink(
    id: 'aristotle-prior-analytics->peirce-collected-papers-reception',
    sourceWorkId: 'work:aristotle/prior-analytics',
    targetWorkId: 'work:charles-sanders-peirce/collected-papers',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'grc',
    targetLanguage: 'en',
    agent: 'Charles Sanders Peirce',
    date: '1878–1903',
    sourceRef: 'Prior Analytics II.25 69a20 (ἀπαγωγή)',
    targetRef: 'Collected Papers 2.623 & 5.171–172',
    evidence:
        'Peirce explicitly retrieves Aristotle’s ἀπαγωγή to formulate abduction (retroduction) as the third irreducible mode of logical inference alongside deduction and induction.',
    citation: 'C. S. Peirce, Collected Papers (Harvard University Press, 1931–1958)',
  ),
  ReceptionLink(
    id: 'leibniz-theodicee->kripke-naming-and-necessity-reception',
    sourceWorkId: 'work:leibniz/theodicee',
    targetWorkId: 'work:saul-kripke/naming-and-necessity',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'fr',
    targetLanguage: 'en',
    agent: 'Saul Kripke',
    date: '1972/1980',
    sourceRef: 'Essais de Théodicée §§8–10 (mondes possibles)',
    targetRef: 'Naming and Necessity Lectures I–II',
    evidence:
        'Kripke rehabilitates Leibnizian possible-worlds semantics in modal metaphysics to distinguish metaphysical necessity from apriority and define rigid designators.',
    citation: 'Saul A. Kripke, Naming and Necessity (Harvard University Press, 1980)',
  ),
  ReceptionLink(
    id: 'locke-two-treatises->mill-on-liberty-reception',
    sourceWorkId: 'work:john-locke/two-treatises-of-government',
    targetWorkId: 'work:john-stuart-mill/on-liberty',
    relation: ReceptionRelationKind.reception,
    status: ReceptionReviewStatus.reviewed,
    sourceLanguage: 'en',
    targetLanguage: 'en',
    agent: 'John Stuart Mill',
    date: '1859',
    sourceRef: 'Second Treatise II & VI (individual liberty under law)',
    targetRef: 'On Liberty Chs. I–IV (the harm principle)',
    evidence:
        'Mill extends the English liberal tradition from constitutional limits on political authority to protecting individual autonomy against social tyranny via the harm principle.',
    citation: 'John Stuart Mill, On Liberty (London: John W. Parker, 1859)',
  ),
];

/// Terminological bridge across the languages of a work’s reception chain
/// (`SCH-10 × SCH-03`), showing how each philosophical concept is expressed
/// across every language hop traversed from [workId].
class ReceptionTerminologyBridge {
  const ReceptionTerminologyBridge({
    required this.workId,
    required this.languages,
    required this.links,
    required this.concepts,
  });

  final String workId;
  final List<String> languages;
  final List<ReceptionLink> links;
  final List<({TermConcept concept, Map<String, String> formsByLanguage})> concepts;

  Map<String, Object?> toJson() => {
    'workId': workId,
    'languages': languages,
    'linkCount': links.length,
    'concepts': [
      for (final c in concepts)
        {
          'id': c.concept.id,
          'label': c.concept.label,
          'domain': c.concept.primaryDomain,
          'formsByLanguage': c.formsByLanguage,
        },
    ],
  };
}

/// Directed graph of citable translation and reception links (`SCH-10`).
class ReceptionGraph {
  ReceptionGraph({List<ReceptionLink>? links})
    : links = List<ReceptionLink>.unmodifiable(links ?? pilotReceptionLinks);

  final List<ReceptionLink> links;

  /// Links originating from [workId], optionally filtered by [relation] or
  /// [onlyReviewed].
  List<ReceptionLink> outgoingFrom(
    String workId, {
    ReceptionRelationKind? relation,
    bool onlyReviewed = false,
  }) => [
    for (final l in links)
      if (l.sourceWorkId == workId &&
          (relation == null || l.relation == relation) &&
          (!onlyReviewed || l.status == ReceptionReviewStatus.reviewed))
        l,
  ];

  /// Links terminating at [workId] (works received by or translations of
  /// [workId]), optionally filtered by [relation] or [onlyReviewed].
  List<ReceptionLink> incomingTo(
    String workId, {
    ReceptionRelationKind? relation,
    bool onlyReviewed = false,
  }) => [
    for (final l in links)
      if (l.targetWorkId == workId &&
          (relation == null || l.relation == relation) &&
          (!onlyReviewed || l.status == ReceptionReviewStatus.reviewed))
        l,
  ];

  /// Every translation or reception link touching [workId] (either as source or
  /// target), preserving insertion order without duplicates.
  List<ReceptionLink> forWork(String workId, {bool onlyReviewed = false}) => [
    for (final l in links)
      if ((l.sourceWorkId == workId || l.targetWorkId == workId) &&
          (!onlyReviewed || l.status == ReceptionReviewStatus.reviewed))
        l,
  ];

  /// Traces downstream transmission chains starting at [workId] up to
  /// [maxDepth] hops (cycle-safe; excludes self-loop translation edges from
  /// infinite recursion while still including them once).
  List<ReceptionLink> traceFrom(String workId, {int maxDepth = 4, bool onlyReviewed = false}) {
    final visitedWorks = <String>{workId};
    final collected = <ReceptionLink>[];
    final seenLinkIds = <String>{};
    var frontier = <String>[workId];

    for (var depth = 0; depth < maxDepth && frontier.isNotEmpty; depth++) {
      final next = <String>[];
      for (final w in frontier) {
        for (final l in outgoingFrom(w, onlyReviewed: onlyReviewed)) {
          if (seenLinkIds.add(l.id)) collected.add(l);
          if (l.targetWorkId != w && visitedWorks.add(l.targetWorkId)) {
            next.add(l.targetWorkId);
          }
        }
      }
      frontier = next;
    }
    return collected;
  }

  /// Resolves a free-text work title or canonical `work:` ID via
  /// [lookupScholarlyWork] and returns all linked reception records.
  ({ScholarlyWorkRecord? work, List<ReceptionLink> links}) lookup(
    String query, {
    bool onlyReviewed = false,
  }) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return (work: null, links: const []);
    final work = lookupScholarlyWork(trimmed);
    if (work == null) return (work: null, links: const []);
    return (work: work, links: forWork(work.id, onlyReviewed: onlyReviewed));
  }

  /// Bridges a work’s reception chain with [concordance] (`SCH-10 × SCH-03`),
  /// aligning philosophical concept equivalents across every language hop in
  /// the transmission trail (e.g. `grc → ar → jrb → he → la → fr`).
  ReceptionTerminologyBridge traceTerminology(
    String workId,
    TerminologyConcordance concordance, {
    String? conceptQuery,
    String? domain,
    int maxDepth = 4,
    bool onlyReviewed = true,
    int limit = 20,
  }) {
    final chain = traceFrom(workId, maxDepth: maxDepth, onlyReviewed: onlyReviewed);
    final work = lookupScholarlyWork(workId);
    final langs = <String>[];
    void addLang(String raw) {
      final code = raw.trim().toLowerCase();
      if (code.isNotEmpty && !langs.contains(code)) langs.add(code);
    }

    if (work != null) addLang(work.originalLanguage);
    for (final l in chain) {
      addLang(l.sourceLanguage);
      addLang(l.targetLanguage);
    }

    final q = (conceptQuery ?? '').trim();
    final dom = (domain ?? '').trim().toLowerCase();
    Iterable<TermConcept> pool = q.isEmpty ? concordance.concepts : concordance.lookup(q);
    if (dom.isNotEmpty) {
      pool = pool.where((c) => c.domain.toLowerCase().contains(dom));
    }

    final matched = <({TermConcept concept, Map<String, String> formsByLanguage})>[];
    for (final c in pool) {
      final forms = <String, String>{};
      for (final lang in langs) {
        final expr = lang == 'jrb'
            ? c.expressions.where((e) => e.language == 'ar' && e.script == 'Hebr').firstOrNull
            : c.expressions.where((e) => e.language == lang && e.script.isEmpty).firstOrNull ??
                  c.forLanguage(lang).firstOrNull;
        if (expr != null) {
          forms[lang] = expr.transliteration.isNotEmpty
              ? '${expr.form} (${expr.transliteration})'
              : expr.form;
        }
      }
      if (forms.length >= (langs.length >= 2 ? 2 : 1)) {
        matched.add((concept: c, formsByLanguage: forms));
        if (matched.length >= limit) break;
      }
    }

    return ReceptionTerminologyBridge(
      workId: workId,
      languages: langs,
      links: chain,
      concepts: matched,
    );
  }

  /// Resolves the canonical `SCH-04` works cited in [concept.loci] and returns
  /// reviewed `SCH-10` translation and reception links touching those works
  /// (`SCH-03 × SCH-04 × SCH-10`).
  List<ReceptionLink> linksForConcept(
    TermConcept concept, {
    bool onlyReviewed = true,
    int limit = 12,
  }) {
    final seenLinkIds = <String>{};
    final out = <ReceptionLink>[];
    for (final locus in concept.loci) {
      final workId = resolveLocusWorkId(locus);
      if (workId == null) continue;
      for (final link in forWork(workId, onlyReviewed: onlyReviewed)) {
        if (seenLinkIds.add(link.id)) {
          out.add(link);
          if (out.length >= limit) return out;
        }
      }
    }
    return out;
  }

  /// Directional base-work ↔ derivative ↔ translation view for [workId]
  /// (`CAT-06`), linking canonical works, verified installed editions,
  /// evidence/review states, and unresolved external base works without
  /// conflating translations with separate derivative works.
  WorkRelationView relationsFor(
    String workId, {
    Iterable<PackInfo> installed = const [],
    bool onlyReviewed = false,
    Set<ReceptionRelationKind>? relations,
  }) {
    final installedList = installed.toList(growable: false);
    final workByPackId = <String, String>{};
    for (final p in installedList) {
      final rec = lookupScholarlyWork(p.title, author: p.author);
      if (rec != null) workByPackId[p.id] = rec.id;
    }

    List<String> matchedEditions(String targetWorkId, String explicitEditionId) {
      final ids = <String>[];
      final seen = <String>{};
      if (explicitEditionId.isNotEmpty) {
        for (final p in installedList) {
          if (p.id == explicitEditionId && seen.add(p.id)) ids.add(p.id);
        }
      }
      for (final p in installedList) {
        if (workByPackId[p.id] == targetWorkId && seen.add(p.id)) ids.add(p.id);
      }
      return List.unmodifiable(ids);
    }

    final baseWorks = <WorkRelationNode>[];
    final derivatives = <WorkRelationNode>[];
    final translations = <WorkRelationNode>[];

    for (final l in forWork(workId, onlyReviewed: onlyReviewed)) {
      if (relations != null && !relations.contains(l.relation)) continue;
      if (l.relation == ReceptionRelationKind.translation) {
        final otherId = l.sourceWorkId == workId ? l.targetWorkId : l.sourceWorkId;
        final otherWork = lookupScholarlyWork(otherId);
        final explicitEd = l.sourceWorkId == workId ? l.targetEditionId : l.sourceEditionId;
        final extTitle = l.sourceWorkId == workId ? l.externalTargetTitle : l.externalSourceTitle;
        translations.add(
          WorkRelationNode(
            link: l,
            direction: WorkLinkDirection.translation,
            relatedWorkId: otherId,
            relatedTitle: otherWork?.preferredTitle ?? (extTitle.isNotEmpty ? extTitle : otherId),
            relatedWork: otherWork,
            isExternalUnresolved: otherWork == null || otherId.startsWith('external:'),
            matchedInstalledIds: matchedEditions(otherId, explicitEd),
          ),
        );
      } else if (l.targetWorkId == workId && l.sourceWorkId != workId) {
        final baseWork = lookupScholarlyWork(l.sourceWorkId);
        baseWorks.add(
          WorkRelationNode(
            link: l,
            direction: WorkLinkDirection.baseWork,
            relatedWorkId: l.sourceWorkId,
            relatedTitle:
                baseWork?.preferredTitle ??
                (l.externalSourceTitle.isNotEmpty ? l.externalSourceTitle : l.sourceWorkId),
            relatedWork: baseWork,
            isExternalUnresolved: baseWork == null || l.sourceWorkId.startsWith('external:'),
            matchedInstalledIds: matchedEditions(l.sourceWorkId, l.sourceEditionId),
          ),
        );
      } else if (l.sourceWorkId == workId && l.targetWorkId != workId) {
        final derivWork = lookupScholarlyWork(l.targetWorkId);
        derivatives.add(
          WorkRelationNode(
            link: l,
            direction: WorkLinkDirection.derivative,
            relatedWorkId: l.targetWorkId,
            relatedTitle:
                derivWork?.preferredTitle ??
                (l.externalTargetTitle.isNotEmpty ? l.externalTargetTitle : l.targetWorkId),
            relatedWork: derivWork,
            isExternalUnresolved: derivWork == null || l.targetWorkId.startsWith('external:'),
            matchedInstalledIds: matchedEditions(l.targetWorkId, l.targetEditionId),
          ),
        );
      }
    }

    return WorkRelationView(
      workId: workId,
      work: lookupScholarlyWork(workId),
      focalInstalledIds: matchedEditions(workId, ''),
      baseWorks: List.unmodifiable(baseWorks),
      derivatives: List.unmodifiable(derivatives),
      translations: List.unmodifiable(translations),
    );
  }

  Map<String, Object?> toJson() => {
    'links': [for (final l in links) l.toJson()],
  };

  factory ReceptionGraph.fromJson(Map<String, Object?> json) => ReceptionGraph(
    links: [
      for (final raw in (json['links'] as List? ?? const []))
        ReceptionLink.fromJson((raw as Map).cast<String, Object?>()),
    ],
  );
}

/// Direction of a typed relation relative to the focal work (`CAT-06`).
enum WorkLinkDirection {
  /// Upstream source/base work that the focal work comments on, glosses,
  /// abridges, adapts, continues, or refutes.
  baseWork,

  /// Downstream derivative work derived from the focal work.
  derivative,

  /// Translation of the focal work (kept under the work's established grouping).
  translation,
}

/// One typed directional relation node attached to a focal work (`CAT-06`).
class WorkRelationNode {
  const WorkRelationNode({
    required this.link,
    required this.direction,
    required this.relatedWorkId,
    required this.relatedTitle,
    required this.relatedWork,
    required this.isExternalUnresolved,
    required this.matchedInstalledIds,
  });

  final ReceptionLink link;
  final WorkLinkDirection direction;
  final String relatedWorkId;
  final String relatedTitle;
  final ScholarlyWorkRecord? relatedWork;
  final bool isExternalUnresolved;
  final List<String> matchedInstalledIds;

  Map<String, Object?> toJson() => {
    'direction': direction.name,
    'relation': link.relation.name,
    'status': link.status.name,
    'relatedWorkId': relatedWorkId,
    'relatedTitle': relatedTitle,
    'isExternalUnresolved': isExternalUnresolved,
    if (matchedInstalledIds.isNotEmpty) 'matchedInstalledIds': matchedInstalledIds,
    'link': link.toJson(),
  };
}

/// Directional base-work ↔ derivative ↔ translation view for a canonical work,
/// with one-step export to a reusable CAT-07 [SearchScope] (`CAT-06`).
class WorkRelationView {
  const WorkRelationView({
    required this.workId,
    required this.work,
    required this.focalInstalledIds,
    required this.baseWorks,
    required this.derivatives,
    required this.translations,
  });

  final String workId;
  final ScholarlyWorkRecord? work;
  final List<String> focalInstalledIds;
  final List<WorkRelationNode> baseWorks;
  final List<WorkRelationNode> derivatives;
  final List<WorkRelationNode> translations;

  /// Explicit non-assertion notice attached to every related-work search scope.
  static const String scopeDisclaimer =
      'Groups related editions as a search scope without asserting paragraph '
      'alignment, authorship, or textual dependence.';

  List<WorkRelationNode> get unresolvedExternalBaseWorks => [
    for (final n in baseWorks)
      if (n.isExternalUnresolved) n,
  ];

  bool get isEmpty => baseWorks.isEmpty && derivatives.isEmpty && translations.isEmpty;

  /// Deduplicated installed edition IDs across the focal work and its related
  /// base works, derivatives, and translations.
  List<String> installedIds({
    bool includeFocal = true,
    bool includeBaseWorks = true,
    bool includeDerivatives = true,
    bool includeTranslations = true,
  }) {
    final ids = <String>[];
    final seen = <String>{};
    void addAll(Iterable<String> items) {
      for (final id in items) {
        if (seen.add(id)) ids.add(id);
      }
    }

    if (includeFocal) addAll(focalInstalledIds);
    if (includeBaseWorks) {
      for (final n in baseWorks) {
        addAll(n.matchedInstalledIds);
      }
    }
    if (includeDerivatives) {
      for (final n in derivatives) {
        addAll(n.matchedInstalledIds);
      }
    }
    if (includeTranslations) {
      for (final n in translations) {
        addAll(n.matchedInstalledIds);
      }
    }
    return List.unmodifiable(ids);
  }

  /// Builds a reusable CAT-07 [SearchScope] selecting the matched installed
  /// editions for this work and its related works, explicitly disclaiming
  /// paragraph alignment, authorship, or textual dependence.
  SearchScope toSearchScope({
    String? name,
    Iterable<PackInfo> installed = const [],
    bool includeFocal = true,
    bool includeBaseWorks = true,
    bool includeDerivatives = true,
    bool includeTranslations = true,
  }) {
    final label = (name == null || name.trim().isEmpty)
        ? 'Related: ${work?.preferredTitle ?? workId}'
        : name.trim();
    final editions = installedIds(
      includeFocal: includeFocal,
      includeBaseWorks: includeBaseWorks,
      includeDerivatives: includeDerivatives,
      includeTranslations: includeTranslations,
    );
    return SearchScope(
      id: SearchScope.slugFor(label),
      name: label,
      description: scopeDisclaimer,
      editionIds: editions,
      pinnedRevisions: SearchScope.snapshotRevisions(editions, installed),
    );
  }

  Map<String, Object?> toJson() => {
    'workId': workId,
    if (work != null) 'preferredTitle': work!.preferredTitle,
    if (focalInstalledIds.isNotEmpty) 'focalInstalledIds': focalInstalledIds,
    'baseWorks': [for (final n in baseWorks) n.toJson()],
    'derivatives': [for (final n in derivatives) n.toJson()],
    'translations': [for (final n in translations) n.toJson()],
    if (unresolvedExternalBaseWorks.isNotEmpty)
      'unresolvedExternalBaseWorks': [for (final n in unresolvedExternalBaseWorks) n.toJson()],
    'matchedInstalledIds': installedIds(),
    'scopeDisclaimer': scopeDisclaimer,
  };
}

final List<(RegExp, String)> _locusWorkPatterns = [
  (
    RegExp(r'\bGrosseteste,\s*De\s+luce\b', caseSensitive: false),
    'work:robert-grosseteste/de-luce',
  ),
  (RegExp(r'\bSic\s+et\s+Non\b', caseSensitive: false), 'work:peter-abelard/sic-et-non'),
  (
    RegExp(
      r'\bDeutsche\s+Predigten\b|\bMeister\s+Eckhart,\s*(?:Pr\.|DW|Serm)',
      caseSensitive: false,
    ),
    'work:meister-eckhart/deutsche-predigten',
  ),
  (
    RegExp(r'\bTadb[īi]r\s+al-mutawa[ḥh]{1,2}id\b', caseSensitive: false),
    'work:ibn-bajja/tadbir-al-mutawahhid',
  ),
  (
    RegExp(
      r'\bRecherche\s+de\s+la\s+v[ée]rit[ée]\b|\bSearch\s+after\s+Truth\b',
      caseSensitive: false,
    ),
    'work:malebranche/de-la-recherche-de-la-verite',
  ),
  (
    RegExp(
      r'\bPhilosophische\s+Untersuchungen\b|\bPhilosophical\s+Investigations\b|\bWittgenstein,\s*PI\b',
      caseSensitive: false,
    ),
    'work:ludwig-wittgenstein/philosophical-investigations',
  ),
  (
    RegExp(
      r'\bSein\s+und\s+Zeit\b|\bBeing\s+and\s+Time\b|\bHeidegger,\s*SZ\b',
      caseSensitive: false,
    ),
    'work:martin-heidegger/sein-und-zeit',
  ),
  (
    RegExp(r'\bWahrheit\s+und\s+Methode\b|\bTruth\s+and\s+Method\b', caseSensitive: false),
    'work:hans-georg-gadamer/wahrheit-und-methode',
  ),
  (
    RegExp(
      r'\bLogik\s+der\s+Forschung\b|\bLogic\s+of\s+Scientific\s+Discovery\b',
      caseSensitive: false,
    ),
    'work:karl-popper/logik-der-forschung',
  ),
  (
    RegExp(r'\bA\s+Theory\s+of\s+Justice\b|\bRawls,\s*TJ\b', caseSensitive: false),
    'work:john-rawls/a-theory-of-justice',
  ),
  (
    RegExp(r'\bEpistulae\s+morales\b|\bSeneca,\s*Ep\.', caseSensitive: false),
    'work:seneca/epistulae-morales',
  ),
  (RegExp(r'\bDe\s+vita\s+beata\b', caseSensitive: false), 'work:seneca/de-vita-beata'),
  (
    RegExp(r'\bDidaskalikos\b|\bDidascalicus\b', caseSensitive: false),
    'work:alcinous/didaskalikos',
  ),
  (
    RegExp(r'\bTheologia\s+Platonica\b|\bPlatonic\s+Theology\b', caseSensitive: false),
    'work:marsilio-ficino/theologia-platonica',
  ),
  (
    RegExp(r'\bOratio\s+de\s+hominis\s+dignitate\b', caseSensitive: false),
    'work:pico-della-mirandola/oratio-de-hominis-dignitate',
  ),
  (
    RegExp(r'\bErasmus,\s*De\s+libero\s+arbitrio\b', caseSensitive: false),
    'work:erasmus/de-libero-arbitrio',
  ),
  (RegExp(r'\bDe\s+re\s*publica\b', caseSensitive: false), 'work:cicero/de-re-publica'),
  (
    RegExp(
      r'\bReligion\s+innerhalb\s+der\s+Grenzen\b|\bReligion\s+within\s+the\s+Boundaries\b',
      caseSensitive: false,
    ),
    'work:kant/religion-within-boundaries',
  ),
  (
    RegExp(
      r'\bGrundlinien\s+der\s+Philosophie\s+des\s+Rechts\b|\bPhilosophy\s+of\s+Right\b',
      caseSensitive: false,
    ),
    'work:hegel/philosophy-of-right',
  ),
  (
    RegExp(
      r'(?:^|[\s,(])[ÜU]ber\s+Sinn\s+und\s+Bedeutung\b|\bOn\s+Sense\s+and\s+Reference\b',
      caseSensitive: false,
    ),
    'work:gottlob-frege/uber-sinn-und-bedeutung',
  ),
  (
    RegExp(r'\bParmenides,\s*(?:DK|On\s+Nature|Peri\s+Physe)', caseSensitive: false),
    'work:parmenides/on-nature',
  ),
  (RegExp(r'\bHeraclitus,\s*(?:DK|Frag)', caseSensitive: false), 'work:heraclitus/fragments'),
  (
    RegExp(r'\bEpicurus,\s*(?:Letter\s+to\s+Menoeceus|Ep\.\s*Men\.)', caseSensitive: false),
    'work:epicurus/letter-to-menoeceus',
  ),
  (
    RegExp(r'\bDe\s+rerum\s+natura\b|\bLucretius,\s*DRN\b', caseSensitive: false),
    'work:lucretius/de-rerum-natura',
  ),
  (
    RegExp(r'\bPeriphyseon\b|\bDe\s+divisione\s+naturae\b', caseSensitive: false),
    'work:john-scottus-eriugena/periphyseon',
  ),
  (RegExp(r'\bV[āa]kyapad[īi]ya\b', caseSensitive: false), 'work:bhartrhari/vakyapadiya'),
  (
    RegExp(r'(?:^|[\s,(])[ŚśSs]r[īi]bh[āa][ṣs]ya\b', caseSensitive: false),
    'work:ramanuja/sribhashya',
  ),
  (RegExp(r'\bHusserl,\s*(?:Ideas|Ideen)\b', caseSensitive: false), 'work:edmund-husserl/ideen'),
  (RegExp(r'\bMusta[ṣs]f[āa](?=$|[\s,.)])', caseSensitive: false), 'work:al-ghazali/al-mustasfa'),
  (
    RegExp(
      r'\bTractatus\s+de\s+intellectus\s+emendatione\b|\bSpinoza,\s*TIE\b',
      caseSensitive: false,
    ),
    'work:spinoza/tractatus-de-intellectus-emendatione',
  ),
  (
    RegExp(r'\bAlexander(?:\s+of\s+Aphrodisias)?,\s*De\s+anima\b', caseSensitive: false),
    'work:alexander-of-aphrodisias/de-anima',
  ),
  (RegExp(r'\bPhiloponus,\s*In\s+Phys', caseSensitive: false), 'work:john-philoponus/in-physica'),
  (
    RegExp(
      r'\bSextus(?:\s+Empiricus)?,\s*(?:PH\b|Outlines\s+of\s+Pyrrhonism\b|Pyrrhon)',
      caseSensitive: false,
    ),
    'work:sextus-empiricus/outlines-of-pyrrhonism',
  ),
  (RegExp(r'\bKit[āa]b\s+al-Lumaʿ?', caseSensitive: false), 'work:al-ashari/kitab-al-luma'),
  (
    RegExp(r'\bTahdh[īi]b\s+al-akhl[āa]q\b', caseSensitive: false),
    'work:miskawayh/tahdhib-al-akhlaq',
  ),
  (
    RegExp(r'\bMab[āa][ḥh]ith\s+al-mashriqiyya\b', caseSensitive: false),
    'work:fakhr-al-din-al-razi/al-mabahith-al-mashriqiyya',
  ),
  (
    RegExp(r'\bAkhl[āa]q-i\s+N[āa][ṣs]ir[īi]\b', caseSensitive: false),
    'work:nasir-al-din-al-tusi/akhlaq-i-nasiri',
  ),
  (RegExp(r'\bPram[āa][ṇn]asamuccaya\b', caseSensitive: false), 'work:dignaga/pramanasamuccaya'),
  (
    RegExp(r'\bEight\s+Chapters\b|\bShemonah\s+Peraqim\b', caseSensitive: false),
    'work:maimonides/eight-chapters',
  ),
  (
    RegExp(r'\bKashf\s+ʿ?an\s+man[āa]hij\b', caseSensitive: false),
    'work:ibn-rushd/kashf-an-manahij-al-adilla',
  ),
  (
    RegExp(r'\bLong\s+Commentary\s+on\s+De\s+anima\b', caseSensitive: false),
    'work:ibn-rushd/long-commentary-de-anima',
  ),
  (RegExp(r'\bDe\s+an(?:ima|\.)|\bDA\b', caseSensitive: false), 'work:aristotle/de-anima'),
  (RegExp(r'\bMetaph(?:\.|ysics\b|ysica\b)', caseSensitive: false), 'work:aristotle/metaphysics'),
  (
    RegExp(r'\b(?:EN\b|NE\b|Nicomachean\s+Ethics\b|Eth\.\s*Nic\.)', caseSensitive: false),
    'work:aristotle/nicomachean-ethics',
  ),
  (RegExp(r'\bCat(?:\.|egories\b|egoriae\b)', caseSensitive: false), 'work:aristotle/categories'),
  (RegExp(r'\bPhys(?:\.|ics\b|ica\b)', caseSensitive: false), 'work:aristotle/physics'),
  (RegExp(r'\bPol(?:\.|itics\b|itica\b)', caseSensitive: false), 'work:aristotle/politics'),
  (RegExp(r'\bPoet(?:\.|ics\b|ica\b)', caseSensitive: false), 'work:aristotle/poetics'),
  (RegExp(r'\bRhet(?:\.|oric\b|orica\b)', caseSensitive: false), 'work:aristotle/rhetoric'),
  (RegExp(r'\bCicero,\s*Topica\b', caseSensitive: false), 'work:cicero/topica'),
  (RegExp(r'\bTop(?:\.|ics\b|ica\b)', caseSensitive: false), 'work:aristotle/topics'),
  (RegExp(r'\bDe\s+caelo\b', caseSensitive: false), 'work:aristotle/de-caelo'),
  (
    RegExp(r'\bDe\s+gen(?:\.|eratione)\s+et\s+corr', caseSensitive: false),
    'work:aristotle/de-generatione-et-corruptione',
  ),
  (
    RegExp(r'\bAn\.\s*Post\.|\bAPo\.|\bPosterior\s+Analytics\b', caseSensitive: false),
    'work:aristotle/posterior-analytics',
  ),
  (
    RegExp(r'\bAn\.\s*Pr\.|\bAPr\.|\bPrior\s+Analytics\b', caseSensitive: false),
    'work:aristotle/prior-analytics',
  ),
  (
    RegExp(r'\bDe\s+int(?:\.|erpretatione\b)', caseSensitive: false),
    'work:aristotle/de-interpretatione',
  ),
  (
    RegExp(r'\bResp(?:\.|ublic\b|ublica\b)|\bPlato,\s*Rep\.', caseSensitive: false),
    'work:plato/republic',
  ),
  (RegExp(r'\bTim(?:\.|aeus\b)', caseSensitive: false), 'work:plato/timaeus'),
  (RegExp(r'\bPhaedo\b|\bPhd\.', caseSensitive: false), 'work:plato/phaedo'),
  (RegExp(r'\bPhaedr(?:\.|us\b)', caseSensitive: false), 'work:plato/phaedrus'),
  (RegExp(r'\bPlato,\s*Soph(?:\.|ist\b|ista\b)', caseSensitive: false), 'work:plato/sophist'),
  (RegExp(r'\bPlato,\s*Meno\b', caseSensitive: false), 'work:plato/meno'),
  (RegExp(r'\bSymp(?:\.|osium\b)', caseSensitive: false), 'work:plato/symposium'),
  (RegExp(r'\bParm(?:\.|enides\b)', caseSensitive: false), 'work:plato/parmenides'),
  (RegExp(r'\bTheaet(?:\.|etus\b)|\bTht\.', caseSensitive: false), 'work:plato/theaetetus'),
  (RegExp(r'\bPlato,\s*Laws\b', caseSensitive: false), 'work:plato/laws'),
  (RegExp(r'\bIsagoge\b|\bIsag\.', caseSensitive: false), 'work:porphyry/isagoge'),
  (RegExp(r'\bEnn(?:\.|eads\b)', caseSensitive: false), 'work:plotinus/enneads'),
  (
    RegExp(
      r'\bElements\s+of\s+Theology\b|\bElem\.\s*Theol\.|\bProclus,\s*ET\b',
      caseSensitive: false,
    ),
    'work:proclus/elements-of-theology',
  ),
  (
    RegExp(r'\bDe\s+div(?:inis)?\.?\s+nom', caseSensitive: false),
    'work:pseudo-dionysius/de-divinis-nominibus',
  ),
  (RegExp(r'\bDe\s+officiis\b|\bCic\.\s*Off\.', caseSensitive: false), 'work:cicero/de-officiis'),
  (RegExp(r'\bTusc(?:\.|ulanae\b)', caseSensitive: false), 'work:cicero/tusculanae-disputationes'),
  (RegExp(r'\bEnchiridion\b', caseSensitive: false), 'work:epictetus/enchiridion'),
  (RegExp(r'\bMarcus\s+Aurelius,\s*Med', caseSensitive: false), 'work:marcus-aurelius/meditations'),
  (RegExp(r'\bConsolatio\b', caseSensitive: false), 'work:boethius/consolatio-philosophiae'),
  (
    RegExp(r'\bOn\s+First\s+Philosophy\b', caseSensitive: false),
    'work:al-kindi/on-first-philosophy',
  ),
  (RegExp(r'\bVirtuous\s+City\b', caseSensitive: false), 'work:al-farabi/virtuous-city'),
  (RegExp(r'\bOn\s+the\s+Intellect\b', caseSensitive: false), 'work:al-farabi/on-the-intellect'),
  (
    RegExp(
      r'\bShif[āa]ʾ?(?=$|[\s,.)])|\bIl[āa]hiyy[āa]t\b|\bIbn\s+S[īi]n[āa],\s*(?:al-Sam[āa]ʿ|al-Maq[ūu]l[āa]t|Kit[āa]b\s+al-Nafs|al-Burh[āa]n)',
      caseSensitive: false,
    ),
    'work:ibn-sina/kitab-al-shifa',
  ),
  (RegExp(r'\bNaj[āa]t\b', caseSensitive: false), 'work:ibn-sina/kitab-al-najat'),
  (RegExp(r'\bIsh[āa]r[āa]t\b', caseSensitive: false), 'work:ibn-sina/al-isharat-wa-l-tanbihat'),
  (
    RegExp(
      r'\bTah[āa]fut\s+al-fal[āa]sifa\b|\bAl-(?:Gh|Ġ)az[āa]l[īi],\s*Tah[āa]fut\b',
      caseSensitive: false,
    ),
    'work:al-ghazali/tahafut-al-falasifa',
  ),
  (RegExp(r'\bMunqidh\b', caseSensitive: false), 'work:al-ghazali/al-munqidh-min-al-dalal'),
  (
    RegExp(r'\bI[ḥh]y[āa]ʾ?(?=$|[\s,.)])', caseSensitive: false),
    'work:al-ghazali/ihya-ulum-al-din',
  ),
  (
    RegExp(r'\bTah[āa]fut\s+al-tah[āa]fut\b', caseSensitive: false),
    'work:ibn-rushd/tahafut-al-tahafut',
  ),
  (RegExp(r'\bFa[ṣs]l\s+al-maq[āa]l\b', caseSensitive: false), 'work:ibn-rushd/fasl-al-maqal'),
  (RegExp(r'\bFons\s+vitae\b', caseSensitive: false), 'work:solomon-ibn-gabirol/fons-vitae'),
  (
    RegExp(r'(?:^|[\s,(])[ḤH]ikmat\s+al-ishr[āa]q\b', caseSensitive: false),
    'work:suhrawardi/hikmat-al-ishraq',
  ),
  (RegExp(r'\bFu[ṣs][ūu][ṣs](?=$|[\s,.)])', caseSensitive: false), 'work:ibn-arabi/fusus-al-hikam'),
  (RegExp(r'\bAsf[āa]r\b', caseSensitive: false), 'work:mulla-sadra/al-asfar-al-arbaa'),
  (RegExp(r'\bMuqaddima\b', caseSensitive: false), 'work:ibn-khaldun/muqaddima'),
  (RegExp(r'\bGuide\b|\bMoreh\b', caseSensitive: false), 'work:maimonides/guide-for-the-perplexed'),
  (RegExp(r'\bMishneh\s+Torah\b', caseSensitive: false), 'work:maimonides/mishneh-torah'),
  (RegExp(r'\bMillot\s+ha-Higgayon\b', caseSensitive: false), 'work:maimonides/millot-ha-higgayon'),
  (
    RegExp(r'\bAm[āa]n[āa]t\b|\bEmunot\b', caseSensitive: false),
    'work:saadia-gaon/kitab-al-amanat-wa-l-itiqadat',
  ),
  (RegExp(r'\bKuzari\b', caseSensitive: false), 'work:judah-halevi/kuzari'),
  (RegExp(r'\bOr\s+ha-Shem\b', caseSensitive: false), 'work:hasdai-crescas/or-hashem'),
  (RegExp(r'\bMil[ḥh]amot\s+ha-Shem\b', caseSensitive: false), 'work:gersonides/milhamot-hashem'),
  (RegExp(r'\bConf(?:\.|essiones\b)', caseSensitive: false), 'work:augustine/confessiones'),
  (RegExp(r'\bDe\s+civ(?:itate)?\s+Dei\b', caseSensitive: false), 'work:augustine/de-civitate-dei'),
  (RegExp(r'\bDe\s+Trin(?:itate)?\b', caseSensitive: false), 'work:augustine/de-trinitate'),
  (RegExp(r'\bProslogion\b', caseSensitive: false), 'work:anselm-of-canterbury/proslogion'),
  (
    RegExp(r'\bST\b|\bSumma\s+theologiae\b', caseSensitive: false),
    'work:thomas-aquinas/summa-theologiae',
  ),
  (
    RegExp(r'\bSCG\b|\bSumma\s+contra\s+Gentiles\b', caseSensitive: false),
    'work:thomas-aquinas/summa-contra-gentiles',
  ),
  (
    RegExp(r'\bDe\s+ente\s+et\s+essentia\b', caseSensitive: false),
    'work:thomas-aquinas/de-ente-et-essentia',
  ),
  (RegExp(r'\bOrdinatio\b', caseSensitive: false), 'work:john-duns-scotus/ordinatio'),
  (RegExp(r'\bSumma\s+logicae\b', caseSensitive: false), 'work:william-of-ockham/summa-logicae'),
  (
    RegExp(r'\bDe\s+docta\s+ignorantia\b', caseSensitive: false),
    'work:nicholas-of-cusa/de-docta-ignorantia',
  ),
  (RegExp(r'\bYogas[ūu]tra\b', caseSensitive: false), 'work:patanjali/yogasutra'),
  (RegExp(r'\bBuddhacarita\b', caseSensitive: false), 'work:asvaghosa/buddhacarita'),
  (
    RegExp(r'\bM[ūu]lamadhyamakak[āa]rik[āa]\b|\bMMK\b', caseSensitive: false),
    'work:nagarjuna/mulamadhyamakakarika',
  ),
  (
    RegExp(r'\bPram[āa][ṇn]av[āa]rttika\b', caseSensitive: false),
    'work:dharmakirti/pramanavarttika',
  ),
  (
    RegExp(r'\bBSB\b|\bBrahmas[ūu]trabh[āa][ṣs]ya\b', caseSensitive: false),
    'work:shankara/brahmasutrabhashya',
  ),
  (RegExp(r'\bMeditationes\b', caseSensitive: false), 'work:descartes/meditationes'),
  (RegExp(r'\bSpinoza,\s*(?:Ethica\b|Eth\.|Ep\.)', caseSensitive: false), 'work:spinoza/ethica'),
  (
    RegExp(r'\bSpinoza,\s*TTP\b', caseSensitive: false),
    'work:spinoza/tractatus-theologico-politicus',
  ),
  (RegExp(r'\bMonadologie\b', caseSensitive: false), 'work:leibniz/monadologie'),
  (RegExp(r'\bTh[ée]odic[ée]e\b', caseSensitive: false), 'work:leibniz/theodicee'),
  (RegExp(r'\bHobbes,\s*Leviathan\b', caseSensitive: false), 'work:thomas-hobbes/leviathan'),
  (
    RegExp(r'\bLocke,\s*Essay\b', caseSensitive: false),
    'work:john-locke/essay-concerning-human-understanding',
  ),
  (
    RegExp(r'\bHume,\s*Treatise\b', caseSensitive: false),
    'work:david-hume/treatise-of-human-nature',
  ),
  (
    RegExp(r'\bRousseau,\s*(?:Du\s+contrat\s+social|Social\s+Contract)\b', caseSensitive: false),
    'work:rousseau/social-contract',
  ),
  (
    RegExp(r'\bKrV\b|\bKritik\s+der\s+reinen\s+Vernunft\b', caseSensitive: false),
    'work:kant/kritik-der-reinen-vernunft',
  ),
  (
    RegExp(r'\bKpV\b|\bKritik\s+der\s+praktischen\s+Vernunft\b', caseSensitive: false),
    'work:kant/kritik-der-praktischen-vernunft',
  ),
  (
    RegExp(r'\bKU\b|\bKritik\s+der\s+Urteilskraft\b', caseSensitive: false),
    'work:kant/kritik-der-urteilskraft',
  ),
  (RegExp(r'\bGrundlegung\b', caseSensitive: false), 'work:kant/grundlegung'),
  (
    RegExp(r'\bPh[äa]nomenologie\b', caseSensitive: false),
    'work:hegel/phaenomenologie-des-geistes',
  ),
  (
    RegExp(r'\bWissenschaft\s+der\s+Logik\b', caseSensitive: false),
    'work:hegel/wissenschaft-der-logik',
  ),
  (
    RegExp(r'\bMaximus(?:\s+the\s+Confessor)?,\s*Ambigua\b', caseSensitive: false),
    'work:maximus-confessor/ambigua',
  ),
  (
    RegExp(
      r'\bBerkeley,\s*(?:Principles|Treatise\s+Concerning\s+the\s+Principles)\b',
      caseSensitive: false,
    ),
    'work:george-berkeley/principles-of-human-knowledge',
  ),
  (
    RegExp(r'\bBacon,\s*Novum\s+Organum\b|\bNovum\s+Organum\b', caseSensitive: false),
    'work:francis-bacon/novum-organum',
  ),
  (
    RegExp(
      r"\bMontesquieu,\s*(?:De\s+l['’]esprit\s+des\s+lois|Esprit\s+des\s+lois|Spirit\s+of\s+the\s+Laws)\b",
      caseSensitive: false,
    ),
    'work:montesquieu/esprit-des-lois',
  ),
  (
    RegExp(r'\bLuther,\s*De\s+servo\s+arbitrio\b|\bDe\s+servo\s+arbitrio\b', caseSensitive: false),
    'work:martin-luther/de-servo-arbitrio',
  ),
  (
    RegExp(
      r'\bNietzsche,\s*(?:Also\s+sprach\s+Zarathustra|Zarathustra)\b|\bZarathustra\b',
      caseSensitive: false,
    ),
    'work:nietzsche/zarathustra',
  ),
  (
    RegExp(
      r"\bSartre,\s*(?:L['’][ÊE]tre\s+et\s+le\s+N[ée]ant|Being\s+and\s+Nothingness)\b",
      caseSensitive: false,
    ),
    'work:sartre/etre-et-neant',
  ),
  (
    RegExp(r'\bArendt,\s*(?:The\s+Human\s+Condition|Vita\s+activa)\b', caseSensitive: false),
    'work:arendt/human-condition',
  ),
  (
    RegExp(
      r'\bHabermas,\s*(?:Theorie\s+des\s+kommunikativen\s+Handelns|Theory\s+of\s+Communicative\s+Action)\b',
      caseSensitive: false,
    ),
    'work:habermas/theorie-des-kommunikativen-handelns',
  ),
  (
    RegExp(
      r'\bDerrida,\s*(?:De\s+la\s+grammatologie|Of\s+Grammatology|Grammatologie)\b',
      caseSensitive: false,
    ),
    'work:derrida/de-la-grammatologie',
  ),
  (
    RegExp(
      r'\bEckhart,\s*(?:Buch\s+der\s+g[öo]ttlichen\s+Tr[öo]stung|Liber\s+Benedictus)\b',
      caseSensitive: false,
    ),
    'work:meister-eckhart/buch-der-goettlichen-troestung',
  ),
  (
    RegExp(
      r'\b(?:Nicholas\s+of\s+Cusa|Cusanus|Cusa),\s*De\s+coniecturis\b|\bDe\s+coniecturis\b',
      caseSensitive: false,
    ),
    'work:nicholas-of-cusa/de-coniecturis',
  ),
  (
    RegExp(
      r'\b(?:Nicholas\s+of\s+Cusa|Cusanus|Cusa),\s*De\s+visione\s+Dei\b|\bDe\s+visione\s+Dei\b',
      caseSensitive: false,
    ),
    'work:nicholas-of-cusa/de-visione-dei',
  ),
  (
    RegExp(
      r'\b(?:Nicholas\s+of\s+Cusa|Cusanus|Cusa),\s*Idiota\s+de\s+mente\b|\bIdiota\s+de\s+mente\b',
      caseSensitive: false,
    ),
    'work:nicholas-of-cusa/idiota-de-mente',
  ),
  (
    RegExp(
      r'\b(?:Nicholas\s+of\s+Cusa|Cusanus|Cusa),\s*(?:Trialogus\s+de\s+possest|De\s+possest)\b|\bTrialogus\s+de\s+possest\b',
      caseSensitive: false,
    ),
    'work:nicholas-of-cusa/trialogus-de-possest',
  ),
  (
    RegExp(
      r'\b(?:Nicholas\s+of\s+Cusa|Cusanus|Cusa),\s*(?:De\s+li\s+non\s+aliud|De\s+non\s+aliud)\b|\bDe\s+li\s+non\s+aliud\b',
      caseSensitive: false,
    ),
    'work:nicholas-of-cusa/de-li-non-aliud',
  ),
  (
    RegExp(r'\bApologia\s+doctae\s+ignorantiae\b', caseSensitive: false),
    'work:nicholas-of-cusa/apologia-doctae-ignorantiae',
  ),
  (
    RegExp(r'\b(?:Gregory\s+)?Palamas,\s*Triads\b', caseSensitive: false),
    'work:gregory-palamas/triads',
  ),
  (
    RegExp(r'\b(?:Giordano\s+)?Bruno,\s*De\s+la\s+causa\b', caseSensitive: false),
    'work:giordano-bruno/de-la-causa',
  ),
  (
    RegExp(
      r'\bLevinas,\s*(?:Totalit[ée]\s+et\s+Infini|Totality\s+and\s+Infinity)\b',
      caseSensitive: false,
    ),
    'work:emmanuel-levinas/totalite-et-infini',
  ),
  (
    RegExp(
      r'\bAristotle,\s*(?:Sophistici\s+Elenchi|Sophistical\s+Refutations|SE)\b',
      caseSensitive: false,
    ),
    'work:aristotle/sophistici-elenchi',
  ),
  (RegExp(r'\bPlato,\s*Euthyphro\b|\bEuthyphro\b', caseSensitive: false), 'work:plato/euthyphro'),
  (
    RegExp(
      r'\bBuridan,\s*(?:Quaestiones(?:\s+in|\s+super\s+octo\s+libros)?\s+Physic(?:am|orum)|Q\.\s*Phys\.?)\b',
      caseSensitive: false,
    ),
    'work:jean-buridan/quaestiones-in-physicam',
  ),
  (
    RegExp(r'\bGrotius,\s*De\s+[ij]ure\s+belli(?:\s+ac\s+pacis)?\b', caseSensitive: false),
    'work:hugo-grotius/de-iure-belli-ac-pacis',
  ),
  (
    RegExp(
      r'\bDescartes,\s*(?:Discours\s+de\s+la\s+m[ée]thode|Discourse\s+on\s+(?:the\s+)?Method)\b',
      caseSensitive: false,
    ),
    'work:descartes/discours-de-la-methode',
  ),
  (
    RegExp(
      r'\bLocke,\s*(?:Two\s+Treatises|Second\s+Treatise)(?:\s+of\s+Government)?\b',
      caseSensitive: false,
    ),
    'work:john-locke/two-treatises-of-government',
  ),
  (
    RegExp(r'\b(?:J\.?\s*S\.?\s*)?Mill,\s*On\s+Liberty\b', caseSensitive: false),
    'work:john-stuart-mill/on-liberty',
  ),
  (
    RegExp(r'\bPeirce,\s*(?:Collected\s+Papers|CP)\b', caseSensitive: false),
    'work:charles-sanders-peirce/collected-papers',
  ),
  (
    RegExp(r'\bKripke,\s*(?:Naming\s+and\s+Necessity|NN)\b', caseSensitive: false),
    'work:saul-kripke/naming-and-necessity',
  ),
];

/// Resolves a primary-source philosophical locus string (e.g. from
/// `TermConcept.loci`, such as `'Aristotle, De anima III.5'`,
/// `'Ibn Sīnā, Shifāʾ Ilāhiyyāt I.5'`, `'Kant, KrV A248/B305'`) to a verified
/// canonical `SCH-04` [ScholarlyWorkRecord.id], or `null` when unrecognized
/// (`SCH-03 × SCH-04 × SCH-10`).
String? resolveLocusWorkId(String locus) {
  final trimmed = locus.trim();
  if (trimmed.isEmpty) return null;
  for (final (pattern, workId) in _locusWorkPatterns) {
    if (pattern.hasMatch(trimmed)) {
      return lookupScholarlyWork(workId)?.id;
    }
  }
  return lookupScholarlyWork(trimmed)?.id;
}

String _receptionTsvCell(String raw) =>
    raw.replaceAll('\t', ' ').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();

String _receptionXmlEsc(String raw) => raw
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

String _receptionDotEsc(String raw) =>
    raw.replaceAll(r'\', r'\\').replaceAll('"', r'\"').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();

/// Serializes [links] from the `SCH-10` reception graph to UTF-8 TSV with
/// canonical work IDs, languages, relation kind, review status, agent, date,
/// evidence, and scholarly citation.
String exportReceptionTsv(List<ReceptionLink> links) {
  final out = StringBuffer(
    'id\tsource_work_id\tsource_language\trelation\tstatus\ttarget_work_id\ttarget_language\t'
    'agent\tdate\tsource_ref\ttarget_ref\tevidence\tcitation\n',
  );
  for (final l in links) {
    out.writeln(
      [
        _receptionTsvCell(l.id),
        _receptionTsvCell(l.sourceWorkId),
        _receptionTsvCell(l.sourceLanguage),
        _receptionTsvCell(l.relation.name),
        _receptionTsvCell(l.status.name),
        _receptionTsvCell(l.targetWorkId),
        _receptionTsvCell(l.targetLanguage),
        _receptionTsvCell(l.agent),
        _receptionTsvCell(l.date),
        _receptionTsvCell(l.sourceRef),
        _receptionTsvCell(l.targetRef),
        _receptionTsvCell(l.evidence),
        _receptionTsvCell(l.citation),
      ].join('\t'),
    );
  }
  return out.toString();
}

/// Serializes [links] as a directed Gephi/Cytoscape GraphML network (`SCH-10`).
String exportReceptionGraphMl(List<ReceptionLink> links) {
  final nodes = <String, ({String label, String language})>{};
  void ensureNode(String workId, String lang, String externalTitle) {
    if (nodes.containsKey(workId)) return;
    final rec = lookupScholarlyWork(workId);
    final label = rec?.preferredTitle ?? (externalTitle.isNotEmpty ? externalTitle : workId);
    final nodeLang = rec?.originalLanguage ?? lang;
    nodes[workId] = (label: label, language: nodeLang);
  }

  for (final l in links) {
    ensureNode(l.sourceWorkId, l.sourceLanguage, l.externalSourceTitle);
    ensureNode(l.targetWorkId, l.targetLanguage, l.externalTargetTitle);
  }

  final out = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln('<graphml xmlns="http://graphml.graphdrawing.org/xmlns">')
    ..writeln('  <key id="label" for="node" attr.name="label" attr.type="string"/>')
    ..writeln('  <key id="language" for="node" attr.name="language" attr.type="string"/>')
    ..writeln('  <key id="relation" for="edge" attr.name="relation" attr.type="string"/>')
    ..writeln('  <key id="status" for="edge" attr.name="status" attr.type="string"/>')
    ..writeln('  <key id="source_lang" for="edge" attr.name="source_language" attr.type="string"/>')
    ..writeln('  <key id="target_lang" for="edge" attr.name="target_language" attr.type="string"/>')
    ..writeln('  <key id="agent" for="edge" attr.name="agent" attr.type="string"/>')
    ..writeln('  <key id="date" for="edge" attr.name="date" attr.type="string"/>')
    ..writeln('  <key id="citation" for="edge" attr.name="citation" attr.type="string"/>')
    ..writeln('  <graph id="reception_graph" edgedefault="directed">');
  for (final entry in nodes.entries) {
    out
      ..writeln('    <node id="${_receptionXmlEsc(entry.key)}">')
      ..writeln('      <data key="label">${_receptionXmlEsc(entry.value.label)}</data>')
      ..writeln('      <data key="language">${_receptionXmlEsc(entry.value.language)}</data>')
      ..writeln('    </node>');
  }
  for (final l in links) {
    out
      ..writeln(
        '    <edge id="${_receptionXmlEsc(l.id)}" source="${_receptionXmlEsc(l.sourceWorkId)}" '
        'target="${_receptionXmlEsc(l.targetWorkId)}">',
      )
      ..writeln('      <data key="relation">${_receptionXmlEsc(l.relation.name)}</data>')
      ..writeln('      <data key="status">${_receptionXmlEsc(l.status.name)}</data>')
      ..writeln('      <data key="source_lang">${_receptionXmlEsc(l.sourceLanguage)}</data>')
      ..writeln('      <data key="target_lang">${_receptionXmlEsc(l.targetLanguage)}</data>');
    if (l.agent.isNotEmpty) {
      out.writeln('      <data key="agent">${_receptionXmlEsc(l.agent)}</data>');
    }
    if (l.date.isNotEmpty) {
      out.writeln('      <data key="date">${_receptionXmlEsc(l.date)}</data>');
    }
    if (l.citation.isNotEmpty) {
      out.writeln('      <data key="citation">${_receptionXmlEsc(l.citation)}</data>');
    }
    out.writeln('    </edge>');
  }
  out
    ..writeln('  </graph>')
    ..writeln('</graphml>');
  return out.toString();
}

/// Serializes [links] as a directed Graphviz DOT graph (`SCH-10`).
String exportReceptionDot(List<ReceptionLink> links) {
  final nodes = <String, String>{};
  void ensureNode(String workId, String externalTitle) {
    if (nodes.containsKey(workId)) return;
    final rec = lookupScholarlyWork(workId);
    nodes[workId] = rec?.preferredTitle ?? (externalTitle.isNotEmpty ? externalTitle : workId);
  }

  for (final l in links) {
    ensureNode(l.sourceWorkId, l.externalSourceTitle);
    ensureNode(l.targetWorkId, l.externalTargetTitle);
  }

  final out = StringBuffer()
    ..writeln('digraph reception_graph {')
    ..writeln('  rankdir=LR;');
  for (final entry in nodes.entries) {
    out.writeln('  "${_receptionDotEsc(entry.key)}" [label="${_receptionDotEsc(entry.value)}"];');
  }
  for (final l in links) {
    final edgeLabel = [
      l.relation.name,
      if (l.sourceLanguage != l.targetLanguage) '${l.sourceLanguage}→${l.targetLanguage}',
      if (l.date.isNotEmpty) l.date,
    ].join(' · ');
    out.writeln(
      '  "${_receptionDotEsc(l.sourceWorkId)}" -> "${_receptionDotEsc(l.targetWorkId)}" '
      '[label="${_receptionDotEsc(edgeLabel)}"];',
    );
  }
  out.writeln('}');
  return out.toString();
}

String _receptionMdCell(String raw) =>
    raw.replaceAll('|', r'\|').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();

/// Formats [links] from the `SCH-10` reception graph as a publication-ready
/// Markdown table preserving work IDs, languages, relation, review status,
/// agent/date, and scholarly citation.
String exportReceptionMarkdown(List<ReceptionLink> links, {String title = ''}) {
  final heading = title.trim().isEmpty
      ? '# Translation & Reception Register (${links.length})'
      : '# Translation & Reception: ${title.trim()} (${links.length})';
  final out = StringBuffer()
    ..writeln(heading)
    ..writeln()
    ..writeln('| Source | Relation | Target | Agent / Date | Status | Citation |')
    ..writeln('|---|---|---|---|---|---|');
  for (final l in links) {
    final srcTitle =
        lookupScholarlyWork(l.sourceWorkId)?.preferredTitle ??
        (l.externalSourceTitle.isNotEmpty ? l.externalSourceTitle : l.sourceWorkId);
    final dstTitle =
        lookupScholarlyWork(l.targetWorkId)?.preferredTitle ??
        (l.externalTargetTitle.isNotEmpty ? l.externalTargetTitle : l.targetWorkId);
    final agentDate = [
      if (l.agent.isNotEmpty) l.agent,
      if (l.date.isNotEmpty) '(${l.date})',
    ].join(' ');
    out.writeln(
      '| ${_receptionMdCell(srcTitle)} (`${_receptionMdCell(l.sourceLanguage)}`) | '
      '${_receptionMdCell(l.relation.name)} | '
      '${_receptionMdCell(dstTitle)} (`${_receptionMdCell(l.targetLanguage)}`) | '
      '${_receptionMdCell(agentDate)} | ${_receptionMdCell(l.status.name)} | '
      '${_receptionMdCell(l.citation)} |',
    );
  }
  return out.toString();
}
