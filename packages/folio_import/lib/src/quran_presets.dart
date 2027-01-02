import 'package:folio_core/folio_core.dart';

/// A guided local-import preset for Quranic resources that remain Excluded from
/// redistribution (e.g. Tanzil verbatim, QuranEnc, user-exported AlQuran Cloud)
/// or require per-asset licence selection (QUL, community datasets).
class QuranLocalPreset {
  const QuranLocalPreset({
    required this.id,
    required this.title,
    required this.format,
    required this.sourceUrl,
    required this.licenceId,
    required this.attribution,
    required this.tier,
    this.numberingSystem = VerseNumberingSystem.kufan,
    this.notes = '',
  });

  final String id;
  final String title;
  final String format;
  final String sourceUrl;
  final String licenceId;
  final String attribution;
  final CorpusTier tier;
  final VerseNumberingSystem numberingSystem;
  final String notes;
}

/// Curated local-import presets covering all major upstream Quranic projects.
const List<QuranLocalPreset> quranLocalPresets = [
  QuranLocalPreset(
    id: 'tanzil-uthmani',
    title: 'Tanzil Quran Text (Uthmani XML / TXT)',
    format: 'tanzil-xml',
    sourceUrl: 'https://tanzil.net/download/',
    licenceId: 'LicenseRef-Tanzil-Verbatim',
    attribution:
        'Tanzil Quran Text, © Tanzil Project, CC BY 3.0 (verbatim/no-modification), https://tanzil.net',
    tier: CorpusTier.excluded,
    notes: 'Private on-device import preserving Tanzil header notices verbatim.',
  ),
  QuranLocalPreset(
    id: 'tanzil-simple',
    title: 'Tanzil Quran Text (Simple / Simple Clean)',
    format: 'tanzil-txt',
    sourceUrl: 'https://tanzil.net/download/',
    licenceId: 'LicenseRef-Tanzil-Verbatim',
    attribution:
        'Tanzil Quran Text, © Tanzil Project, CC BY 3.0 (verbatim/no-modification), https://tanzil.net',
    tier: CorpusTier.excluded,
    notes: 'Pipe-delimited sura|ayah|text format with # comment header preserved.',
  ),
  QuranLocalPreset(
    id: 'qul-wbw',
    title: 'QUL Word-by-Word & Mushaf Layout (JSON)',
    format: 'qul-json',
    sourceUrl: 'https://qul.tarteel.ai/resources',
    licenceId: 'LicenseRef-Unknown',
    attribution: 'Quranic Universal Library (Tarteel AI) — check per-resource licence on download',
    tier: CorpusTier.excluded,
    notes:
        'Supports verse-keyed (1:1) and word-by-word (1:1:1) JSON with glosses, roots, lemmas, and mushaf page/line.',
  ),
  QuranLocalPreset(
    id: 'qac-morphology',
    title: 'Quranic Arabic Corpus (Morphology 0.4 & Treebank)',
    format: 'qac',
    sourceUrl: 'https://corpus.quran.com/download/',
    licenceId: 'GPL-3.0-or-later',
    attribution: 'Quranic Arabic Corpus © 2011 Kais Dukes (GNU GPL), https://corpus.quran.com',
    tier: CorpusTier.b,
    notes:
        'Imports standalone or as a Tier B stand-off .folio-layer overlay over any aligned Quran edition.',
  ),
  QuranLocalPreset(
    id: 'alquran-cloud',
    title: 'AlQuran Cloud Edition Export (JSON)',
    format: 'alquran-cloud',
    sourceUrl: 'https://alquran.cloud/api',
    licenceId: 'LicenseRef-Unknown',
    attribution: 'AlQuran Cloud — check underlying translator/edition licence before sharing',
    tier: CorpusTier.excluded,
    notes:
        'Preserves surah/ayah text plus juz, manzil, page, ruku, hizbQuarter, and sajdah metadata.',
  ),
  QuranLocalPreset(
    id: 'malekverse-csv',
    title: 'Community Quran Dataset (malekverse / quRan / gaitco CSV)',
    format: 'quran-csv',
    sourceUrl: 'https://github.com/malekverse/quran-dataset',
    licenceId: 'LicenseRef-Public-Domain',
    attribution:
        'Verify underlying Arabic/translation provenance independently of wrapper MIT licence',
    tier: CorpusTier.a,
    notes:
        'Imports CSV/TSV with sura, ayah, text/translation, and optional juz, ruku, sajdah, page columns.',
  ),
  QuranLocalPreset(
    id: 'eqtb-conllx',
    title: 'Enhanced Quranic Treebank (EQTB CoNLL-X · Iʿrāb + Taqdīr)',
    format: 'eqtb',
    sourceUrl: 'https://data.mendeley.com/',
    licenceId: 'CC-BY-4.0',
    attribution: 'Enhanced Quranic Treebank (EQTB) — check dataset DOI licence on download',
    tier: CorpusTier.a,
    notes:
        'Imports 140-label traditional Arabic iʿrāb treebank with explicit ellipsis (taqdīr) and parallel Uthmani/Imlāʾī.',
  ),
  QuranLocalPreset(
    id: 'shamela-json',
    title: 'Shamela Classical Library Export (shamela.ws / Al-Miftah JSON)',
    format: 'shamela',
    sourceUrl: 'https://shamela.ws/',
    licenceId: 'LicenseRef-Unknown',
    attribution: 'Private local import from user Shamela / ragaeeb/shamela / Al-Miftah export',
    tier: CorpusTier.excluded,
    notes: 'Preserves volume (part), page numbers, headings, and footnotes locally on-device.',
  ),
  QuranLocalPreset(
    id: 'corpus-coranicum-tuk',
    title: 'Corpus Coranicum — Texte aus der Umwelt des Korans (TUK TEI-XML)',
    format: 'tuk-tei',
    sourceUrl: 'https://github.com/telota/corpus-coranicum-tei',
    licenceId: 'LicenseRef-Unknown',
    attribution:
        'Corpus Coranicum (BBAW) — private local import of data/quran_intertexts/intertext-*.xml',
    tier: CorpusTier.excluded,
    notes:
        'Imports TUK intertext transcriptions, German/English translations, Quran links, and dating bounds.',
  ),
  QuranLocalPreset(
    id: 'syriaca-digital-corpus',
    title: 'Oxford–BYU Digital Syriac Corpus (Syriaca.org TEI-XML)',
    format: 'syriaca-tei',
    sourceUrl: 'https://github.com/srophe/syriac-corpus',
    licenceId: 'CC-BY-4.0',
    attribution: 'Oxford–BYU Digital Syriac Corpus (CC BY 4.0)',
    tier: CorpusTier.a,
    notes:
        'Imports Syriac patristic homilies and texts with Syriaca linked-data URIs (Tier A CC BY 4.0).',
  ),
];

