/// Reviewed, citable translation and reception links tracing intellectual
/// transmission across languages, works, and editions (`SCH-10`).
///
/// Links reference canonical [ScholarlyWorkRecord.id] (`work:<author>/<work>`)
/// identifiers from `scholarly_identity.dart` and keep reviewed scholarly links
/// strictly distinct from editorial notes and unreviewed automatic candidates.
///
/// Pure Dart, no `dart:io`.
library;

import 'scholarly_identity.dart';

/// Scholarly relationship between a source work/passage and a receiving work,
/// translation, commentary, or refutation (`SCH-10`).
enum ReceptionRelationKind {
  /// Direct translation from one language/script into another.
  translation,

  /// Running or thematic commentary on the source work.
  commentary,

  /// Epitome, paraphrase, or abridgement.
  abridgement,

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
    this.agent = '',
    this.date = '',
    this.citation = '',
  });

  final String id;

  /// Canonical source work ID (`work:<author>/<work>`).
  final String sourceWorkId;

  /// Canonical receiving work ID (`work:<author>/<work>`, or same work ID for
  /// a translation into a new target language).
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
];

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
