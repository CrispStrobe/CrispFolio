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

## Arabic vocalization and evaluation

For the 123 plain-text sources, the pinned audit counts 6,610,911 Arabic word tokens, of which 832,885 contain at least one of the ordinary Arabic vowel marks (including shadda/sukūn and dagger alif): **12.6% marked**, not 12.6% fully marked and not a quality/correctness score. The source's publisher word counts, derived word counts, and underlying text/edition quality are separate measures. Partially marked material can support lexicon discovery, masked-label training, genre-specific adaptation and language modeling. Never use absent marks as verified negative labels. Do not mix held-out works or near-duplicate editions into the training set.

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
- HQ-AR-07: verify Hugging Face publication and pin the app to a revision containing all approved concurrent corpus additions; use existing lightweight CI.
