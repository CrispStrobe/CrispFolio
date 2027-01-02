part of '../catalogue.dart';

/// Dictionary source bytes mirrored in cstr/crispfolio-sources at this commit.
/// See tool/mirror_lexicon_sources.py and tool/lexicon_sources_published.json.
const _lexiconSourcesRevision = 'be07fef1976cf25d31b996ddce7e3a37e78b8322';
const _seferHeArukhPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/4fab5a68a1ada387794a37a61e67c5feea038964/packs';
const _radakShorashimPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/76749cc435842d893d83d14b4cda7de3dc0aac5f/packs';
const _jastrowPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/65069618f934382520f2a0264c48c0e596c78f56/packs';
const _qamusPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/65069618f934382520f2a0264c48c0e596c78f56/packs';
const _geseniusBuhlPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/ca5e19cac20ccf3528ccda34fa47c89a042d78a1/packs';
const _freeDictPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/c51ade6f9c661167f0f2b4def5e4c0e071cacdda/packs';
const _dehkhodaPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/ca5e19cac20ccf3528ccda34fa47c89a042d78a1/packs';
const _senPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/4a7585ad42452204f2f6668f675c083b25b489ab/packs';
const _ingerslevPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/ca5e19cac20ccf3528ccda34fa47c89a042d78a1/packs';
const _georges1843Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/1f93780a1c750172e2330b210f12f804bac3f249/packs';
const _redhousePacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/4a7585ad42452204f2f6668f675c083b25b489ab/packs';
const _wahrmundPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/4a7585ad42452204f2f6668f675c083b25b489ab/packs';
const _doederleinPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/ca5e19cac20ccf3528ccda34fa47c89a042d78a1/packs';
const _rbtHebrewPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/ca5e19cac20ccf3528ccda34fa47c89a042d78a1/packs';
const _geseniusFullPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/ca5e19cac20ccf3528ccda34fa47c89a042d78a1/packs';
const _bdbUnabridgedPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/ca5e19cac20ccf3528ccda34fa47c89a042d78a1/packs';
const _horaePacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/ca5e19cac20ccf3528ccda34fa47c89a042d78a1/packs';
const _smithHallPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/4a7585ad42452204f2f6668f675c083b25b489ab/packs';
const _forcellini1828Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/4a7585ad42452204f2f6668f675c083b25b489ab/packs';
const _geseniusIndexPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/ca5e19cac20ccf3528ccda34fa47c89a042d78a1/packs';
const _doederleinFrPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/ca5e19cac20ccf3528ccda34fa47c89a042d78a1/packs';
const _latinWordnetPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/65069618f934382520f2a0264c48c0e596c78f56/packs';
const _strongsGreekPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/ca5e19cac20ccf3528ccda34fa47c89a042d78a1/packs';
const _camenaDuCangePacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/8f67eaa0dceadf180fb13db508a2466a7b077222/packs';
const _duCange1736Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/a365296286db9e4d5a89b2ec08f410afde0cfaa0/packs';
const _classicalLexicaPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/8c1a55b203db664e3f7bb044af966771b8e2abfe/packs';
const _camenaWave2Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/8f67eaa0dceadf180fb13db508a2466a7b077222/packs';
const _classicalLexicaWave2Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/8c1a55b203db664e3f7bb044af966771b8e2abfe/packs';
const _camenaWave3Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/8f67eaa0dceadf180fb13db508a2466a7b077222/packs';
const _camenaWave4Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/8f67eaa0dceadf180fb13db508a2466a7b077222/packs';
const _camenaWave5Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/8f67eaa0dceadf180fb13db508a2466a7b077222/packs';
const _camenaWave6Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/8f67eaa0dceadf180fb13db508a2466a7b077222/packs';
const _multiscriptOcrPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/8c1a55b203db664e3f7bb044af966771b8e2abfe/packs';
const _multiscriptOcrBatch2Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/8c1a55b203db664e3f7bb044af966771b8e2abfe/packs';
const _multiscriptOcrBatch3Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/8c1a55b203db664e3f7bb044af966771b8e2abfe/packs';
const _multiscriptOcrBatch4Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/8c1a55b203db664e3f7bb044af966771b8e2abfe/packs';
const _multiscriptOcrBatch5Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/8b00f860195c0fd86e7e7fcd7e0ee4904da53cfa/packs';
const _multiscriptOcrBatch6Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/50ff616b0c91e101363d9662202386a406247ed6/packs';
const _multiscriptOcrBatch7Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/296aef0dde2e4bafd563ae276ed99440327b605d/packs';
const _multiscriptOcrBatch8Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/52fb50be52ff218838f5a8920ae387a0c79dcdf1/packs';

CatalogueEntry _scriptureDictionary({
  required String path,
  String? sourceRevision,
  required String id,
  required String title,
  required String author,
  required String edition,
  required String language,
  required String licence,
  required String attribution,
  required String repository,
  required String revision,
  required String readme,
  required int length,
  required String digest,
  required int articles,
  required ImportResult Function(String, PackInfo) parse,
  List<String> notes = const [],
}) {
  final sourcePin = sourceRevision ?? _lexiconSourcesRevision;
  final uri = Uri.parse(
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$sourcePin/lexicons/$path',
  );
  return CatalogueEntry(
    length / 1000000,
    () => PackInfo(
      id: id,
      title: title,
      author: author,
      edition: edition,
      language: language,
      references: 'lexicon',
      licence: Licence.parse(licence),
      attribution: attribution,
      source: uri.toString(),
      revision: sourcePin,
      notes: ['https://github.com/$repository/blob/$revision/$readme', ...notes],
    ),
    (info, fetch) async {
      final bytes = await fetch.bytes(uri);
      if (bytes.length != length || sha256.convert(bytes).toString() != digest) {
        throw FormatException('Dictionary verification failed: $id');
      }
      final result = parse(utf8.decode(bytes), info);
      if (result.pack.passageCount != articles) {
        throw FormatException('Incomplete dictionary: $id');
      }
      return result;
    },
  );
}

final _hebrewStrong = _scriptureDictionary(
  path: 'a/hebrew-strong/HebrewStrong.xml',
  id: 'hebrew-strong',
  title: 'Strong’s Hebrew and Aramaic Dictionary',
  author: 'James Strong',
  edition: 'Open Scriptures HebrewStrong XML',
  language: 'hbo',
  licence: 'CC-BY-4.0',
  attribution:
      'Open Scriptures Hebrew Bible Project · CC BY 4.0 · https://creativecommons.org/licenses/by/4.0/ · XML converted to CrispFolio entries with normalized Strong numbers.',
  repository: 'openscriptures/HebrewLexicon',
  revision: '21c9add13bc727d3a951361778e97e3ff7afd1ce',
  readme: 'readme.md',
  length: 2749042,
  digest: 'a628f4f89f8bdaf2483fd3faf1abc8653cc6717758dfc9f24beb7571d9bdd0c4',
  articles: 8674,
  parse: importHebrewStrong,
);

final _jastrow = CatalogueEntry.made(
  27.1,
  () => PackInfo(
    id: 'jastrow',
    title:
        'A Dictionary of the Targumim, the Talmud Babli and Yerushalmi, and the Midrashic Literature',
    author: 'Marcus Jastrow',
    edition: 'London: Luzac, 1903 · Sefaria TEI, print-collated',
    language: 'he',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Marcus Jastrow, A Dictionary of the Targumim, the Talmud Babli and Yerushalmi, and the Midrashic Literature (London: Luzac, 1903). Public domain; digitized by Sefaria (Public Domain); print-collated 2026-12-31 against the London 1903 scans.',
    source: 'https://www.sefaria.org/Jastrow',
    revision: '055800054db19571724b0ab17f2069bb1be919237374f95ddf82d1b5fb98bf2b',
    references: 'lexicon',
    notes: const [
      'Raw Sefaria TEI is mirrored at lexicons/a/jastrow/Jastrow-1903.xml; the print-collated TEI is Jastrow-1903-collated.xml with six entries checked against the London 1903 scans.',
      'Homograph labels stay in the printed headword; variants, plurals and citations are kept in the article text.',
    ],
  ),
  madeAt: _jastrowPacks,
  madeSha256: 'fdd494f4fc87235aba712a3b8ca8c0cfceb804c226e7e9ede80282315d594b24',
);
final _radakShorashim = CatalogueEntry.made(
  3.1,
  () => PackInfo(
    id: 'radak-shorashim',
    title: 'Radak · Sefer HaShorashim (ספר השרשים)',
    author: 'Rabbi David Kimchi (Radak)',
    edition: 'Berlin 1847 · Sefaria Public Domain digitization · 2,101 entries',
    language: 'he',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Rabbi David Kimchi (Radak), Sefer HaShorashim (The Book of Roots), Berlin 1847 edition. '
        'Digital text from Sefaria (https://www.sefaria.org/Sefer_HaShorashim), version '
        '"Sefer HaShorashim, Berlin 1847", source https://www.nli.org.il/he/books/NNL_ALEPH001750891/NLI, '
        'marked Public Domain by Sefaria. Converted to plain text and packed by CrispFolio.',
    source: 'https://www.sefaria.org/Sefer_HaShorashim',
    revision: 'Berlin 1847 · Sefaria Public Domain',
    references: 'lexicon',
    notes: const [
      'Medieval Hebrew root dictionary by Radak (13th c.), covering Biblical and Rabbinic Hebrew and Biblical Aramaic roots.',
      'Plain-text conversion of the Sefaria Berlin 1847 digitization; HTML markup and links removed, line breaks normalized. Entries are roots/headwords with commentary; check the printed edition before quoting.',
      'Raw JSONL with original HTML and metadata are mirrored under lexicons/a/radak-shorashim/.',
    ],
  ),
  madeAt: _radakShorashimPacks,
  madeSha256: '296ff2eef1ebcc8897481432d9dafddb8ec6b967ae070345b71b117fd9421b86',
);
final _seferHeArukh = CatalogueEntry.made(
  4.5,
  () => PackInfo(
    id: 'sefer-hearukh',
    title: 'Sefer HeArukh · הערוך (Rabbinic dictionary)',
    author: 'Rabbi Natan ben Yehiel',
    edition: 'Lublin 1883 · Sefaria Public Domain digitization · 8,329 entries',
    language: 'he',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Rabbi Natan ben Yehiel, Sefer HeArukh (the Arukh), Lublin 1883 edition. Digital text '
        'from Sefaria (https://www.sefaria.org/Sefer_HeArukh), version "Sefer HeArukh, Lublin 1883", '
        'marked Public Domain by Sefaria. Converted to plain text and packed by CrispFolio.',
    source: 'https://www.sefaria.org/Sefer_HeArukh',
    revision: 'Lublin 1883 · Sefaria Public Domain',
    references: 'lexicon',
    notes: const [
      'Earliest comprehensive dictionary of rabbinic literature (compiled c. 1100), covering Talmudic Hebrew, Aramaic and loanwords with German/Yiddish glosses in the Lublin 1883 edition.',
      'Plain-text conversion of the Sefaria Public Domain digitization; HTML markup/links removed, line breaks normalized. Check the printed edition before quoting.',
      'Raw JSONL with original HTML and metadata are mirrored under lexicons/a/sefer-hearukh/.',
    ],
  ),
  madeAt: _seferHeArukhPacks,
  madeSha256: '989c80945d436172600b50c15f344ca7e33e17b0f1d87a2d3a1c7d96f35f9f5a',
);

final _abbottSmith = _scriptureDictionary(
  path: 'a/abbott-smith/abbott-smith.tei.xml',
  id: 'abbott-smith',
  title: 'A Manual Greek Lexicon of the New Testament',
  author: 'George Abbott-Smith',
  edition: 'Abbott-Smith 1922 · TEI',
  language: 'grc',
  licence: 'LicenseRef-Public-Domain',
  attribution:
      'G. Abbott-Smith, Edinburgh 1922 · TEI by the Translatable Exegetical Tools contributors · Public domain',
  repository: 'translatable-exegetical-tools/Abbott-Smith',
  revision: '8c00cb244761aa23659421a8cbbbf7a3b27b7d59',
  readme: 'README.md',
  length: 5698817,
  digest: '99821bee411626b4aa3e674040297b54b267eff86cb4f9b7ef69a8bdb18b6f90',
  articles: 5896,
  parse: importAbbottSmith,
);

final _thayerGrc = _scriptureDictionary(
  path: 'a/thayer-grc/thayer_lexicon.jsonl',
  id: 'thayer-grc',
  title: 'Thayer’s Greek-English Lexicon of the New Testament',
  author: 'Joseph Henry Thayer',
  edition: '1889 · digitized CC0 text',
  language: 'grc',
  licence: 'CC0-1.0',
  attribution:
      'Joseph Henry Thayer, A Greek-English Lexicon of the New Testament (1889), public domain · digitization by Nigel M. Sipa and contributors, CC0 1.0',
  repository: 'nigelmsipa/thayers-greek-lexicon-dataset',
  revision: 'e4a42b1cea86c3cb592b3e87c350fac6e9c46b13',
  readme: 'README.md',
  length: 15789792,
  digest: '837eceefc48f1a05b0f6aa031214c4c675536f3e4bfa0ea2b00dae1c22675526',
  articles: 5927,
  parse: importThayerJsonl,
  notes: const [
    'Machine-assisted OCR extraction marked needs_review; entries are unproofread and provisional T ids lack Strong mappings.',
    'The 6,134 source rows contain 191 ids split over pages or duplicated by overlapping page extraction; the importer merges matching rows into 5,927 articles while retaining every source page and keeping differing lemma readings separate.',
  ],
);

final _elyot = _scriptureDictionary(
  path: 'a/elyot-1538/A21313.xml',
  id: 'elyot-1538',
  title: 'The Dictionary of Sir Thomas Elyot',
  author: 'Thomas Elyot',
  edition: '1538 · EEBO-TCP A21313',
  language: 'la',
  licence: 'CC0-1.0',
  attribution:
      'Sir Thomas Elyot, The Dictionary of syr Thomas Eliot knyght (1538) · Text Creation Partnership EEBO-TCP A21313 · CC0 1.0',
  repository: 'textcreationpartnership/A21313',
  revision: '689a801203c938ac3384beca6c745b5fbbdf1fe5',
  readme: 'A21313.xml',
  length: 4289921,
  digest: 'b2b6b3eecc22041770e30b8156306e84b1ea9f74ed22364468385815ee4919dc',
  articles: 26338,
  parse: importElyot,
  notes: const [
    'Historical spelling and long s are preserved from the EEBO-TCP transcription; main dictionary and addition divisions remain distinct.',
  ],
);

final _autenrieth = _scriptureDictionary(
  path: 'b/autenrieth/uautenrieth.xml',
  id: 'autenrieth',
  title: 'A Homeric Dictionary',
  author: 'Georg Autenrieth',
  edition: '1891 · Perseus/Alpheios TEI',
  language: 'grc',
  licence: 'CC-BY-SA-4.0',
  attribution:
      'Georg Autenrieth, A Homeric Dictionary for Schools and Colleges (New York: Harper and Brothers, 1891); TEI from the Perseus Digital Library, converted by the Alpheios Project, CC BY-SA 4.0',
  repository: 'alpheios-project/aut',
  revision: '7c6322e1f7a9cca9c40f9ac9c12c844893744d79',
  readme: 'db/lexica/grc/aut/uautenrieth.xml',
  length: 4286227,
  digest: 'c08cd0fc2880328ae82bf04c9f62d7bec4cc39b63f7c2ec26a4bb0ef3c27e960',
  articles: 9824,
  parse: importAutenrieth,
  notes: const [
    'Tier B, download-only, omitted from store builds. Print edition (1891) is public domain; the Perseus/Alpheios TEI carries Perseus CC BY-SA 4.0 attribution. No standalone LICENSE file exists in the alpheios-project/aut repository.',
  ],
);

final _sophocles = _scriptureDictionary(
  path: 'a/sophocles/Sophocles.json',
  id: 'sophocles',
  title: 'Greek Lexicon of the Roman and Byzantine Periods',
  author: 'Evangelinos Apostolides Sophocles',
  edition: '1887 · Ionian University OCR/TEI, PTA',
  language: 'grc',
  licence: 'LicenseRef-Public-Domain',
  attribution:
      'E. A. Sophocles, A Greek Lexicon of the Roman and Byzantine Periods (from B.C. 146 to A.D. 1100) (New York: Charles Scribner’s Sons, 1887; memorial edition 1914), public domain · OCR/TEI by the Ionian University Sophocles Lexicon project, via open-greek/dilemma@6e56044 · compiled by PatristicTextArchive/pta_lexika@7697f2df',
  repository: 'PatristicTextArchive/pta_lexika',
  revision: '7697f2df412ddd5386fc4902b13f50e702b34cba',
  sourceRevision: 'f9a556d7cf5f14362ed8abddcf1bb18b718fc3ef',
  readme: 'README.md',
  length: 9631282,
  digest: 'b920350c59ed427e393c8bd40b5902e95e6f3fe72c52e5bc417bc4071363a9f8',
  articles: 46916,
  parse: importSophoclesJson,
  notes: const [
    'Underlying 1887 print and faithful OCR/TEI are public domain; the PTA repository has no standalone LICENSE file. Machine OCR is unproofread and retains errors (e.g. ΤΙ for II in references); entries are marked needs_review.',
  ],
);

final _smithHallEnLa = CatalogueEntry.made(
  7.7,
  () => PackInfo(
    id: 'smith-hall-en-la',
    title: 'Smith & Hall Copious and Critical English–Latin Dictionary (OCR, needs review)',
    author: 'William Smith and Theophilus D. Hall',
    edition: 'New York 1871 · Internet Archive OCR, 11,298 candidate entries',
    language: 'en',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'William Smith and Theophilus D. Hall, A Copious and Critical English-Latin '
        'Dictionary (New York, Cincinnati, Chicago: American Book Company, 1871). '
        'Public domain. OCR from Internet Archive item eng-lat-smith-hall; heuristic '
        'candidate extraction by CrispFolio, needs_review; not independently collated.',
    source: 'https://archive.org/details/eng-lat-smith-hall',
    revision: 'OCR SHA-256 fa734c32f65b8195b5c1b7edc71c697f87277a4a126f15057f082fb41a0c7e94',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain 1871 print; OCR is preserved and heuristic segmentation is marked needs_review, not gold.',
      'English headwords with Latin equivalents and citations; OCR column interleaving, continuation fragments and OCR substitutions remain. This is an English→Latin reference, not a Latin→English dictionary.',
      'Raw OCR, candidate JSONL and generated TEI are mirrored under lexicons/a/smith-hall-en-la/.',
    ],
  ),
  madeAt: _smithHallPacks,
  madeSha256: '76503e0d52c4d71966cd981ad65bc9fe5f24758804858c71c2e251c0129842e3',
);

