import 'catalogue_chronology.dart';
import 'licence.dart';
import 'pack.dart';
import 'scholarly_identity.dart';
import 'work_identity.dart';

const _birth = HistoricalDateKind.birth;
const _death = HistoricalDateKind.death;
const _activity = HistoricalDateKind.floruit;
const _exact = HistoricalDatePrecision.exactYear;
const _approx = HistoricalDatePrecision.approximate;
const _range = HistoricalDatePrecision.range;
const _ce = HistoricalDateEra.ce;
const _bce = HistoricalDateEra.bce;

/// Small independently reviewed pilot of bare biographical year facts, not
/// copied encyclopedia text. Date claims and text-edition rights are separate.
/// Disagreement is retained as separate assertions. No dates are parsed from
/// the existing floruit labels. See docs/CATALOGUE_CHRONOLOGY.md for review.
final cataloguePilotDateClaims = List<AuthorDateClaim>.unmodifiable([
  for (final (author, source, revision, dates) in const [
    (
      'aristotle',
      'https://plato.stanford.edu/entries/aristotle/',
      '2020-08-25',
      [(_birth, _exact, _bce, 384, 384, '384 BCE'), (_death, _exact, _bce, 322, 322, '322 BCE')],
    ),
    (
      'plato',
      'https://doi.org/10.1093/obo/9780195389661-0006',
      '2020-04-22',
      [
        (_birth, _approx, _bce, 428, 427, 'c. 428–427 BCE'),
        (_death, _approx, _bce, 348, 347, 'c. 348–347 BCE'),
      ],
    ),
    (
      'augustine',
      'https://plato.stanford.edu/archives/win2020/entries/augustine/',
      'winter 2020 archive',
      [(_birth, _exact, _ce, 354, 354, '354 CE'), (_death, _exact, _ce, 430, 430, '430 CE')],
    ),
    (
      'augustine',
      'https://plato.stanford.edu/archives/sum2015/entries/time-experience/',
      'summer 2015 archive',
      [(_activity, _exact, _ce, 395, 395, '395 CE (bishop of Hippo)')],
    ),
    (
      'maimonides',
      'https://plato.stanford.edu/entries/maimonides-islamic/',
      'consulted 2026-12-31',
      [
        (_birth, _approx, _ce, 1135, 1135, '1135 CE (alternative birth year)'),
        (_birth, _approx, _ce, 1138, 1138, '1138 CE (alternative birth year)'),
      ],
    ),
    (
      'maimonides',
      'https://plato.stanford.edu/entries/maimonides/',
      'consulted 2026-12-31',
      [
        (_death, _exact, _ce, 1204, 1204, '1204 CE'),
        (_activity, _exact, _ce, 1168, 1168, '1168 CE (Mishnah commentary completed)'),
      ],
    ),
    (
      'al-ghazali',
      'https://plato.stanford.edu/archives/spr2026/entries/al-ghazali/',
      'spring 2026 archive',
      [
        (_birth, _range, _ce, 1055, 1056, '1055–1056 CE (letters and autobiography)'),
        (_birth, _range, _ce, 1058, 1059, '1058–1059 CE (later historians)'),
        (_death, _exact, _ce, 1111, 1111, '1111 CE'),
        (_activity, _approx, _ce, 1095, 1095, 'c. 1095 CE (philosophical publications)'),
      ],
    ),
    (
      'ibn-sina',
      'https://plato.stanford.edu/archives/fall2023/entries/ibn-sina/',
      'fall 2023 archive',
      [
        (_birth, _approx, _ce, 964, 979, 'c. 970s CE; possibly as early as 964'),
        (_death, _exact, _ce, 1037, 1037, '1037 CE'),
      ],
    ),
    (
      'ibn-rushd',
      'https://plato.stanford.edu/archives/spr2026/entries/ibn-rushd/',
      'spring 2026 archive',
      [(_birth, _exact, _ce, 1126, 1126, '1126 CE'), (_death, _exact, _ce, 1198, 1198, '1198 CE')],
    ),
    (
      'thomas-aquinas',
      'https://plato.stanford.edu/entries/aquinas/',
      '2022-12-07',
      [
        (_birth, _approx, _ce, 1225, 1225, 'c. 1225 CE'),
        (_death, _exact, _ce, 1274, 1274, '1274 CE'),
        (_activity, _exact, _ce, 1272, 1272, '1272 CE (returned to Naples, continued writing)'),
      ],
    ),
    (
      'john-duns-scotus',
      'https://plato.stanford.edu/entries/duns-scotus/',
      '2025-12-15',
      [
        (_birth, _approx, _ce, 1263, 1264, 'c. 1263–1264 CE (reassessment)'),
        (_birth, _approx, _ce, 1265, 1266, 'c. 1265–1266 CE (traditional dating)'),
        (_death, _exact, _ce, 1308, 1308, '1308 CE'),
      ],
    ),
    (
      'al-farabi',
      'https://plato.stanford.edu/entries/al-farabi/',
      '2024-05-14',
      [
        (_birth, _approx, _ce, 870, 870, 'c. 870 CE (AH 257)'),
        (_activity, _exact, _ce, 943, 943, '943 CE (AH 331; moved to Damascus)'),
        (_death, _range, _ce, 950, 951, '950–951 CE (AH 339; Dec 950 or Jan 951)'),
      ],
    ),
    (
      'bonaventure',
      'https://plato.stanford.edu/entries/bonaventure/',
      '2023-08-16',
      [
        (_birth, _approx, _ce, 1221, 1221, 'c. 1221 CE'),
        (_death, _exact, _ce, 1274, 1274, '1274 CE'),
      ],
    ),
    (
      'bonaventure',
      'https://plato.stanford.edu/archives/win2020/entries/bonaventure/',
      'winter 2020 archive',
      [(_birth, _approx, _ce, 1217, 1217, 'c. 1217 CE (earlier scholarship)')],
    ),
    (
      'william-of-ockham',
      'https://plato.stanford.edu/entries/ockham/',
      '2024-09-11',
      [
        (_birth, _approx, _ce, 1287, 1288, 'c. 1287–1288 CE (late 1287 or early 1288)'),
        (_activity, _range, _ce, 1317, 1318, '1317–1318 CE (Sentences lectures at Oxford)'),
        (_death, _exact, _ce, 1347, 1347, '1347 CE'),
      ],
    ),
    (
      'saadia-gaon',
      'https://plato.stanford.edu/entries/saadya/',
      '2026-11-12',
      [
        (_birth, _approx, _ce, 882, 882, 'c. 882 CE'),
        (_activity, _exact, _ce, 928, 928, '928 CE (appointed Gaon of Sura)'),
        (_activity, _exact, _ce, 933, 933, '933 CE (Book of Beliefs and Opinions)'),
        (_death, _exact, _ce, 942, 942, '942 CE'),
      ],
    ),
    (
      'judah-halevi',
      'https://plato.stanford.edu/entries/halevi/',
      '2026-07-30',
      [
        (_birth, _approx, _ce, 1070, 1085, 'c. 1070–1085 CE (circumstantial estimate)'),
        (
          _activity,
          _range,
          _ce,
          1138,
          1140,
          '1138–1140 CE (Kuzari / departure for Land of Israel)',
        ),
        (_death, _exact, _ce, 1141, 1141, '1141 CE'),
      ],
    ),
    (
      'shankara',
      'https://plato.stanford.edu/entries/shankara/',
      '2021-10-04',
      [
        (_activity, _range, _ce, 700, 750, '700–750 CE (Nakamura 1983)'),
        (_activity, _range, _ce, 788, 820, '788–820 CE (earlier scholarship)'),
      ],
    ),
    (
      'al-kindi',
      'https://plato.stanford.edu/entries/al-kindi/',
      '2024-04-25',
      [
        (_birth, _approx, _ce, 800, 800, 'c. 800 CE'),
        (_death, _approx, _ce, 870, 870, 'c. 870 CE'),
      ],
    ),
    (
      'boethius',
      'https://plato.stanford.edu/entries/boethius/',
      '2026-10-14',
      [
        (_birth, _approx, _ce, 475, 477, 'c. 475–477 CE'),
        (_death, _approx, _ce, 526, 526, 'c. 526 CE (526? CE)'),
      ],
    ),
    (
      'anselm-of-canterbury',
      'https://plato.stanford.edu/entries/anselm/',
      '2023-07-16',
      [
        (_birth, _exact, _ce, 1033, 1033, '1033 CE'),
        (_activity, _range, _ce, 1077, 1078, '1077–1078 CE (Proslogion)'),
        (_death, _exact, _ce, 1109, 1109, '1109 CE'),
      ],
    ),
    (
      'peter-abelard',
      'https://plato.stanford.edu/entries/abelard/',
      '2026-07-31',
      [(_birth, _exact, _ce, 1079, 1079, '1079 CE'), (_death, _exact, _ce, 1142, 1142, '1142 CE')],
    ),
    (
      'albert-the-great',
      'https://plato.stanford.edu/entries/albert-great/',
      '2025-11-30',
      [
        (_birth, _approx, _ce, 1200, 1200, 'c. 1200 CE'),
        (_activity, _range, _ce, 1260, 1262, '1260–1262 CE (Bishop of Regensburg)'),
        (_death, _exact, _ce, 1280, 1280, '1280 CE'),
      ],
    ),
    (
      'descartes',
      'https://plato.stanford.edu/entries/descartes-works/',
      '2023-03-01',
      [
        (_birth, _exact, _ce, 1596, 1596, '1596 CE'),
        (_activity, _exact, _ce, 1641, 1641, '1641 CE (Meditations on First Philosophy)'),
        (_death, _exact, _ce, 1650, 1650, '1650 CE'),
      ],
    ),
    (
      'spinoza',
      'https://plato.stanford.edu/entries/spinoza/',
      '2023-11-08',
      [
        (_birth, _exact, _ce, 1632, 1632, '1632 CE'),
        (_activity, _exact, _ce, 1670, 1670, '1670 CE (Theological-Political Treatise)'),
        (_death, _exact, _ce, 1677, 1677, '1677 CE'),
      ],
    ),
    (
      'kant',
      'https://plato.stanford.edu/entries/kant/',
      '2024-07-31',
      [
        (_birth, _exact, _ce, 1724, 1724, '1724 CE'),
        (_activity, _exact, _ce, 1781, 1781, '1781 CE (Critique of Pure Reason, A edition)'),
        (_death, _exact, _ce, 1804, 1804, '1804 CE'),
      ],
    ),
  ])
    for (final (kind, precision, era, from, through, label) in dates)
      AuthorDateClaim(
        authorId: 'author:$author',
        kind: kind,
        precision: precision,
        originalLabel: label,
        source: source,
        sourceRevision: revision,
        licence: Licence.parse('LicenseRef-Public-Domain'),
        from: HistoricalYear(from, era),
        through: HistoricalYear(through, era),
      ),
]);

