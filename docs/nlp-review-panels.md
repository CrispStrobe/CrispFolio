# Independent POS review candidates

These are unlabelled samples for **evaluation only**. Keep the output outside training, distillation, vocabulary construction, threshold tuning and model selection. No score or independence claim follows from inclusion.

The [CrispFolio manifest snapshot](https://github.com/CrispStrobe/CrispFolio/tree/ad4691881350f834ee83a07c4280cb57d3711683/tool) includes [PR 94](https://github.com/CrispStrobe/CrispFolio/pull/94). The builder prints full attribution, rights evidence, byte sizes and hashes for each file. The first five use the [pinned source mirror](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/2b3bd0b3bd6cbb8c57bfe3ec7ba4685383a8e353).

| Language | New evaluation target | Rights and review points |
|---|---|---|
| ar | al-Kāfī I.3, Kitāb al-tawḥīd, 214 reports | Thaqalayn CC BY 4.0. Keep report references. Check shared chains, scripture and repeated reports against earlier Arabic sets. |
| ar | Bar Hebraeus on the human soul, Hindawi 73717407 | Public-domain original in Hallberg’s CC BY 4.0 corpus. Check for modern editorial introductions. |
| grc | Proclus, Elements of Theology | Vetera Novis CC BY 4.0 Greek TEI. Check Dodds edition credit and reject apparatus or quotations from Plato and Aristotle. |
| he | Lilienblum on the Talmud, PBY 661 | Public domain in Israel and the US per Ben-Yehuda manifest, 1912 edition. Exclude quotations from earlier rabbinic works. |
| la | Sepúlveda, Apologia, Salamanca W0095 | School of Salamanca CC BY 4.0 TEI. Check citations and historical spelling. |
| fa | Khayyam, quatrains 1–9 | [Ganjoor snapshot terms](https://github.com/sajad2025/ganjoor/blob/c186d39fcddeab3597c240f2d851f66e127624e1/LICENSE-DATA), CC BY 4.0 compilation. Only verse fields enter the panel. Keep attribution and review poem attribution separately. |

These selections add authors or editions outside the principal v3 sources. Persian poetry broadens coverage beyond pesOPV and Tatoeba. Reusing the Arabic collection requires checking individual works and quotations. Keep share-alike and research-restricted data outside this builder’s source list.

## Run on a hosted worker

Use Python 3.10+ and the standard library. The first command only prints metadata. Sampling fetches pinned files into memory for one language, validates each SHA-256 or Git blob ID and size, then screens against the supplied local exclusions.

```sh
python3 tool/build_nlp_review_panels.py > plan.json
python3 tool/build_nlp_review_panels.py --sample --language ar \
  --exclude ar.raw ar.expand.jsonl padt.jsonl > ar.review.json
```

Adapt the example to include **every** previous train, development and test set, including projected, expanded, distilled and external evaluation rows. Repeat for `grc`, `he`, `la` and `fa`. Exclusions are UTF-8 JSON Lines with a token-string array in column three (CrispEmbed raw, expanded or projected rows) or in a `words` field. Convert other formats to the same surface-token representation first. The report records exclusion file hashes and counts of usable rows. A missing split cannot be inferred. Verify coverage against model receipts before annotation.

The builder extracts paragraphs or reports, folds whitespace, segments prose heuristically, retains predominantly target-script passages up to 80 whitespace tokens, and ranks by stable SHA-256. It rejects shared six-word windows after case, combining-mark, spacing and Arabic/Persian letter normalization. Each genre receives up to eight candidates. Empty panels fail. Sampling changes layout and omits selected TEI editorial elements. Consult original source references for boundaries and readings.

## Hadith in al-Ṭūsī

The [Tahḏīb review panel](nlp-panels/tahdhib.review.json) uses the Arabic report bodies from volumes 2–5. It contains eight passages per volume and 1,248 whitespace-delimited tokens before annotation. The report retains individual hadith references, source hashes and [Thaqalayn attribution](ARABIC_TUSI.md#volumes-25). Prepare a blank sheet with `python3 tool/compare_nlp_reviews.py docs/nlp-panels/tahdhib.review.json` or load the panel in `tool/review_nlp.html`.

To reproduce the sample, use the continued Arabic source rows, prepared PADT test rows, PUD surface tokens and the earlier Arabic review passages. Convert the PUD and earlier review passages to JSON Lines with a `words` array. Use the four digests and filenames recorded in the panel.

```sh
python3 tool/build_nlp_review_panels.py --tahdhib --language ar --sample \
  --exclude ar.soft.jsonl previous-ar.jsonl padt.jsonl ar-pud-review.jsonl > tahdhib.review.json
```

Two hosted extractions produced the same SHA-256, `ce4b5b3bd8dae0601c99b8b7b41cfd5a0121c6db2ac712671f0f5ee04978b92f`. The six-word screen covers the four recorded files and the selected passages. It can miss different versions of the same narration or chain. Compare each passage with the full report and check parallels across collections before accepting annotations. These samples are reserved for evaluation.

## Acceptance

1. Check exclusion receipts, edition provenance, rights and attribution. Record any overlap with previously seen authors, works or translations. Reject suspect passages even when spelling or clitic boundaries evade automatic matching.
2. Have two readers independently mark token boundaries and UPOS without seeing model predictions. Adjudicate discrepancies and record provenance. Keep accepted passages separate from development data.
3. Freeze accepted IDs and annotations before scoring. Report token counts, agreement and per-genre errors. These small samples support error analysis only. Extend by independent works before estimating population accuracy.

## Blind review

Send each reader a separate blank sheet. Each entry takes an ordered array of pairs like `[["قال","VERB"],["زيد","PROPN"],[".","PUNCT"]]` in `tokens`. Preserve the original characters and split only at surface boundaries. Readers may disagree about where those boundaries fall. Use the 17 Universal POS tags, including SYM. Keep the two original sheets and any adjudicated version separate.

```sh
python3 tool/compare_nlp_reviews.py ar.review.json > blank.json
python3 tool/compare_nlp_reviews.py ar.review.json --compare first.json second.json > agreement.json
```

The comparison validates IDs and complete text coverage. It computes micro F1 between readers for exact spans and for exact spans with matching tags. Every disagreement goes to adjudication. This measures reader agreement. A system evaluation requires a separate run against the frozen adjudicated data.

A hosted extraction check found eight passages in each of the six panels using the corresponding distilled POS rows and external POS benchmark as exclusions. This covers only the specified files. Al-Kāfī I.3 also served as development data for the separate Arabic vowel model. Keep it out of independent vowel or joint evaluation.

## Local annotation and model scoring

Download [the offline reviewer](../tool/review_nlp.html) as an HTML file and open it locally in a modern browser. Choose a screened panel JSON file. The reviewer checks passage identifiers and shows edition credits. The highlighted chunk starts at the next non-space character. Shorten it to split off punctuation or another surface token, then select a POS tag. **Undo last** returns to the preceding token. **Save draft** downloads a partial sheet. To resume, open the same panel and use **Resume** with the draft. The reviewer blocks completed export until all passages have been covered. It sends no data and contains no predictions.

Have each reader start with a blank sheet. Use the existing comparison tool and adjudicate disagreements before scoring the model. The [native scorer](../tool/score_nlp_review.py) checks complete text coverage and converts the helper’s UTF-8 byte offsets to character positions. Missed and extra tokens affect the denominator. The result contains aggregate span F1 and joint span-plus-POS F1 by genre, together with file hashes.

```sh
python3 tool/score_nlp_review.py ar.review.json ar.adjudicated.json /path/to/crisp-ar /path/to/ar.gguf
```

All six panels passed an offline Chromium workflow test with temporary placeholder tags. The five native scoring runs also used placeholder tags to check the file format and offsets. These checks yield no linguistic accuracy estimate. No placeholder sheet belongs in a training or evaluation set.

## Arabic written tokens and clitics

For a written-token POS sheet, keep the original spelling and pick one POS for each supplied written word. In a separate UD-style component pass, record literal clitic boundaries on the same text. Keep the definite article attached to its nominal and record conjunction, preposition and pronominal clitics according to the Arabic UD convention. The source bytes must still concatenate to the written form. Record elided or normalized spellings separately so an evaluator can mask their nonliteral boundaries. [Arabic UD tokenization](https://universaldependencies.org/ar/index.html)

QCRI WikiNews and NoorGhateh use a finer morphology convention that separates the article. CrispEmbed reports their published annotation and an article-attached projection on the same predictions. On screened WikiNews, the article-attached reference has 3,209 split words, compared with 6,809 in the published reference. Keep the source convention with every sheet and benchmark score. [CrispEmbed clitic comparison](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/arabic-literal-selection/README.md)

## Persian cross-checks outside the six panels

The [Persian Digital Library manifest](../tool/persian_works.json) adds 110 works from the Roshan Institute at the University of Maryland. The [edition notes](SOURCES.md) describe their Ganjoor origin, the parallel files and missing edition information. The snapshot at [1d9ec24](https://github.com/PersDigUMD/PDL/tree/1d9ec2450d62874f60dc5fd9e6c55c7048c5a36c) is CC BY-SA 4.0. Reserve this source for evaluation. Exclude it from training, distillation, vocabulary construction, threshold tuning and checkpoint selection.

For a future blind review, compare Nāṣir-i Khusraw’s travel prose (`pdl.naserkhosro.safarname`) with Hujvīrī’s Sufi prose (`pdl.hojviri.kashfol-mahjoob`). Use the verse selection `pdl.saadi.golestan` as a separate poetry sample. It cannot measure performance on the prose of the *Golestan*.

Retain the source path, revision, passage ID, attribution and original spelling. Group parallel spellings of a passage together and check for overlap with Ganjoor, pesOPV and the existing evaluation panel. Freeze passage IDs before prediction. Have two readers annotate and adjudicate each sample. Report prose and verse separately, including raw span F1 and POS on agreed boundaries. These works have no new scores or labels here.

## Keep the Hebrew panel separate

The [Ben-Yehuda classics manifest](../tool/ben_yehuda_classics.json) records 400 texts covering 1,281 works, with original paths, authors, translators, editions and SHA-256 digests. Credit the Project Ben-Yehuda volunteers. The public-domain texts provide about 9.4 million words for possible Hebrew training. They do not supply gold POS tags.

Before deriving training labels, exclude Lilienblum and the PBY 661 review text, including reprints, alternative editions and quoted passages. Check overlap with the existing pointed and unpointed Ben-Yehuda selections. Split by work and translator before tokenization and retain the original identifiers with the labels. The five published POS checkpoints predate this expansion.

## Arabic, Ancient Greek and Latin additions

The [32 additional OpenITI witnesses](../tool/tafsir_openiti_2.json) bring the [tafsīr index](../tool/tafsir_index.json) to 66 entries from `openiti-tafsir` at this revision. All 66 carry CC BY-NC-SA 4.0. Keep them outside training and model selection. For a permitted noncommercial cross-check, separate quoted Quran from commentary, track missing verses and avoid treating absent vowel signs as explicit negatives.

The [church catalogue](CHURCH_SOURCES.md) identifies two public-domain Greek modules, `church.eusebius-grc` and `church.constantine-grc`. They offer historical prose for future annotation. Reserve entire works before deriving any labels. For Latin, the 2,620 passages in `church.friedberg-ii` are Michael Schonhardt’s CC BY 4.0 digital edition of Friedberg’s decretals. Preserve the credit and inspect the OCR corrections before selecting text. Keep the separately licensed noncommercial LiLa encyclicals outside training. Identical section numbers across editions do not establish parallel sentences.