final _forcellini1828 = CatalogueEntry.made(
  44.6,
  () => PackInfo(
    id: 'forcellini-1828',
    title: 'Forcellini Totius Latinitatis Lexicon (OCR, needs review)',
    author: 'Aegidius Forcellini and Jacobus Facciolati; James Bailey edition',
    edition: 'London 1828 · Internet Archive OCR, 35,832 candidate entries',
    language: 'la',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Aegidius Forcellini and Jacobus Facciolati, Totius Latinitatis Lexicon: '
        'The Universal Latin Lexicon of Facciolatus and Forcellinus, new edition '
        'by James Bailey (London, 1828), 2 vols. Public domain. OCR from Internet '
        'Archive items totiuslatinitati01forc and totiuslatinitati02forc; heuristic '
        'candidate extraction by CrispFolio, needs_review; not independently collated.',
    source: 'https://archive.org/details/totiuslatinitati01forc',
    revision:
        'OCR vols SHA-256 864e189ff0557826c17a1d38a9b2ff036700476e9ca70d0ab5d977e368fa88c0 and '
        '66fb6a78d7a2d21ef2f33409d9121d28d6584200c5862f7fee8e9e958aff1491',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain 1828 edition; OCR is preserved and heuristic segmentation is marked needs_review, not gold.',
      'Latin–Latin dictionary with Latin definitions, citations and Greek cognates; OCR substitutions, running heads, column scraps and continuation fragments remain. Use for candidate lookups and check the print scans before quoting.',
      'Raw OCR volumes 1 and 2, gzip candidate JSONL and generated TEI are mirrored under lexicons/a/forcellini-1828/.',
    ],
  ),
  madeAt: _forcellini1828Packs,
  madeSha256: '2537681f7a153574892f966c5016444fc4f3387d3daa1bd897ca2428aa9bea0f',
);

final _horaeLatinae = CatalogueEntry.made(
  1.3,
  () => PackInfo(
    id: 'horae-latinae',
    title: 'Horae Latinae: Studies in Synonyms and Syntax (OCR, needs review)',
    author: 'Robert Ogilvie; edited by Alexander Souter',
    edition: 'London/New York 1901 · OCR, 462 English-headword articles',
    language: 'en',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Robert Ogilvie, Horae Latinae: Studies in Synonyms and Syntax, edited by '
        'Alexander Souter (London/New York: Longmans, Green, 1901), public domain. '
        'OCR from Internet Archive item horaelatinaestud00ogilrich; heuristic article '
        'segmentation by CrispFolio, needs_review.',
    source: 'https://archive.org/details/horaelatinaestud00ogilrich',
    revision: 'OCR SHA-256 771e5575f0902d1a9634ed4a79daa44c952ad5a0ddb51e081424e0569d82e51a',
    references: 'lexicon',
    notes: const [
      'English headword phrases with Latin synonym/syntax explanations and citations; '
          'a Latin usage reference, not a Latin-to-English dictionary.',
      'Tier A public-domain 1901 print; OCR text preserved and candidate segmentation '
          'marked needs_review. Each article keeps its OCR line number; page headers '
          'and OCR errors may remain. Raw OCR and generated TEI are mirrored under '
          'lexicons/a/horae-latinae/.',
    ],
  ),
  madeAt: _horaePacks,
  madeSha256: '2f59f4f214218d9c7cd703918210d3e119552ffed53788263ba4295e223d561a',
);

final _latinWordNet = CatalogueEntry.made(
  72.5,
  () => PackInfo(
    id: 'latin-wordnet',
    title: 'Latin WordNet 2.0 (Latin–English glosses)',
    author: 'Latin WordNet project (Minozzi; Exeter)',
    edition: 'Latin WordNet 2.0 CSV export · 36,294 lemmas',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Latin WordNet 2.0, ThomasK81/latinwordnet2 (commit '
        'a5620e46e81821d010ea88e1c778a0717f1a8c4f), CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. Latin lemmas with English '
        'WordNet-style glosses; CSV converted to CrispFolio entries.',
    source: 'https://github.com/ThomasK81/latinwordnet2',
    revision: 'a5620e46e81821d010ea88e1c778a0717f1a8c4f',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'A semantic lexicon/synset resource, not a historical dictionary edition; '
          'glosses are English WordNet-style definitions and should be checked '
          'against a classical lexicon. Raw CSV archive and TEI mirrored.',
    ],
  ),
  madeAt: _latinWordnetPacks,
  madeSha256: 'bc5aad64950c564a45e466b4a20301fade25d25d656ffd5eb6d7dd51d3eece1a',
);

final _doederleinSynonymesFr = CatalogueEntry.made(
  1.3,
  () => PackInfo(
    id: 'doederlein-synonymes-fr',
    title: 'Döderlein, Manuel de synonymie latine (1865)',
    author: 'Louis Döderlein; French edition by Th. Leclaire',
    edition: 'Paris 1865 · Project Gutenberg #73700 · 3,311 entries',
    language: 'la',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Louis Döderlein, Manuel de synonymie latine, édition française publiée par '
        'Th. Leclaire (Paris, 1865). Project Gutenberg eBook #73700; public domain in '
        'the USA. CrispFolio extracted synonym-headed entries and stripped asterisk '
        'emphasis; French text retains transcription forms.',
    source: 'https://www.gutenberg.org/ebooks/73700',
    revision:
        'Project Gutenberg #73700; text SHA-256 '
        '480b3fbd9e571877803318594afc024b0f7175b305a5e1ae708fec126c671247',
    references: 'lexicon',
    notes: const [
      'Latin synonym distinctions in French; a usage and synonymy handbook, not a '
          'translation dictionary for every Latin word. French target.',
      'Raw PG text and generated TEI are mirrored at lexicons/a/doederlein-synonymes-fr/.',
    ],
  ),
  madeAt: _doederleinFrPacks,
  madeSha256: 'c50c5c8dbe898f8eab01c0a51f29aeb1764de7959446c734f540c657362b2879',
);

final _doederleinSynonymes = CatalogueEntry.made(
  1.3,
  () => PackInfo(
    id: 'doederlein-synonymes',
    title: 'Döderlein’s Hand-book of Latin Synonymes',
    author: 'Ludwig von Doederlein; translated by H. H. Arnold',
    edition: 'Andover 1875 · Project Gutenberg #33197',
    language: 'la',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Ludwig von Doederlein, Döderlein’s Hand-book of Latin Synonymes, '
        'translated by Henry Hamilton Arnold, with an introduction by Samuel H. '
        'Taylor (Andover: Warren F. Draper, 1875). Project Gutenberg eBook #33197; '
        'public domain in the USA. Converted by CrispFolio; each synonym headword '
        'points to its article.',
    source: 'https://www.gutenberg.org/ebooks/33197',
    revision:
        'Project Gutenberg #33197; text SHA-256 '
        '213e18ea524e5f79eedb39da338c4d2bcef43d9de57b566786709bb18f9b0054',
    references: 'lexicon',
    notes: const [
      'Latin synonym distinctions in English; a usage and synonymy handbook, '
          'not a translation dictionary for every Latin word.',
      'Entries preserve the full article and include redirects; emphasis markup '
          'and Greek remain plain Unicode text. Raw Project Gutenberg text is mirrored.',
    ],
  ),
  madeAt: _doederleinPacks,
  madeSha256: 'ccc7b0576f4cc3c4e91bab8b5278927a5f5ac208c385518caae1c4b19082b49e',
);

final _geseniusBuhlIndexDe = CatalogueEntry.made(
  2.1,
  () => PackInfo(
    id: 'gesenius-buhl-index-de',
    title: 'Gesenius–Buhl 1915 German–Hebrew and Aramaic Index',
    author: 'Friedrich Oswald Kramer; reviewed by A. Walther',
    edition: 'Gesenius–Buhl 17th ed. 1915 · RBT reverse index, 7,071 entries',
    language: 'de',
    licence: Licence.parse('CC-BY-4.0'),
    attribution:
        'Gesenius–Buhl, Hebräisches und aramäisches Handwörterbuch über das Alte Testament '
        '(17th ed., Leipzig 1915); German–Hebrew/Aramaic index by Friedrich Oswald Kramer, '
        'reviewed by A. Walther. Digitized by the Real Bible Translation Project, '
        'https://www.realbible.tech, CC BY 4.0 '
        'https://creativecommons.org/licenses/by/4.0/. CrispFolio derived this reverse index.',
    source: 'https://github.com/matt1260/rbt-hebrew-lexicons',
    revision: 'v2.0.0 · index rows from gesenius_buhl.jsonl.gz',
    references: 'lexicon',
    notes: const [
      'Reverse index of German headwords to Hebrew/Aramaic forms in Gesenius–Buhl '
          '1915; not a German-to-Hebrew translation dictionary. Citation content is '
          'abbreviated as printed in the index.',
      'Derived from the mirrored RBT gesenius_buhl.jsonl.gz; page/scan references '
          'retained. Check the printed page scans before quoting. Raw parent table '
          'and this TEI are mirrored under lexicons/a/gesenius-buhl-index-de/ and '
          'lexicons/a/gesenius-buhl/.',
    ],
  ),
  madeAt: _geseniusIndexPacks,
  madeSha256: '9a3335b90e889946434cd63fa7484a675a1230da3e8e685dc30b05f539121deb',
);

final _bdbUnabridged = CatalogueEntry.made(
  12.5,
  () => PackInfo(
    id: 'bdb-unabridged',
    title: 'Brown-Driver-Briggs Hebrew and English Lexicon (unabridged)',
    author: 'Francis Brown; S. R. Driver; Charles A. Briggs',
    edition: 'Oxford 1906 · unabridged transcription, 10,022 entries',
    language: 'hbo',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Francis Brown, S. R. Driver and Charles A. Briggs, A Hebrew and English '
        'Lexicon of the Old Testament (Oxford: Clarendon Press, 1906), public domain. '
        'Unabridged transcription provided by Tim Morton (Bible Analyzer), revised and '
        'formatted by Eliran Wong (eliranwong/unabridged-BDB-Hebrew-lexicon), '
        'public-domain document. CrispFolio stripped HTML to plain Unicode text; not '
        'independently collated against print.',
    source: 'https://github.com/eliranwong/unabridged-BDB-Hebrew-lexicon',
    revision: '6e8326c6884f8ef1399c7a365d660da9bb9e2d01',
    references: 'lexicon',
    notes: const [
      'Unabridged BDB, separate from and fuller than the existing OpenScriptures '
          '`bdb` catalogue entry; 10,022 entries with Strong numbers where supplied. '
          'No modern editorial changes to the BDB text beyond formatting/refs in the source.',
      'HTML markup and navigation boxes stripped; scripture references remain text '
          'and unresolved placeholders may remain. Raw CSV zip, README and TEI are '
          'mirrored at lexicons/a/bdb-unabridged/.',
    ],
  ),
  madeAt: _bdbUnabridgedPacks,
  madeSha256: 'd89a639fd94b35cfa208c0d3edc6b4be94b8766a5d088e63dd207559ad3c3c2d',
);

final _geseniusHebrewEn = CatalogueEntry.made(
  8.0,
  () => PackInfo(
    id: 'gesenius-hebrew-en',
    title: 'Gesenius–Tregelles Hebrew and Chaldee Lexicon (1857, full)',
    author: 'Wilhelm Gesenius; translated by S. P. Tregelles',
    edition: '1857 · yesudas/bible-dictionary-app transcription, 8,641 entries',
    language: 'hbo',
    licence: Licence.parse('MIT'),
    attribution:
        'Wilhelm Gesenius, A Hebrew and Chaldee Lexicon to the Old Testament '
        'Scriptures, translated by Samuel Prideaux Tregelles (1857), public domain. '
        'Transcription distributed in yesudas/bible-dictionary-app '
        '(https://github.com/yesudas/bible-dictionary-app at '
        'da1cd42f36dc75affa0dae8ff8b43972b1c08c7e), MIT License; source '
        'wordofgod.in. CrispFolio converted HTML paragraphs to plain Unicode text.',
    source: 'https://github.com/yesudas/bible-dictionary-app',
    revision: 'da1cd42f36dc75affa0dae8ff8b43972b1c08c7e',
    references: 'lexicon',
    notes: const [
      'Full article transcription, not independently collated against printed '
          'Gesenius 1857; check printed page scans before quoting. One source row '
          'for letter פ is empty in the dataset and omitted (8,642 source words -> '
          '8,641 entries).',
      'Raw repository subset archive and generated TEI are mirrored at '
          'lexicons/a/gesenius-hebrew-en/. The separate RBT `gesenius-tregelles-en` '
          'pack contains short extracts (7,506), not this full transcription.',
    ],
  ),
  madeAt: _geseniusFullPacks,
  madeSha256: 'a66914af1e8953c82cb7ea017033393a25b4ab0075255ac14f3e558ae4f1903f',
);

final _strongsGreek = CatalogueEntry.made(
  2.4,
  () => PackInfo(
    id: 'strongs-greek',
    title: 'Strong’s Greek Dictionary',
    author: 'James Strong',
    edition: 'Strong’s Exhaustive Concordance, 1890 · Open Scriptures XML 1.4',
    language: 'grc',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'James Strong, Strong’s Greek Dictionary (Strong’s Exhaustive Concordance, 1890), '
        'public domain. XML e-text version 1.4 by Ulrik Petersen, Open Scriptures '
        '(https://github.com/openscriptures/strongs at '
        '0acd2f251c2d35ff8db2dece4e0593979d3ac223). CrispFolio converted the XML '
        'to plain-text entries.',
    source: 'https://github.com/openscriptures/strongs',
    revision: '0acd2f251c2d35ff8db2dece4e0593979d3ac223 · XML 1.4',
    references: 'lexicon',
    notes: const [
      'Strong’s concise Greek dictionary, keyed G1–G5624; public-domain 1890 text. '
          'References to Strong numbers are rendered as G/H numbers; not a full '
          'classical lexicon—use LSJ/Abbott-Smith for extended senses.',
      'Raw XML, README and generated TEI mirrored at lexicons/a/strongs-greek/.',
    ],
  ),
  madeAt: _strongsGreekPacks,
  madeSha256: '6835a4a570e8489c51596098df0beb360d3847069b46c06b411c2026cadcb763',
);

final _fuerstEn = CatalogueEntry.made(
  11.4,
  () => PackInfo(
    id: 'fuerst-1867-en',
    title: 'Fürst Hebrew and Chaldee Lexicon (1867) · English',
    author: 'Julius Fürst; translated by Samuel Davidson',
    edition: 'London 1867 · RBT full-text transcription, 12,293 entries',
    language: 'hbo',
    licence: Licence.parse('CC-BY-4.0'),
    attribution:
        'Julius Fürst, A Hebrew & Chaldee Lexicon to the Old Testament, translated by '
        'Samuel Davidson (1867). Real Bible Translation Project, '
        'https://www.realbible.tech, CC BY 4.0 https://creativecommons.org/licenses/by/4.0/. '
        'Printed work public domain. CrispFolio TEI/pack conversion from the RBT '
        'release v2.0.0. Includes Aramaic entries and cross-references.',
    source: 'https://github.com/matt1260/rbt-hebrew-lexicons',
    revision: 'v2.0.0',
    references: 'lexicon',
    notes: const [
      'RBT transcription is AI-assisted; check the named page scan before quoting. '
          'Full articles include etymologies, cognates, citations and cross-references.',
      'Raw fuerst.jsonl.gz and generated TEI are mirrored at lexicons/a/fuerst-1867/.',
    ],
  ),
  madeAt: _rbtHebrewPacks,
  madeSha256: 'dc995fe0d9eec3fee321bf4e230b58a5ad98e54c29aa7f220403035c13c85b30',
);

final _geseniusTregellesEn = CatalogueEntry.made(
  3.3,
  () => PackInfo(
    id: 'gesenius-tregelles-en',
    title: 'Gesenius–Tregelles Hebrew and Chaldee Lexicon (1857, extracts)',
    author: 'Wilhelm Gesenius; translated by S. P. Tregelles',
    edition: '1857 · RBT short extracts, needs_review, 7,506 entries',
    language: 'hbo',
    licence: Licence.parse('CC-BY-4.0'),
    attribution:
        'Wilhelm Gesenius, Hebrew and Chaldee Lexicon to the Old Testament Scriptures, '
        'translated by S. P. Tregelles (1857). Real Bible Translation Project, '
        'https://www.realbible.tech, CC BY 4.0 https://creativecommons.org/licenses/by/4.0/. '
        'Printed work public domain. CrispFolio TEI/pack conversion from the RBT '
        'release v2.0.0.',
    source: 'https://github.com/matt1260/rbt-hebrew-lexicons',
    revision: 'v2.0.0',
    references: 'lexicon',
    notes: const [
      'Short extracts, not full articles; RBT marks every row unchecked/needs_review. '
          'Use the named page scans for the full printed articles.',
      'Raw gesenius_tregelles.jsonl.gz and generated TEI are mirrored at '
          'lexicons/a/gesenius-tregelles-1857/.',
    ],
  ),
  madeAt: _rbtHebrewPacks,
  madeSha256: 'dbcdb52eb6bb9b48ac137d9c6daba5ea4ad8a140fefd687083c10234a778dae5',
);

final _ingerslevDe = CatalogueEntry.made(
  11.7,
  () => PackInfo(
    id: 'ingerslev-de',
    title: 'Ingerslev Latin–German School Dictionary (OCR, needs review)',
    author: 'C. F. Ingerslev',
    edition: 'Braunschweig 1853 · ETH OCR, 21,169 candidate entries',
    language: 'la',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'C. F. Ingerslev, Lateinisch-deutsches Schulwörterbuch (Braunschweig: '
        'Friedrich Vieweg und Sohn, 1853). ETH-Bibliothek Zürich, Rar 43608, '
        'Public Domain Mark 1.0. OCR from e-rara; heuristic candidate extraction '
        'by CrispFolio, needs_review; not independently collated.',
    source: 'https://www.e-rara.ch/zut/content/titleinfo/26789026',
    revision: 'ETH OCR SHA-256 6a058a2653dbd117254b4e082eecf0096c7034234cac9ad31dc8f64b461b699d',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain print; OCR text from ETH is preserved and the '
          'heuristic segmentation is marked needs_review, not gold.',
      'Each article retains its OCR line number and last OCR page marker in a '
          'note. Page numbers, running heads, OCR substitutions and article '
          'boundaries need review; raw OCR is mirrored alongside candidates.',
      'Raw OCR, candidate JSONL and generated TEI are mirrored under '
          'lexicons/a/ingerslev-1853/.',
    ],
  ),
  madeAt: _ingerslevPacks,
  madeSha256: '17c6e6bd55b4984993771b29a3c1b0d297c08f6f62802a0e56e11e110e99be3b',
);

