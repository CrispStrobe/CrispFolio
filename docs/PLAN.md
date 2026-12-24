# Plan

Open tasks only.

1. **TUSTEP**: check Greek, Hebrew, Arabic, Coptic and Syriac against real files;
   so far only Latin, German, French and Greek were seen in use. Read footnote files
   (`%1` at the start of a line) as notes.
2. **App releases**: build and try on real iOS, Android, macOS and Windows
   devices; then store entries and signing.
3. **Big downloads on phones**: measure memory and time for `wlc` (84 MB
   source; a browser on a computer takes 20 seconds). If it is too much, publish finished
   packs for download.
4. **App languages**: titles and editions in our catalogue are still English in the German app.
   A third language needs a file like `app/lib/words/german.dart`.
6. **Translations**: compare services and models on texts with a printed translation, with the
   checks for doubts as measure.
   Word documents: translate the text of footnotes as well.
7. **Search by meaning**: finished directions for the public domain Bibles as a download,
   since a Bible takes 15 to 40 minutes on a computer. Better results for topics of one or
   two words.
8. **Native engines in the app**: `native/build.sh` for iOS and Windows, the libraries in the
   Xcode project for macOS, and faster arithmetic on newer ARM processors.
   In browsers: try relaxed SIMD on ARM, WebGPU, and larger models than 200 MB.
11. **Collections**: the columns of Migne for the Patrologia Graeca, which is cited by page and
   line of the scans.
12. **Variants**: the transcriptions of single manuscripts from Münster beside the text. Their
    readings are shown already (`folio manuscripts`), for the books that Münster has them for.
15. **More authors**: Cusanus, Baumgarten and Drey. Needs open transcriptions;
   for Baumgarten and Drey we have found only scans.
17. **Word analysis**: Persian, Syriac and Coptic. For Arabic, a model with a free licence.
18. **LOGION**: ask for the licence of the weights behind greCy's transformers.
19. **Greek corpora** (sizes checked December 2026):
    - Open Greek Corpus (81.9M tokens): the licences of the layers are not cleared, so it waits.
20. **Models for Greek and Latin** (each needs converting to our engine and
    checking against test texts): Logion BERT (MIT), SPhilBERTa, GreTa, SHLM-GRC-EN
    and Stanford Stanza GRC (Apache-2.0), the Dilemma lemmatizer (MIT, 4.2M
    parameters, ONNX) and Morpheus/ikelos (MPL-2.0).
    - **Names in Greek**: `UGARIT/grc-ner-xlmr` (MIT) marks persons, places and
      peoples; its authors report F1 of 93, 82 and 90 %. Our engine reads its kind of
      model already. It needs the layer that names the classes, a place to store them,
      and a list and search of the names in the app.
    - **Greek with Portuguese**: `UGARIT/grc-por-alignment-v3` is trained for this pair,
      but states no licence. Ask its authors.
    - **Links for modern languages**: awesome-align (mBERT) was about as good as our own
      method for German and English. It could help short texts, which teach little.
    - **Links for Hebrew**: Ugarit's model, given the text without points, could fill gaps
      (Ruth: 8.8 to 7.3 %). A model trained on the links of github.com/Clear-Bible/Alignments
      would have to beat 8 to 9 %, for whole books that it has not seen.
21. **Greek morphology engines** (checked December 2026). MPL-2.0 is allowed, so
    we need not write Ancient Greek analysis from scratch:
    - perseids-tools/morpheus (C) and ikelos, used by greCy (Python), both
      MPL-2.0 with a bundled stem library: the preferred routes, after checking
      where the stem library came from in the exact version.
    - alpheios-project/morpheus: an updated Greek stem library, file-level grant
      to check.
    - greek-accentuation, greek-inflection and greek-inflexion-eee (MIT): accent,
      syllable and paradigm work, useful beside a parser.
    - Avoid: PerseusDL/morpheus (CC BY-SA 3.0 US), defense-humanites/libmorpheus
      (AGPL parts), Diogenes (GPLv3), Eulexis (CC BY-NC 4.0).
    The greCy way is worth copying: predict the grammatical features, then choose
    the Morpheus analysis that fits them.
22. **Diacritics** for Hebrew, Arabic and Greek texts written without them. The marks are added to
    letters that stay as they are, and each says where it comes from. Models and measurements are in
    [CrispEmbed](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/diacritics.md) (lanes
    `DIA-01` to `DIA-10` there). One lane at a time, each a branch of its own:
    - **FD-1, from the texts we have** (done): `folio marks`, for assistants `add_marks`. Results on
      works not learnt from are in [DESIGN.md](DESIGN.md#points-and-accents).
      Words that were seen only with another prefix get their marks from that form.
    - **FD-2, from an edition** (done): words that stand in an installed text with the same letters
      take its marks, and the answer names the place. Open: quotations in another spelling.
    - **FD-3, with models** (commands done): Ichkil for Arabic and Nakdimon for modern Hebrew,
      through CrispEmbed. Words that FD-1 knows for certain stay as they are, which gives better
      results than the model alone: [docs/DESIGN.md](DESIGN.md#points-and-accents). Open, after
      `DIA-03`: the published files with fixed addresses, a version of CrispEmbed with this engine in
      `native/build.sh`, Android; then the same GGUF files in Dart for browsers.
    - **FD-4, in the app** (mostly done): the app adds the marks to a whole text and shows them in
      place of the bare words, also word by word, with a switch; doubtful words are underlined, and a
      tap tells how sure they are, the other readings or the edition. The marks are layers of their
      own, so the printed text is not changed. An installed model reads the words that the texts
      leave in doubt; the libraries in the app need the version of CrispEmbed that FD-3 waits for.
      Open: a switch for Arabic case endings.
    - **FD-5, whole texts** (done): the export writes the marks on demand and says where they come
      from (`folio export --marks`), and the transliteration of Arabic has its vowels.
    - **FD-6, our own models**: Biblical and rabbinic Hebrew is trained (`DIA-06`): on the test books of
      the Bible 76.0 % of the words are right with it, 72.0 % from the texts alone, 58 % with
      Nakdimon. It decides a doubtful word only where it is surer than the texts (`MarkModel.surer`);
      on the books for tuning that gave 81.1 instead of 78.6 %. For Ichkil the rule is worse (85.6
      instead of 87.9 %), so each model has its own. Open: publish it and add it to `markModels`
      for `hbo`; Greek (`DIA-05`).
