part of '../catalogue.dart';

/// The publisher's immutable XML is available to native and web readers.
/// Verify both the bytes and the number of imported articles.
CatalogueEntry _scriptureDictionary({
  required String id,
  required String title,
  required String author,
  required String edition,
  required String language,
  required String licence,
  required String attribution,
  required String repository,
  required String revision,
  required String path,
  required String readme,
  required int length,
  required String digest,
  required int articles,
  required ImportResult Function(String, PackInfo) parse,
  List<String> extraNotes = const [],
}) {
  final uri = raw('$repository/$revision/$path');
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
      revision: revision,
      notes: [
        if (readme.isNotEmpty) 'https://github.com/$repository/blob/$revision/$readme',
        ...extraNotes,
      ],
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
  path: 'HebrewStrong.xml',
  readme: 'readme.md',
  length: 2749042,
  digest: 'a628f4f89f8bdaf2483fd3faf1abc8653cc6717758dfc9f24beb7571d9bdd0c4',
  articles: 8674,
  parse: importHebrewStrong,
);

final _abbottSmith = _scriptureDictionary(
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
  path: 'abbott-smith.tei.xml',
  readme: 'README.md',
  length: 5698817,
  digest: '99821bee411626b4aa3e674040297b54b267eff86cb4f9b7ef69a8bdb18b6f90',
  articles: 5896,
  parse: importAbbottSmith,
);

/// Opt-in Tier B Elementary Latin Dictionary (CC BY-SA 4.0) from pinned Perseus
/// XML; excluded from store builds.
final _elementaryLewis = _scriptureDictionary(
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
  path: 'CTS_XML_TEI/perseus/pdllex/lat/viaf2845558/viaf001/viaf2845558.viaf001.xml',
  readme: 'README.md',
  length: 14537285,
  digest: 'f6087b2fcfc0d10d4a74a946bcbb45ded41b1e68ce112a39eb5b95817475195e',
  articles: 17582,
  parse: importElementaryLewis,
  extraNotes: const [
    'Tier B opt-in lexicon (CC BY-SA 4.0); excluded from store builds.',
    'Report text/XML corrections upstream at https://github.com/PerseusDL/lexica',
  ],
);

/// Keyed CC0 EEBO-TCP Phase 1 TEI edition of Sir Thomas Elyot's 1538 Latin–
/// early modern English dictionary with historical spellings preserved intact.
final _elyot1538 = _scriptureDictionary(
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
  path: 'A21313.xml',
  readme: 'README.md',
  length: 4289921,
  digest: 'b2b6b3eecc22041770e30b8156306e84b1ea9f74ed22364468385815ee4919dc',
  articles: 26338,
  parse: importElyot1538,
  extraNotes: const [
    'Includes both main dictionary (22,042 entries) and 1538 Addition (4,296 entries) with historic spellings intact.',
  ],
);
