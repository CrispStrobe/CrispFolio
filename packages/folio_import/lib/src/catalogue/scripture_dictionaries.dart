part of '../catalogue.dart';

/// Dictionary source bytes mirrored in cstr/crispfolio-sources at this commit.
/// See tool/mirror_lexicon_sources.py and tool/lexicon_sources_published.json.
const _lexiconSourcesRevision = 'be07fef1976cf25d31b996ddce7e3a37e78b8322';
const _jastrowPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/c34d9f86ab40ed8ec1d6628bf33da81d39034cd4/packs';
const _qamusPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/27e90e5c2628a778fc85f3719012f1c5c176fbd5/packs';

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