final _georges1843 = CatalogueEntry.made(
  21.2,
  () => PackInfo(
    id: 'georges-1843',
    title: 'Georges 1843 · Lateinisch-deutsches Handwörterbuch (OCR, needs review)',
    author: 'Karl Ernst Georges',
    edition: 'Leipzig 1843 · ETH Zürich Rar 45845 · PDM 1.0 · 33,595 OCR candidate entries',
    language: 'la',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Karl Ernst Georges, Lateinisch-deutsches Handwörterbuch (Leipzig 1843). '
        'ETH-Bibliothek Zürich, Rar 45845, DOI 10.3931/e-rara-102286, Public Domain Mark 1.0. '
        'OCR transcription from the ETH ALTO/IIIF scans by CrispFolio, marked needs_review; '
        'not independently collated.',
    source: 'https://doi.org/10.3931/e-rara-102286',
    revision:
        'Leipzig 1843 · ETH Rar 45845 · OCR TEI SHA-256 b5930964fc46ef9eafc16c729fa3b96a516f6c33eb5402d43474864c3fc9f4b4',
    references: 'lexicon',
    notes: const [
      'Tier A PDM 1.0 print; full OCR candidate pack from both ETH volumes. Senses are labelled "OCR ungeprüft"; the 67 reviewed senses remain distinguishable.',
      'All 33,595 entries retain source canvas/page links and original OCR text; OCR errors, continuation fragments and column artifacts remain. Check the cited scans before quoting.',
      'Raw candidate JSONL, full OCR TEI and the separate reviewed sample are mirrored under lexicons/a/georges-1843/.',
    ],
  ),
  madeAt: _georges1843Packs,
  madeSha256: '6a97abdd2d22e2dd9a6709aab13d9c2eb2060fdb1fdbedabc20aa3c652e213c1',
);

final _redhouseOtaEn = CatalogueEntry.made(
  26.4,
  () => PackInfo(
    id: 'redhouse-ota-en',
    title: 'Redhouse Turkish and English Lexicon (OCR, needs review)',
    author: 'Sir James W. Redhouse',
    edition: 'Constantinople 1890 · Internet Archive OCR, 53,906 candidate entries',
    language: 'ota',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Sir James W. Redhouse, A Turkish and English Lexicon, shewing in English the '
        'significations of the Turkish terms (Constantinople: A. H. Boyajian for the '
        'American Mission; London: Henry Frowde, 1890). Public domain. OCR from '
        'Internet Archive item redhouse-a-turkish-and-english-lexicon-1890; heuristic '
        'candidate extraction by CrispFolio, needs_review; not independently collated.',
    source: 'https://archive.org/details/redhouse-a-turkish-and-english-lexicon-1890',
    revision:
        'OCR parts SHA-256 b08c25afc23ad576da9871d0817021e76732f46d21896dd0b10fb11bfd047666 and '
        '1da077dec627e91f97053b9da88ca34ddeb10337f0eb371b737f4dcac7c74ba6',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain 1890 print; OCR text is preserved and the heuristic segmentation is marked needs_review, not gold.',
      'Each article retains its source part, OCR line and last observed page marker. Arabic-script headwords are frequently garbled by OCR; entries are keyed by the romanized headword candidate and definitions retain OCR errors and column fragments.',
      'Raw OCR part 1 and part 2, candidate JSONL and generated TEI are mirrored under lexicons/a/redhouse-ota-en/.',
    ],
  ),
  madeAt: _redhousePacks,
  madeSha256: '9c96cf084b5248df4413d560534616e8d634ee4fed1b7a356b2e99b3952048a3',
);

final _wahrmundArDe = CatalogueEntry.made(
  11.7,
  () => PackInfo(
    id: 'wahrmund-ar-de',
    title: 'Wahrmund Arabic–German Dictionary (OCR, needs review)',
    author: 'Adolf Wahrmund',
    edition: 'Giessen 1887 · Internet Archive OCR, 28,412 candidate entries',
    language: 'ar',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Adolf Wahrmund, Handwörterbuch der neu-arabischen und deutschen Sprache '
        '(Giessen: J. Rickersche Buchhandlung, 1887; II. Abtheilung). Public domain. '
        'OCR from Internet Archive items handwrterbuch01wahr and handwrterbuch02wahr; '
        'heuristic candidate extraction by CrispFolio, needs_review; not independently '
        'collated.',
    source: 'https://archive.org/details/handwrterbuch01wahr',
    revision:
        'OCR parts SHA-256 d1f5d5bb1a6c8cdd8d3b5237518673283f91b25fe0f56b93879e45ddebf3d540 and '
        'f3d59ffacd848aabaffeb98037ea1f61a1753c057dd659ad92bd68f248f88524',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain 1887 print; OCR is preserved and the heuristic segmentation is marked needs_review, not gold.',
      'Arabic-script headwords are often garbled by OCR; entries use romanized transliteration candidates and retain German OCR errors, column fragments and continuation fragments.',
      'Raw OCR part 1 and part 2, candidate JSONL and generated TEI are mirrored under lexicons/a/wahrmund-ar-de/.',
    ],
  ),
  madeAt: _wahrmundPacks,
  madeSha256: 'b47853b780b38b75691d1260f5f36f493a4f88d8d9d969a5b1a78b36edfce7b6',
);

final _senFaEn = CatalogueEntry.made(
  1.9,
  () => PackInfo(
    id: 'sen-fa-en',
    title: 'Sen Persian–English Dictionary (OCR, needs review)',
    author: 'Ramdhun Sen',
    edition: 'Calcutta 1841 · Internet Archive OCR, 6,581 candidate entries',
    language: 'fa',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Ramdhun Sen, A Dictionary in Persian and English, with the Pronunciation '
        'of Persian Words in the Roman Character (Calcutta: Baptist Mission Press, '
        '1841; second edition completed by Madhub Chunder Sen). Public domain. OCR '
        'from Internet Archive item dictionaryinper00ramduoft; heuristic candidate '
        'extraction by CrispFolio, needs_review; not independently collated.',
    source: 'https://archive.org/details/dictionaryinper00ramduoft',
    revision: 'OCR SHA-256 0df559caff7aa8e7579734ed200458b66d622dcae78c3b53f4bac9ac17f2269c',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain 1841 print; OCR is preserved and heuristic segmentation is marked needs_review, not gold.',
      'Persian-script glyphs are often garbled by OCR; entries use the Roman-character headword candidate and retain OCR errors, continuation fragments and cross-reference stubs.',
      'Raw OCR, candidate JSONL and generated TEI are mirrored under lexicons/a/sen-fa-en/.',
    ],
  ),
  madeAt: _senPacks,
  madeSha256: 'fafc3a34448d2d46945873e0c8249d85ac60906bcb706490e35abe52011ae625',
);

final _dehkhodaFaEn = CatalogueEntry.made(
  12.2,
  () => PackInfo(
    id: 'dehkhoda-fa-en',
    title: 'Dehkhoda Persian–English Lexicon (AI-assisted)',
    author: 'Ali-Akbar Dehkhoda; Maani curation',
    edition: 'Maani/Dehkhoda-Lexicon 2025 · 19,895 entries',
    language: 'fa',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Ali-Akbar Dehkhoda (Dehkhoda Dictionary); Maani/Dehkhoda-Lexicon '
        '(https://huggingface.co/datasets/Maani/Dehkhoda-Lexicon), curated with '
        'AI-assisted English translations, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. CrispFolio TEI/pack '
        'conversion preserves every source row and labels the English AI-assisted.',
    source: 'https://huggingface.co/datasets/Maani/Dehkhoda-Lexicon',
    revision: '201a7147736f15d8464cbb590f51a7e3449e76c0',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'AI-assisted English translations of Persian headwords, synonyms and antonyms; '
          'not a full translation of Dehkhoda definitions and not proofread as a '
          'critical dictionary. Check Persian and independent dictionaries before quoting.',
      'Raw JSON and dataset README are mirrored at lexicons/b/dehkhoda-fa-en/; '
          '19,895 source rows preserved, including homographs.',
    ],
  ),
  madeAt: _dehkhodaPacks,
  madeSha256: '0936439f08c6baf99661979e4de7ad1881c618e1732181cccd317380a847ed60',
);

// Held out of Tier A/B catalogue: DehkhodaProject/DehkhodaProject release 1.0
// (`dehkhoda-fa`, 256.5 MB scraped University of Tehran website dump) carries a
// third-party GitHub CC0 tag that does not clear underlying copyright in the
// post-1956 Dehkhoda/Mo'in (d. 1971)/Shahidi (d. 2008)/UT collaborative edition.
// Locked in lexicon_rights_gate_test.dart excludedIds.

final _freeDictAraEng = CatalogueEntry.made(
  11.5,
  () => PackInfo(
    id: 'freedict-ara-eng',
    title: 'Arabic–English FreeDict Dictionary',
    author: 'Arabeyes.org',
    edition: 'FreeDict 0.6.3 · 52,996 headwords',
    language: 'ar',
    licence: Licence.parse('GPL-2.0-or-later'),
    attribution:
        'Arabeyes.org Wordlist, converted to FreeDict TEI by FreeDict contributors, '
        'GPL-2.0-or-later. Copyright (C) 1999–2017 by the authors listed in AUTHORS; '
        'source and licence files mirrored with the raw archive.',
    source: 'https://download.freedict.org/dictionaries/ara-eng/0.6.3/',
    revision:
        '0.6.3 · TEI SHA-256 83215918918264ccbe550ad170f8832dcc11a11a3c80010b1d7e2968f770f44b',
    references: 'lexicon',
    notes: const [
      'Tier B GPL-2.0-or-later: download-only, omitted from store builds.',
      'Modern Standard Arabic wordlist; basic English glosses, not a historical or vocalized edition. Raw FreeDict .src.tar.xz and TEI are mirrored.',
    ],
  ),
  madeAt: _freeDictPacks,
  madeSha256: '3249adc71b09fbf82206b99b511a17d25019df852b5ce099f84a1c6bea5b8493',
);

final _freeDictTurEng = CatalogueEntry.made(
  0.2,
  () => PackInfo(
    id: 'freedict-tur-eng',
    title: 'Turkish–English FreeDict Dictionary',
    author: 'FreeDict / Ergane project',
    edition: 'FreeDict 0.3 · 1,026 headwords',
    language: 'tr',
    licence: Licence.parse('GPL-2.0-or-later'),
    attribution:
        'Turkish–English FreeDict Dictionary, derived from the Ergane project and maintained '
        'by FreeDict contributors, GPL-2.0-or-later. Copyright (C) 1999–2017 authors in '
        'AUTHORS/ChangeLog; source and licence files mirrored.',
    source: 'https://download.freedict.org/dictionaries/tur-eng/0.3/',
    revision: '0.3 · TEI SHA-256 a9cc5988fe83bdb25721696cd321b1fe70d72b7cfa472318419608050338e6f1',
    references: 'lexicon',
    notes: const [
      'Tier B GPL-2.0-or-later: download-only, omitted from store builds.',
      'Small legacy Ergane/FreeDict wordlist (1,026 headwords); not a substitute for Redhouse or Meninski.',
    ],
  ),
  madeAt: _freeDictPacks,
  madeSha256: '0761a2d5a0ae442c6ff0af03ac96d24600ad1c7e1366a6df66e35e2b6781186b',
);

final _freeDictTurDeu = CatalogueEntry.made(
  0.2,
  () => PackInfo(
    id: 'freedict-tur-deu',
    title: 'Turkish–German FreeDict Dictionary',
    author: 'FreeDict / Ergane project',
    edition: 'FreeDict 0.2.3 · 941 headwords',
    language: 'tr',
    licence: Licence.parse('GPL-2.0-or-later'),
    attribution:
        'Turkish–German FreeDict Dictionary, derived from the Ergane project and maintained '
        'by FreeDict contributors, GPL-2.0-or-later. Copyright (C) 1999–2019 authors in '
        'AUTHORS/ChangeLog; source and licence files mirrored.',
    source: 'https://download.freedict.org/dictionaries/tur-deu/0.2.3/',
    revision:
        '0.2.3 · TEI SHA-256 a3f0d376563b9880d5fc942a0b55eda1348028dd79fe08fede3c28af85280e7f',
    references: 'lexicon',
    notes: const [
      'Tier B GPL-2.0-or-later: download-only, omitted from store builds.',
      'Small legacy Ergane/FreeDict wordlist (941 headwords); not a full historical Turkish–German dictionary.',
    ],
  ),
  madeAt: _freeDictPacks,
  madeSha256: 'c1558a5c84cb0f8be470156d1f38417acc410519b02e99280ad73224ff33d05b',
);

final _freeDictEllDeu = CatalogueEntry.made(
  4.5,
  () => PackInfo(
    id: 'freedict-ell-deu',
    title: 'Greek–German FreeDict+WikDict Dictionary',
    author: 'Wiktionary contributors; Karl Bartel (WikDict)',
    edition: 'FreeDict+WikDict 2026.12.07 · 18,605 headwords',
    language: 'el',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Modern Greek–German FreeDict+WikDict Dictionary. Automatic creation by Karl Bartel '
        '(WikDict), base data from Wiktionary via DBnary; Wiktionary contributors, '
        'CC BY-SA 4.0. Copyright (C) 2002–2026 Wiktionary contributors and '
        '2014–2026 Karl Bartel.',
    source: 'https://download.freedict.org/dictionaries/ell-deu/2026.12.07/',
    revision:
        '2026.12.07 · TEI SHA-256 829a2a59c32757e08101b5903335f57b70ac13ca6062d070f3ea64791a28749d',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Modern Greek (el) → German, generated from Wiktionary via DBnary; not Ancient Greek (grc). Keep separate from classical Greek aids.',
    ],
  ),
  madeAt: _freeDictPacks,
  madeSha256: '4d1a0a9feb44271c69f5b2a7a4028b8531aff5ccf38d6d7f3fddf07f1e1559e4',
);

final _freeDictEllEng = CatalogueEntry.made(
  9.5,
  () => PackInfo(
    id: 'freedict-ell-eng',
    title: 'Greek–English FreeDict+WikDict Dictionary',
    author: 'Wiktionary contributors; Karl Bartel (WikDict)',
    edition: 'FreeDict+WikDict 2026.12.07 · 43,252 headwords',
    language: 'el',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Modern Greek–English FreeDict+WikDict Dictionary. Automatic creation by Karl Bartel '
        '(WikDict), base data from Wiktionary via DBnary; Wiktionary contributors, '
        'CC BY-SA 4.0. Copyright (C) 2002–2026 Wiktionary contributors and '
        '2014–2026 Karl Bartel.',
    source: 'https://download.freedict.org/dictionaries/ell-eng/2026.12.07/',
    revision:
        '2026.12.07 · TEI SHA-256 692317b811560a5b96cb4598bf9d136ba95f697159272c8d6ffd1c27fc5fb80d',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Modern Greek (el) → English, generated from Wiktionary via DBnary; not Ancient Greek (grc). Keep separate from classical Greek aids.',
    ],
  ),
  madeAt: _freeDictPacks,
  madeSha256: '8aff319d35c392bae35551f895d0169bec91466fe065f59e7c8de2f4dbe30d3f',
);

final _freeDictDeuLat = CatalogueEntry.made(
  5.0,
  () => PackInfo(
    id: 'freedict-deu-lat',
    title: 'German–Latin FreeDict+WikDict Dictionary',
    author: 'Wiktionary contributors; Karl Bartel (WikDict)',
    edition: 'FreeDict+WikDict 2026.12.07 · 11,906 headwords',
    language: 'de',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'German–Latin FreeDict+WikDict Dictionary. Automatic creation by Karl Bartel '
        '(WikDict), base data from Wiktionary via DBnary; Wiktionary contributors, '
        'CC BY-SA 4.0. Copyright (C) 2002–2026 Wiktionary contributors and '
        '2014–2026 Karl Bartel.',
    source: 'https://download.freedict.org/dictionaries/deu-lat/2026.12.07/',
    revision:
        '2026.12.07 · TEI SHA-256 b7cd56460cebd37af4fc511f1f474aaa76679650efaa5981378de652acdcc073',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'German (de) → Latin, generated from Wiktionary via DBnary; reverse direction from the Latin→German target matrix.',
    ],
  ),
  madeAt: _freeDictPacks,
  madeSha256: 'a3d97fd60ac36c02d94ad6adfc70449196ff6deb0c262002ee6b23af15d8ef1b',
);

final _freeDictEngLat = CatalogueEntry.made(
  0.6,
  () => PackInfo(
    id: 'freedict-eng-lat',
    title: 'English–Latin FreeDict Dictionary',
    author: 'FreeDict / Ergane project',
    edition: 'FreeDict 0.1.2 · 3,026 headwords',
    language: 'en',
    licence: Licence.parse('GPL-2.0-or-later'),
    attribution:
        'English–Latin FreeDict Dictionary converted from the Ergane dictionaries and '
        'maintained by FreeDict contributors, GPL-2.0-or-later. Copyright (C) 1999–2017 '
        'authors in AUTHORS/ChangeLog; source and licence files mirrored.',
    source: 'https://download.freedict.org/dictionaries/eng-lat/0.1.2/',
    revision:
        '0.1.2 · TEI SHA-256 7d702736a2d79fecf2d135e4b604979173420dffe2c25b6bcc1182b74821cc94',
    references: 'lexicon',
    notes: const [
      'Tier B GPL-2.0-or-later: download-only, omitted from store builds.',
      'Small legacy Ergane/FreeDict English–Latin wordlist (3,026 headwords); reverse direction.',
    ],
  ),
  madeAt: _freeDictPacks,
  madeSha256: '36e0b9eda1df931ffa5bac60b3c0d28c7e6924e0b8fb1159e6cddf6aafc10942',
);

final _freeDictEllLat = CatalogueEntry.made(
  2.4,
  () => PackInfo(
    id: 'freedict-ell-lat',
    title: 'Greek–Latin FreeDict+WikDict Dictionary',
    author: 'Wiktionary contributors; Karl Bartel (WikDict)',
    edition: 'FreeDict+WikDict 2026.12.07 · 10,783 headwords',
    language: 'el',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Modern Greek–Latin FreeDict+WikDict Dictionary. Automatic creation by Karl Bartel '
        '(WikDict), base data from Wiktionary via DBnary; Wiktionary contributors, '
        'CC BY-SA 4.0. Copyright (C) 2002–2026 Wiktionary contributors and '
        '2014–2026 Karl Bartel.',
    source: 'https://download.freedict.org/dictionaries/ell-lat/2026.12.07/',
    revision:
        '2026.12.07 · TEI SHA-256 d7add652b1e308ddbfa16929b633564b602f1ec024ac8a1f1875c0da46629d2e',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'This is Modern Greek (el) → Latin, generated from Wiktionary via DBnary; it is not an Ancient Greek (grc) dictionary. Keep separate from classical Greek aids.',
    ],
  ),
  madeAt: _freeDictPacks,
  madeSha256: 'e35b6fcf29cf25da65e84fcd6c822db023bf3dff9de94bb6c3a7177290cd530b',
);

