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