/// Resolve only reviewed author IDs, never a fallback slug or a bare ambiguous
/// name. Cache name lookups for the large catalogue and keep edition identity
/// separate from the author's event claims.
class CatalogueAuthorChronology {
  CatalogueAuthorChronology({required bool forStore})
    : index = CatalogueChronologyIndex([
        for (final author in canonicalScholarlyAuthors)
          for (final claim in author.dateClaims)
            if (claim.authorId == author.id) claim,
        ...cataloguePilotDateClaims,
      ], forStore: forStore);

  final CatalogueChronologyIndex index;
  final _names = <String, String?>{};
  final _editions = <String, String?>{};

  String? authorIdForName(String name) => _names.putIfAbsent(
    name,
    () => isAmbiguousShortAuthorName(name) ? null : lookupScholarlyAuthor(name)?.id,
  );

  String? authorIdFor(PackInfo info) => _editions.putIfAbsent(info.id, () {
    final raw = info.author ?? '';
    if (isAmbiguousShortAuthorName(raw)) return null;
    return authorIdForName(authorGroupOf(info)) ?? authorIdForName(raw);
  });

  List<AuthorDateClaim> claimsFor(String? authorId) => authorId == null
      ? const []
      : [for (final kind in HistoricalDateKind.values) ...index.claimsFor(authorId, kind)];
}