final _freeDictLatDeu = CatalogueEntry.made(
  1.3,
  () => PackInfo(
    id: 'freedict-lat-deu',
    title: 'Latin–German FreeDict Dictionary',
    author: 'Sebastian Humenda',
    edition: 'FreeDict 1.0.3 · 5,500 headwords',
    language: 'la',
    licence: Licence.parse('GPL-3.0-or-later'),
    attribution:
        'Sebastian Humenda, Lateinisch-Deutsch FreeDict-Wörterbuch, FreeDict 1.0.3, '
        '© 2009–2017 Sebastian Humenda, GPL-3.0-or-later. Created from Humenda’s notes '
        'and checked against some reference sources; source and licence mirrored.',
    source: 'https://download.freedict.org/dictionaries/lat-deu/1.0.3/',
    revision:
        '1.0.3 · TEI SHA-256 90aa478f4ae8abc7fe37ecdc7e41fae2704ce04bebd6c40ab323e19cc2174184',
    references: 'lexicon',
    notes: const [
      'Tier B GPL-3.0-or-later: download-only, omitted from store builds.',
      'Condensed modern learner-oriented FreeDict dictionary; not a historical edition. Regular a-conjugation verbs appear only in infinitive and first-person form; some translations give only the masculine form. See README.',
    ],
  ),
  madeAt: _freeDictPacks,
  madeSha256: '104cdb08910ae437007525078e23d02af8d941c124b6bbec2431cedc4598d17f',
);

final _freeDictLatEng = CatalogueEntry.made(
  0.5,
  () => PackInfo(
    id: 'freedict-lat-eng',
    title: 'Latin–English FreeDict Dictionary',
    author: 'FreeDict / Ergane project',
    edition: 'FreeDict 0.1.2 · 2,305 headwords',
    language: 'la',
    licence: Licence.parse('GPL-2.0-or-later'),
    attribution:
        'Latin–English FreeDict Dictionary, converted from the Ergane dictionaries and '
        'maintained by FreeDict contributors, GPL-2.0-or-later. Copyright (C) 1999–2017 '
        'authors in AUTHORS/ChangeLog; source and licence files mirrored.',
    source: 'https://download.freedict.org/dictionaries/lat-eng/0.1.2/',
    revision:
        '0.1.2 · TEI SHA-256 ba4fa341cc1d4da05fe54389da73065ee6424f71cba15167c09089a0abefa18a',
    references: 'lexicon',
    notes: const [
      'Tier B GPL-2.0-or-later: download-only, omitted from store builds.',
      'Small legacy Ergane/FreeDict Latin–English wordlist (2,305 headwords); Lewis & Short and Elementary Lewis remain the main Latin–English dictionaries.',
    ],
  ),
  madeAt: _freeDictPacks,
  madeSha256: 'cd1de52972b13b9e792e1dbddb7a6a0a3d2f351ae13d450f1f7fd37a38ba8857',
);

final _geseniusBuhlDe = CatalogueEntry.made(
  9.8,
  () => PackInfo(
    id: 'gesenius-buhl-de',
    title: 'Gesenius–Buhl Hebrew and Aramaic Dictionary · German',
    author: 'Wilhelm Gesenius; Frants Buhl',
    edition: '17th ed., Leipzig 1915 · RBT transcription, 10,237 entries',
    language: 'hbo',
    licence: Licence.parse('CC-BY-4.0'),
    attribution:
        'Wilhelm Gesenius and Frants Buhl, Hebräisches und aramäisches Handwörterbuch '
        'über das Alte Testament, 17th ed. (Leipzig 1915). Digitized and transcribed by '
        'the Real Bible Translation Project, https://www.realbible.tech, CC BY 4.0 '
        'https://creativecommons.org/licenses/by/4.0/. CrispFolio TEI and pack '
        'conversion; the German text is an AI-assisted transcription.',
    source: 'https://github.com/matt1260/rbt-hebrew-lexicons',
    revision: 'v2.0.0',
    references: 'lexicon',
    notes: const [
      'Raw RBT release zip and extracted gesenius_buhl.jsonl.gz are mirrored at '
          'lexicons/a/gesenius-buhl/; this TEI and pack are generated by '
          'tool/gesenius_buhl.py and tool/gesenius_buhl_pack.dart.',
      'Hebrew (9,489) and Aramaic (748) lexical entries; prefatory matter and the '
          'German–Hebrew index are not included.',
      'German transcription is AI-assisted and may contain reading errors; each '
          'entry keeps its printed page and Strong references. Check the page scans '
          'before quoting.',
    ],
  ),
  madeAt: _geseniusBuhlPacks,
  madeSha256: 'b79d38fafaf536da8a07d9b90ea7ad3f991756ce11e26dddfb42ee4c07ca403f',
);

final _geseniusBuhlEn = CatalogueEntry.made(
  9.8,
  () => PackInfo(
    id: 'gesenius-buhl-en',
    title: 'Gesenius–Buhl Hebrew and Aramaic Dictionary · English (AI translation)',
    author: 'Wilhelm Gesenius; Frants Buhl',
    edition: '17th ed., Leipzig 1915 · RBT English AI translation, 10,237 entries',
    language: 'hbo',
    licence: Licence.parse('CC-BY-4.0'),
    attribution:
        'Wilhelm Gesenius and Frants Buhl, Hebräisches und aramäisches Handwörterbuch '
        'über das Alte Testament, 17th ed. (Leipzig 1915). Digitized and transcribed by '
        'the Real Bible Translation Project, https://www.realbible.tech, CC BY 4.0 '
        'https://creativecommons.org/licenses/by/4.0/. CrispFolio TEI and pack '
        'conversion; the German text is an AI-assisted transcription. English text is '
        'an AI translation made by the Real Bible Translation Project, not a historical '
        'translation; check the German and scans.',
    source: 'https://github.com/matt1260/rbt-hebrew-lexicons',
    revision: 'v2.0.0',
    references: 'lexicon',
    notes: const [
      'Raw RBT release zip and extracted gesenius_buhl.jsonl.gz are mirrored at '
          'lexicons/a/gesenius-buhl/; this TEI and pack are generated by '
          'tool/gesenius_buhl.py and tool/gesenius_buhl_pack.dart.',
      'Hebrew (9,489) and Aramaic (748) lexical entries; prefatory matter and the '
          'German–Hebrew index are not included.',
      'English is an AI translation supplied by the RBT dataset, not an independent '
          'English edition; check the German and page scans before quoting.',
    ],
  ),
  madeAt: _geseniusBuhlPacks,
  madeSha256: '334ba324128973d5caa904b4185a7d78b5c171e5383e141bdeb730c191ee4003',
);

final _qamus = CatalogueEntry.made(
  2.7,
  () => PackInfo(
    id: 'qamus-ilc-pilot',
    title: 'al-Qāmūs al-muḥīṭ · القاموس المحيط',
    edition: 'ILC4CLARIN pilot · final hamza, sīn, wāw and yāʾ',
    language: 'ar',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Al-Fīrūzābādī. Digital edition by Ouafae Nahli, Arsalane Zarghili and Mustapha Khalfi. '
        'ILC4CLARIN ILC-98, ILC-110, ILC-115 and ILC-128. Selected Arabic articles '
        'reformatted by CrispFolio, without the automatic translation links. '
        'CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/',
    source: 'https://hdl.handle.net/20.500.11752/ILC-97',
    references: 'lexicon',
  ),
  madeAt: _qamusPacks,
  madeSha256: '492ff30ebef7f1fc7835fbdcd41ee66dd0a2dc094e076187b2cf0201b0571fde',
);

final _ramminger = _scriptureDictionary(
  path: 'b/ramminger-nlw/nlw.jsonl',
  id: 'ramminger-nlw',
  title: 'Neulateinische Wortliste',
  author: 'Johann Ramminger',
  edition: 'NLW · LiLa RDF (2024-09-30)',
  language: 'la',
  licence: 'CC-BY-NC-SA-4.0',
  attribution:
      'Johann Ramminger, Neulateinische Wortliste (NLW); RDF conversion by CIRCSE, Università Cattolica del Sacro Cuore / LiLa (Iurescia, Litta, Passarotti, Pellegrini, Moretti, Ruffolo), CC BY-NC-SA 4.0',
  repository: 'CIRCSE/NeulateinischeWortliste',
  revision: 'b71eea21453af951dc0d91db6d4adbd08c8bff21',
  readme: 'README.md',
  length: 4639845,
  digest: 'ea57297575add3921c85a19b711ad7adafdf9dba2abd1f98fbbbf67339c228f9',
  articles: 21396,
  parse: importRammingerJsonl,
  notes: const [
    'Tier B, download-only, omitted from store builds. RDF dct:license gives CC BY-NC-SA 4.0 (Wikidata Q42553662); README has conflicting badge/link text, so the stricter CC BY-NC-SA 4.0 is recorded.',
    'Derived nlw.jsonl and raw NLW.ttl are mirrored in cstr/crispfolio-sources at lexicons/b/ramminger-nlw/.',
  ],
);

final _camenaGesner1749 = CatalogueEntry.made(
  22.8,
  () => PackInfo(
    id: 'camena-gesner-1749',
    title: 'Novus Linguae et Eruditionis Romanae Thesaurus (Estienne / Gesner, 1749)',
    author: 'Robert Estienne; Johann Matthias Gesner',
    edition: 'Leipzig 1749 · CAMENA TEI (CC BY-SA 4.0) · 56,650 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Robert Estienne and Johann Matthias Gesner, Novus Linguae et Eruditionis '
        'Romanae Thesaurus (Leipzig: Caspar Fritsch Witwe & Bernhard Chr. Breitkopf, 1749). '
        'Digitized by CAMENA (Heidelberg University / University of Mannheim), XML archive '
        'by Neven Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. '
        'TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/gesner.html',
    revision: 'CAMENA TEI SHA-256 f428589b768a83bc3c83797d235522f868e3ea71ed0562a68a398df692cc5fad',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Arranged etymologically as in the 1749 print; CAMENA notes that some secondary headwords lack <emph> markup and Greek Beta Code has been converted to Unicode.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-gesner-1749/.',
    ],
  ),
  madeAt: _camenaDuCangePacks,
  madeSha256: '3a2e5b7f459b8b9390650eb0f619d5d3e39ffb13e2d29b9e8492dc7a14877afc',
);

final _camenaNolte1744 = CatalogueEntry.made(
  6.5,
  () => PackInfo(
    id: 'camena-nolte-1744',
    title: 'Lexicon Latinae Linguae Antibarbarum Quadripartitum (Nolte, 1744)',
    author: 'Johann Friedrich Nolte',
    edition: 'Leipzig & Helmstedt 1744 · CAMENA TEI (CC BY-SA 4.0) · 7,440 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Johann Friedrich Nolte, Lexicon Latinae Linguae Antibarbarum Quadripartitum '
        '(Leipzig & Helmstedt: Weygand, 1744). Digitized by CAMENA (Heidelberg University / '
        'University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/nolte.html',
    revision: 'CAMENA TEI SHA-256 5c7165639e98afacae99e54b70b13743c429f5b751258f03ec4903d18b0853f2',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Covers all four alphabetical parts (Orthographica, Prosodica, Etymologica, Syntactica) with early modern Latin–German style notes.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-nolte-1744/.',
    ],
  ),
  madeAt: _camenaDuCangePacks,
  madeSha256: 'a1cdfeff40f288e071115315a3fedb4c1fec7f5b8474822da5dc11907e0effd5',
);

final _camenaJunius1606 = CatalogueEntry.made(
  5.8,
  () => PackInfo(
    id: 'camena-junius-1606',
    title: 'Nomenclator octilinguis (Hadrianus Junius, 1606)',
    author: 'Hadrianus Junius',
    edition: 'Paris 1606 · CAMENA TEI (CC BY-SA 4.0) · 12,009 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Hadrianus Junius, Nomenclator octilinguis: omnium rerum propria nomina continens '
        '(Paris, 1606). Digitized by CAMENA (Heidelberg University / University of Mannheim), '
        'XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/junus.html',
    revision: 'CAMENA TEI SHA-256 10ee322c3acc1fa6376ad14416f9010ba3dee020c35b55183d489cde2cf283f5',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Topical 8-language vocabulary (Latin headwords with Greek, German AL., Dutch B., French G., Italian I., Spanish H., English A. glosses); chapter headings kept in notes.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-junius-1606/.',
    ],
  ),
  madeAt: _camenaDuCangePacks,
  madeSha256: '0e1a2495d80fd47b7d13888cf1549f569809000e34b6c53c4f580ff1ab57f15f',
);

final _camenaDausque1677 = CatalogueEntry.made(
  2.7,
  () => PackInfo(
    id: 'camena-dausque-1677',
    title: 'Orthographia Latini Sermonis Vetus et Nova · Vol. 2 (Dausque, 1677)',
    author: 'Claude Dausque',
    edition: 'Paris 1677 · CAMENA TEI (CC BY-SA 4.0) · 3,500 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Claude Dausque, Orthographia Latini Sermonis Vetus et Nova, Tom. 2 '
        '(Paris: Fredericus Leonard, 1677). Digitized by CAMENA (Heidelberg University / '
        'University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/dausque.html',
    revision: 'CAMENA TEI SHA-256 1c88e58b0a821d62e3686d87491c3624608b38aa8110c415015cfa69d3b56220',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Alphabetical Latin orthographical lexicon (Volume 2 of Dausque 1677); Volume 1 treatise remains in the CAMENA reader collection.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-dausque-1677/.',
    ],
  ),
  madeAt: _camenaDuCangePacks,
  madeSha256: '05ddc34cdf31d011015a4bd18ab84c9179c12c5578dc42414115baf8e4b2117b',
);

final _camenaHackspan1664 = CatalogueEntry.made(
  1.5,
  () => PackInfo(
    id: 'camena-hackspan-1664',
    title: 'Termini, Distinctiones et Divisiones Philosophico-Theologicae (Hackspan, 1664)',
    author: 'Theodor Hackspan',
    edition: 'Altdorf 1664 · CAMENA TEI (CC BY-SA 4.0) · 744 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Theodor Hackspan, Termini, Distinctiones et Divisiones Philosophico-Theologicae '
        '(Altdorf, 1664). Digitized by CAMENA (Heidelberg University / University of Mannheim), '
        'XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/hackspan.html',
    revision: 'CAMENA TEI SHA-256 e429c7c27c5a69653a371e32d3dd3ccdc19e3bc06601d50d04579310c3c5740a',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Early modern scholastic philosophical and theological terminology and distinctions.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-hackspan-1664/.',
    ],
  ),
  madeAt: _camenaDuCangePacks,
  madeSha256: '6f90527682edc29cc34b4299e9be6e815231f01a1956729ba21b9a53f9a66817',
);

final _camenaKahl1612 = CatalogueEntry.made(
  5.9,
  () => PackInfo(
    id: 'camena-kahl-1612',
    title: 'Lexicon Iuridicum Iuris Caesarei simul et Canonici · A–T excerpts (Kahl, 1612)',
    author: 'Johann Kahl (Johannes Calvinus)',
    edition: 'Geneva 1612 · CAMENA TEI A–T excerpts (CC BY-SA 4.0) · 25,856 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Johann Kahl (Johannes Calvinus), Lexicon Iuridicum Iuris Caesarei simul et Canonici '
        '(Geneva: Matthaeus Berjon, 1612). Digitized by CAMENA (Heidelberg University / '
        'University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/kahl.html',
    revision: 'CAMENA TEI SHA-256 4d000044ac7861fd7d84b75880549e23716530f36bff9d75b9736ebdf90a25f5',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Covers letters A–T only (U–Z are absent from the CAMENA XML archive), and entries preserve CAMENA’s abbreviated legal headword/citation excerpts.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-kahl-1612/.',
    ],
  ),
  madeAt: _camenaDuCangePacks,
  madeSha256: '2f47f0a3265f836390ec0c1cac043a5a71af904fce7117488ccadbdca2101ac6',
);

final _camenaHofmannNomenclator1698 = CatalogueEntry.made(
  4.7,
  () => PackInfo(
    id: 'camena-hofmann-nomenclator-1698',
    title: 'Lexicon Universale · Nomenclator Mixoglottos (Hofmann, 1698)',
    author: 'Johann Jacob Hofmann',
    edition: 'Leiden 1698 · Nomenclator index only, CAMENA TEI (CC BY-SA 4.0) · 18,148 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Johann Jacob Hofmann, Lexicon Universale — Nomenclator Mixoglottos (Leiden, 1698). '
        'Digitized by CAMENA (Heidelberg University / University of Mannheim), XML archive '
        'by Neven Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. '
        'TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/hofmann.html',
    revision: 'CAMENA TEI SHA-256 54858e4b4a45bd263eab7f2533e5a54cd84afedb02682b268b4a9baebf8745ab',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Multilingual vernacular-to-Latin proper-name, place-name and topical index (Nomenclator) from Tom. IV only; does not include the 4-volume main Lexicon Universale body.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-hofmann-nomenclator-1698/.',
    ],
  ),
  madeAt: _camenaDuCangePacks,
  madeSha256: '264ae8932c88a34dde8e885d017141ee1124e296cb3401a8cfb81d3eda215c6a',
);

final _camenaDuCange1710 = CatalogueEntry.made(
  8.3,
  () => PackInfo(
    id: 'camena-ducange-1710',
    title: 'Glossarium Mediae et Infimae Latinitatis · 1710 partial excerpts (Du Cange / CAMENA)',
    author: 'Charles du Fresne, Sieur du Cange',
    edition: 'Frankfurt 1710 · CAMENA TEI partial excerpts (CC BY-SA 4.0) · 21,416 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Charles du Fresne, Sieur du Cange, Glossarium ad Scriptores Mediae et Infimae '
        'Latinitatis (Frankfurt am Main: Zunner / Jung, 1710). Digitized by CAMENA '
        '(Heidelberg University / University of Mannheim), XML archive by Neven Jovanović, '
        'CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary '
        'conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/ducange.html',
    revision: 'CAMENA TEI SHA-256 ad4fd2ab7f8a72c17ef6b0891554329216f321b2bffc42033c42cb982ce77d43',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'CAMENA 1710 transcription is partial: short articles marked "#" are complete, whereas longer articles marked "+" include only the opening excerpt. Consult the full 1710 print or Tier A OCR edition before citing.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-ducange-1710/.',
    ],
  ),
  madeAt: _camenaDuCangePacks,
  madeSha256: '7239ab42b539b9f81b3b9c317628b53142f56ce177813efad54ff4bd1caa8265',
);

