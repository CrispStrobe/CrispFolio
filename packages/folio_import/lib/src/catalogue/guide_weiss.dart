part of '../catalogue.dart';

final _guideWeiss = CatalogueEntry.made(
  2878724 / 1000000,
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
    revision: "sha256:436d7210eb03c1c82d3d8abf49233e1a5b063696f9cf2ceec8729d433e1f7c0e",
    licence: Licence.parse('LicenseRef-Public-Domain'),
    notes: [
      'Machine transcription draft of the three original Weiss volumes.',
      'All 178 chapters and 1,075 scan locators. Eight chapter openings use bookmark-page locators.',
    ],
  ),
  madeAt:
      'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
      'd0919ab4f522cc718e99f8170369f4646833798f/packs',
  madeSha256: 'ee73148a0b9b1fae210cb35daac2c7767706db72e88269f368dc7b44b6773b6d',
);
