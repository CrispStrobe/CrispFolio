part of '../catalogue.dart';

const _readersRevision = '6ddf0c138650867e0f6bc6dcecba6fe0a94c5f9e';
const _readersBase =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
    '$_readersRevision/learning/tier-b';

final _teachingReaders = [
  _teachingReader(
    'coy-first-greek-reader-exocortex',
    'First Greek Reader: easy selections adapted from Xenophon and Thucydides',
    'Edward Gustin Coy',
    1882,
    'https://archive.org/details/firstgreekreade00coygoog',
    'https://github.com/exocortex-ancientgreek/exocortex-greek-readers/blob/39dfc14a1d9f89698accaf2d3d3659a5d6bcf2f4/readers/coy-first-greek-reader/index.html',
    2270,
    223678,
    '32958afcdb5979c925b4f26ecfcb3699d5d524a06c34d89aafbbb6072f78737a',
  ),
  _teachingReader(
    'mayor-first-greek-reader-exocortex',
    'First Greek Reader, with Notes and Vocabulary',
    'John Eyton Bickersteth Mayor',
    1873,
    'https://archive.org/details/firstgreekreade00mayogoog',
    'https://github.com/exocortex-ancientgreek/exocortex-greek-readers/blob/39dfc14a1d9f89698accaf2d3d3659a5d6bcf2f4/readers/mayor-first-greek-reader/index.html',
    4691,
    442481,
    'a96b9650f49223710d82a8a236457a31ed21248db86cdeee261be28110e3d425',
  ),
  _teachingReader(
    'rouse-greek-boy-at-home-exocortex',
    'A Greek Boy at Home: a story written in Greek',
    'William Henry Denham Rouse',
    1909,
    'https://archive.org/details/greekboyathomest01rousuoft',
    'https://github.com/exocortex-ancientgreek/exocortex-greek-readers/blob/39dfc14a1d9f89698accaf2d3d3659a5d6bcf2f4/readers/rouse-greek-boy-at-home/index.html',
    4067,
    384965,
    '6604270f58dc524405f8be477d4de905c8ad6d118081b6f379e34cf12a72a341',
  ),
  _teachingReader(
    'rouse-greek-reader-exocortex',
    'A Greek Reader',
    'William Henry Denham Rouse',
    1907,
    'https://archive.org/details/greekreader00rousuoft',
    'https://github.com/exocortex-ancientgreek/exocortex-greek-readers/blob/39dfc14a1d9f89698accaf2d3d3659a5d6bcf2f4/readers/rouse-greek-reader/index.html',
    3717,
    354574,
    'b7095f451aa7f96876b6dbaf75ed4fc37a86adf0ca60ad16a0c4a94f7c1f5709',
  ),
  _teachingReader(
    'smith-first-greek-reading-book-exocortex',
    'A First Greek Reading Book: tales, anecdotes, fables, mythology, Grecian history',
    'William Smith',
    1872,
    'https://archive.org/details/firstgreekreadin00smituoft',
    'https://github.com/exocortex-ancientgreek/exocortex-greek-readers/blob/39dfc14a1d9f89698accaf2d3d3659a5d6bcf2f4/readers/smith-first-greek-reading-book/index.html',
    2612,
    265909,
    '29fe88cc68dcba0e0d86aaa2b14b1e2a9b844128e5d60253aaa2d0df2ca1e0db',
  ),
];

CatalogueEntry _teachingReader(
  String id,
  String title,
  String editor,
  int year,
  String scan,
  String original,
  int lines,
  int size,
  String digest,
) => CatalogueEntry(
  size / 1000000,
  () => PackInfo(
    id: id,
    title: '$title (readings only)',
    author: editor,
    language: 'grc',
    edition: 'Exocortex transcription, linked scan $year',
    licence: Licence.parse('CC-BY-NC-4.0'),
    attribution:
        '$editor. Transcription and collation by exocortex-ancientgreek, CC BY-NC 4.0. CrispFolio extracts numbered reading lines, decodes HTML and retains visible hyphens.',
    source: '$_readersBase/$id/source.json',
    revision: _readersRevision,
    notes: [
      'Noncommercial teaching adaptation. Optional Tier B, excluded from store builds.',
      '$lines digital lines. Section.line follows the transcription, including gaps.',
      'Readings only. Double OCR and manual collation may retain errors. No lemma or gloss layer.',
      'Source: $original',
      'Scan reference: $scan',
      'Licence: https://creativecommons.org/licenses/by-nc/4.0/',
    ],
  ),
  (info, fetch) async {
    final bytes = await fetch.bytes(Uri.parse('$_readersBase/$id/readings.tsv'));
    if (bytes.length != size || sha256.convert(bytes).toString() != digest) {
      throw FormatException('Unverified teaching reader: $id');
    }
    final pack = PackBuilder(info);
    var last = 0;
    for (final row in const LineSplitter().convert(utf8.decode(bytes))) {
      final fields = row.split('\t');
      final parts = fields.first.split('.');
      if (fields.length != 2 ||
          fields.last.isEmpty ||
          parts.length != 2 ||
          int.parse(parts.first) < 1 ||
          int.parse(parts.last) <= last) {
        throw FormatException('Invalid reader reference in $id');
      }
      last = int.parse(parts.last);
      addPassage(pack, fields.first, fields.last);
    }
    if (pack.passageCount != lines) throw FormatException('Incomplete reader: $id');
    return ImportResult(pack);
  },
);