final _duCange1736Ocr = CatalogueEntry.made(
  53.1,
  () => PackInfo(
    id: 'ducange-1736-ocr',
    title: 'Du Cange Glossarium Mediae et Infimae Latinitatis · 1736–1740 (OCR, needs review)',
    author: 'Charles du Fresne, Sieur du Cange; Monachi Ordinis S. Benedicti',
    edition: 'Venice 1736–1740 (6 vols., A–Z) · IA PDM 1.0 OCR, 19,429 candidate entries',
    language: 'la',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Charles du Fresne, Sieur du Cange, Glossarium ad Scriptores Mediae et Infimae '
        'Latinitatis, Editio nova locupletior et auctior opera et studio Monachorum Ordinis '
        'S. Benedicti e Congregatione S. Mauri (Venice: Sebastianus Coleti, 1736–1740, 6 vols., A–Z). '
        'Internet Archive / Google Books Italian National Library scans (bub_gb_Jc3BYN5IZ30C, '
        'bub_gb_6nJe69AlKR8C, bub_gb_ZfH3-3lB4p0C, bub_gb_FVdwaKVd0jYC, bub_gb_iSFDXCKdSvkC, '
        'bub_gb_K25KOd95SBsC), all Public Domain Mark 1.0 (PDM 1.0). Heuristic candidate '
        'extraction from raw IA DjVu OCR by CrispFolio, marked needs_review.',
    source: 'https://archive.org/details/bub_gb_Jc3BYN5IZ30C',
    revision:
        'Venice 1736–1740 6-vol IA PDM 1.0 TEI SHA-256 56eb5b90ef7b00388d9e6f6d156aa4e6bb9995e57ede9d0d87a968a50ea304e4',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain 6-volume Venice 1736–1740 Benedictine edition (A–Z), sourced exclusively from institutional Google Books / Italian National Library PDM 1.0 scans (independent of BnF Gallica and of the CC BY-NC-ND École des chartes XML).',
      'Heuristic candidate extraction from unproofread IA DjVu OCR of 18th-century typography (contains long-s "f" substitutions and column artifacts); every entry is marked needs_review and retains its exact volume ID and OCR line number.',
      'Generated TEI, candidate JSONL, and per-volume SHA-256 provenance metadata are mirrored under lexicons/a/ducange-1736-ocr/.',
    ],
  ),
  madeAt: _duCange1736Packs,
  madeSha256: '2ffbf4dd742b2ed9132a3da92b0c5b1578debfe52a911b837666583d2255f31c',
);

final _forcelliniDeVitOcr = CatalogueEntry.made(
  49.3,
  () => PackInfo(
    id: 'forcellini-devit-ocr',
    title: 'Forcellini Lexicon Totius Latinitatis · De-Vit 1864–1875 (OCR, needs review)',
    author: 'Egidio Forcellini; Vincenzo De-Vit',
    edition: 'Prato 1864–1875 (5 vols., A–Z) · IA PDM 1.0 OCR, 32,495 candidate entries',
    language: 'la',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Egidio Forcellini, Totius Latinitatis Lexicon, ed. Vincenzo De-Vit (Prato 1864–1875, '
        'Vols. I, II, III, IVa, IVb). Internet Archive items forcellini2, forcellini3, '
        'forcellini4, 5forcellini, forcellini6 (Public Domain Mark 1.0). Heuristic OCR '
        'candidate TEI extraction by CrispFolio, marked needs_review.',
    source: 'https://archive.org/details/forcellini2',
    revision:
        'De-Vit 1864–1875 5-vol IA PDM 1.0 TEI SHA-256 0c566f5e3af83ff5f084ec9fd22e547cd2666b1bcc352e4c13be5a68d349672d',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain 5-volume De-Vit edition (A–Z), sourced exclusively from PDM 1.0 Internet Archive scans.',
      '32,495 candidate entries with 44,748 segmented senses (9,349 multi-sense articles); every entry is marked needs_review and retains its volume tag and OCR line number.',
      'Generated TEI, candidate JSONL, and provenance metadata are mirrored under lexicons/a/forcellini-devit-ocr/.',
    ],
  ),
  madeAt: _classicalLexicaPacks,
  madeSha256: 'cefcd09f696bdadf4dd9231098b47c934b79b30f88a55b181b80e37c581cde16',
);

final _steingass1892Ocr = CatalogueEntry.made(
  21.4,
  () => PackInfo(
    id: 'steingass-1892-ocr',
    title: 'Steingass Persian–English Dictionary · 1892 (romanized OCR, needs review)',
    author: 'Francis Joseph Steingass',
    edition: 'London 1892 · IA CC0 1.0 romanized OCR, 27,217 candidate entries',
    language: 'fa',
    licence: Licence.parse('CC0-1.0'),
    attribution:
        'Francis Joseph Steingass, A Comprehensive Persian-English Dictionary (London 1892; '
        'unmodified photomechanical facsimile). Internet Archive item '
        'EkdF_persian-english-dictionary-f.-steingass (CC0 1.0 Universal), independent of '
        'DSAL (CC BY-NC-ND). Romanized headword candidate TEI extraction by CrispFolio, '
        'marked needs_review.',
    source: 'https://archive.org/details/EkdF_persian-english-dictionary-f.-steingass',
    revision:
        'London 1892 IA CC0 1.0 TEI SHA-256 8e364c0f2a7e284bb2d12dee79bd7e2a8dcc0c4d8ad34f919022d13cfcb9d896',
    references: 'lexicon',
    notes: const [
      'Tier A CC0 1.0 scan witness, independent of the excluded DSAL CC BY-NC-ND 2.0 digital edition.',
      '27,217 romanized candidate entries with 97,543 segmented senses (18,282 multi-sense articles) and language origin tags; Persian-script headwords require column OCR. Every entry is marked needs_review.',
      'Generated TEI, candidate JSONL, and provenance metadata are mirrored under lexicons/a/steingass-1892-ocr/.',
    ],
  ),
  madeAt: _classicalLexicaPacks,
  madeSha256: '95bafc8f38c605a687bdea20e5137c5367f28cf3fcea173ae1460a4896e8d86a',
);

final _payneSmith1903Ocr = CatalogueEntry.made(
  8.9,
  () => PackInfo(
    id: 'payne-smith-1903-ocr',
    title: 'Payne Smith Compendious Syriac Dictionary · 1903 (OCR, needs review)',
    author: 'Jessie Payne Smith (Mrs. Margoliouth); Robert Payne Smith',
    edition: 'Oxford 1903 · IA Public Domain OCR, 12,704 candidate entries',
    language: 'syc',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'J. Payne Smith (Mrs. Margoliouth), A Compendious Syriac Dictionary founded upon the '
        'Thesaurus Syriacus of R. Payne Smith (Oxford: Clarendon Press, 1903). Internet '
        'Archive item ACompendiousSyriacDictionary (Public Domain), independent of ND uploads. '
        'Heuristic Unicode Syriac+English OCR candidate extraction by CrispFolio, marked '
        'needs_review.',
    source: 'https://archive.org/details/ACompendiousSyriacDictionary',
    revision:
        'Oxford 1903 IA Public Domain TEI SHA-256 ece45ef52233102538f397c1d90d55ebbf51f6227f99b0e05d6161d02e4ee9ff',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain scan witness (ACompendiousSyriacDictionary), independent of excluded CC BY-NC-ND uploads.',
      '12,704 Unicode Syriac+English candidate entries with 28,091 segmented senses (5,837 multi-sense articles, preserving Peal/Pael/Aphel stem divisions). Every entry is marked needs_review.',
      'Generated TEI, candidate JSONL, and provenance metadata are mirrored under lexicons/a/payne-smith-1903-ocr/.',
    ],
  ),
  madeAt: _classicalLexicaPacks,
  madeSha256: '1c32ee6d7d37e6b79991f9d3ef7a3c6ce62c506669c02ff502c4f93a56f6e5a1',
);

final _camenaTixier1607 = CatalogueEntry.made(
  4.3,
  () => PackInfo(
    id: 'camena-tixier-1607',
    title: 'Epithetorum Opus Absolutissimum (Ravisius Textor / Tixier, 1607)',
    author: 'Jean Tixier de Ravisi (Ioannes Ravisius Textor)',
    edition: 'Douai 1607 · CAMENA TEI (CC BY-SA 4.0) · 3,311 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Jean Tixier de Ravisi (Ioannes Ravisius Textor), Epithetorum Opus Absolutissimum '
        '(Douai: Jean Bogard, 1607). Digitized by CAMENA (Heidelberg University / '
        'University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/tixier.html',
    revision: 'CAMENA TEI SHA-256 4133c18c3f57f6e506930df0e5bb118d74d6540d8498a4114a8489afd867b971',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Complete A–Z Neo-Latin dictionary of classical poetic epithets, mythological names, and verse citations.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-tixier-1607/.',
    ],
  ),
  madeAt: _camenaWave2Packs,
  madeSha256: '26f0381a585fcf568572d9e2ab4ff13c3b1ed84efde969eb5b97aa475f765c6f',
);

final _camenaWeinrich1677 = CatalogueEntry.made(
  6.3,
  () => PackInfo(
    id: 'camena-weinrich-1677',
    title: 'Aerarium Poeticum · Latin–German Poetic Thesaurus (Weinrich, 1677)',
    author: 'Melchior Weinrich (ed. Joseph Clauder)',
    edition: 'Frankfurt 1677 · CAMENA TEI (CC BY-SA 4.0) · 6,769 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Melchior Weinrich, Aerarium Poeticum, ed. Joseph Clauder (Frankfurt am Main: '
        'Thomas Matthias Goetz Erben, 1677). Digitized by CAMENA (Heidelberg University / '
        'University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/weinrich.html',
    revision: 'CAMENA TEI SHA-256 977c38e602d773e4ebddc7c51996a59c23d577480c59d7c1581d10c0b11c7431',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Topical Latin–German poetic phrase and synonym thesaurus; 5,014 German glosses from section headings are indexed as searchable variant forms.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-weinrich-1677/.',
    ],
  ),
  madeAt: _camenaWave2Packs,
  madeSha256: 'f7e87d312c3b33af288b2a10db73dfcffdf498b9ef3db3145bad1a31f764f802',
);

final _camenaKoenig1678 = CatalogueEntry.made(
  9.6,
  () => PackInfo(
    id: 'camena-koenig-1678',
    title: 'Bibliotheca Vetus et Nova · Author Lexicon (König, 1678)',
    author: 'Georg Matthias König',
    edition: 'Altdorf 1678 · CAMENA TEI (CC BY-SA 4.0) · 21,349 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Georg Matthias König, Bibliotheca Vetus et Nova (Altdorf: Endter / Meyer, 1678). '
        'Digitized by CAMENA (Heidelberg University / University of Mannheim), XML archive '
        'by Neven Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. '
        'TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/koenig.html',
    revision: 'CAMENA TEI SHA-256 62e982b73ccf2d329138a58bd0b791f4939b320190c70b5684d46d101cfe4009',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Complete A–Z early modern bio-bibliographical lexicon of classical, patristic, medieval, Oriental, and humanist authors.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-koenig-1678/.',
    ],
  ),
  madeAt: _camenaWave2Packs,
  madeSha256: '2ae73c4b575dd6a1463e2ed2257766e7411a08db92bf81c2e03431d503fa4c5a',
);

final _camenaManutiusAdagia1603 = CatalogueEntry.made(
  7.5,
  () => PackInfo(
    id: 'camena-manutius-adagia-1603',
    title: 'Adagia Optimorum Utriusque Linguae Scriptorum (Erasmus / Manuzio, 1603)',
    author: 'Desiderius Erasmus; Paolo Manuzio',
    edition: 'Oberursel 1603 · CAMENA TEI (CC BY-SA 4.0) · 4,503 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Desiderius Erasmus and Paolo Manuzio, Adagia Optimorum Utriusque Linguae '
        'Scriptorum Omnia (Oberursel: Cornelius Sutor / Lazarus Zetzner, 1603). '
        'Digitized by CAMENA (Heidelberg University / University of Mannheim), XML archive '
        'by Neven Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. '
        'TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/manutius.html',
    revision: 'CAMENA TEI SHA-256 64c5a080e3700486cd577fb7842959745e4245a13e6831d8418bede00dd24d20',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Complete 14-part Renaissance dictionary of classical Latin and Greek proverbs and idioms; embedded CAMENA Greek Beta Code is decoded to NFC polytonic Unicode (3,804 entries with Greek).',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-manutius-adagia-1603/.',
    ],
  ),
  madeAt: _camenaWave2Packs,
  madeSha256: '0b3c9a5fd8f95e2171139dbdd7a6f69517c238ae934a98db8d3b83f57fe3bdef',
);

final _smithHall1871Ocr = CatalogueEntry.made(
  15.6,
  () => PackInfo(
    id: 'smith-hall-1871-ocr',
    title: 'Smith & Hall English–Latin Dictionary · 1871 (OCR, needs review)',
    author: 'William Smith; Theophilus D. Hall',
    edition: 'New York 1871 · IA Public Domain OCR, 9,765 candidate entries',
    language: 'en',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'William Smith & Theophilus D. Hall, A Copious and Critical English-Latin Dictionary '
        '(New York: Harper & Brothers, 1871). Internet Archive item copiouscriticale00smit '
        '(NOT_IN_COPYRIGHT). Heuristic OCR candidate TEI extraction by CrispFolio, marked '
        'needs_review.',
    source: 'https://archive.org/details/copiouscriticale00smit',
    revision:
        'New York 1871 IA Public Domain TEI SHA-256 fb3cc6f890e9e8f73647ae9c4cef0e24d4efa84e6744e408d3b60d63426bd7c8',
    references: 'lexicon',
    notes: const [
      'Tier A public-domain English–Latin lexicon (1,044 pp., IA NOT_IN_COPYRIGHT), complementing Latin→English Lewis & Short and Forcellini.',
      '9,765 candidate entries with 28,882 segmented senses (7,648 multi-sense articles); every entry is marked needs_review and retains its OCR line number.',
      'Generated TEI, candidate JSONL, and provenance metadata are mirrored under lexicons/a/smith-hall-1871-ocr/.',
    ],
  ),
  madeAt: _classicalLexicaWave2Packs,
  madeSha256: '624b89f7167496bd2f0f64f6ade39b2b2062d57ea7e7ea6d034671d46f80a058',
);

final _steingass1884Ocr = CatalogueEntry.made(
  10.2,
  () => PackInfo(
    id: 'steingass-1884-ocr',
    title: 'Steingass Student’s Arabic–English Dictionary · 1884 (OCR, needs review)',
    author: 'Francis Joseph Steingass',
    edition: 'London 1884 · IA PDM 1.0 OCR, 20,526 candidate entries',
    language: 'ar',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Francis Joseph Steingass, The Student’s Arabic-English Dictionary '
        '(London: W. H. Allen, 1884). Internet Archive item '
        'steingass-the-students-arabic-english-dictionary (Public Domain Mark 1.0). '
        'Heuristic Arabic+English OCR candidate TEI extraction by CrispFolio, marked needs_review.',
    source: 'https://archive.org/details/steingass-the-students-arabic-english-dictionary',
    revision:
        'London 1884 IA PDM 1.0 TEI SHA-256 2041b888417f0e30c3f91179f2d36f6a06acad409078ddee4c9b8879bf826f74',
    references: 'lexicon',
    notes: const [
      'Tier A PDM 1.0 scan witness preserving Arabic-script headwords alongside transliterations, verbal stems (II–X), and English glosses.',
      '20,526 Arabic-script candidate entries with 44,842 segmented senses (10,944 multi-sense articles); every entry is marked needs_review and retains its OCR line number.',
      'Generated TEI, candidate JSONL, and provenance metadata are mirrored under lexicons/a/steingass-1884-ocr/.',
    ],
  ),
  madeAt: _classicalLexicaWave2Packs,
  madeSha256: '222aa766c2dc6b9e1f57aa69c8d2ce68731f694043ab44c05ba2faccae3493c8',
);

final _kazimirski1860Ocr = CatalogueEntry.made(
  10.0,
  () => PackInfo(
    id: 'kazimirski-1860-ocr',
    title: 'Kazimirski Dictionnaire arabe–français · 1860 (2 vols., OCR, needs review)',
    author: 'Albert de Biberstein-Kazimirski',
    edition: 'Paris 1860 (2 vols.) · IA Public Domain OCR, 20,012 candidate entries',
    language: 'ar',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Albert de Biberstein-Kazimirski, Dictionnaire arabe-français '
        '(Paris: Maisonneuve, 1860, Vols. I–II). Internet Archive items '
        'dictionnairearab01bibeuoft and dictionnairearab02bibeuoft (NOT_IN_COPYRIGHT). '
        'Heuristic Arabic+French OCR candidate TEI extraction by CrispFolio, marked needs_review.',
    source: 'https://archive.org/details/dictionnairearab01bibeuoft',
    revision:
        'Paris 1860 2-vol IA Public Domain TEI SHA-256 e1cf25aec07133985a62f58a5176d6168c135c1a7334f73060452490269e0c9b',
    references: 'lexicon',
    notes: const [
      'Tier A complete 2-volume public-domain Arabic–French lexicon (IA NOT_IN_COPYRIGHT), independent of BnF Gallica commercial terms and BSB MDZ NoC-NC.',
      '20,012 Arabic-script candidate entries with 35,106 segmented senses (6,849 multi-sense articles, numbered French senses and verb forms); paragraphs lacking Arabic script in IA DjVu await dedicated column OCR. Every entry is marked needs_review.',
      'Generated TEI, candidate JSONL, and provenance metadata are mirrored under lexicons/a/kazimirski-1860-ocr/.',
    ],
  ),
  madeAt: _classicalLexicaWave2Packs,
  madeSha256: 'd1b2c9f728d54ed68d352aafdf342003d4f671622945be42c597efcc66bd2410',
);

final _camenaTeissier1686 = CatalogueEntry.made(
  3.6,
  () => PackInfo(
    id: 'camena-teissier-1686',
    title: 'Catalogus Auctorum qui Librorum Catalogos scriptis consignarunt (Teissier, 1686)',
    author: 'Antoine Teissier',
    edition: 'Geneva 1686–1705 · CAMENA TEI (CC BY-SA 4.0) · 5,315 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Antoine Teissier, Catalogus Auctorum qui Librorum Catalogos, Indices, Bibliothecas, '
        'Virorum Litteratorum Elogia, Vitas, aut Orationes Funebres scriptis consignarunt '
        '(Geneva: Samuel De Tournes, 1686–1705). Digitized by CAMENA (Heidelberg University / '
        'University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/teissier.html',
    revision: 'CAMENA TEI SHA-256 d7f80fe9e72efcd87faf12454762031ded63b339cb250230bfa9daf4a482fab9',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Complete A–Z early modern bibliographical lexicon of cataloguers, biographers, and library indices.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-teissier-1686/.',
    ],
  ),
  madeAt: _camenaWave3Packs,
  madeSha256: '41bf70214e5cd851f7b6b14adefdc76417a52ab866f20f56c3d25fc0bc31e3f9',
);

