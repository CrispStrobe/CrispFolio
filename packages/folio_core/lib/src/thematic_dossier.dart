/// Independent editorial starting points for comparative reading.
/// These links identify a topic, not a quotation or historical dependence.
class ThemeAnchor {
  const ThemeAnchor(this.edition, this.ref, this.context, this.rationale);
  final String edition;
  final String ref;
  final String context;
  final String rationale;

  Map<String, Object?> toJson() => {
    'edition': edition,
    'ref': ref,
    'context': context,
    'rationale': rationale,
    'relation': 'sharedTopic',
    'review': 'editorialCandidate',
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

/// Citations use edition-local numbering. No competitor database or text
/// excerpts are embedded; the installed edition is the primary evidence.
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
