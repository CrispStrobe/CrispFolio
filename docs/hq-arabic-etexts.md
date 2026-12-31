# High-quality Arabic e-texts (HQ-AR)

This acquisition lane prioritizes edited publisher e-books and scholarly transcriptions, not scans, automatic OCR, or automatically generated vowel marks. All editions and derivatives retain source attribution and individual byte pins. The payloads are stored in the CrispFolio Hugging Face dataset, not Git.

## HQ-AR-01 — Historical Hindawi editions

* Source: Andreas Hallberg (2024), *The Arabic E-Book Corpus*, v1, University of Gothenburg, Swedish National Data Service ([record](https://researchdata.se/en/catalogue/dataset/2024-145/1), [DOI](https://doi.org/10.5878/7rbh-gy93)), CC BY 4.0. Compiled from publisher EPUBs; the original publisher colophons were retained in the HTML distribution, then removed from the supplied Pandoc TXT distribution.
* Selection: 122 publisher books, including all records marked as nontranslations with a numeric source publication date before 1900 (except the explicitly identified modern children's retelling of Ḥayy ibn Yaqẓān), and 27 manually selected older works with unknown or later edition dates. The source date may be a publication/edition date, not the date of composition. The corpus is not a critical edition of each work; it may include modern prefaces, commentary, and publisher/editorial additions. The corpus compiler filtered the dataset to PD or CC BY 4.0; each included volume additionally has a text-specific publisher public-domain notice. Covers/HTML design are not redistributed. The anomalous date on the attributed Maʿāriǧ al-quds is preserved as source metadata, not asserted historically.
* Local audit: 122 individual original-work rights notices and TXT SHA-256/size pins; full input archive SHA-256 pins, including HTML and TSV metadata. No replacement of source characters. 8,093,789 publisher-metadata word count; note that this count uses a different tokenization than the Arabic marked-word audit.

Highlights:

| Works | Volumes | Publisher word count |
|---|---:|---:|
| Rasāʾil Iḫwān al-Ṣafāʾ | 4 | 549,855 |
| Ibn Sīnā: psychology, Eastern logic, treatise on love | 3 | 49,179 |
| al-Fārābī: Virtuous City | 1 | 26,266 |
| Ibn Ḥazm: Ṭawq al-ḥamāma | 1 | 47,697 |
| al-Ǧabartī: ʿAǧāʾib al-āṯār | 5 | 748,910 |

Other highlights: Ibn Ṭufayl, al-Ǧāḥiẓ, al-Maʿarrī, Abū Ḥayyān al-Tawḥīdī and Ibn Miskawayh, Ibn Baṭṭūṭa, Bar Hebraeus, Ibn al-Muqaffaʿ, Afġānī, ʿAbduh, al-Šidyāq, al-Ṭahṭāwī, 19th-century historiography, literature and poetry.

## HQ-AR-02 — Scholarly Graeco-Arabic edition

Galen, *Commentary on Hippocratic Aphorisms* (Arabic, *Tafsīr kitāb al-fuṣūl*), University of Manchester, 2017, [Graeco-Arabic Studies](https://www.graeco-arabic-studies.org/texts). The complete TEI file explicitly declares CC BY 4.0 in its own publication statement. We retain the unmodified TEI plus a plain reading-text derivative, preserving headings, paragraphs and quotations and removing page milestones. Attribution is in both catalog entries and the importer. The separate Ibn Riḍwān witness was audited but excluded: its actual XML declares CC BY-SA 4.0, despite the project's general licence information.

## HQ-AR-05 — Four additional historical prose editions

The [prose supplement](../tool/hq_arabic_prose_supplement.json) adds Ibrāhīm Zaydān’s *Nawādir al-ḫulafāʾ* and *Nawādir al-muṭriba*, Kurd ʿAlī’s *Rasāʾil al-bulaghaʾ*, and Elias al-Mawṣilī’s 17th-century travelogue in Anton Rabbat’s 1906 edition. These complete Hindawi publisher e-texts have individual public-domain original-text colophons and CC BY 4.0 dataset attribution. The first is nearly completely marked at the word level (99.82%); the others have partial marking (48.58%, 30.26%, and 7.38% respectively). The original text bytes and the historical scope of each edition are retained. The [reader](hq-reader-integration.md) lists the earlier Arabic reading texts; the additional supplement is described below.

## HQ-AR-06 — Three additional classical editions

The [classical supplement](../tool/hq_arabic_classical_supplement.json) adds al-Ḫwārizmī’s *Mafātīḥ al-ʿulūm* (1930 edition, 37,182 Arabic words), Ibn al-Ǧawzī’s *Aḫbār al-ḥumqā* (1928, 35,795 words), and Louis Cheikho’s four Graeco-Arabic treatises (1923, 19,399 words). All three publisher colophons explicitly identify the original text as public domain; the Hallberg corpus is CC BY 4.0. The bounded ZIP range importer verifies the metadata, individual HTML/TXT pins, CRC and rights, without downloading both complete archives. All 991,631 text bytes and the HF manifest entries have been independently reopened and verified at [revision `660d2884`](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/660d2884fd8702ae64c0862a62ff211a5e475a20). Their 92,376 word tokens contain 16,199 marked words; none is verified fully vocalized gold.

CrispEmbed screened the main text of al-Ḫwārizmī and Ibn al-Ǧawzī and used teacher agreement to obtain 12,616 automatic nominal and finite-verb training labels. The classical replay fits improved pointed agreement in both seeds against matched Tafsir controls and lost agreement with vowels removed. The whole Cheikho edition remains reserved for independent annotation. [CrispEmbed source receipt and benchmark](https://github.com/CrispStrobe/CrispEmbed/blob/492bb3b2c6417fdcd08f9b1cee9ef15778e2a57e/docs/validation/nlp/tafsir-classical-replay/README.md)

The Cheikho review packet pins 27 passages and 215 word targets from four parts of the collection. Eleven passages form a model-assisted exact POS pilot. The remaining 16 are reserved for human annotation. [CrispEmbed review packet, source offsets and diagnostic scores](https://github.com/CrispStrobe/CrispEmbed/blob/410d4ee1845a54432395ff50e192144b9e7f29b6/docs/validation/nlp/cheikho-pos-review/README.md)

The native component audit recovered ten of the contextual model’s 30 bare-word pilot errors by selecting the lexical base. The same projection lost 474 correct decisions on PADT with the general model. For the 16 reserved passages, record component boundaries and tags alongside the selected word-level UPOS. [CrispEmbed component audit](https://github.com/CrispStrobe/CrispEmbed/blob/97eb57f1854ec6ca93c606894448b6d93febe4d4/docs/validation/nlp/cheikho-clitic-projection/README.md)

The follow-up POS selectors use two Hindawi development works with teacher-derived tags. They gain seven PADT tags and lose tags on the reserved Hindawi works. The comparative source review found that Arabella needs a verified dataset export and terms, and that QuranMorph's bundled licence gives conflicting Creative Commons terms with an added use restriction. The dense Hindawi supplement supplies marked contexts for paired-spelling studies. Independently reviewed POS labels are still needed. [CrispEmbed fit, transfer scores and source review](https://github.com/CrispStrobe/CrispEmbed/blob/433981b2daa9bd1a7e0297086d94629fc5c27d3e/docs/validation/nlp/arabic-pos-evidence/README.md)

CrispEmbed trained name candidates from the CC BY 4.0 IAHLT Arabic entity release. The separate, manually reviewed IAHLT morphology release is CC BY-NC-SA 4.0 and used for evaluation only. Its five articles are reserved by URL and document ID before deriving entity training and calibration rows. The name candidates raise PUD's perfect-selection ceiling to 90.94%. The override regresses on PADT. [Pinned corpora and transfer scores](https://github.com/CrispStrobe/CrispEmbed/blob/2d85ab5dd3b2c0acca19cbd0560ecb3252c8bdec/docs/validation/nlp/arabic-name-candidates/README.md)

## HQ-AR-07 — Dense publisher-edited supplement

[Nine complete e-texts](../tool/hq_arabic_dense_supplement.json) were selected from 36 separately inspected original HTML/TXT members of Hallberg v1. The six densest are modern Arabic translations of historical literature: *Heidi*, *The Call of the Wild*, *Around the World in Eighty Days*, Martens's Chinese fairy tales, *Robinson Crusoe* and *The Red Badge of Courage*. Each translation has its own explicit CC BY 4.0 publisher grant and named translator/reviewer, and the original-work public-domain colophon. The three partially marked original Arabic works are al-Hāšimī's prosody manual *Mīzān al-ḏahab*, Gibran's *al-Badāʾiʿ wa-l-ṭarāʾif*, and Ḥāfiẓ Ibrāhīm's *Suʾāl wa-ǧawāb*. These are complete publisher e-texts, not OCR, not marked by our model, and not certified full classical vocalization.

All 2,036,379 text bytes are independently reopened at [revision `8346d7ae`](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/8346d7ae9212e6d7517a0836b02aa7cea7e69278); exact audit registry, catalog and manifest verified. 131,964 Arabic words, 96,167 with marks; the six translations alone have 89,214 words and 84,713 marked. Reader pins retain the exact SHA-256, revision and translator/editor credit. The existing coverage filter measures source marks, not prediction accuracy. The modern translations are labelled explicitly and must be split by connected editor/translator clusters for modeling. See the [CrispDiacritics research report](https://github.com/CrispStrobe/crisp-diacritics/blob/a477832ec615745d3bc1400bdc53d4fd154edfb0/experiments/arabic-context/dense.md).

## Arabic vocalization and evaluation

Before HQ-AR-07, across the 130 plain-text sources, the pinned audits count 6,833,012 Arabic word tokens, of which 889,595 contain at least one of the ordinary Arabic vowel marks (including shadda/sukūn and dagger alif): **13.02% marked**. The new nine-text supplement adds 131,964 tokens, 96,167 marked (139 plain-text sources total). This measures the presence of marks, not complete vocalization or grammatical correctness. The source's publisher word counts, derived word counts, and underlying text/edition quality are separate measures. Partially marked material can support lexicon discovery, masked-label training, genre-specific adaptation and language modeling. Never use absent marks as verified negative labels. Do not mix held-out works or near-duplicate editions into the training set.

## Reproduce / publish

```sh
python -m unittest discover -s tool -p test_hq_etext.py
python tool/mirror_hq_etext.py --cache /tmp/hq-cache --output /tmp/hq-etext
# Only a maintainer with an authorized dataset write token:
python tool/mirror_hq_etext.py --cache /tmp/hq-cache --output /tmp/hq-etext --publish
```

The importer verifies archive/file pins, individual colophon notices, TEI-specific rights, paths, marked-word counts, catalog collisions and data before publishing. The write uses a pinned HF parent commit and refuses to replace existing immutable content. Each remote payload and all catalog tables are checked at the returned revision. A single dedicated GitHub Actions job performs explicit publication; no downloads in ordinary app CI.

## Next priorities

- HQ-AR-03: acquire authoritative born-digital fiqh (across madhāhib), al-Nābulusī, Ibn al-Nadīm's *Fihrist*, Mullā Ṣadrā and other Safavid philosophy; obtain work/version-specific redistribution terms and edition data. Many available traditional-text sites have no explicit permissive digital-edition licence; availability alone is not clearance.
- HQ-AR-04: acquire permissively licensed, manually checked Judeo-Arabic and medieval Hebrew works (Ibn Tibbon, rabbinic philosophy, correspondence). Separate textual editions from manuscript images and OCR.
- HQ-AR-05: expand to additional classical Arabic e-book editions beyond this historic subset after verifying author, work, dates and edition rights; use independent publisher/edition splits for CrispDiacritics evaluation.
- HQ-AR-06: isolate historical main text from modern introductions during downstream modeling; document the resulting reading-text transformation and edition-specific attribution. Preserve original source bytes in the catalog.
- HQ-AR-07 completed. The [reader](hq-reader-integration.md) uses a verified snapshot with both collections.