final _camenaAlegambe1643 = CatalogueEntry.made(
  3.4,
  () => PackInfo(
    id: 'camena-alegambe-1643',
    title: 'Bibliotheca Scriptorum Societatis Iesu (Alegambe, 1643)',
    author: 'Philippe Alegambe SJ',
    edition: 'Antwerp 1643 · CAMENA TEI (CC BY-SA 4.0) · 1,686 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Philippe Alegambe SJ, Bibliotheca Scriptorum Societatis Iesu (Antwerp: Joannes '
        'Meursius, 1643). Digitized by CAMENA (Heidelberg University / University of '
        'Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/alegambe.html',
    revision: 'CAMENA TEI SHA-256 afe2040be171437f012608af1dc1fd39897ed7ebc1d0a89375a16ab0cb448cd7',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'A–Z bio-bibliographical lexicon of Jesuit theologians, philosophers, scientists, and humanist writers.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-alegambe-1643/.',
    ],
  ),
  madeAt: _camenaWave3Packs,
  madeSha256: '8535e626dcb07e4ab9cf3cd99a1fab70286ded150fff767d63ffa23d0bab5d9e',
);

final _camenaLycosthenes1602 = CatalogueEntry.made(
  2.9,
  () => PackInfo(
    id: 'camena-lycosthenes-1602',
    title: 'Apophthegmata ex Probatis Graecae Latinaeque Linguae Scriptoribus (Lycosthenes, 1602)',
    author: 'Conrad Lycosthenes (Konrad Wolffhart)',
    edition: 'Geneva 1602 · CAMENA TEI (CC BY-SA 4.0) · 668 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Conrad Lycosthenes, Apophthegmata ex Probatis Graecae Latinaeque Linguae Scriptoribus '
        '(Geneva: Iacobus Stoer, 1602). Digitized by CAMENA (Heidelberg University / '
        'University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/lycosthenes.html',
    revision: 'CAMENA TEI SHA-256 7bcb88f3c3e6fef7fbe8746840ca11a7811f650a7d5f00d4fbd023dc6645a7bd',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Complete A–Z topical encyclopedia of classical Greek and Latin apophthegms (loci communes); embedded CAMENA Greek Beta Code is decoded to NFC polytonic Unicode.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-lycosthenes-1602/.',
    ],
  ),
  madeAt: _camenaWave3Packs,
  madeSha256: '24050f54e694f151d779488fa0ab486a64d79822fd23a72dc56666e1ec6ed5fb',
);

final _camenaPenaLobel1571 = CatalogueEntry.made(
  2.4,
  () => PackInfo(
    id: 'camena-pena-lobel-1571',
    title: 'Stirpium Adversaria Nova · Botanical Lexicon (Pena & L’Obel, 1571)',
    author: 'Pierre Pena; Matthias de L’Obel',
    edition: 'London 1571 · CAMENA TEI (CC BY-SA 4.0) · 1,248 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Pierre Pena and Matthias de L’Obel, Stirpium Adversaria Nova (London: Thomas '
        'Purfoot, 1571). Digitized by CAMENA (Heidelberg University / University of '
        'Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/pena.html',
    revision: 'CAMENA TEI SHA-256 bb6b12d46b0359528c492e64084d8e7cb9081a25bfbf9d106cec348f5a8625f5',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Renaissance botanical and pharmacological Latin/Greek plant encyclopedia referencing Dioscorides and classical naturalists; embedded CAMENA Greek Beta Code is decoded to NFC polytonic Unicode (345 entries with Greek).',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-pena-lobel-1571/.',
    ],
  ),
  madeAt: _camenaWave4Packs,
  madeSha256: 'bbe4f194c282046f811b00a57987ec51b5055b992bb1a53467438a9a6b23e718',
);

final _camenaGiovio1596 = CatalogueEntry.made(
  1.8,
  () => PackInfo(
    id: 'camena-giovio-1596',
    title: 'Elogia Virorum Illustrium (Paolo Giovio, 1596)',
    author: 'Paolo Giovio (Paulus Iovius)',
    edition: 'Basel 1596 · CAMENA TEI (CC BY-SA 4.0) · 813 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Paolo Giovio, Elogia Virorum Bellica Virtute et Litteris Illustrium (Basel: '
        'Petrus Perna, 1596). Digitized by CAMENA (Heidelberg University / University of '
        'Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/giovio.html',
    revision: 'CAMENA TEI SHA-256 5501001b2cf8bdc3dc45b2fe2b4aa303a1f26e9565a6cfb22cdb14a74ddbab13',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Renaissance biographical lexicon and verse elogia of scholars, philosophers, poets, and military leaders.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-giovio-1596/.',
    ],
  ),
  madeAt: _camenaWave4Packs,
  madeSha256: '5342c422a1b8bc78e9c04d65fbc582588ca6af683940261e9975a61878df96c5',
);

final _camenaLycosthenesParabolae1602 = CatalogueEntry.made(
  0.6,
  () => PackInfo(
    id: 'camena-lycosthenes-parabolae-1602',
    title: 'Parabolae sive Similitudines (Erasmus / Lycosthenes, 1602)',
    author: 'Desiderius Erasmus; Conrad Lycosthenes',
    edition: 'Geneva 1602 · CAMENA TEI (CC BY-SA 4.0) · 402 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Desiderius Erasmus and Conrad Lycosthenes, Parabolae sive Similitudines '
        '(Geneva: Iacobus Stoer, 1602). Digitized by CAMENA (Heidelberg University / '
        'University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/lycosthenes.html',
    revision: 'CAMENA TEI SHA-256 523707be8cf8027f0028c61494fc775e9bd61e0880aab272abf09fdde9c2ee61',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'A–Z topical encyclopedia of classical similes and comparisons gathered from Plutarch, Seneca, Pliny, and Aristotle by Erasmus and arranged alphabetically by Lycosthenes.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-lycosthenes-parabolae-1602/.',
    ],
  ),
  madeAt: _camenaWave4Packs,
  madeSha256: 'fbbd06b6f054ecd6963e4d4b146e818f4be2ef62550199f9b57223b4cff2156b',
);

final _camenaRossi1645 = CatalogueEntry.made(
  2.2,
  () => PackInfo(
    id: 'camena-rossi-1645',
    title: 'Pinacotheca Imaginum Illustrium (Gian Vittorio Rossi, 1645)',
    author: 'Gian Vittorio Rossi (Ianus Nicius Erythraeus)',
    edition: 'Amsterdam 1645 · CAMENA TEI (CC BY-SA 4.0) · 306 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Gian Vittorio Rossi (Ianus Nicius Erythraeus), Pinacotheca Imaginum Illustrium '
        '(Amsterdam: Jodocus Kalcovius, 1645). Digitized by CAMENA (Heidelberg University / '
        'University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/rossi.html',
    revision: 'CAMENA TEI SHA-256 1477329ababca91f1fa270f723115c1af97c1963c5c821adcdd6d07173b89fa8',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Three-part biographical lexicon of 16th- and 17th-century European scholars, jurists, poets, and theologians.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-rossi-1645/.',
    ],
  ),
  madeAt: _camenaWave4Packs,
  madeSha256: 'df09582e74fe37067fbc37face45c932abe1ff6982783cbd7a512766e6a3105d',
);

final _camenaLonitzer1551 = CatalogueEntry.made(
  0.6,
  () => PackInfo(
    id: 'camena-lonitzer-1551',
    title: 'Naturalis Historiae Opus Novum · Herbal & Naturalia (Lonitzer, 1551)',
    author: 'Adam Lonitzer (Adamus Lonicerus)',
    edition: 'Frankfurt 1551 · CAMENA TEI (CC BY-SA 4.0) · 168 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Adam Lonitzer, Naturalis Historiae Opus Novum (Frankfurt am Main: Christian '
        'Egenolph, 1551). Digitized by CAMENA (Heidelberg University / University of '
        'Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/lonitzer.html',
    revision: 'CAMENA TEI SHA-256 d545d8884c31d9ab7fc288aeafa35981ad5c398b32ce1a80886fd4e6cfc512ad',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Early modern Latin herbal and natural-history reference lexicon covering trees, plants, and medicinal properties (37 entries with decoded polytonic Greek).',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-lonitzer-1551/.',
    ],
  ),
  madeAt: _camenaWave4Packs,
  madeSha256: '3483f483ea05f8ac549c353adad6a4ffe332822280d8324abd8ce98d94d828f8',
);

final _camenaCartari1581 = CatalogueEntry.made(
  1.2,
  () => PackInfo(
    id: 'camena-cartari-1581',
    title: 'Imagines Deorum qui ab Antiquis Colebantur (Cartari, 1581)',
    author: 'Vincenzo Cartari (tr. Antoine du Verdier)',
    edition: 'Lyon 1581 · CAMENA TEI (CC BY-SA 4.0) · 58 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Vincenzo Cartari, Imagines Deorum qui ab Antiquis Colebantur (Lyon: Barthélemy '
        'Honorat, 1581). Digitized by CAMENA (Heidelberg University / University of '
        'Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/cartari.html',
    revision: 'CAMENA TEI SHA-256 3b80c28bb8a8ea04801e3c112725cc8b2e57fbbbd6a581dc7bc04530acf0e172',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Renaissance mythographical reference encyclopedia on classical deities, rites, and iconography (25 entries with decoded polytonic Greek).',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-cartari-1581/.',
    ],
  ),
  madeAt: _camenaWave4Packs,
  madeSha256: '3bbf1f7d777f25c5dc5c2dd4d9a464a5b013611ccf1ac0ee497731de2d1654c8',
);

final _camenaDupuy1634 = CatalogueEntry.made(
  4.6,
  () => PackInfo(
    id: 'camena-dupuy-1634',
    title: 'Nominum Propriorum Index (Dupuy / de Thou, 1634)',
    author: 'Jacques Dupuy (Iacobus Puteanus)',
    edition: 'Geneva 1634 · CAMENA TEI (CC BY-SA 4.0) · 17,886 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Jacques Dupuy (Iacobus Puteanus), Nominum Propriorum Virorum, Mulierum, Populorum '
        'quae in Jacobi Augusti Thuani Historiis leguntur Index (Geneva: Petrus Aubert, 1634). '
        'Digitized by CAMENA (Heidelberg University / University of Mannheim), XML archive by '
        'Neven Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. '
        'TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/dupuy.html',
    revision: 'CAMENA TEI SHA-256 55f8ec13696ba458f469361c2bc6b950c3689f6d84e10f04e2a27cdbbb18cf30',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Comprehensive A–Z Neo-Latin to vernacular historical onomasticon of personal, ethnic, and geographic names from Jacques-Auguste de Thou’s Historiae.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-dupuy-1634/.',
    ],
  ),
  madeAt: _camenaWave5Packs,
  madeSha256: 'bb42c3317c7af609b9eaed57700840d68988db311c5babb159b7b7858a4d9fe1',
);

final _camenaPexenfelderJuridica1704 = CatalogueEntry.made(
  0.5,
  () => PackInfo(
    id: 'camena-pexenfelder-juridica-1704',
    title: 'Apparatus Eruditionis · Juridica Vocabula (Pexenfelder, 1704)',
    author: 'Michael Pexenfelder, SJ',
    edition: 'Sulzbach 1704 · CAMENA TEI (CC BY-SA 4.0) · 1,118 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Michael Pexenfelder, SJ, Apparatus Eruditionis tam Rerum quam Verborum — Juridica '
        'Vocabula (Sulzbach: Martin Endter, 1704). Digitized by CAMENA (Heidelberg University / '
        'University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/pexen/',
    revision: 'CAMENA TEI SHA-256 d9ed9eeff9e7d891ef73341bcdae04bdd6075e292f27d34d6b6d72406f59d44a',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'A–Z Latin–German legal glossary from the appendix to Michael Pexenfelder’s Apparatus Eruditionis.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-pexenfelder-juridica-1704/.',
    ],
  ),
  madeAt: _camenaWave5Packs,
  madeSha256: 'd571c5ec86e6ca981def0158dc6a1875e4e64299715f91c7e661a27874c572cd',
);

final _camenaPexenfelderDeLa1704 = CatalogueEntry.made(
  1.3,
  () => PackInfo(
    id: 'camena-pexenfelder-de-la-1704',
    title: 'Apparatus Eruditionis · Index Germanico-Latinus (Pexenfelder, 1704)',
    author: 'Michael Pexenfelder, SJ',
    edition: 'Sulzbach 1704 · CAMENA TEI (CC BY-SA 4.0) · 3,686 entries',
    language: 'de',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Michael Pexenfelder, SJ, Apparatus Eruditionis tam Rerum quam Verborum — Index V. '
        'Germanico-Latinus (Sulzbach: Martin Endter, 1704). Digitized by CAMENA (Heidelberg '
        'University / University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/pexen/',
    revision: 'CAMENA TEI SHA-256 72a015e7c0bc030e7b8041f33fc3b9ce195912e9655fc737bd1be185363f9701',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'A–Z Early New High German to Latin vocabulary from Index V of Michael Pexenfelder’s Apparatus Eruditionis.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-pexenfelder-de-la-1704/.',
    ],
  ),
  madeAt: _camenaWave5Packs,
  madeSha256: '055a6453a7aa0b2d089252f4330cbc311fa66f857c12c29ea3ac7a16d279ee0c',
);

final _camenaLauterbachCompendium = CatalogueEntry.made(
  2.3,
  () => PackInfo(
    id: 'camena-lauterbach-compendium',
    title: 'Compendium Juris (Wolfgang Adam Lauterbach, c. 1697)',
    author: 'Wolfgang Adam Lauterbach (ed. Johann Jacob Schütz)',
    edition: 'Tübingen & Frankfurt c. 1697 · CAMENA TEI (CC BY-SA 4.0) · 370 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Wolfgang Adam Lauterbach, Compendium Juris (ed. Johann Jacob Schütz; Tübingen, '
        'Frankfurt am Main & Leipzig: Johann Georg Cotta / E. & J. R. Thurn, not before 1697). '
        'Digitized by CAMENA (Heidelberg University / University of Mannheim), XML archive by '
        'Neven Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. '
        'TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/lauterbach.html',
    revision: 'CAMENA TEI SHA-256 5f7316f7281fe56f9fc8227a83eb204e6867002dc5c45aaa1561e3af1b68f3ad',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Systematic Roman-law reference compendium covering Digest/Pandect Books I–L with legal definitions and citations (84 entries with decoded polytonic Greek).',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-lauterbach-compendium/.',
    ],
  ),
  madeAt: _camenaWave5Packs,
  madeSha256: '6a9e967a173da1a329f1a535b27bdc2c8b433e8e3a6ffdc30b613d9dcea57a9f',
);

final _camenaLotichius1625 = CatalogueEntry.made(
  1.0,
  () => PackInfo(
    id: 'camena-lotichius-1625',
    title: 'Bibliotheca Poetica (Johann Peter Lotichius, 1625–1628)',
    author: 'Johann Peter Lotichius',
    edition: 'Frankfurt 1625–1628 · CAMENA TEI (CC BY-SA 4.0) · 202 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Johann Peter Lotichius, Bibliotheca Poetica, Partes I–IV (Frankfurt am Main: Lucas '
        'Jennisius, 1625–1628). Digitized by CAMENA (Heidelberg University / University of '
        'Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/lotichius.html',
    revision: 'CAMENA TEI SHA-256 1e87d48f1847521b338e8b1cb9fb09d99959d4a78aa2e7dfec86981494e0180b',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Four-part biographical lexicon of classical Greek, Roman, and Renaissance Neo-Latin poets (Part 1 XML contains Parts I, II, and the Poetriae appendix; epistolary appendix omitted).',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-lotichius-1625/.',
    ],
  ),
  madeAt: _camenaWave5Packs,
  madeSha256: '2debac1f8db03ddb9a06736388863163ba7deaabd343111f637a191ab78a7e02',
);

final _camenaBeze1580 = CatalogueEntry.made(
  0.2,
  () => PackInfo(
    id: 'camena-beze-1580',
    title: 'Icones Virorum Doctrina Simul et Pietate Illustrium (Théodore de Bèze, 1580)',
    author: 'Théodore de Bèze',
    edition: 'Geneva 1580 · CAMENA TEI (CC BY-SA 4.0) · 130 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Théodore de Bèze, Icones, id est Verae Imagines Virorum Doctrina Simul et Pietate '
        'Illustrium, quibus adiectae sunt nonnullae picturae quas Emblemata vocant (Geneva: '
        'Joannes Laonius, 1580). Digitized by CAMENA (Heidelberg University / University of '
        'Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/beze.html',
    revision: 'CAMENA TEI SHA-256 e71ddc65e3950dcd8dd1196178740a0d884992bbbd9ba5626476faac57b1dbdd',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Renaissance biographical gallery of European humanists and Reformers together with 44 Latin moral emblems.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-beze-1580/.',
    ],
  ),
  madeAt: _camenaWave5Packs,
  madeSha256: 'c2beed15537395caf0909bf94fbfdea4ee28e146f2fbb8035c97e6b11f63ef65',
);

final _camenaReusner1719 = CatalogueEntry.made(
  0.1,
  () => PackInfo(
    id: 'camena-reusner-1719',
    title: 'Icones sive Imagines Virorum Literis Illustrium (Nicolaus Reusner, 1719)',
    author: 'Nicolaus Reusner',
    edition: 'Frankfurt 1719 · CAMENA TEI (CC BY-SA 4.0) · 90 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Nicolaus Reusner, Icones sive Imagines Virorum Literis Illustrium (Frankfurt am Main: '
        'Balthasar Diehl, 1719). Digitized by CAMENA (Heidelberg University / University of '
        'Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/reusner.html',
    revision: 'CAMENA TEI SHA-256 e74f65510572762d4b0cebf3224a0993a1c566c210097f5d431b7a60934f3940',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'A–Z biographical gallery of 90 German Renaissance scholars, jurists, physicians, and theologians.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-reusner-1719/.',
    ],
  ),
  madeAt: _camenaWave5Packs,
  madeSha256: '22b1d2a130cc860ade1cc9f55b2956d10ca4ef746aa26d1fc76280cae5ffa2a2',
);

