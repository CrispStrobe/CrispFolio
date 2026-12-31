import 'pack.dart';
import 'quran.dart';
import 'refs.dart';
import 'work_identity.dart';

/// Scholarly link kind distinguishing a thematic comparison from quotation or
/// historical reception (`PARITY-03`).
enum ThemeRelationKind {
  /// Independent passages sharing a comparative topic (no claim of dependence).
  sharedTopic,

  /// Direct quotation or verbatim textual citation.
  quotation,

  /// Documented historical reception, translation, or commentary lineage.
  reception,
}

/// Editorial review status of a comparative topic anchor (`PARITY-03`).
enum ThemeReviewStatus {
  /// Curated editorial starting point awaiting second-reader verification.
  editorialCandidate,

  /// Verified against full editions by a second reader.
  reviewed,
}

/// Independent editorial starting points for comparative reading.
/// These links identify a topic, not a quotation or historical dependence.
class ThemeAnchor {
  const ThemeAnchor(
    this.edition,
    this.ref,
    this.context,
    this.rationale, {
    this.relation = ThemeRelationKind.sharedTopic,
    this.review = ThemeReviewStatus.editorialCandidate,
  });

  final String edition;
  final String ref;
  final String context;
  final String rationale;
  final ThemeRelationKind relation;
  final ThemeReviewStatus review;

  Map<String, Object?> toJson() => {
    'edition': edition,
    'ref': ref,
    'context': context,
    'rationale': rationale,
    'relation': relation.name,
    'review': review.name,
  };
}

class ThematicDossier {
  const ThematicDossier(this.id, this.title, this.anchors);
  final String id;
  final String title;
  final List<ThemeAnchor> anchors;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'anchors': [for (final anchor in anchors) anchor.toJson()],
  };
}

/// A thematic dossier matched from a specific passage, paired with the other
/// anchors in the same dossier for comparative navigation (`PARITY-03`).
class PassageTopicMatch {
  const PassageTopicMatch({
    required this.dossier,
    required this.matchedAnchor,
    required this.relatedAnchors,
  });

  final ThematicDossier dossier;
  final ThemeAnchor matchedAnchor;
  final List<ThemeAnchor> relatedAnchors;

  Map<String, Object?> toJson() => {
    'topicId': dossier.id,
    'topicTitle': dossier.title,
    'relation': matchedAnchor.relation.name,
    'review': matchedAnchor.review.name,
    'matchedAnchor': matchedAnchor.toJson(),
    'relatedAnchors': [for (final a in relatedAnchors) a.toJson()],
  };
}

/// Finds thematic dossiers anchored at [passage] in [pack] (matching exact
/// edition/ref, canonical Bible verse across sibling editions, or Quran
/// sura.ayah across sibling Quran editions) (`PARITY-03`).
List<PassageTopicMatch> topicsForPassage(
  Pack pack,
  int passage, {
  List<ThematicDossier> dossiers = thematicDossiers,
}) {
  if (passage < 0 || passage >= pack.passageCount) return const [];
  final ref = pack.refs[passage].trim();
  if (ref.isEmpty) return const [];
  final isBible = pack.info.references == 'bible';
  final bibleCode = isBible ? verseCode(ref) : null;
  final quran = isQuran(pack) || pack.info.author == quranAuthor;
  final quranKey = quran ? _normalizeQuranRef(ref) : null;

  final out = <PassageTopicMatch>[];
  for (final dossier in dossiers) {
    ThemeAnchor? matched;
    for (final anchor in dossier.anchors) {
      if (anchor.edition == pack.info.id && anchor.ref == ref) {
        matched = anchor;
        break;
      }
      if (bibleCode != null && verseCode(anchor.ref) == bibleCode) {
        matched = anchor;
        break;
      }
      if (quranKey != null &&
          anchor.context == 'Quran' &&
          _normalizeQuranRef(anchor.ref) == quranKey) {
        matched = anchor;
        break;
      }
    }
    if (matched == null) continue;
    out.add(
      PassageTopicMatch(
        dossier: dossier,
        matchedAnchor: matched,
        relatedAnchors: [
          for (final a in dossier.anchors)
            if (!identical(a, matched)) a,
        ],
      ),
    );
  }
  return out;
}

String? _normalizeQuranRef(String raw) {
  final m = RegExp(r'^0*(\d+)[.:]0*(\d+)$').firstMatch(raw.trim());
  return m == null ? null : '${m[1]}.${m[2]}';
}

/// Citations use the numbering of the named edition.
const thematicDossiers = [
  ThematicDossier('creation', 'Creation', [
    ThemeAnchor('wlc', 'GEN.1.1', 'Hebrew Bible', 'Opening of the creation narrative.'),
    ThemeAnchor('sblgnt', 'JHN.1.3', 'New Testament', 'Creation in the Johannine prologue.'),
    ThemeAnchor(
      'pickthall',
      '21.30',
      'Quran',
      'Heaven and earth in a discourse about divine signs.',
    ),
  ]),
  ThematicDossier('mercy', 'Mercy', [
    ThemeAnchor('wlc', 'EXO.34.6', 'Hebrew Bible', 'Divine self-description and compassion.'),
    ThemeAnchor('sblgnt', 'LUK.6.36', 'New Testament', 'An injunction to be merciful.'),
    ThemeAnchor('pickthall', '7.156', 'Quran', 'Moses narrative and the scope of mercy.'),
  ]),
  ThematicDossier('justice', 'Justice', [
    ThemeAnchor('wlc', 'DEU.16.20', 'Hebrew Bible', 'Justice in the appointment of judges.'),
    ThemeAnchor(
      'sblgnt',
      'MAT.23.23',
      'New Testament',
      'Justice, mercy and faith in a critique of conduct.',
    ),
    ThemeAnchor(
      'pickthall',
      '4.135',
      'Quran',
      'Witnessing justly even against personal interests.',
    ),
  ]),
  ThematicDossier('hospitality', 'Hospitality', [
    ThemeAnchor('wlc', 'GEN.18.2', 'Hebrew Bible', 'Abraham encounters three visitors.'),
    ThemeAnchor(
      'sblgnt',
      'HEB.13.2',
      'New Testament',
      'Hospitality and the reception of strangers.',
    ),
    ThemeAnchor(
      'pickthall',
      '51.24',
      'Quran',
      'Opening of the account of Abraham’s honoured guests.',
    ),
  ]),
  ThematicDossier('flood', 'Flood', [
    ThemeAnchor('wlc', 'GEN.6.17', 'Hebrew Bible', 'Announcement of the flood to Noah.'),
    ThemeAnchor(
      'sblgnt',
      'MAT.24.38',
      'New Testament',
      'Noah’s days in an eschatological comparison.',
    ),
    ThemeAnchor('pickthall', '11.37', 'Quran', 'Noah instructed to build the ark.'),
  ]),
];
