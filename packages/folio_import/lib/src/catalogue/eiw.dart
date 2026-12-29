part of '../catalogue.dart';

const _eiwTranslationRevision = '124ccde40b3fb6f51571eed526ebfb6fefcdcbf5';
const _eiwHfBase =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/';

CatalogueEntry _eiwHistoricalTranslation({
  required String work,
  required String language,
  required String title,
  required String author,
  required String edition,
  required String licence,
  required String credit,
  String? translator,
  required int bytes,
  required int passages,
  required String digest,
}) {
  final authorId = work == 'banat-suad'
      ? 'kab-ibn-zuhayr'
      : 'early-islamic-documents';
  final uri = Uri.parse(
    '$_eiwHfBase$_eiwTranslationRevision/authors/$authorId/works/$work/'
    'eiw-historical-${digest.substring(0, 12)}/readings.tsv',
  );
  return CatalogueEntry(
    bytes / 1000000,
    () => PackInfo(
      id: 'eiw-$work-$language',
      title: title,
      author: author,
      edition: edition,
      translator: translator,
      language: language,
      licence: Licence.parse(licence),
      attribution: credit,
      source: 'https://islamicworks.vercel.app/texts/$work',
      revision: _eiwTranslationRevision,
      notes: [
        'Historical digital transcription; independent print collation pending.',
        if (work == 'banat-suad') 'Source-paired nonidentical recensions; shared refs represent source correspondences, with 43 and extra-3 unmatched.',
        if (work == 'constitution-of-medina')
          'Abridged historical rendering; no exact Arabic clause alignment.',
        if (work == 'farewell-sermon') 'Historical selection; different recension; no exact Arabic alignment.',
        'Verified source data: $uri',
      ],
    ),
    (info, fetch) async {
      final data = await fetch.bytes(uri);
      if (data.length != bytes || sha256.convert(data).toString() != digest) {
        throw const FormatException(
          'Historical transcription differs from checked source',
        );
      }
      final pack = PackBuilder(info);
      final seen = <String>{};
      for (final line in const LineSplitter().convert(utf8.decode(data))) {
        final fields = line.split('\t');
        if (fields.length != 2 ||
            fields[0].isEmpty ||
            fields[1].isEmpty ||
            !seen.add(fields[0])) {
          throw const FormatException(
            'Invalid Early Islamic Works reading row',
          );
        }
        addPassage(pack, fields[0], fields[1]);
      }
      if (pack.passageCount != passages) {
        throw const FormatException('Incomplete Early Islamic Works reading');
      }
      return ImportResult(pack);
    },
  );
}

final _eiwHistoricalTranslations = [
  _eiwHistoricalTranslation(
    work: 'constitution-of-medina',
    language: 'en',
    title: 'Constitution of Medina',
    author: 'Early Islamic documents',
    edition: 'Muir 1894',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Muir, William (1894), The Life of Mahomet, pp. 177–178 (abridged); Early Islamic Works transcription',
    translator: 'William Muir',
    bytes: 2299,
    passages: 14,
    digest: 'a5a5356d7c43bad34aa70eea0e75b968f43c2c171541225d3c365b2ca1aaedb8',
  ),
  _eiwHistoricalTranslation(
    work: 'farewell-sermon',
    language: 'en',
    title: 'Farewell Sermon',
    author: 'Early Islamic documents',
    edition: 'Lane-Poole 1882',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Lane-Poole, Stanley (1882), The Speeches & Table-Talk of the Prophet Mohammad, pp. xlviii–xlix (selection); Early Islamic Works transcription',
    translator: 'Stanley Lane-Poole',
    bytes: 975,
    passages: 7,
    digest: '1e6627aed4786eec2ecf0387420161140e425537ba10265ddeaf2a138d73ba70',
  ),
  _eiwHistoricalTranslation(
    work: 'banat-suad',
    language: 'en',
    title: 'Bānat Suʿād',
    author: 'Kaʿb ibn Zuhayr',
    edition: 'Redhouse 1881',
    licence: 'LicenseRef-Public-Domain',
    credit: 'Redhouse, J. W. (1881), Ka’b’s Poem of the Mantle, pp. 311–318; Early Islamic Works transcription',
    translator: 'J. W. Redhouse',
    bytes: 7500,
    passages: 58,
    digest: 'daaf601e9f1c6597d39bbd902c785b8e5a15a2798a111863c4829a53ba2eb4fc',
  ),
  if (!storeBuild)
    _eiwHistoricalTranslation(
      work: 'banat-suad',
      language: 'ar',
      title: 'Bānat Suʿād',
      author: 'Kaʿb ibn Zuhayr',
      edition: 'EIW/OpenITI Ibn Hishām recension, EIW row order',
      licence: 'CC-BY-NC-SA-4.0',
      credit: 'OpenITI; Ibn Hishām, al-Sīra ed. al-Saqqā et al., vol. 2 pp. 503–513; EIW: reordered to match Redhouse, two typing errors corrected',
      bytes: 5699,
      passages: 58,
      digest:
          'd8306cb41d15d5fdb2ccd12d01062facb46a4a7b837200e02ade21af63abb117',
    ),
];

const _eiwCatalogueRevision = '124ccde40b3fb6f51571eed526ebfb6fefcdcbf5';
final _eiwCatalogueIndex = CatalogueEntry(
  0.268,
  () => PackInfo(
    id: 'eiw-catalogue-index',
    title: 'Early Islamic Works: authors, works, manuscripts and evidence',
    author: 'Early Islamic Works',
    language: 'mul',
    edition: 'Catalogue snapshot 2026-12-29',
    licence: Licence.parse('CC-BY-4.0'),
    attribution:
        'Early Islamic Works · https://islamicworks.vercel.app/ · CC BY 4.0',
    source: 'https://islamicworks.vercel.app/',
    revision: _eiwCatalogueRevision,
    references: 'index',
    notes: const [
      '4,053 attributed catalogue records, not reading editions or manuscript transcriptions.',
      'Includes links to original records. Historical assessments are those of the source.',
    ],
  ),
  (info, fetch) async {
    final uri = Uri.parse(
      '$_eiwHfBase$_eiwCatalogueRevision/catalog/early-islamic-works/'
      '6af21622af23d773/reader.tsv.gz',
    );
    final bytes = await fetch.bytes(uri);
    if (bytes.length != 267857 ||
        sha256.convert(bytes).toString() !=
            '040eb3927b40fe0628f7eca243df325d203356fbb25967ca6b74b1d6da616309') {
      throw const FormatException('Early Islamic Works catalogue changed');
    }
    final rawText = utf8.decode(GZipDecoder().decodeBytes(bytes));
    final pack = PackBuilder(info);
    final seen = <String>{};
    for (final line in const LineSplitter().convert(rawText)) {
      final fields = line.split('\t');
      if (fields.length != 2 ||
          fields[0].isEmpty ||
          fields[1].isEmpty ||
          !seen.add(fields[0])) {
        throw const FormatException(
          'Invalid Early Islamic Works catalogue row',
        );
      }
      addPassage(pack, fields[0], fields[1]);
    }
    if (pack.passageCount != 4053)
      throw const FormatException('Incomplete catalogue');
    return ImportResult(pack);
  },
);