final _sen1841Ocr = CatalogueEntry.made(
  2.7,
  () => PackInfo(
    id: 'sen-1841-ocr',
    title: 'Ramdhun Sen Persian–English Dictionary · 1841 (column OCR, needs review)',
    author: 'Ramdhun Sen',
    edition: 'Calcutta 1841 · IA PDM 1.0 fas+eng column OCR, 6,886 candidate entries',
    language: 'fa',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Ramdhun Sen, A Dictionary in Persian and English (Calcutta: Baptist Mission Press, '
        '2nd ed. 1841). Internet Archive item bub_gb_3T1bAAAAQAAJ (Public Domain Mark 1.0). '
        '2-column Tesseract fas+eng OCR candidate TEI extraction by CrispFolio, marked needs_review.',
    source: 'https://archive.org/details/bub_gb_3T1bAAAAQAAJ',
    revision:
        'Calcutta 1841 238-pp IA PDM 1.0 column OCR TEI SHA-256 0b51e1baaf71bf4eaed659f8c393d9dd0e70fa30449fef641429ea2d3be535d9',
    references: 'lexicon',
    notes: const [
      'Tier A PDM 1.0 full-volume Persian-script -> English dictionary recovered via sharded 2-column Tesseract fas+eng OCR (58,204 Persian + 367,299 Latin chars across 238 pages, vs. 0 Persian chars in IA DjVu).',
      '6,886 Persian-script candidate entries with 8,945 segmented senses (1,481 multi-sense articles); every entry is marked needs_review and retains exact PDF page, column, and line provenance.',
      'Raw page OCR JSONL, TEI XML, candidate JSONL, and provenance metadata are mirrored under lexicons/a/sen-1841-ocr/.',
    ],
  ),
  madeAt: _multiscriptOcrPacks,
  madeSha256: '0f1e95f40ec257707cfc98341aba524263736223edb06916b0f9ee42ee4048f0',
);

final _barb1886Ocr = CatalogueEntry.made(
  0.7,
  () => PackInfo(
    id: 'barb-1886-ocr',
    title: 'Barb Persisch–Deutsches Glossar · 1886 (column OCR, needs review)',
    author: 'Heinrich Alfred Barb',
    edition: 'Vienna 1886 · IA PDM 1.0 deu+frk column OCR, 2,139 candidate entries',
    language: 'fa',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Heinrich Alfred Barb, Persisch-deutsches Glossar zum Transcriptions-Lesebuch der '
        'persischen Sprache (Vienna 1886). Internet Archive item bub_gb_2PlBAAAAYAAJ '
        '(Public Domain Mark 1.0). 2-column Tesseract deu+frk OCR candidate TEI extraction by '
        'CrispFolio, marked needs_review.',
    source: 'https://archive.org/details/bub_gb_2PlBAAAAYAAJ',
    revision:
        'Vienna 1886 112-pp IA PDM 1.0 column OCR TEI SHA-256 62640616a29f2962ab1416febba557cd3fe7ee3067f4c9a7b916381503fdf4e0',
    references: 'lexicon',
    notes: const [
      'Tier A PDM 1.0 romanized Persian -> German glossary recovered via 2-column Tesseract deu+frk OCR across all 112 pages.',
      '2,139 candidate entries with 2,675 segmented senses (380 multi-sense articles); every entry is marked needs_review and retains exact PDF page, column, and line provenance.',
      'Raw page OCR JSONL, TEI XML, candidate JSONL, and provenance metadata are mirrored under lexicons/a/barb-1886-ocr/.',
    ],
  ),
  madeAt: _multiscriptOcrPacks,
  madeSha256: 'f49b7cd436fadb7ff25f89b86e1a167226364443563f5b505776bb32af7e07f2',
);

final _wahrmund1870Ocr = CatalogueEntry.made(
  3.7,
  () => PackInfo(
    id: 'wahrmund-1870-ocr',
    title: 'Wahrmund Deutsch–Neuarabisches Handwörterbuch · 1870 (column OCR, needs review)',
    author: 'Adolf Wahrmund',
    edition:
        'Giessen 1870 (Vol. II, de→ar) · IA PDM 1.0 frk+deu+ara column OCR, 2,921 candidate entries',
    language: 'de',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Adolf Wahrmund, Handwörterbuch der deutschen und neu-arabischen Sprache, Band II: '
        'Deutsch-neuarabischer Theil (Giessen: J. Ricker, 1870). Internet Archive item '
        'bub_gb_-xJRAAAAcAAJ (Public Domain Mark 1.0). 2-column Tesseract frk+deu+ara OCR '
        'candidate TEI extraction by CrispFolio, marked needs_review.',
    source: 'https://archive.org/details/bub_gb_-xJRAAAAcAAJ',
    revision:
        'Giessen 1870 586-pp IA PDM 1.0 column OCR TEI SHA-256 01f351a5e3e92cf5abfb4ed0cade796add7fdb2a63490a753e33eb588cbf41e6',
    references: 'lexicon',
    notes: const [
      'Tier A PDM 1.0 full-volume German -> Arabic dictionary recovered via sharded 2-column Tesseract frk+deu+ara OCR (158,283 Arabic + 711,545 German/Latin chars across 586 pages).',
      '2,921 POS-tagged German -> Arabic candidate entries with 16,876 segmented senses (2,474 multi-sense articles); every entry is marked needs_review and retains exact PDF page, column, and line provenance.',
      'Raw page OCR JSONL, TEI XML, candidate JSONL, and provenance metadata are mirrored under lexicons/a/wahrmund-1870-ocr/.',
    ],
  ),
  madeAt: _multiscriptOcrPacks,
  madeSha256: 'd032785b58d026de995a0c01dd63ca9fb9b0d558d04bc0c75a6ef3d426f4571b',
);

final _camenaJuniusAppendix1606 = CatalogueEntry.made(
  0.6,
  () => PackInfo(
    id: 'camena-junius-appendix-1606',
    title: 'Nomenclator · Greek–Latin Topical Appendix (Junius, 1606)',
    author: 'Hadrianus Junius',
    edition: 'Paris 1606 · CAMENA TEI (CC BY-SA 4.0) · 2,297 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Hadrianus Junius, Nomenclator octilinguis — Greek–Latin Appendix (Paris: David '
        'Douceur, 1606). Digitized by CAMENA (Heidelberg University / University of Mannheim), '
        'XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/junus.html',
    revision: 'CAMENA TEI SHA-256 93797dad08102a37bd1236e3b904bf0621a24446ac960ee92c774e3bab4ad778',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Topical Latin–Greek bilingual glossary (51 chapters) from the appendix to Hadrianus Junius’s 1606 Nomenclator; 2,324 polytonic Greek equivalents are decoded from Beta Code and indexed as searchable variants.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-junius-appendix-1606/.',
    ],
  ),
  madeAt: _camenaWave6Packs,
  madeSha256: '154a3415969de6333e7afab1cdff2962445cd3ef06685ba3126005a2f49fffb2',
);

final _camenaKahlAppendix1612 = CatalogueEntry.made(
  0.9,
  () => PackInfo(
    id: 'camena-kahl-appendix-1612',
    title: 'Lexicon Iuridicum · Formulae Antiquae & De Verbis Feudalibus (Kahl, 1612)',
    author: 'Johann Kahl (Johannes Calvinus); François Hotman; Jacques Cujas',
    edition: 'Geneva 1612 · CAMENA TEI (CC BY-SA 4.0) · 459 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Johann Kahl (Johannes Calvinus), Lexicon Iuridicum — Formulae Antiquae Populi Romani '
        '& De Verbis Feudalibus (Geneva: Matthaeus Berjon, 1612). Digitized by CAMENA '
        '(Heidelberg University / University of Mannheim), XML archive by Neven Jovanović, '
        'CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/kahl.html',
    revision: 'CAMENA TEI SHA-256 dd3d98181515c66e01b19817004a4819a052ec2c62434d71598febf4b3abda83',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Combines the Formulae Antiquae Populi Romani, ancient Roman statutory/Twelve Tables formulae, and the A–Z De Verbis Feudalibus glossary (Hotman, Cujas, Vulteius) appended to Kahl’s Lexicon Iuridicum.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-kahl-appendix-1612/.',
    ],
  ),
  madeAt: _camenaWave6Packs,
  madeSha256: '51dc1c5518c5a0b394a4205f0719694f1369caf7309da2c78a3f925d50e4dcc9',
);

final _camenaJonston1650 = CatalogueEntry.made(
  5.2,
  () => PackInfo(
    id: 'camena-jonston-1650',
    title: 'Historia Naturalis · Zoological Encyclopedia (Jonston, 1650–1653)',
    author: 'Johannes Jonston',
    edition: 'Frankfurt 1650–1653 · CAMENA TEI (CC BY-SA 4.0) · 746 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Johannes Jonston, Historiae Naturalis Libri (De Piscibus et Cetis, De Exanguibus '
        'Aquaticis, De Avibus, De Quadrupedibus, De Insectis, De Serpentibus et Draconibus; '
        'Frankfurt am Main: Matthias Merian Erben, 1650–1653). Digitized by CAMENA (Heidelberg '
        'University / University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/jonston.html',
    revision: 'CAMENA TEI SHA-256 0c89495d9e39876af53bca2e32de773fa49ad257bc782d7f171fd0c12c6662c4',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Five-volume early modern zoological encyclopedia covering fishes, aquatic invertebrates, birds, quadrupeds, insects, and reptiles (432 articles with decoded polytonic Greek).',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-jonston-1650/.',
    ],
  ),
  madeAt: _camenaWave6Packs,
  madeSha256: 'bfc6e546dcc6b8ce4be38d5b6e7e05aea1fbac90e18a58be5eb0b31c2070e8dc',
);

final _camenaSjPrivilegia1615 = CatalogueEntry.made(
  0.2,
  () => PackInfo(
    id: 'camena-sj-privilegia-1615',
    title: 'Compendium Privilegiorum et Gratiarum Societatis Iesu (1615)',
    author: 'Societas Iesu (Collegium Romanum)',
    edition: 'Rome 1615 · CAMENA TEI (CC BY-SA 4.0) · 119 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Compendium Privilegiorum et Gratiarum Societatis Iesu (Rome: Collegium Romanum, 1615). '
        'Digitized by CAMENA (Heidelberg University / University of Mannheim), XML archive by '
        'Neven Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. '
        'TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/societasjesu/',
    revision: 'CAMENA TEI SHA-256 98ff95d9904ccff406f1522570fb76907f4ba527988d479686a40749304677e2',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'A–Z canon-law and ecclesiastical-privilege reference dictionary (Absolutio through Vota).',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-sj-privilegia-1615/.',
    ],
  ),
  madeAt: _camenaWave6Packs,
  madeSha256: '26824a1f4201712b1f79f498e4433f5943bb532617f262f83256311d4bb5de30',
);

final _camenaBartholin1660 = CatalogueEntry.made(
  0.9,
  () => PackInfo(
    id: 'camena-bartholin-1660',
    title: 'Anatomia Reformata · Anatomical Reference (Bartholin, 1660)',
    author: 'Thomas Bartholin; Caspar Bartholin',
    edition: 'The Hague 1660 · CAMENA TEI (CC BY-SA 4.0) · 177 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Thomas Bartholin, Anatomia ex Caspari Bartholini Parentis Institutionibus omniumque '
        'recentiorum et propriis observationibus tertium ad sanguinis circulationem reformata '
        '(The Hague: Adriaen Vlacq, 1660). Digitized by CAMENA (Heidelberg University / '
        'University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 '
        'https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/bartholin/',
    revision: 'CAMENA TEI SHA-256 3adea02f6aeb09e0e91c5e9c2bb25ac4f8818dc418bd1cdcffd121bd78434884',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Comprehensive early modern Latin anatomical reference covering organs, muscles, vessels, nerves, and lymphatic circulation (plate captions omitted).',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-bartholin-1660/.',
    ],
  ),
  madeAt: _camenaWave6Packs,
  madeSha256: '189fe62a109924604ba2a664f54e63e708691992ad1c41f02669fbd04913ef93',
);

final _camenaPexenfelderApparatus1670 = CatalogueEntry.made(
  1.9,
  () => PackInfo(
    id: 'camena-pexenfelder-apparatus-1670',
    title: 'Apparatus Eruditionis tam Rerum quam Verborum (Pexenfelder, 1670)',
    author: 'Michael Pexenfelder, SJ',
    edition: 'Nuremberg 1670 · CAMENA TEI (CC BY-SA 4.0) · 101 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Michael Pexenfelder, SJ, Apparatus Eruditionis tam Rerum quam Verborum per Omnes '
        'Artes et Scientias (Nuremberg: Michael & Johann Friedrich Endter, 1670). Digitized '
        'by CAMENA (Heidelberg University / University of Mannheim), XML archive by Neven '
        'Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. '
        'TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/pexen/',
    revision: 'CAMENA TEI SHA-256 b6266b048aafb4c61939308ee820fdf4cf4875a05b09bc020c85c40fcbe3667c',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Topical 101-chapter Baroque encyclopedia of arts, sciences, natural history, geography, law, and emblems.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-pexenfelder-apparatus-1670/.',
    ],
  ),
  madeAt: _camenaWave6Packs,
  madeSha256: 'ca4e74d65b0c4e8e147b2604d83ebc3187925596bceddb1c7f577dfe28a61c25',
);

final _camenaZwinger1724 = CatalogueEntry.made(
  2.4,
  () => PackInfo(
    id: 'camena-zwinger-1724',
    title: 'Compendium Medicinae Universae (Theodor Zwinger, 1724)',
    author: 'Theodor Zwinger',
    edition: 'Basel 1724 · CAMENA TEI (CC BY-SA 4.0) · 98 entries',
    language: 'la',
    licence: Licence.parse('CC-BY-SA-4.0'),
    attribution:
        'Theodor Zwinger, Compendium Medicinae Universae (Basel: E. & J. R. Thurnisius, 1724). '
        'Digitized by CAMENA (Heidelberg University / University of Mannheim), XML archive by '
        'Neven Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. '
        'TEI dictionary conversion by CrispFolio.',
    source: 'https://mateo.uni-mannheim.de/camenaref/zwinger/',
    revision: 'CAMENA TEI SHA-256 6d125ac13999c1b6480d62ac7ef4f7adad6ca15a644227944be90c1415622c0f',
    references: 'lexicon',
    notes: const [
      'Tier B CC BY-SA 4.0: download-only, omitted from store builds.',
      'Early modern medical, chemical, pharmacological, and pathological reference encyclopedia with decoded polytonic Greek terminology.',
      'Source TEI XML and metadata are mirrored under lexicons/b/camena-zwinger-1724/.',
    ],
  ),
  madeAt: _camenaWave6Packs,
  madeSha256: 'cf03277e40e3e61d96fbb78727f462e77243d2587f5a5d0bbfb5259f3279a759',
);

final _freytag1837Ocr = CatalogueEntry.made(
  7.0,
  () => PackInfo(
    id: 'freytag-1837-ocr',
    title: 'Freytag Lexicon Arabico-Latinum · 1837 (column OCR, needs review)',
    author: 'Georg Wilhelm Freytag',
    edition: 'Halle 1837 (ar→la) · IA PDM 1.0 ara+lat column OCR, 7,836 candidate entries',
    language: 'ar',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Georg Wilhelm Freytag, Lexicon Arabico-Latinum ex opere suo maiore in usum tironum '
        'excerptum (Halle: C. A. Schwetschke, 1837). Internet Archive item bub_gb_4QRaHXuTzAUC '
        '(Public Domain Mark 1.0). 2-column Tesseract ara+lat OCR candidate TEI extraction by '
        'CrispFolio, marked needs_review.',
    source: 'https://archive.org/details/bub_gb_4QRaHXuTzAUC',
    revision:
        'Halle 1837 707-pp IA PDM 1.0 column OCR TEI SHA-256 8c321836af923130c7b6f3c0341429b26be0e449a5be84c47538d9a3dbbcfa7a',
    references: 'lexicon',
    notes: const [
      'Tier A PDM 1.0 complete 1-volume abridged Arabic -> Latin lexicon recovered via sharded 2-column Tesseract ara+lat OCR (97,142 Arabic + 1,450,404 Latin chars across 707 pages).',
      '7,836 Arabic-script candidate entries with 19,947 segmented senses (5,161 multi-sense articles); every entry is marked needs_review and retains exact PDF page, column, and line provenance.',
      'Raw page OCR JSONL, TEI XML, candidate JSONL, and provenance metadata are mirrored under lexicons/a/freytag-1837-ocr/.',
    ],
  ),
  madeAt: _multiscriptOcrBatch2Packs,
  madeSha256: '4864b76be4b333f6e95cf07d0cffac184f805323a92a69cfa75b4937797a5226',
);

final _wahrmund1887ArDeOcr = CatalogueEntry.made(
  11.2,
  () => PackInfo(
    id: 'wahrmund-1887-ar-de-ocr',
    title:
        'Wahrmund Neuarabisch–Deutsches Handwörterbuch · 1887, Part 1: أ–ش (column OCR, needs review)',
    author: 'Adolf Wahrmund',
    edition:
        'Giessen 1887 (Part 1: أ–ش, ar→de) · IA Public Domain ara+frk+deu column OCR, 19,151 candidate entries',
    language: 'ar',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Adolf Wahrmund, Handwörterbuch der neu-arabischen und deutschen Sprache, Erste '
        'Abtheilung: أ–ش (2nd ed., Giessen: J. Ricker, 1887). Internet Archive item '
        'handwrterbuchde00wahrgoog (NOT_IN_COPYRIGHT, public domain). 2-column Tesseract '
        'ara+frk+deu OCR candidate TEI extraction by CrispFolio, marked needs_review.',
    source: 'https://archive.org/details/handwrterbuchde00wahrgoog',
    revision:
        'Giessen 1887 Part 1 1053-pp IA PD column OCR TEI SHA-256 b295505de118c92897c213fa456e33e2563ad95b08919a9436e215cfc1735079',
    references: 'lexicon',
    notes: const [
      'Tier A Public Domain (NOT_IN_COPYRIGHT) Arabic -> German dictionary covering Part 1 (Erste Abtheilung: أ–ش) recovered via sharded 2-column Tesseract ara+frk+deu OCR (227,943 Arabic + 1,205,464 German/Latin chars across 1,053 pages).',
      '19,151 Arabic-script candidate entries with 48,822 segmented senses (10,837 multi-sense articles); every entry is marked needs_review and retains exact PDF page, column, and line provenance. Part 2 (ص–ي) awaits a rights-cleared scan.',
      'Raw page OCR JSONL, TEI XML, candidate JSONL, and provenance metadata are mirrored under lexicons/a/wahrmund-1887-ar-de-ocr/.',
    ],
  ),
  madeAt: _multiscriptOcrBatch2Packs,
  madeSha256: '2d7ee5e2112155ebcd4f3d3670dda855623905f61f542a9525bfb14f4abb3dc0',
);

final _zenker1866Ocr = CatalogueEntry.made(
  26.9,
  () => PackInfo(
    id: 'zenker-1866-ocr',
    title:
        'Zenker Türkisch–Arabisch–Persisches Handwörterbuch · 1866–1876 (column OCR, needs review)',
    author: 'Julius Theodor Zenker',
    edition:
        'Leipzig 1866–1876 (Vols. I–II, ota/fa/ar→de/fr) · IA PDM 1.0 fas+deu+fra column OCR, 29,563 candidate entries',
    language: 'fa',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Julius Theodor Zenker, Türkisch-arabisch-persisches Handwörterbuch / Dictionnaire '
        'turc-arabe-persan (Leipzig: Wilhelm Engelmann, 1866–1876, Vols. I–II). Internet '
        'Archive items bub_gb_6wxFAAAAYAAJ (Vol. I) and bub_gb_lw1FAAAAYAAJ (Vol. II), both '
        'Public Domain Mark 1.0. 3-column Tesseract fas+deu+fra OCR candidate TEI extraction by '
        'CrispFolio, marked needs_review.',
    source: 'https://archive.org/details/bub_gb_6wxFAAAAYAAJ',
    revision:
        'Leipzig 1866-1876 2-vol 1009-pp IA PDM 1.0 column OCR TEI SHA-256 5e8f7392d9cc662b76fd32d6c17875857484473535b09d26cd00b941d3c42fca',
    references: 'lexicon',
    notes: const [
      'Tier A PDM 1.0 complete 2-volume Ottoman Turkish / Arabic / Persian -> German & French dictionary recovered via sharded 3-column Tesseract fas+deu+fra OCR (568,374 Persian/Arabic + 4,423,812 Latin/German/French chars across 1,009 pages).',
      '29,563 candidate entries with 114,077 segmented bilingual French/German senses (21,778 multi-sense articles); every entry is marked needs_review and retains exact volume, PDF page, column, and line provenance.',
      'Raw page OCR JSONL, TEI XML, candidate JSONL, and provenance metadata are mirrored under lexicons/a/zenker-1866-ocr/.',
    ],
  ),
  madeAt: _multiscriptOcrBatch3Packs,
  madeSha256: 'ccfc954307cab9550952f55d8804c8c6073cd11f6bd6499a535b552cd86bd631',
);

