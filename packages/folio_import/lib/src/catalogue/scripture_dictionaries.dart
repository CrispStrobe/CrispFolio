part of '../catalogue.dart';

/// Dictionary source bytes mirrored in cstr/crispfolio-sources at this commit.
/// See tool/mirror_lexicon_sources.py and tool/lexicon_sources_published.json.
const _lexiconSourcesRevision = 'be07fef1976cf25d31b996ddce7e3a37e78b8322';
const _jastrowPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/c34d9f86ab40ed8ec1d6628bf33da81d39034cd4/packs';
const _qamusPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/27e90e5c2628a778fc85f3719012f1c5c176fbd5/packs';
const _geseniusBuhlPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/524460d235e108a4330992c22da51c482665c855/packs';
const _freeDictPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/26f52e2af4cea1cfdb4feeb8c309e8bdf04f5fc9/packs';
const _dehkhodaPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/e0b529deaf517059e5255ffe3d4fe0316f17e937/packs';
const _senPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/74276c493e7ed7b627622f65de3c489646977eab/packs';
const _ingerslevPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/cad36a152ffff521d3f88107b316a3bf07a7ef0b/packs';
const _redhousePacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/1bff991e7208d339f86435fe2d469d0a7c5330fa/packs';
const _wahrmundPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/974cba0a3b8d1774f137d644032c31cfdac6d35c/packs';
const _doederleinPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/fa656ad8cb69a178239320b319401f6dee1cda99/packs';
const _rbtHebrewPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/560ff04527d9c01af7d32f43b4676914f31955e7/packs';
const _geseniusFullPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/1f0eed2ac6a33b25652c2c6de8b9f8f419c1ec9a/packs';
const _bdbUnabridgedPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/524460d235e108a4330992c22da51c482665c855/packs';
const _horaePacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/94fd2274da6299e91d391a004747b56d4742179c/packs';
const _smithHallPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/40b0a82fcfcc88e3f362ad77c8fa41dc4efef24e/packs';
const _forcellini1828Packs =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/db753dd211791d4b714b9a3522a3a5955360b4e0/packs';
const _geseniusIndexPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/ecdd1dc6ace06a52a62a1608023f1c5c1ef18fcd/packs';
const _doederleinFrPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/c9dbe69f4446dfaa567e0b4c529900b2c45a5d7b/packs';
const _latinWordnetPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/3de481dcc67dbd9b4d6534153045498ae99a81b6/packs';
const _strongsGreekPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/5a5a4075bf0ec298d38c802696fdcb8658fac823/packs';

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
  8.2,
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
  madeSha256: '06a32c034a8b6a086a66f12f719941a467308ed9068cb2b7018f4923f2dc53a9',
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

/// Opt-in Tier B Elementary Latin Dictionary (CC BY-SA 4.0) from pinned Perseus
/// XML; excluded from store builds. Source bytes are mirrored in HF at this path.
final _elementaryLewis = _scriptureDictionary(
  path: 'b/elementary-lewis/elementary-lewis.xml',
  id: 'lewis-elementary',
  title: 'An Elementary Latin Dictionary (Lewis 1890)',
  author: 'Charlton T. Lewis',
  edition: 'American Book Company, 1890 · Perseus TEI (17,582 entries)',
  language: 'la',
  licence: 'CC-BY-SA-4.0',
  attribution:
      'Charlton T. Lewis, An Elementary Latin Dictionary (1890) · Perseus Digital Library '
      '(http://www.perseus.tufts.edu/) · CC BY-SA 4.0 '
      '(https://creativecommons.org/licenses/by-sa/4.0/) · Converted from pinned Perseus TEI XML '
      'with entry IDs preserved; adaptations remain CC BY-SA 4.0 and corrections are offered '
      'upstream to PerseusDL/lexica.',
  repository: 'PerseusDL/lexica',
  revision: '1c34cdf756c63cf37db61bd366d733431dbd7aa0',
  readme: 'README.md',
  length: 14537285,
  digest: 'f6087b2fcfc0d10d4a74a946bcbb45ded41b1e68ce112a39eb5b95817475195e',
  articles: 17582,
  parse: importElementaryLewis,
  notes: const [
    'Tier B opt-in lexicon (CC BY-SA 4.0); excluded from store builds.',
    'Report text/XML corrections upstream at https://github.com/PerseusDL/lexica',
    'Raw Perseus XML and README are mirrored under lexicons/b/elementary-lewis/.',
  ],
);