/// Metadata record for a Quran edition or historical translation, tracking its
/// verse-numbering system (e.g. Kufan vs. Flügel 1834) and licence tier.
class QuranEditionDescriptor {
  const QuranEditionDescriptor({
    required this.id,
    required this.title,
    required this.author,
    required this.language,
    required this.year,
    required this.licenceId,
    required this.numberingSystem,
    this.script = 'translation',
    this.crosswalkRequired = false,
    this.readerId,
  });

  final String id;
  final String title;
  final String author;
  final String language;
  final int year;
  final String licenceId;
  final VerseNumberingSystem numberingSystem;
  final String script;
  final bool crosswalkRequired;

  /// Catalogue route for the digital text. Historical editions without a
  /// reviewed reader counterpart remain bibliographic entries only.
  final String? readerId;

  Licence get licence => Licence.parse(licenceId);
  CorpusTier get tier => licence.corpusTier;
}

/// Reviewed historical & reference Quran translations with explicit numbering
/// system disclosure (Flügel-numbered translations flag [crosswalkRequired]).
const List<QuranEditionDescriptor> quranEditionRegistry = [
  QuranEditionDescriptor(
    id: 'pickthall',
    readerId: 'pickthall',
    title: 'The Meaning of the Glorious Koran',
    author: 'Marmaduke Pickthall',
    language: 'en',
    year: 1930,
    licenceId: 'LicenseRef-Public-Domain',
    numberingSystem: VerseNumberingSystem.kufan,
  ),
  QuranEditionDescriptor(
    id: 'rodwell',
    readerId: 'rodwell',
    title: 'The Koran',
    author: 'J. M. Rodwell',
    language: 'en',
    year: 1861,
    licenceId: 'LicenseRef-Public-Domain',
    numberingSystem: VerseNumberingSystem.fluegel,
    crosswalkRequired: true,
  ),
  QuranEditionDescriptor(
    id: 'yusuf-ali-1934',
    readerId: 'quran-en-yusuf-ali',
    title: "The Holy Qur'an (1934 original)",
    author: 'Abdullah Yusuf Ali',
    language: 'en',
    year: 1934,
    licenceId: 'LicenseRef-Public-Domain',
    numberingSystem: VerseNumberingSystem.kufan,
  ),
  QuranEditionDescriptor(
    id: 'sale-1734',
    readerId: 'quran-en-sale',
    title: 'The Koran',
    author: 'George Sale',
    language: 'en',
    year: 1734,
    licenceId: 'LicenseRef-Public-Domain',
    numberingSystem: VerseNumberingSystem.kufan,
  ),
  QuranEditionDescriptor(
    id: 'palmer-1880',
    readerId: 'quran-en-palmer',
    title: "The Qur'ân",
    author: 'E. H. Palmer',
    language: 'en',
    year: 1880,
    licenceId: 'LicenseRef-Public-Domain',
    numberingSystem: VerseNumberingSystem.fluegel,
    crosswalkRequired: true,
  ),
  QuranEditionDescriptor(
    id: 'rueckert-1888',
    title: 'Der Koran',
    author: 'Friedrich Rückert',
    language: 'de',
    year: 1888,
    licenceId: 'LicenseRef-Public-Domain',
    numberingSystem: VerseNumberingSystem.fluegel,
    crosswalkRequired: true,
  ),
  QuranEditionDescriptor(
    id: 'henning-1901',
    title: 'Der Koran',
    author: 'Max Henning',
    language: 'de',
    year: 1901,
    licenceId: 'LicenseRef-Public-Domain',
    numberingSystem: VerseNumberingSystem.kufan,
  ),
  QuranEditionDescriptor(
    id: 'kazimirski-1840',
    title: 'Le Coran',
    author: 'Albert de Biberstein-Kazimirski',
    language: 'fr',
    year: 1840,
    licenceId: 'LicenseRef-Public-Domain',
    numberingSystem: VerseNumberingSystem.fluegel,
    crosswalkRequired: true,
  ),
  QuranEditionDescriptor(
    id: 'marracci-1698',
    title: 'Alcorani textus universus',
    author: 'Ludovico Marracci',
    language: 'la',
    year: 1698,
    licenceId: 'LicenseRef-Public-Domain',
    numberingSystem: VerseNumberingSystem.fluegel,
    crosswalkRequired: true,
  ),
];
