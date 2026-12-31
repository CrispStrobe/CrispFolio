# Additional Arabic lexical resources

Apply [the corpus tiers](CORPUS_LICENCE_TIERS.md) separately to each dataset, model and program. Tier A candidates still require attribution and a packaging check. Tier B is for separate optional resources outside Store distribution. The corpus policy does not clear a GPL library for linking into the app. A model card does not grant redistribution rights over its training set.

## Classical dictionary pilot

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
