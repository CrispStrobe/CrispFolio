part of '../catalogue.dart';

const _readersRevision = '6ddf0c138650867e0f6bc6dcecba6fe0a94c5f9e';
const _moreReaders = '5105033aac2295a3fb24b79516295a1d3d70c324';
String _readerRoot(String revision) =>
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
    '$revision/learning/tier-b';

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
    'A Greek Boy at Home',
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
  _teachingReader(
    'edwards-salamis-exocortex',
    'Salamis in Easy Attic Greek',
    'Gerald Maclean Edwards',
    1913,
    'https://archive.org/details/salamisineasyatt00edwa',
    'https://github.com/exocortex-ancientgreek/exocortex-greek-readers/blob/39dfc14a1d9f89698accaf2d3d3659a5d6bcf2f4/readers/edwards-salamis/index.html',
    782,
    70384,
    'd99340df11a713b3b8d1910b6acc910a79fa85c531e78e8e0670a0b0523848df',
    revision: _moreReaders,
  ),
  _teachingReader(
    'farnell-tales-from-herodotus-exocortex',
    'Tales from Herodotus',
    'George Stanley Farnell',
    1892,
    'https://archive.org/details/talesfromherodot00hero',
    'https://github.com/exocortex-ancientgreek/exocortex-greek-readers/blob/39dfc14a1d9f89698accaf2d3d3659a5d6bcf2f4/readers/farnell-tales-from-herodotus/index.html',
    1390,
    142002,
    '141c9595fcbc5156589cd10724424ca988175494a08b98f8970a9fac4ad47bda',
    revision: _moreReaders,
  ),
  _teachingReader(
    'first-greek-course-exocortex',
    'A First Greek Course',
    'Karl Schenkl',
    1877,
    'https://archive.org/details/afirstgreekcour00schegoog',
    'https://github.com/exocortex-ancientgreek/exocortex-greek-readers/blob/39dfc14a1d9f89698accaf2d3d3659a5d6bcf2f4/readers/first-greek-course/index.html',
    940,
    126283,
    '45e6da67ece52ae68a6fce3f65cc99d1b0fc0d4eb0faf884822fb78a579fbf9e',
    revision: _moreReaders,
  ),
  _teachingReader(
    'morice-stories-in-attic-greek-exocortex',
    'Stories in Attic Greek',
    'Francis David Morice',
    1883,
    'https://archive.org/details/storiesinatticg00unkngoog',
    'https://github.com/exocortex-ancientgreek/exocortex-greek-readers/blob/39dfc14a1d9f89698accaf2d3d3659a5d6bcf2f4/readers/morice-stories-in-attic-greek/index.html',
    3178,
    337215,
    '52ddf3188d936213ced59562ac1506f49c674174cad0de6b5cc875f420e7368a',
    revision: _moreReaders,
    sectionLocal: true,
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
  String digest, {
  String revision = _readersRevision,
  bool sectionLocal = false,
}) => CatalogueEntry(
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
    source: '${_readerRoot(revision)}/$id/source.json',
    revision: revision,
    notes: [
      'Noncommercial teaching adaptation. Optional Tier B, excluded from store builds.',
      '$lines digital lines. Section.line follows the transcription, including gaps.',
      if (sectionLocal)
        'Line labels may repeat across sections. Retain all components including decimal sublabels.',
      'Readings only. Double OCR and manual collation may retain errors. No lemma or gloss layer.',
      'Source: $original',
      'Scan reference: $scan',
      'Licence: https://creativecommons.org/licenses/by-nc/4.0/',
    ],
  ),
  (info, fetch) async {
    final bytes = await fetch.bytes(Uri.parse('${_readerRoot(revision)}/$id/readings.tsv'));
    if (bytes.length != size || sha256.convert(bytes).toString() != digest) {
      throw FormatException('Unverified teaching reader: $id');
    }
    final pack = PackBuilder(info);
    var last = 0, lastSection = 0;
    final seen = <String>{};
    final pattern = RegExp(r'^([1-9]\d*)\.([1-9]\d*)(?:\.([1-9]\d*))?$');
    for (final row in const LineSplitter().convert(utf8.decode(bytes))) {
      final fields = row.split('\t');
      final ref = pattern.firstMatch(fields.first);
      if (fields.length != 2 ||
          fields.last.isEmpty ||
          ref == null ||
          int.parse(ref[1]!) < lastSection ||
          !seen.add(fields.first) ||
          (!sectionLocal && (ref[3] != null || int.parse(ref[2]!) <= last))) {
        throw FormatException('Invalid reader reference in $id');
      }
      lastSection = int.parse(ref[1]!);
      last = int.parse(ref[2]!);
      addPassage(pack, fields.first, fields.last);
    }
    if (pack.passageCount != lines) throw FormatException('Incomplete reader: $id');
    return ImportResult(pack);
  },
);