final _vullers1855Ocr = CatalogueEntry.made(
  14.9,
  () => PackInfo(
    id: 'vullers-1855-ocr',
    title:
        'Vullers Lexicon Persico–Latinum · Vol. I (آ–د) & 1867 Supplement (column OCR, needs review)',
    author: 'Johann August Vullers',
    edition:
        'Bonn 1855 & 1867 (Vol. I آ–د + Verborum radices, fa→la) · IA Public Domain fas+lat column OCR, 27,961 candidate entries',
    language: 'fa',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Johann August Vullers, Lexicon Persico-Latinum Etymologicum, Vol. I (Bonn: Adolph '
        'Marcus, 1855; IA bub_gb_jJQA79bq2EEC, Public Domain Mark 1.0) and Supplementum: '
        'Verborum linguae persicae radices (Bonn 1867; IA verborumlinguaep00vull, Library of '
        'Congress: unaware of copyright restrictions). 2-column Tesseract fas+lat OCR candidate '
        'TEI extraction by CrispFolio, marked needs_review.',
    source: 'https://archive.org/details/bub_gb_jJQA79bq2EEC',
    revision:
        'Bonn 1855 Vol. I & 1867 Suppl 1128-pp IA PD column OCR TEI SHA-256 8d89a09a64756a65d3066824ca2aa5232083fe86254cf1c8b0f3903178ccb9f1',
    references: 'lexicon',
    notes: const [
      'Tier A Public Domain Persian -> Latin etymological lexicon covering Vol. I (آ–د, 976 pp.) plus the complete 1867 Verbal Roots Supplement (152 pp.) recovered via sharded 2-column Tesseract fas+lat OCR (589,041 Persian + 1,488,477 Latin chars across 1,128 pages).',
      '27,961 candidate entries with 41,570 segmented Latin senses (10,291 multi-sense articles); Vol. II (ذ–ي, 1864) is tracked separately via BSB MDZ NoC-NC 1.0 (Tier B). Every entry is marked needs_review and retains exact volume, PDF page, column, and line provenance.',
      'Raw page OCR JSONL, TEI XML, candidate JSONL, and provenance metadata are mirrored under lexicons/a/vullers-1855-ocr/.',
    ],
  ),
  madeAt: _multiscriptOcrBatch3Packs,
  madeSha256: '6b01d849e20ebde9e100975d77b9a9a22415d09edd91ee51c8e1eb5f3e732bde',
);

final _vullers1864Vol2Ocr = CatalogueEntry.made(
  22.8,
  () => PackInfo(
    id: 'vullers-1864-vol2-ocr',
    title: 'Vullers Lexicon Persico–Latinum · Vol. II (ر–ي, 1864, MDZ column OCR, needs review)',
    author: 'Johann August Vullers',
    edition:
        'Bonn 1864 (Vol. II ر–ي, 1,566 pp., fa→la) · BSB MDZ NoC-NC 1.0 fas+lat column OCR, 43,310 candidate entries',
    language: 'fa',
    licence: Licence.parse('LicenseRef-NoC-NC-1.0'),
    attribution:
        'Johann August Vullers, Lexicon Persico-Latinum Etymologicum, Vol. II (Bonn: Adolph '
        'Marcus, 1864). München, Bayerische Staatsbibliothek, call numbers Hbor/Or.isl.p. '
        '270-2,1 (urn:nbn:de:bvb:12-bsb10522330-4) and Hbor/Or.isl.p. 270-2,2 '
        '(urn:nbn:de:bvb:12-bsb11451720-9), digitized by Google, RightsStatements.org NoC-NC 1.0 '
        '(https://rightsstatements.org/vocab/NoC-NC/1.0/, non-commercial use only). 2-column '
        'Tesseract fas+lat OCR candidate TEI extraction by CrispFolio, marked needs_review.',
    source: 'https://www.digitale-sammlungen.de/en/view/bsb10522330',
    revision:
        'Bonn 1864 Vol. II 1604-canvas BSB MDZ NoC-NC 1.0 column OCR TEI SHA-256 31965e10d89163cc5b1b08e80616025cd3338b798091197ad8e95eb6df96966e',
    references: 'lexicon',
    notes: const [
      'Tier B (NoC-NC 1.0): non-commercial download-only, strictly excluded from store builds.',
      'Completes Vullers Lexicon Persico-Latinum across Vol. II Parts 1–2 (ر–ي, 1,566 pp., 1,604 canvases) via sharded 2-column Tesseract fas+lat OCR over BSB MDZ IIIF scans (bsb10522330 + bsb11451720, digitized by Google): 1,178,565 Persian + 1,792,569 Latin chars.',
      '43,310 candidate entries with 61,538 segmented Latin senses (14,145 multi-sense articles); every entry is marked needs_review and retains exact BSB volume, canvas/page, column, and line provenance.',
      'Raw page OCR JSONL, TEI XML, candidate JSONL, and provenance metadata are mirrored under lexicons/b/vullers-1864-vol2-ocr/.',
    ],
  ),
  madeAt: _multiscriptOcrBatch4Packs,
  madeSha256: '6a7311ad98b706da31ea4148101dd95eecc4c249ab27bdf0392ac3bf7429ae16',
);

final _pape1864Ocr = CatalogueEntry.made(
  50.3,
  () => PackInfo(
    id: 'pape-1864-ocr',
    title:
        'Pape Handwörterbuch der griechischen Sprache · 2 vols. Α–Ω (1864, column OCR, needs review)',
    author: 'Wilhelm Pape',
    edition:
        'Braunschweig 1864 (Vols. I–II Α–Ω, grc→de) · UB Marburg PDM 1.0 grc+frk+deu column OCR, 57,428 candidate entries',
    language: 'grc',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Wilhelm Pape, Handwörterbuch der griechischen Sprache (2nd ed., Braunschweig: '
        'Friedrich Vieweg und Sohn, 1864, Vols. I–II Α–Ω). Universitätsbibliothek Marburg '
        'digital scans (eb/2023/0075 & eb/2023/0070, Public Domain Mark 1.0). 2-column '
        'Tesseract grc+frk+deu OCR candidate TEI extraction by CrispFolio, marked needs_review.',
    source: 'https://archiv.ub.uni-marburg.de/eb/2023/0075/mets-11302.xml',
    revision:
        'Braunschweig 1864 2-vol 2837-scan UB Marburg PDM 1.0 column OCR TEI SHA-256 6a1f6c7154ba415d6f41328c583698bd0b1803f4c0bcba40775c04fa2628c7b4',
    references: 'lexicon',
    notes: const [
      'Tier A PDM 1.0 complete 2-volume Ancient Greek -> German classical lexicon (Vol. I Α–Κ & Vol. II Λ–Ω, 2,837 dictionary scans) recovered independently via sharded 2-column Tesseract grc+frk+deu OCR over UB Marburg scans (3,702,122 polytonic Greek + 7,253,916 German/Latin chars). Distinct from CC BY-NC-ND Chaerephon/PTA Pape and Zeno 1880.',
      '57,428 candidate entries with 103,913 segmented German senses (25,358 multi-sense articles); Fraktur long-s (ſ) is normalized to s for German reverse sense lookup, and compound-break hyphens are indexed alongside unhyphenated Greek lemmas.',
      'Every entry is marked needs_review and retains exact Marburg volume, scan, column, and line provenance; raw page OCR JSONL, TEI XML, candidate JSONL, and provenance metadata are mirrored under lexicons/a/pape-1864-ocr/.',
    ],
  ),
  madeAt: _multiscriptOcrBatch5Packs,
  madeSha256: 'e68083fc9a3672b747d823b2cba8aaba56678d7ed3d230e2dfa1a5f068c3637a',
);

final _bretschneider1840Ocr = CatalogueEntry.made(
  7.5,
  () => PackInfo(
    id: 'bretschneider-1840-ocr',
    title:
        'Bretschneider Lexicon Manuale Graeco–Latinum in libros Novi Testamenti · 1840 (column OCR, needs review)',
    author: 'Karl Gottlieb Bretschneider',
    edition:
        'Leipzig 1840 (complete A–Ω, grc→la) · IA Public Domain grc+lat column OCR, 3,364 candidate entries',
    language: 'grc',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Karl Gottlieb Bretschneider, Lexicon manuale Graeco-Latinum in libros Novi Testamenti '
        '(3rd ed., Leipzig: J. A. Barth, 1840; complete A–Ω, 499 pp.). Internet Archive item '
        'lexiconmanualeg04bretgoog (NOT_IN_COPYRIGHT). 2-column Tesseract grc+lat OCR candidate '
        'TEI extraction by CrispFolio, marked needs_review.',
    source: 'https://archive.org/details/lexiconmanualeg04bretgoog',
    revision:
        'Leipzig 1840 499-pp IA Public Domain column OCR TEI SHA-256 8cb5d9b0e6408669627f76c58a3bcfa8a43e6b282bb7ddcb1e4078af1991c321',
    references: 'lexicon',
    notes: const [
      'Tier A Public Domain complete A–Ω Greek -> Latin New Testament and Hellenistic lexicon (3rd ed. 1840, 499/499 pages) recovered via sharded 2-column Tesseract grc+lat OCR (1,813,406 Latin + polytonic Greek chars).',
      '3,364 candidate entries with 9,816 segmented Latin senses (2,957 multi-sense articles) preserving NT/LXX citations; capitalized printed Greek headwords are normalized to lowercase NFC Greek lemmas alongside their printed forms.',
      'Every entry is marked needs_review and retains exact PDF page, column, and line provenance; raw page OCR JSONL, TEI XML, candidate JSONL, and provenance metadata are mirrored under lexicons/a/bretschneider-1840-ocr/.',
    ],
  ),
  madeAt: _multiscriptOcrBatch6Packs,
  madeSha256: '54674a6f13ea6c96732d574779a162a5102fed523fea79ce5c0d70e0e72324bd',
);

final _steingass1892FaOcr = CatalogueEntry.made(
  26.8,
  () => PackInfo(
    id: 'steingass-1892-fa-ocr',
    title:
        'Steingass Comprehensive Persian–English Dictionary · 1892 (Persian-script column OCR, needs review)',
    author: 'Francis Joseph Steingass',
    edition:
        'London 1892 (1,556 pp., fa→en) · IA CC0 1.0 fas+eng column OCR, 38,231 candidate entries',
    language: 'fa',
    licence: Licence.parse('CC0-1.0'),
    attribution:
        'Francis Joseph Steingass, A Comprehensive Persian-English Dictionary (London: '
        'W. H. Allen / Routledge, 1892; 1,556 pp.). Internet Archive item '
        'EkdF_persian-english-dictionary-f.-steingass (CC0 1.0). 2-column Tesseract fas+eng OCR '
        'candidate TEI extraction by CrispFolio recovering Persian-script headwords alongside '
        'romanized variants, marked needs_review.',
    source: 'https://archive.org/details/EkdF_persian-english-dictionary-f.-steingass',
    revision:
        'London 1892 1556-pp IA CC0 1.0 column OCR TEI SHA-256 54a27477db3f9c973c121228c1791920200b8ad83a8f4e53e98f97ae172600dd',
    references: 'lexicon',
    notes: const [
      'Tier A CC0 1.0 Persian-script column-OCR upgrade of Steingass 1892 (1,556/1,556 pages, independent of CC BY-NC-ND DSAL), recovering searchable Persian-script headwords alongside romanized transliteration variants (330,202 Persian/Arabic + 4,626,991 English/Latin chars).',
      '38,231 candidate entries with 89,920 segmented English senses (23,047 multi-sense articles, 5,686 with POS).',
      'Every entry is marked needs_review and retains exact PDF page, column, and line provenance; raw page OCR JSONL, TEI XML, candidate JSONL, and provenance metadata are mirrored under lexicons/a/steingass-1892-fa-ocr/.',
    ],
  ),
  madeAt: _multiscriptOcrBatch7Packs,
  madeSha256: '8e334a5c7d3b98eaf0d0804646ce2cedda273276f95345685379e5de6837f8fb',
);

final _steingass1882EnArOcr = CatalogueEntry.made(
  6.4,
  () => PackInfo(
    id: 'steingass-1882-en-ar-ocr',
    title: 'Steingass English–Arabic Dictionary · 1882 (column OCR, needs review)',
    author: 'Francis Joseph Steingass',
    edition:
        'London 1882 (484 pp., en→ar) · IA Public Domain eng+ara column OCR, 10,983 candidate entries',
    language: 'en',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Francis Joseph Steingass, English-Arabic Dictionary for the Use of Both Travellers '
        'and Students (London: W. H. Allen, 1882; 484 pp.). Internet Archive item '
        'englisharabicdi00steigoog (NOT_IN_COPYRIGHT). 2-column Tesseract eng+ara OCR candidate '
        'TEI extraction by CrispFolio, marked needs_review.',
    source: 'https://archive.org/details/englisharabicdi00steigoog',
    revision:
        'London 1882 484-pp IA Public Domain column OCR TEI SHA-256 f0498a027dcce69deaa6fbf3680fa529f8214146b4376e8baa004e8131574e2d',
    references: 'lexicon',
    notes: const [
      'Tier A Public Domain complete A–Z English -> Arabic historical dictionary (484/484 pages) recovered via sharded 2-column Tesseract eng+ara OCR (187,003 Arabic + 686,097 English/Latin chars).',
      '10,983 candidate entries with 28,557 segmented Arabic/transliterated senses (8,665 multi-sense articles, 10,983 with POS).',
      'Every entry is marked needs_review and retains exact PDF page, column, and line provenance; raw page OCR JSONL, TEI XML, candidate JSONL, and provenance metadata are mirrored under lexicons/a/steingass-1882-en-ar-ocr/.',
    ],
  ),
  madeAt: _multiscriptOcrBatch7Packs,
  madeSha256: 'ff2836ee0365dcbd4d5efd09fb52da00b27cbcd3669c1bf65d6fceb0776c9e43',
);

final _alexandre1861Ocr = CatalogueEntry.made(
  43.9,
  () => PackInfo(
    id: 'alexandre-1861-ocr',
    title: 'Alexandre Dictionnaire grec–français · 1861 (3-column OCR, needs review)',
    author: 'Charles Alexandre',
    edition:
        'Paris 1861 (11th ed., 1,662 pp., grc→fr) · IA PDM 1.0 grc+fra 3-column OCR, 74,295 candidate entries',
    language: 'grc',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Charles Alexandre, Dictionnaire grec-français composé sur un nouveau plan (11th ed., '
        'Paris: L. Hachette, 1861; 1,662 pp.). Internet Archive item bub_gb_X7v7gT-l4dAC '
        '(Public Domain Mark 1.0). 3-column Tesseract grc+fra OCR candidate TEI extraction by '
        'CrispFolio, marked needs_review.',
    source: 'https://archive.org/details/bub_gb_X7v7gT-l4dAC',
    revision:
        'Paris 1861 11th ed 1662-pp IA PDM 1.0 3-col OCR TEI SHA-256 43fd42f2ba8c6c49fff9849aacde37ce6bcd72416467b0ffd1364ad197d05b85',
    references: 'lexicon',
    notes: const [
      'Tier A PDM 1.0 complete Ancient Greek -> French classical lexicon (11th ed., 1,662/1,662 pages) recovered via sharded 3-column Tesseract grc+fra OCR (2,424,235 polytonic Greek + 5,079,589 French/Latin chars across 349,505 lines).',
      '74,295 candidate entries with 109,051 segmented French senses (19,788 multi-sense articles, 46,167 with POS); compound-break hyphens are indexed alongside unhyphenated Greek lemmas.',
      'Every entry is marked needs_review and retains exact PDF page, column, and line provenance; raw page OCR JSONL, TEI XML, candidate JSONL, and provenance metadata are mirrored under lexicons/a/alexandre-1861-ocr/.',
    ],
  ),
  madeAt: _multiscriptOcrBatch8Packs,
  madeSha256: 'ed5803836af3c50b2e4db07850305cc7356099ea6dba1dce4927819658e49c3d',
);

final _quicherat1892Ocr = CatalogueEntry.made(
  31.6,
  () => PackInfo(
    id: 'quicherat-1892-ocr',
    title: 'Quicherat & Daveluy Dictionnaire Latin–Français · 1892 (OCR, needs review)',
    author: 'Louis Quicherat; Adolphe Daveluy',
    edition: 'Paris 1892 (1,562 pp., la→fr) · IA PDM 1.0 OCR, 39,864 candidate entries',
    language: 'la',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution:
        'Louis Quicherat & Adolphe Daveluy, Dictionnaire Latin-Français (nouvelle éd. rev. '
        'par Émile Chatelain, Paris: Hachette, 1892; 1,562 pp.). Internet Archive item '
        'dictionnairelati00quic (Public Domain Mark 1.0). Structured TEI extraction from IA '
        'DjVu OCR by CrispFolio, marked needs_review.',
    source: 'https://archive.org/details/dictionnairelati00quic',
    revision:
        'Paris 1892 1562-pp IA PDM 1.0 DjVu OCR TEI SHA-256 31a8d351049fa667808bfb7953d2fe6b8d91539436e9eb0ed004a6796e3b2b6f',
    references: 'lexicon',
    notes: const [
      'Tier A PDM 1.0 complete Classical Latin -> French dictionary (Paris 1892, 1,562 pages) extracted into structured TEI Lex-0 from Internet Archive DjVu OCR (12.2 MB, SHA-256 f205875e31b836ee4bdeee0ced9c7dd39505a90b4e72f2051be3122154ddd8cf).',
      '39,864 candidate entries with 88,045 segmented French senses (19,795 multi-sense articles, 33,784 with POS); orthographic variants and æ/œ ligatures are indexed as searchable forms.',
      'Every entry is marked needs_review and retains exact source line provenance; TEI XML, candidate JSONL, and provenance metadata are mirrored under lexicons/a/quicherat-1892-ocr/.',
    ],
  ),
  madeAt: _multiscriptOcrBatch8Packs,
  madeSha256: '96a3141cdb3e645224cf9bef584b59eb79030cdb0f2c075b083547cf6a0cd003',
);