/// Keyed CC0 EEBO-TCP Phase 1 TEI edition of Sir Thomas Elyot's 1538 Latin–
/// early modern English dictionary with historical spellings preserved intact.
final _elyot1538 = _scriptureDictionary(
  path: 'a/elyot-1538/A21313.xml',
  id: 'elyot-1538',
  title: 'The Dictionary of Syr Thomas Eliot Knyght (1538)',
  author: 'Thomas Elyot',
  edition: 'London 1538 · EEBO-TCP Phase 1 TEI (26,338 entries)',
  language: 'la',
  licence: 'CC0-1.0',
  attribution:
      'Sir Thomas Elyot, The Dictionary of Syr Thomas Eliot Knyght (London, 1538; STC 7659 / '
      'ESTC S111493) · Keyed TEI by the Early English Books Online Text Creation Partnership '
      '(EEBO-TCP Phase 1, DLPS A21313) · CC0 1.0 Universal '
      '(https://creativecommons.org/publicdomain/zero/1.0/) · Historical spellings preserved intact.',
  repository: 'textcreationpartnership/A21313',
  revision: '689a801203c938ac3384beca6c745b5fbbdf1fe5',
  readme: 'README.md',
  length: 4289921,
  digest: 'b2b6b3eecc22041770e30b8156306e84b1ea9f74ed22364468385815ee4919dc',
  articles: 26338,
  parse: importElyot1538,
  notes: const [
    'Includes both main dictionary (22,042 entries) and 1538 Addition (4,296 entries) with historic spellings intact.',
    'Raw EEBO-TCP TEI is mirrored under lexicons/a/elyot-1538/.',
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
  2.6,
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
  madeSha256: 'e7ce8c401f40b4345565b5391f6a7a7ef5aaf3f750047947fab35b83c38679a7',
);

final _forcellini1828 = CatalogueEntry.made(
  14.0,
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
  madeSha256: 'dd09ce6946772a271efc3e8bf3d91725244dc895853de3e017a60eae8ce7284e',
);

final _horaeLatinae = CatalogueEntry.made(
  0.4,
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
  madeSha256: '10bf403dbb6596235ab6f0e01d1579d10e2796b91db346be17c9a6c903674592',
);

final _latinWordNet = CatalogueEntry.made(
  15.4,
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
  madeSha256: '983bee49358d46516514f238a5ee2cb9bbec6ce220b1ac293e0684341232795a',
);

final _doederleinSynonymesFr = CatalogueEntry.made(
  0.4,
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
  madeSha256: '18cb03c673e2282e3836c07cb3b0b1d0f98aa01c3ea8fff76d2341cf5caa21d9',
);

final _doederleinSynonymes = CatalogueEntry.made(
  0.4,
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
  madeSha256: 'fb9a4493d603e722245432fecffe607e925aff663df81a69cf469ec323454470',
);

final _geseniusBuhlIndexDe = CatalogueEntry.made(
  0.6,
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
  madeSha256: 'f02a65382b58b63c94c9ae34e4e83773d66cd273d4a89dd9572cd4bbcebf864c',
);

final _bdbUnabridged = CatalogueEntry.made(
  10.0,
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
  madeSha256: 'be63fdbc4394f80e874abf5edda16b031b2e3f8bac584e4cb6e49da2a480afcd',
);

final _geseniusHebrewEn = CatalogueEntry.made(
  2.2,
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
  madeSha256: '199c777029bf7055df7fef3b221bc52878f6489640712a8d911f3fe7f0e76d6f',
);

final _strongsGreek = CatalogueEntry.made(
  1.5,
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
  madeSha256: '662e4faba7a5d9887d39e660160223a2971ba1ee49e1a4b3741d1971f318f5a4',
);

final _fuerstEn = CatalogueEntry.made(
  3.3,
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
  madeSha256: '5920053f5f5cc554f4047414e08d05935b7b53394e73b95cada0d7faefca84dd',
);

final _geseniusTregellesEn = CatalogueEntry.made(
  1.0,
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
  madeSha256: '434fe9d3614420d5048c61fc40eeb3b631bc9bd005aeae839a4e744a0124bcd6',
);

final _ingerslevDe = CatalogueEntry.made(
  3.4,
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
  madeSha256: '4f1938f83099e3fde8d495ab84d5a63399bae79c76ae42e331e9dfa26334b19c',
);

final _redhouseOtaEn = CatalogueEntry.made(
  9.4,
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
  madeSha256: '5c6ed4f5a709a87b00dd5b24da561d2975e227d76ae5ce0f5434399f64f16945',
);

final _wahrmundArDe = CatalogueEntry.made(
  4.2,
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
  madeSha256: '88b66b4d9fe8ea496b1737c45319e4df37609f6f506474a574c48aa50b84891d',
);

final _senFaEn = CatalogueEntry.made(
  0.8,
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
  madeSha256: '6c63e0337e5f41b81222fc41c4e8d6a57b9938f286e4aa985a16889b0bbce245',
);

final _dehkhodaFaEn = CatalogueEntry.made(
  3.6,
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
  madeSha256: 'aad92799b722517ea5f942f65d929f4631b19002b68c2d148cb52762b17582cd',
);

final _freeDictAraEng = CatalogueEntry.made(
  4.6,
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
  madeSha256: '942047c106b47137e73eb3e454c1117a060fcdc71e0dfb0a50e09e26bc91a12e',
);

final _freeDictTurEng = CatalogueEntry.made(
  0.1,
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
  madeSha256: '8d1e23e09a5ceb7b1278b15a413cc4bb288177f67548968f0fc5ea4c21b5d7d7',
);

final _freeDictTurDeu = CatalogueEntry.made(
  0.1,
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
  madeSha256: '2fa17b877a9f88f924a0e7b71b8ab2cacc09d28ae6d59562f9ca601a83fd5ca8',
);

final _freeDictEllDeu = CatalogueEntry.made(
  1.8,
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
  madeSha256: '6f3b0c5e40d7b84b729d383e60c67bb802ca6b219683fe45059ffd07e452460e',
);

final _freeDictEllEng = CatalogueEntry.made(
  3.9,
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
  madeSha256: '63ecfe28e882e77e25fa2ab676135dac89f0bccda58b6f6cd1c24df1c6cc919d',
);

final _freeDictDeuLat = CatalogueEntry.made(
  1.7,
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
  madeSha256: '4289db1911b29db4af0b57a8f748b0c5fd4b72ea6f2a5c536308f08fa3a2ca74',
);

final _freeDictEngLat = CatalogueEntry.made(
  0.3,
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
  madeSha256: 'c7811c204da3fe9a31c4186d2f0ae0ec97f7e8cfa6381dbc10b51fd2fd302812',
);

final _freeDictEllLat = CatalogueEntry.made(
  1.0,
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
  madeSha256: '02175c509582ba2ba00437cc365a47a7ac6a9630b2b94c865c26bff6cdcb1228',
);

final _freeDictLatDeu = CatalogueEntry.made(
  0.5,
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
  madeSha256: 'b4b4015d58d55d4f4737907201a098be7124c956534caa47ef6cbbdae56d08c9',
);

final _freeDictLatEng = CatalogueEntry.made(
  0.2,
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
  madeSha256: '0e46480538267cb9560208169a3142428a8adfc278f8e2ec0a896a83621044cc',
);

final _geseniusBuhlDe = CatalogueEntry.made(
  7.7,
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
  madeSha256: 'd6ac5d5342e967db32d0e4832687351c046be238124f6d665729cb5ae908a7fc',
);

final _geseniusBuhlEn = CatalogueEntry.made(
  7.8,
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
  madeSha256: '20b87ef4d36fd7773f3039ab602c95834812d9a93e2c8ef01239735893f01485',
);

final _qamus = CatalogueEntry.made(
  1,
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
  madeSha256: 'c7fde2a5763260d597b84257ec42ef7aff9b8eb12b13f4655b32ba217059a0f3',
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
