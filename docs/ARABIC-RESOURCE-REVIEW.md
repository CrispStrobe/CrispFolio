# Additional Arabic lexical resources

Apply [the corpus tiers](CORPUS_LICENCE_TIERS.md) separately to each dataset, model and program. Tier A candidates still require attribution and a packaging check. Tier B is for separate optional resources outside Store distribution. The corpus policy does not clear a GPL library for linking into the app. A model card does not grant redistribution rights over its training set.

## Optional classical Arabic dictionary

[Al-Qāmūs al-muḥīṭ](https://hdl.handle.net/20.500.11752/ILC-97) by al-Fīrūzābādī, digital edition by Ouafae Nahli, Arsalane Zarghili and Mustapha Khalfi. CrispFolio distributes the Arabic excerpts separately as `qamus-ar` under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) in Tier B. The [archive list](../tool/data/qamus_sections.json) pins each section by identifier, rights URI, bitstream and SHA-256. ILC-102 through ILC-104 returned HTTP 401 during review and are excluded. The 26 accessible records include final ث in ILC-111. Section labels alone cannot establish completeness.

Of 54,713 noun, adjective and verb records, 36,700 passed the selection checks. Each needs a lemma, part of speech, root and Arabic excerpt. The first Arabic word of the excerpt must match the lemma allowing limited prefixes and pronouns. Three or four radicals must occur in order, accounting for shadda and seated hamza. This drops many legitimate weak roots and irregular forms. It also removes misleading pairs such as كتاب under ب و ب in بابات الكتاب. Homographs remain distinct. A match supplies dictionary evidence, not a contextual sense decision. There is no direct entry for نبوّة in this selection. Keep the separately curated Lane reading available.

The expanded TEI records grammar separately and labels attribution and source locations as notes. Each article retains its original file and record number. Automatic English links are excluded. To reproduce the selection from the repository root with new output paths, run

```sh
python3 tool/qamus.py --expanded --download qamus-sources qamus-selected.xml
dart run tool/qamus_pack.dart qamus-selected.xml qamus-ar.folio
gzip -nc qamus-ar.folio > qamus-ar.folio.gz
```

The catalogue digest applies to the published gzip bytes. Compression libraries may produce different bytes. Verify the TEI digest in the builder and compare the uncompressed pack against the release manifest before publishing a new version.

## Original four-section pilot

[Al-Fīrūzābādī, al-Qāmūs al-muḥīṭ](https://hdl.handle.net/20.500.11752/ILC-97), digital edition by Ouafae Nahli, Arsalane Zarghili and Mustapha Khalfi. Four ILC4CLARIN child records were individually checked for [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). The resulting Arabic excerpt dictionary stays under that licence, separately distributed in Tier B. The raw reviewed sections, generated TEI and optional pack are mirrored in `cstr/crispfolio-sources` at `lexicons/b/qamus-ilc-pilot/` and `packs/qamus-ilc-pilot.folio.gz` (Tier B, `27e90e5c`); no archive or dictionary content is bundled in the app.

| Section by final radical | Included | Incomplete |
|---|---:|---:|
| [Hamza](https://hdl.handle.net/20.500.11752/ILC-98) | 1,222 | 3 |
| [Sīn](https://hdl.handle.net/20.500.11752/ILC-110) | 2,031 | 7 |
| [Wāw](https://hdl.handle.net/20.500.11752/ILC-115) | 1,865 | 3 |
| [Yāʾ](https://hdl.handle.net/20.500.11752/ILC-128) | 1,653 | 0 |

From the repository root, choose new output filenames. The first command downloads only missing sections and checks the four ZIP digests. Omit the flag for offline use with the files named 98.zip, 110.zip, 115.zip and 128.zip. The second command verifies the exact TEI and checks the notices in every resulting article.

```sh
python3 tool/qamus.py --download qamus-sources qamus.xml
dart run tool/qamus_pack.dart qamus.xml qamus.folio
```

The converter takes the noun, adjective and verb XML files once, retaining the supplied lemma, POS, root, Arabic excerpt, source file and one-based record number. It omits missing fields and automatic English links to Salmoné. For example, an English gloss for respiration is attached to a verb in the sīn section. The noun entry for نَفْس supplies useful evidence for the sense of soul. Neither a shared root nor a matching unpointed lemma identifies the intended sense. Counts measure articles, including homographs, and the XML analysis can be incomplete. This is a headword dictionary with roots displayed in the article. The pilot does not build a dedicated root index.

## Arabic name and morphology evidence

The [Arabic Gazetteer v0.1.0](https://huggingface.co/datasets/Bayanat-Labs/arabic-gazetteer/tree/443f3d61c2c10f35f6522e4eb3222f48bec4c01a) by Bayanat Labs is CC BY 4.0. It contains GeoNames data under CC BY 4.0 and Wikidata data under CC0. The [Arabic Entity Atlas](https://huggingface.co/datasets/Bayanat-Labs/arabic-entity-atlas/tree/74989e75ee7fb053a181aa71c5df66b6f18a623a) by Bayanat Labs is a CC0 export of Arabic Wikidata labels, aliases and entity classes. The pinned names support spelling and place or person review in context. Their labels describe entities. A matching word can still be a common noun or adjective in a reading passage.

The [NoorGhateh public XML sample](https://zenodo.org/records/18138582) by Behrouz Minaei-Bidgoli is CC BY 4.0. It contains 313 written forms from a jurisprudence excerpt with 510 parsed morphemes. CrispEmbed reserves the sample for independent evaluation. It scores 261 byte-aligned words, with 145 annotated split words. The public file is a small reference for reviewing bound clitics and coarse morphology. The reader already offers the same title as `openiti-sharai` in the [OpenITI catalogue](OPENITI_READINGS.md). An edition overlap check found 51 normalized five-word windows shared with NoorGhateh, covering 103 of its 313 words. Treat the two sources as overlapping evidence. The reader's OpenITI witness remains CC BY-NC-SA 4.0. [CrispEmbed NoorGhateh benchmark](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/arabic-noorghateh/README.md)

The [QCRI WikiNews reference](https://github.com/kdarwish/Farasa/tree/d1fa27050cee4af81b47b6f39ac671cefb22e049) supplies 18,300 manually segmented and tagged words. Its release specifies evaluation and allows copying and distribution. CrispEmbed reserves it for evaluation and retains 15,913 words after projection and overlap screening. The source noun tag covers both common and proper nouns. [CrispEmbed WikiNews benchmark](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/arabic-wikinews/README.md)

## Next candidates for evaluation

| Source | Terms and intended use |
|---|---|
| [Wikidata Lexemes](https://www.wikidata.org/wiki/Wikidata:Licensing) | A, CC0 structured Lexeme data. Retain Arabic lexeme, form and sense IDs. Show direct sense glosses separately from linked entity labels. |
| [Arabterm](https://github.com/forzagreen/arabterm) | Declares CC BY 4.0. Evaluate Arabic, French and English technical meanings after checking each underlying dictionary and provenance. Keep modern terminology separate from medieval evidence. |
| [CAMeL Tools](https://github.com/CAMeL-Lab/camel_tools) and [Camel Morph MSA 1.0](https://github.com/CAMeL-Lab/camel_morph#data-license) | A, MIT software and CC BY 4.0 named data release. Use as a reference for the existing C++ implementation. Other CALIMA databases require independent review. |
| [Arabic-Conjugator](https://github.com/awillborn/Arabic-Conjugator) and [LemmaTag](https://github.com/Hyperparticle/LemmaTag) | A, MIT code. Compare generated forms and joint tagging separately. Check dependencies, data and checkpoints independently. |
| [Multilingual E5-small](https://huggingface.co/intfloat/multilingual-e5-small) | A, MIT weights. Reuse the existing retrieval encoder to compare local context with short glosses. Evaluate on new books and keep an abstention option. |
| [Arabic Triplet Matryoshka V2](https://huggingface.co/Omartificial-Intelligence-Space/Arabic-Triplet-Matryoshka-V2) | A candidate, Apache-2.0 model card. Compare against E5 for Arabic-only retrieval before considering another download. |
| [CAMeLBERT Mix](https://huggingface.co/CAMeL-Lab/bert-base-arabic-camelbert-mix) and [CA POS-MSA](https://huggingface.co/CAMeL-Lab/bert-base-arabic-camelbert-ca-pos-msa) | A candidates, Apache-2.0 cards. Mix covers several registers. CA POS-MSA is fine-tuned on modern PATB. Use only as a soft POS comparison. See the [earlier CA study](../tool/arabic_camelbert/README.md). |
| [GNRA](https://github.com/CAMeL-Lab/Arabic_GNRA_Lexicon#license) | B, CC BY-SA 4.0 lexicon, MIT code. Test collective nouns and agreement. Verify any separate rule files before redistribution. |
| [Classical frequency lists](https://github.com/CAMeL-Lab/Camel_Arabic_Frequency_Lists/blob/main/LICENSE.txt) and [Wild Diacritics](https://github.com/CAMeL-Lab/wild_diacritics#license) | B, CC BY-SA 4.0. Compare frequency priors and test preservation of partial pointing. Keep frequency distinct from meaning. |
| [ElixirFM](https://github.com/otakar-smrz/elixir-fm/blob/master/Haskell/ElixirFM/ElixirFM.cabal) and [Arramooz](https://github.com/linuxscout/arramooz/blob/master/LICENSE) | Haskell package GPL-3.0-or-later and Arramooz GPL v2. Evaluate as separate offline comparators. Retain source and check every component before distributing. |
| [UD Arabic PUD](https://universaldependencies.org/treebanks/ar_pud/) and [PADT](https://universaldependencies.org/treebanks/ar_padt/) | B, CC BY-SA 3.0 and CC BY-NC-SA 3.0 respectively. Use only for permitted evaluation. [NYUAD](https://universaldependencies.org/treebanks/ar_nyuad/) annotations exclude underlying PATB text. |

## Hold for separate review

- [Qabas](https://sina.birzeit.edu/qabas/about) carries ND terms and is excluded under project policy.
- [Sarf](https://github.com/alsaydi/sarf) declares MIT but identifies [an earlier GPLv2 project](https://sourceforge.net/projects/sarf/) as its source. Resolve the chain of permissions before copying code or tables.
- [MAQAM](https://github.com/CAMeL-Lab/MAQAM-Quranic-Corpus#license) declares CC BY 4.0 for data and annotations, MIT for code. [Tanzil](https://tanzil.net/docs/Text_License) includes a verbatim-copy condition. Review separable annotation fields, underlying text, model assets and databases individually before including them.
- [CAMEO dictionaries](https://github.com/openeventdata/arabic_dictionaries) and [Comparable Text Miner](https://github.com/motazsaad/comparable-text-miner) have different purposes, event coding and document matching. Neither currently warrants a reader download.

## Reproduce the Arabic comparisons

Keep the three MIT projects as developer references. No new reader dependencies
or downloads are required.

- Use [CrispEmbed's CAMeL Tools comparison](https://github.com/CrispStrobe/CrispEmbed/blob/main/tools/arabic_morph/camel_reference.py)
  with the same database, token list, normalization and backoff settings on both sides.
  Agreement checks implementation parity. Both engines can share a lexical error.
- Run Arabic-Conjugator only from a trusted checkout. Its
  [MIT notice](https://github.com/awillborn/Arabic-Conjugator/blob/862e696409424d200131ee88723fee8b8e438d0b/LICENSE.txt)
  has a placeholder author. Keep the source external pending clarification.
- [LemmaTag](https://github.com/Hyperparticle/LemmaTag) targets TensorFlow 1.12.
  Compare exported predictions before considering a runtime port. Check corpus
  and model terms separately.

With Python 3.11+, Ruby and the [pinned forms.tsv](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/f6386aedea224dd6841c7654f9348eeb32c6523b/lexical/v2/arabic-chainbank-v1.3/forms.tsv)
downloaded, run from the repository root. The script checks the table and Ruby
library hashes before running the conjugator.

```sh
git clone https://github.com/awillborn/Arabic-Conjugator.git /tmp/Arabic-Conjugator
git -C /tmp/Arabic-Conjugator checkout --detach 862e696409424d200131ee88723fee8b8e438d0b
python3 tool/arabic_reference_checks.py verbs forms.tsv /tmp/Arabic-Conjugator
```

The [27 probes](../tool/data/arabic_verb_checks.txt) cover active third-person
masculine singular past and present indicative across Forms I–X. These are
handwritten smoke tests. They cannot establish accuracy on classical prose.

| Check | Matches | Exceptions |
|---|---:|---|
| Published forms, fully pointed NFC, any variant under the pointed headword | 52/54 | No matching Form I headword for أَكَلَ and يَأْكُلُ |
| Ruby, vowels and sukūn removed, shadda and hamza retained | 51/54 | Both Form IX slots unsupported and يخوف for يَخَافُ |

Ruby also warns of duplicate رءي keys. The published table preserves source
mark order. NFC changes 18,924 of 57,851 variants across all four columns.
These are encoding differences. Preserve the source in display and normalize
for exact comparison.

For joint tagging, supply already aligned CoNLL-U files with unique sent_id
comments, matching token IDs and identical surface forms.

```sh
python3 tool/arabic_reference_checks.py joint gold.conllu predicted.conllu
```

Divide each of lemma, upos and joint by words. The denominator includes only
integer words with both gold labels. The scorer compares NFC lemmas and exact
UPOS, counts missing predictions as errors for the missing fields, and reports
unlabelled words separately. It performs no training or inference.

## Paired context check

The [15 original pairs](../tool/data/arabic_contrasts.tsv) use identical
unpointed spellings in contrasting sentences. The assistant supplied the
sentences, target indices (zero-based), vocalized lemmas and POS before
running predictions. These synthetic probes lack independent human review.
They give no estimate of accuracy on al-Ghazālī or on classical prose generally.

| Input | Exact lemma | Neural POS | Lemma + neural POS | Lemma + CAMeL class | Both contexts jointly correct |
|---|---:|---:|---:|---:|---:|
| Isolated target | 10/30 | 12/30 | 6/30 | 8/30 | 0/15 |
| Sentence | 12/30 | 23/30 | 12/30 | 12/30 | 3/15 |
| Sentence with classical ranking | 12/30 | 23/30 | 12/30 | 12/30 | 3/15 |
| Classical ranking with Ichkil | 25/30 | 23/30 | 20/30 | 25/30 | 8/15 |

A matching lemma and CAMeL class were available for 29 targets. The inventory
offers خُلْق where the reference asks for خُلُق. Keep that variant visible as
a strict miss. Adding Ichkil gained ten joint matches and lost two. It selected
شِعْر for hair and سِحْر for the hour before dawn. The latter two examples
show why a POS match alone cannot resolve same-class homographs.

Use [CrispEmbed 6f58662](https://github.com/CrispStrobe/CrispEmbed/tree/6f58662fdfc237cbf87be86fe430bec92ab6b2a6/tools/arabic_nlp)
with its pinned ggml submodule, the [continued Q8](https://huggingface.co/cstr/CrispNLP-GGUF/blob/534282385c96b41eda3925255e86c92f7f6634fc/followup/ar_v3_continued-q8_0.gguf)
and the [local resources](crispnlp.md#optional-classical-arabic-morphology-on-desktop).
Run from the CrispFolio repository root.

```sh
python3 tool/arabic_contrasts.py /path/to/crisp-ar /path/to/ar_v3_continued-q8_0.gguf \
  "$CRISPNLP_AR_MANIFEST" --diacritizer "$CRISPNLP_AR_ICHKIL" --audit contrast.json
```

The audit records each target's selected lemma, document POS and morphology
class in that order. Exact lemma scoring allows canonical Unicode equivalence.
The pair count requires correct lemma and neural POS in both sentences.

## Classical prose transfer check

We fixed the [passages and provisional labels](../tool/data/arabic_prose.tsv)
before native inference. The source is Andreas Hallberg, *The Arabic E-Book
Corpus* v1 (2024), Hindawi Foundation, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/),
[dataset DOI](https://doi.org/10.5878/7rbh-gy93). Adaptations include stripping
marks and tatweel, splitting into clauses, and adding target labels.

The panel takes five unique 9–14 word clauses per work at the 10th, 30th,
50th, 70th and 90th percentiles in edition order. The assistant selected
and annotated 62 lexical targets. These include repeated words, some
possessive suffixes and a chapter heading. Each label consists of the
zero-based word index, N (noun), V (verb) or A (adjective), then the
vocalized lemma. The labels lack a second reviewer. The passages share
no normalized trigrams with the two earlier prose samples. Those samples
cover the same works. Pretraining overlap is unknown.

The table counts exact NFC lemma and document POS jointly, using the
same pinned native binary sources and model digests as the paired check.

| Work | Targets | Isolated | Sentence | Classical | Classical + Ichkil |
|---|---:|---:|---:|---:|---:|
| [al-Ghazālī](https://www.hindawi.org/books/51616319/) | 21 | 12 | 13 | 14 | 17 |
| [Ibn Sīnā](https://www.hindawi.org/books/18403864/) | 25 | 14 | 17 | 17 | 20 |
| [Ibn Shaddād](https://www.hindawi.org/books/20851796/) | 16 | 10 | 11 | 14 | 16 |
| All | 62 | 36 | 41 | 45 | 53 |

Adding Ichkil gained eight joint matches and lost none on this panel.
It improved exact lemma matches from 47 to 56. Document POS remained
56/62. The contrast pairs above still show two regressions.

Five targets lack the exact requested lemma and CAMeL class combination.
Two verbs use alif waṣla in the database and bare alif in the labels.
The tags for آخَر and تَاسِع are adj_comp and adj_num respectively,
where the strict morphology check expects adj. The analysis of مغايرة
offers an adjective where the panel expects an abstract noun. This
explains why strict candidate availability and document-level joint
matches can diverge. No label was changed after prediction.

In عن حقيقة الروح the chosen analysis gives حَقِيق. Another analysis gives
حَقِيقَة with the same vocalization حَقِيقَةِ and identical remaining fields.
The reader lists both lemmas, selected first. This leaves the native score
and original text unchanged.

Reproduce with the paired command above, adding `--prose` and changing
the audit output path. To verify the sampling, also supply
`--source-dir /path/to/texts` containing the UTF-8 files `51616319.txt`,
`18403864.txt` and `20851796.txt` from the Hallberg editions. The
[aggregate receipt](benchmarks/arabic-prose-jan2.json) separates token
POS, selection, inventory and paired gains by work.

## Three additional Arabic volumes

The [second panel](../tool/data/arabic_transfer.tsv) uses the same sampling,
normalization, attribution and [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
terms as the first panel. Credit goes to the Hindawi Foundation and Andreas
Hallberg, [The Arabic E-Book Corpus, v1 (2024)](https://doi.org/10.5878/7rbh-gy93).
Source SHA-256 values match the [edition registry](../tool/hq_etext_works.json).
The assistant froze 71 provisional lemma and word-class labels before inference.
There was no second annotator. Training overlap is unknown.

| Edition | Targets | Isolated | Sentence | Classical | Classical + Ichkil |
|---|---:|---:|---:|---:|---:|
| [al-Jāḥiẓ, trade](https://www.hindawi.org/books/73505194/) | 24 | 9 | 13 | 15 | 16 |
| [Ibn Ṭufayl, Ḥayy ibn Yaqẓān](https://www.hindawi.org/books/90463596/) | 24 | 4 | 11 | 11 | 16 |
| [al-Fārābī, Virtuous City](https://www.hindawi.org/books/97152818/) | 23 | 14 | 16 | 17 | 19 |
| All | 71 | 27 | 40 | 43 | 51 |

The edition of al-Jāḥiẓ includes an introduction and explanatory notes.
We counted clauses 0, 3 and 4 as editorial based on their surroundings.
They discuss attribution, the history of paper and modern metric equivalents.
Excluding these 12 targets leaves 34/59 joint matches with classical rules
and 42/59 with Ichkil. All eight gains came from main text.

On the full panel, Ichkil improved exact lemma matches from 51 to 62.
Document POS remained 57/71. Of the 20 remaining joint misses, 11 concern
POS alone, two differ only by initial alif waṣla, four have other lemma
differences and three differ on both fields. The diagnostic only separates
ا and ٱ when every following character matches after NFC. It never credits
a miss. Lexicographic conventions also merit review for الحبوب and غنى.

To reproduce the [strict results](benchmarks/arabic-transfer-jan2.json),
use the paired command above with `--transfer` and a separate audit file.
The optional source check expects `73505194.txt`, `90463596.txt` and
`97152818.txt`. The engine and model digests match the first panel.

### Reading attached particles

The reader keeps the native token tag in JSON and edition comparisons.
In the explanation of فرأى, the prefix ف carries CCONJ and رأى carries
VERB. A separate stem hint requires the segments to reconstruct the word,
the first tag to match the document and a matching CAMeL prefix and stem.
For an unsegmented unknown tag, a compatible lexical analysis can supply
a tentative class. Neither case rewrites the dependency tree.

A selected noun or adjective can also share its vowelled form with the
other class, as in خالقه and باقية. The second class is shown against the
selected lemma alone. Root, case, clitics and other grammatical features
must agree, allowing the rationality field to vary between the two classes.

### Reader replay

We replayed the saved classical + Ichkil tokens through Dart after inspecting
the errors. For each target, count an exact lemma match together with
`arabicNlpMorphology(token)?.stemHint ?? token['pos']`. The two panels
are development data for this heuristic. Independent evaluation is pending.

| Panel | Strict native joint | With displayed stem hints | Hints shown |
|---|---:|---:|---:|
| Original | 53/62 | 54/62 | 1 |
| Additional volumes | 51/71 | 57/71 | 8 |

The hints matched the provisional word class in all nine cases. Two still
missed the exact lemma (الكاغد and باعتبار). The prefix examples وتؤخذ and
فرأى gained a verb label. Unsegmented unknowns supplied the other five
joint gains across the two panels. These samples focus on lexical words
and cannot establish a false-positive rate for particles or proper names.

## Runtime integration

The [classical frames release](https://github.com/CrispStrobe/CrispEmbed/releases/tag/crispnlp-v3-classical-frames)
provides the pinned WebAssembly module and Linux x86-64 helper. The Linux
build requires glibc 2.38 and GLIBCXX_3.4.32 or newer. No model or edition
is bundled. The reader keeps the document tag for JSON and edition comparisons.
The display can use a separate tentative stem class when the classical
ranker selects the passive, opposed participle or possessive reading.

A hosted Node test used CrispFolio's actual worker, the continued Arabic Q8
model and full CAMeL candidate lists from the corresponding native run.
It recovered أُوْحِيَ and مُنَعَّمَةٌ. The native run with Ichkil also picked
مَسْكَنُهُ. The browser has no Ichkil hints and did not resolve that case.
The test uses neither the live Munqidh pack nor an independent sample.

For a replay, stage the worker with its adjacent runtime and generate one
native JSON file per sentence using the continued Q8 model, proofing-bin,
`--classical` and `--diacritizer`. Use clauses 0 and 4 of the Ibn Sīnā
panel as identified by the passive and participle phrases in the TSV.

```sh
python3 tool/web_crispnlp.py build/worker/crispnlp
cp app/web/crisp_nlp_worker.mjs build/worker/
node tool/check_crispnlp_worker.mjs build/worker model.gguf passive.json participle.json
```

### Edition checks and offline context

The three instances of العلم in Munqidh 1.8 distinguish a predicate after
إنما مطلوبي, a genitive complement of حقيقة, and the accusative subject of أن.
The first two words of the nominal clause (مطلوبي العلم) have reviewed readings
bound to edition revision, position, surrounding text and the full candidate
inventory. Personal selections take precedence. Modern ranking stays independent.

Run these checks against the published download and a matching deployment.
Use the shared Chromium installation. The optional final argument
`--baseline` is for the earlier deployment with the genitive error.
Cold time includes edition download. Warm time measures reload of the same
route in the same profile. Both include automation and accessibility overhead.

```sh
dart packages/folio_tools/tool/check_arabic_readings.dart munqidh.folio.gz
node tool/munqidh_smoke.mjs https://crispstrobe.github.io/CrispFolio/ FULL_COMMIT
```

For offline production, use the pinned Linux helper and the continued Arabic
Q8 model, CAMeL v1 manifest with its files and Ichkil Q8. The optional trailing
arguments turn on single-threaded prediction for bare spans of 3–45 tokens.
The generator checks all three input hashes, retains explicit classical rules
only, and requires one matching edition analysis. Review the output before
updating the catalogue. Browser readers need no Ichkil weights. The previous
three-argument ranker remains available.

```sh
dart packages/folio_tools/tool/precompute_classical.dart "$PWD/crisp-ar" input.folio.gz ranked.folio.gz model.gguf manifest.json ichkil.gguf
python3 tool/arabic_controlled.py ./crisp-ar model.gguf manifest.json ichkil.gguf > controlled.json
```

The controlled panel contains 24 authored targets, six each for weak verbs,
clitics, participial contrasts and supplied marks. It is a diagnostic set,
separate from the sampled prose and transfer panels. The noun/adjective split
uses the stated lexical reading, including substantivized participles.
Exact NFC surface, stem category, their conjunction and whole-token category
are scored separately. Missing selections remain in the denominator.

#### Munqidh review and controlled run, 2 January 2027

Source archive SHA-256 `5609137ce3c3ee6204a1d9ca0578d7eb8aba4eda47acdadf99cb08b2bfdcab20`.
The frame release matched 622 unique candidates. Of those, 510 agreed with
the old layer. I reviewed the 112 remaining differences in context and
retained 89. These are editorial decisions from an AI-assisted review,
pending independent verification. The compact table in
`packages/folio_tools/lib/src/commands/munqidh_review.dart` stores the
token, clause bounds, candidate index and digest from each accepted record.
It applies to existing downloads without rewriting the text. Recheck
each difference when changing packs. Do not publish the unfiltered output.

For example, the natural philosophers investigate the **world** of nature
at 2077. The context at 6553 concerns struggling to **teach**, so the model's
proposed reading ‘study’ was excluded. At 7149 the person expressing a
thought is the subject of an active verb. Other exclusions include ambiguous
voice and cases where the surface matched but the lemma was wrong.

| Mode | Exact surface / 24 | Stem POS / 24 | Token POS matching stem label / 24 |
|---|---:|---:|---:|
| Isolated | 12 | 23 | 17 |
| Context | 12 | 24 | 21 |
| Classical | 15 | 24 | 21 |
| Classical + Ichkil | 22 | 24 | 21 |

For the last mode the two misses were يدع (leave vs call) and العالم
(scholar vs world). All six supplied readings were preserved. The last column
compares different annotation units on clitic-bearing words. It is not a
whole-token tagging accuracy estimate.
