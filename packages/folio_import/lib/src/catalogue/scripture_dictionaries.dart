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
      notes: ['https://github.com/$repository/blob/$revision/$readme'],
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
