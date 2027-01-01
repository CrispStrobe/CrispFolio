# Weiss and automatic chapter alignment

The 1923–24 *Führer der Unschlüssigen* is Adolf Weiss’s translation from Hebrew. The source is the [three-volume Frankfurt holding](https://sammlungen.ub.uni-frankfurt.de/freimann/content/titleinfo/4228387) from the Leo Baeck Institute. The translator is recorded as [1849–1924](https://catalog.freelibrary.org/Record/574014). Frankfurt’s PDFs have chapter bookmarks for all 178 chapters. The machine-readable result is an OCR draft. The e-text preserves the numbered German chapters, page links and machine-identified page notes. The OCR audit records chapter starts derived from the PDF bookmark page alone. The newer [talmud.de edition](https://www.talmud.de/tlmd/more-newuchim-fuehrer-der-unschluessigen/) is a partial modernization and has a separate edition identity.

## Reproduce the German intake

Download the original PDFs on the OCR worker and save them as `4089570.pdf`, `4090303.pdf` and `4090676.pdf`. Save each PDF’s bookmarks with `mutool show VOLUME.pdf outline > VOLUME.outline`. Supply German Tesseract data at `tessdata/deu.traineddata` in the same working directory. Render only the translation stretches documented in the volume roster. Page OCR is resumable. The publication carries text and links without facsimile images.

```sh
OMP_THREAD_LIMIT=1 python3 tool/ocr_weiss.py "$WORK" --workers 4
python3 tool/weiss_ocr_to_tei.py "$WORK" "$WORK/weiss.tei.xml" "$WORK/weiss.audit.json"
dart tool/build_weiss_pack.dart "$WORK/weiss.tei.xml" "$WORK/weiss.audit.json" "$WORK"
PYTHONPATH=tool python3 tool/publish_weiss.py "$WORK"
```

The Weiss chapter I.33 starts on printed p. 96, PDF p. 424. Its counterpart in the 1520 Bamberg copy starts at scan 23, line 20 and is labelled I.32. The edition-specific references stay independent.

## Open Weiss beside Munk

The reader lists Weiss together with the other editions of the *Guide*. From Weiss, open **Translation** and select Munk’s Judeo-Arabic edition. It can be downloaded from that menu. When the editions use distinct references, the reader checks for a published alignment before offering local matching.

The two column selectors offer the editions by language, including the Latin witnesses, Ibn Tibbon’s Hebrew, Munk’s French, and the Arabic-script draft. You can start with either edition. Where a passage mapping is unavailable, choose **Independent parallel panes** to keep both texts open with their own navigation and references.

`folio editions maimonides-guide-weiss` returns the same work family and reports the available alignments separately. Use `--language=la` or `--installed=yes` to narrow the list. The corresponding MCP tool is `find_editions`.

The revised OCR removes 35 standalone running headers and printed page numbers at page edges. It preserves 2,808 readable passage references and all 1,075 original page locators. The reader displays page labels from the structured page breaks. [Cleaned edition and audit](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/e6be8c6f519feef473658fb6412417e55cb9bca6/authors/moses-maimonides/works/guide-for-the-perplexed/weiss-1923-24/page-clean-20270101)

At `1.intro.23`, the released paragraph group connects the discussion of parables and flashes of insight to spans in Munk’s `Prefatory Remarks.9`–`12`. The release covers six groups in the opening, including Weiss `1.intro.17`–`24`. [Weiss reader](https://crispstrobe.github.io/CrispFolio/#/read/maimonides-guide-weiss/1.intro.23) · [Parallel reader](https://crispstrobe.github.io/CrispFolio/#/read/maimonides-guide-weiss,otzar-etext-a.guide-munk-1856-jrb/1.intro.23) · [Alignment data](../tool/weiss_munk_preface.align.json)

```sh
folio get maimonides-guide-weiss otzar-etext-a.guide-munk-1856-jrb
folio standoff-align --action=fetch --pair=guide-weiss-munk-preface --revision=0110e21ccd2f31695e50a358b945701eff09c0d2
folio read maimonides-guide-weiss 1.intro.23 --with=otzar-etext-a.guide-munk-1856-jrb --view=columns
```

## Propose chapter links without hand-entered cross-edition anchors

Extract starts independently from each edition’s headings, TEI divisions or contents tree. Retain the source page, local reference, and opening text. The Guide adapter takes the Bamberg scan-and-line text export and the source files `friedlander.txt`, `ibn-tibbon.json`, `munk-fr.json`, and `munk-jrb.json`. Its German input is optional. The matcher’s ordered JSON is grouped by edition and book. Each row carries a unique edition-local `ref`, integer printed chapter number `n`, and optionally `first` and `rubric` locators. Encode the openings in exactly that order with one multilingual vector per row. The encoder adapter in `tool/global_crispembed.cpp` accepts one opening per line. The pinned CrispEmbed E5-small model accepts the `query: ` prefix.

```sh
python3 tool/prepare_guide_openings.py --bamberg "$BAMBERG_TXT" --editions "$INPUTS" \
  --weiss "$WORK/weiss.tei.xml" --out "$MATCH"
"$ENCODER" "$E5_GGUF" 'query: ' < "$MATCH/openings.txt" > "$MATCH/vectors.bin"
OPENBLAS_NUM_THREADS=1 python3 tool/align_chapter_openings.py "$MATCH/openings.json" "$MATCH/vectors.bin" \
  --source la --ordinal-band 5 --pivots en,fr,he --numbering
```

The decoder computes cross-lingual evidence, combines independent target editions that use the same chapter numbering, and uses reciprocal matches to infer local numbering shifts. An ordered path preserves omitted chapters as gaps. The optional ordinal band is a search constraint. Remove it when a witness rearranges or substantially renumbers the work. The strongest labels are still candidates. Source rubrics missed by OCR need a second candidate pass using sliding windows across the whole page sequence. In the first Bamberg run, the rubric detector emitted 138 candidates across three books, including duplicate or imperfect OCR numbers.

On four reviewed correspondences around printed I.30–I.33, the direct semantic run recovered three in English, three in Hebrew, one in French and none in Judeo-Arabic. With a locally inferred numbering offset and English, French and Hebrew acting as independent witnesses to the shared chapter numbering, the combined run recovered all four. Removing each of the four target chapters in turn left the associated source unmatched. This is a small diagnostic. Score more chapters across all three books before turning proposals into reader defaults.

On the three modern chapter registers, English-to-French recovered 171 of 178 expected chapter pairs with inferred numbering and no wrong proposals. English-to-Hebrew recovered 159 with no wrong proposals. Direct English-to-Judeo-Arabic recovered 48 and proposed 25 wrong pairs. These checks use the chapter numbers supplied by each digitized edition as the reference. They do not measure performance on unnumbered manuscripts.

English-to-Weiss recovered 163 of 178 expected chapter pairs from semantic similarity alone, and 176 with inferred numbering. Both runs left gaps and made no mismatches in this comparison. The structured Latin-to-Weiss run proposed 87 correspondences from 138 automatically detected Bamberg rubrics and recovered the four checked local numbering shifts. The draft keeps the chapter and scan references of each edition.

An auxiliary Arabic-script search view generated by `tool/guide_jrb_search_view.py` raised English-to-Judeo-Arabic recovery to 149 of 178, with one wrong proposal among 150. It also recovered three of the four checked Bamberg anchors. Use this representation for retrieval and keep all displayed text, token offsets and citation anchors in the source’s Hebrew script.

Align sentence groups within a confirmed chapter before predicting word links. Keep omissions, additions and many-to-many groups explicit. [Vecalign](https://aclanthology.org/D19-1136/) and [Bertalign](https://github.com/chikingsley/bertalign) are useful comparators for the within-chapter stage. Paragraph, sentence and word evidence have separate accuracy checks. Use CrispFolio’s alignment exchange to preserve reviewed links across reinstalls and to keep the edition’s scan references.

On the Weiss I.33 sample, the existing matcher with multilingual E5 produced 26 Latin–German sentence or clause groups. The matcher marked the overall result approximate. It placed the *pane triticeo* and *Weizenbrot* passages in the same group. The VPS native word inference aborted on the two trial pairs. CrispFolio’s Dart Ugarit model recovered *parvuli* / *Kinder* (OCR spelling *paruuli*) and *triticeo* / *Weizenbrot*. The full two-to-one link remains a reviewed phrase link.
