# Classical Arabic vocalized source corpus (AR-VOC)

Purpose: permissively licensed written witnesses, especially 10th–19th-century
philosophy, theology, law, adab, grammar and mysticism. Distinguish the marks
supplied by the witness from machine-inferred marks, and spelling-only text
from a complete reading (including case endings). Do not train on held-out
benchmarks.

The [reader index](hq-reader-integration.md) includes all twelve published CSV files, including [three Thaqalayn editions](ARABIC_THAQALAYN.md).

## Acquisition status (2026-12-26)

| Task | Source, rights and next check |
| --- | --- |
| AR-VOC-01 | Seven Arabic Hadith API files at `df57907be35291c91ad6a6691180e22ca9920784`; pinned Git blob hashes and sizes; Arabic text field only. [CTAN](https://ctan.org/tex-archive/macros/unicodetex/latex/hadith) explicitly calls its upstream Arabic text PD/Unlicense. [Upstream references](https://github.com/fawazahmed0/hadith-api/blob/df57907be35291c91ad6a6691180e22ca9920784/References.md) are heterogeneous: underlying vocalized edition not documented per book. Retain the declaration and this caveat; no translations, commentary or grades. Compare numbering and edition differences before aligning with Open-Hadith-Data. |
| AR-VOC-02 | Al-Māwardī, *Adab al-dunyā wa-l-dīn*, 11th c. [ClArTTS](https://huggingface.co/datasets/MBZUAI/ClArTTS/tree/2f6e820abba8b5168b346c43479a324d8d37e35a), CC BY 4.0, 9,500 train + 205 test segments. Read only file/text columns of pinned Parquet shards using range reads, not audio. An audiobook transcription is not a critical edition; final markings may reflect pause. |
| AR-VOC-03 | Arabic Wikisource: Muʿallaqa Imruʾ al-Qays (revision 532024), Lāmiyyat al-ʿArab, other Muʿallaqāt, al-Mutanabbī, al-Maʿarrī, Ibn al-Fāriḍ, al-Būṣīrī, Ibn Mālik. Wikisource contribution terms CC BY-SA 4.0; original poetry PD does not automatically clear fresh editorial vocalization. Do not mirror these in the permissive corpus without identified PD/CC0 editions. |
| AR-VOC-04 | [Dhad](https://github.com/tahaalrowaily/dhad/blob/main/DATA-LICENSE.md) declares scanned-book transcriptions CC0 where source PD. Checked `data/results/scan` exports: sample records from AAlexandrina-145041, AAlexandrina-071790, aub_aco000453 contain only accepted-task metadata and empty lines arrays, not passage text. Do not count as acquired. Look for actual released transcriptions, page-level rights, completeness, and supplied marks. OpenITI-derived data excluded. |
| AR-VOC-05 | De Sacy, *Chrestomathie arabe*; Kosegarten, *Chrestomathia Arabica* (1828); al-Ḥarīrī, *Maqāmāt*, de Sacy 1822, Beirut 1903 [AUB](https://hdl.handle.net/2333.1/x95x6gfv), [Columbia](https://hdl.handle.net/2333.1/sn02vft5). Historical public-domain editions, not yet inspected/transcribed page by page. ACO scans are not automatically vocalized text. |
| AR-VOC-06 | Inspect historical editions of Ibn Hišām's *Qaṭr al-nadā*, Ibn Abī Zayd al-Qayrawānī's *Risāla*, al-Ġazālī's *Iḥyāʾ*, Ibn ʿAṭāʾ Allāh's *Ḥikam*, al-Ṭaḥāwī's *ʿAqīda*, al-Nawawī, Ibn Mālik and Ibn al-Muqaffaʿ. Prefer pre-1931 editions with cleared editor rights. Locally run CrispEmbed HTR/OCR, verify marks against page images, preserve references and separate OCR output from human-reviewed readings. |
| AR-VOC-07 | ClArTTS split membership retained and exact unpointed overlap measured, not an independence guarantee. Hadith remains unassigned; split by work/source and near-duplicate clusters (including Quran quotations and common isnāds). Report DER/WER with and without final vowel marks on independent reviewed prose and poetry; do not treat sparse marks as fully vocalized labels. |
| AR-VOC-08 | HF author/work/source/variant catalog and manifest are updated atomically by the mirror. After verified HF commit, register immutable variant paths in app/CLI, use the existing two-column CSV importer, and add consumer references to Crisp Diacritics and CrispEmbed. Do not advertise missing editions. |

The Sunnah Arabic Corpus is CC BY-SA; Tashkeela is GPLv2, OpenITI CC BY-NC-SA.
DIA2/Fadel derivative labels do not resolve original source rights. Ashaar's
six-million-verse vocalization is inferred, not an authentic reference.
Digital Rāwī's modern, AI-assisted editions have no confirmed open data licence.

## Run

```sh
PYTHONPATH=tool python -m unittest discover -s tool -p test_arabic_vocalized.py
python -m pip install 'huggingface_hub==0.36.0' 'pyarrow==20.0.0'
python tool/mirror_arabic_vocalized.py --output build/ar-voc
# Only with HF_TOKEN for cstr/crispfolio-sources:
python tool/mirror_arabic_vocalized.py --output build/ar-voc --publish
```

Source tags are pinned by commit; Hadith API files and licence also verified
against Git blob hashes. Output is UTF-8 headerless two-column CSV (source
reference, text). Original marks and text are preserved; embedded Hadith line
breaks are folded to spaces; empty/non-Arabic Hadith rows are counted and
excluded. Each variant carries its source revision, hash, licence, credit,
passage count, letter/word/mark counts, and split. Final-mark count is a coverage
metric, not proof of correct grammatical iʿrāb. The source and manifest are
leased against the HF head, with collision checks and byte-for-byte readback;
no existing unrelated rows are removed. For a full catalog rebuild, stage the
released AR-VOC CSVs and their matching audit JSON under the output directory;
the builder verifies each digest and retains the records. A corpus with inadequate mark coverage
or duplicate references fails closed.

Use one publication runner and no matrix. Publication is explicit on main,
with one initial branch push to test/publish without waiting for shared PR CI.
Never commit bulk data to GitHub. All later acquisition uses the same path,
with a separately reviewed rights record and pinned input.

## AR-VOC-09 — Additional publisher prose (2026-12-26)

The first release is now merged (#63) and all nine remote CSVs were downloaded
at HF revision `e5fb8b807f6e71cbb75c7d49a0fa269c519cb131` and independently
SHA-256 verified: 45,687 passages, 2,505,061 Arabic word tokens, 2,293,163
marked words (91.54%).

Screened the complete 1,745-book Hallberg Arabic E-Book Corpus, using the
existing pinned metadata, TXT and HTML archives; 1,132 unmirrored nontranslation
books passed the individual original-work public-domain colophon and nonempty
text checks. The highest-coverage unmirrored prose within the target period is
Ibrāhīm Zaydān's 1900 *Nawādir al-ḫulafāʾ* (5,127/5,136 marked words,
99.82%). Supplementary historical prose: *Nawādir al-muṭriba* (1903, 48.58%),
Kurd ʿAlī's *Rasāʾil al-bulaghaʾ* (1908, 30.26%), and Elias al-Mawṣilī's
17th-century travelogue in Anton Rabbat's 1906 edition (7.38%). The latter
three are partial historical reading texts, NOT fully vocalized labels;
modern editorial sections and embedded verse must be segregated for modeling.
All payloads are complete publisher e-texts, not OCR; metadata, colophon,
text hashes, counts and source attribution are pinned in
`tool/hq_arabic_prose_supplement.json`. The [reader index](hq-reader-integration.md) now includes all four editions. Its immutable revision was advanced after checking all existing and new payload hashes.

The most highly marked other unmirrored books were predominantly 20th-century
children's adaptations or poetry. Do not substitute these for historical prose.
The following sources remain on hold:

- [Tarsian TEI](https://github.com/msank/tarsian-tei/blob/b1afc29d2eafc42552c1627abcdacd0ea9064bc0/LICENSE.md): actual edition CC BY-ND 3.0, conflicting with a TEI project listing mentioning CC BY 4.0. No mirror until reconciled.
- [Ahiqar](https://ahiqar.sub.uni-goettingen.de/editionguidelines.html): CC BY-SA.
- [Fiqh Corpus](https://github.com/arabic-digital-humanities/fiqh): mixed Shamela and Yaʿsūb provenance, conditional distribution/unknown rights; no bulk reuse.
- [Digital Rāwī](https://digitalrawi.org/): promising fully vocalized Calcutta II and al-Aġānī, but AI-assisted edition and no confirmed permissive data grant. Ask for explicit data licence and human-review scope.
- [Historical Arabic HTR ground truth](https://doi.org/10.17632/xz6f8bw3w8.1): CC BY 4.0 expert-transcribed 40 pages; only a fragmentary potential benchmark, not full HQ prose. Inspect text and mark coverage before importing.
- [Arabic Papyrology Database](https://www.apd.gwi.uni-muenchen.de/apd/project.jsp): vocalized search layer, no permissive bulk data grant identified.

No new complete cleared vocalized editions of al-Nābulusī, Ibn al-Nadīm,
Mullā Ṣadrā, the Risāla or Iḥyāʾ have been identified in this batch.
