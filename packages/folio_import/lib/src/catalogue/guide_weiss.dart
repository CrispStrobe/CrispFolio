part of '../catalogue.dart';

const _guideDraftSource =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
    'c177a38fdaf37870baeda33097231c42162517e4/authors/moses-maimonides/works/'
    'guide-for-the-perplexed/munk-arabic-script-draft-20270101/ar-tei.xml';
const _guideDraftDigest = 'e2035a9c26264668f38b247b01849f6e34684a027343ed890147d9ce8dcec558';

final _guideArabicDraft = CatalogueEntry(
  1.39,
  () => PackInfo(
    id: 'guide-arabic-munk-draft',
    title: 'Guide for the Perplexed (Arabic-script draft)',
    language: 'ar',
    author: 'Moses Maimonides',
    edition: 'دلالة الحائرين · Arabic-script machine draft from Munk',
    attribution:
        'Maimonides; Judeo-Arabic edition by Salomon Munk via Sefaria (Public Domain); '
        'CrispFolio Arabic-script machine rendering.',
    source: _guideDraftSource,
    revision: 'sha256:$_guideDraftDigest',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    notes: const [
      'Machine draft. 1,454 passages follow Munk’s Judeo-Arabic text.',
      'Hebrew and Aramaic quotations may retain their original script.',
    ],
  ),
  (info, load) async {
    final bytes = await load.bytes(Uri.parse(_guideDraftSource));
    if (sha256.convert(bytes).toString() != _guideDraftDigest) {
      throw const FormatException('The Arabic-script Guide does not match the published draft');
    }
    return importTei(utf8.decode(bytes), info, paragraphs: true);
  },
);

final _guideWeiss = CatalogueEntry.made(
  2876906 / 1000000,
  () => PackInfo(
    id: "maimonides-guide-weiss",
    title: "Führer der Unschlüssigen",
    language: "de",
    author: "Moses Maimonides",
    edition: "Adolf Weiss, Leipzig 1923–24, three books",
    translator: "Adolf Weiss",
    attribution:
        "Moses Maimonides, Führer der Unschlüssigen, translated and annotated by Adolf Weiss (1849–1924), Leipzig: Felix Meiner, 1923–24. From the Leo Baeck Institute collection, digitized by Universitätsbibliothek Johann Christian Senckenberg, Frankfurt, with the Center for Jewish History, New York. OCR by CrispFolio.",
    source: "https://sammlungen.ub.uni-frankfurt.de/freimann/content/titleinfo/4228387",
    revision: "sha256:99899fd4cf20d527b821e1279303fd92a9851c82aaac80cf17195af7ffa6fef3",
    licence: Licence.parse('LicenseRef-Public-Domain'),
    notes: [
      'Machine transcription draft of the three original Weiss volumes.',
      'Standalone running heads and duplicated page numbers were removed at page edges.',
      'All 178 chapters and 1,075 scan locators. Eight chapter openings use bookmark-page locators.',
    ],
  ),
  madeAt:
      'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
      'e6be8c6f519feef473658fb6412417e55cb9bca6/authors/moses-maimonides/works/'
      'guide-for-the-perplexed/weiss-1923-24/page-clean-20270101',
  madeSha256: '597159e56ca3df31a541d6493309441dab9550ec269e91c4988bd665d1a226af',
);
