# Classical Arabic vocalized source corpus (AR-VOC)

Purpose: permissively licensed written witnesses, especially 10th–19th-century
philosophy, theology, law, adab, grammar and mysticism. Distinguish the marks
supplied by the witness from machine-inferred marks, and spelling-only text
from a complete reading (including case endings). Do not train on held-out
benchmarks.

The [reader index](hq-reader-integration.md) includes all nine published CSV files.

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
