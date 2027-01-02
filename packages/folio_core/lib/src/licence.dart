/// How the texts under a licence may reach the user.
enum Distribution {
  /// May ship inside the app: public domain and CC0.
  bundle,

  /// Only as a pack the user downloads, outside the app binary. Store
  /// packaging adds copy protection that Creative Commons licences restrict.
  download,

  /// Read live from its publisher and never redistributed by us.
  live,
}

/// Whether this build is for a store that must not offer packs under
/// non-commercial or share-alike licences. Set at build time with
/// `--dart-define=FOLIO_STORE_BUILD=true`.
const bool storeBuild = bool.fromEnvironment('FOLIO_STORE_BUILD');

/// The corpus distribution tiers (not a grant beyond the actual licence).
enum CorpusTier { a, b, excluded }

/// The licence of a text, dictionary or annotation layer.
class Licence {
  const Licence(
    this.id,
    this.distribution, {
    this.shareAlike = false,
    this.nonCommercial = false,
    this.noDerivatives = false,
  });

  /// SPDX identifier, or `LicenseRef-...` where SPDX has none.
  final String id;

  /// [id] for people: `CC BY 4.0`, `Public Domain`.
  String get name => id
      .replaceFirst('LicenseRef-', '')
      .replaceAll('-', ' ')
      .replaceAllMapped(RegExp(' (NC|ND|SA)'), (m) => '-${m[1]}');

  final Distribution distribution;
  final bool shareAlike;
  final bool nonCommercial;
  final bool noDerivatives;

  /// Whether a store build may offer this pack: public-domain, attribution or
  /// permissive licences only, never non-commercial, share-alike,
  /// no-derivatives, or live/unknown terms.
  CorpusTier get corpusTier {
    if (distribution == Distribution.live || noDerivatives) return CorpusTier.excluded;
    if (shareAlike || nonCommercial) return CorpusTier.b;
    return CorpusTier.a;
  }

  bool get storeSafe => corpusTier == CorpusTier.a;

  bool get openCorpus => corpusTier != CorpusTier.excluded;

  bool availableInCorpus({required bool forStore}) => forStore ? storeSafe : openCorpus;

  /// Every licence that has been reviewed.
  static const known = [
    Licence('CC0-1.0', Distribution.bundle),
    Licence('MIT', Distribution.download),
    Licence('BSD-2-Clause', Distribution.download),
    Licence('BSD-3-Clause', Distribution.download),
    Licence('Apache-2.0', Distribution.download),
    Licence('MPL-2.0', Distribution.download),
    Licence('CC-BY-2.0', Distribution.download),
    Licence('CC-BY-2.5', Distribution.download),
    Licence('CC-BY-SA-2.0', Distribution.download, shareAlike: true),
    Licence('CC-BY-SA-2.5', Distribution.download, shareAlike: true),
    Licence('CC-BY-NC-2.0', Distribution.download, nonCommercial: true),
    Licence('CC-BY-NC-2.5', Distribution.download, nonCommercial: true),
    Licence('CC-BY-NC-3.0', Distribution.download, nonCommercial: true),
    Licence('CC-BY-NC-SA-2.0', Distribution.download, shareAlike: true, nonCommercial: true),
    Licence('CC-BY-NC-SA-2.5', Distribution.download, shareAlike: true, nonCommercial: true),
    Licence('GPL-2.0-only', Distribution.download, shareAlike: true),
    Licence('GPL-2.0-or-later', Distribution.download, shareAlike: true),
    Licence('GPL-3.0-only', Distribution.download, shareAlike: true),
    Licence('GPL-3.0-or-later', Distribution.download, shareAlike: true),
    Licence('LGPL-2.1-only', Distribution.download, shareAlike: true),
    Licence('LGPL-2.1-or-later', Distribution.download, shareAlike: true),
    Licence('LGPL-3.0-only', Distribution.download, shareAlike: true),
    Licence('LGPL-3.0-or-later', Distribution.download, shareAlike: true),
    Licence('AGPL-3.0-only', Distribution.download, shareAlike: true),
    Licence('AGPL-3.0-or-later', Distribution.download, shareAlike: true),
    Licence('ODbL-1.0', Distribution.download, shareAlike: true),
    Licence('Unlicense', Distribution.download),
    Licence('LicenseRef-Public-Domain', Distribution.bundle),
    Licence('CC-BY-3.0', Distribution.download),
    Licence('CC-BY-4.0', Distribution.download),
    // Tatoeba's sentence files.
    Licence('CC-BY-2.0-FR', Distribution.download),
    // Etalab Open Licence 2.0 (e.g. data.bnf.fr, Biblissima authority exports).
    Licence('LicenseRef-Etalab-2.0', Distribution.download),
    // UK Open Government Licence v3.0 (e.g. British Library / Qatar Digital Library).
    Licence('LicenseRef-OGL-UK-3.0', Distribution.download),
    // OMW Hebrew requires the full University of Haifa notice with each copy.
    Licence('LicenseRef-Hebrew-WordNet', Distribution.download),
    // Whitaker's WORDS: a permissive notice of its own, not an SPDX licence.
    Licence('LicenseRef-WORDS', Distribution.download),
    // Open-Hadith-Data database: share-alike database terms, never in store builds.
    Licence('LicenseRef-ODbL-1.0', Distribution.download, shareAlike: true),
    Licence('CC-BY-SA-3.0', Distribution.download, shareAlike: true),
    Licence('CC-BY-SA-3.0-US', Distribution.download, shareAlike: true),
    Licence('CC-BY-SA-4.0', Distribution.download, shareAlike: true),
    Licence('CC-BY-NC-4.0', Distribution.download, nonCommercial: true),
    Licence('CC-BY-NC-SA-3.0', Distribution.download, shareAlike: true, nonCommercial: true),
    // U.S.-ported grant (Alpheios), not the SPDX unported 3.0 licence.
    Licence(
      'LicenseRef-CC-BY-NC-SA-3.0-US',
      Distribution.download,
      shareAlike: true,
      nonCommercial: true,
    ),
    // Original Italian-ported digilibLT grants (not unported 2.5/3.0).
    Licence(
      'LicenseRef-CC-BY-NC-SA-2.5-IT',
      Distribution.download,
      shareAlike: true,
      nonCommercial: true,
    ),
    Licence(
      'LicenseRef-CC-BY-NC-SA-3.0-IT',
      Distribution.download,
      shareAlike: true,
      nonCommercial: true,
    ),
    Licence('CC-BY-NC-SA-4.0', Distribution.download, shareAlike: true, nonCommercial: true),
    // RightsStatements.org No Copyright - Non-Commercial Use Only (e.g. BSB MDZ
    // Google public-private partnership scans): Tier B opt-in only, requires
    // library/call-number/URN/"digitized by Google" attribution; never store builds.
    Licence('LicenseRef-NoC-NC-1.0', Distribution.download, nonCommercial: true),
    // Unchanged, with credit to QuranEnc.com and the version.
    Licence('LicenseRef-QuranEnc', Distribution.download, noDerivatives: true),
    Licence('LicenseRef-Tanzil-Verbatim', Distribution.download, noDerivatives: true),
    Licence('LicenseRef-Unknown', Distribution.live),
  ];

  /// Throws for a licence nobody has reviewed, so that an importer cannot
  /// quietly produce a pack with unclear rights.
  static Licence parse(String id) => known.firstWhere(
    (l) => l.id.toLowerCase() == id.toLowerCase(),
    orElse: () => throw FormatException(
      'Unreviewed licence "$id". Known: ${known.map((l) => l.id).join(', ')}',
    ),
  );
}
