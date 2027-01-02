# Reconstructing the 1520 Dux neutrorum

The four copies of the 1520 Paris printing provide four images of a shared setting of type. This lets us verify letters obscured by damage, inking, or scanning. Each physical copy keeps its own reading and scan coordinates. A shared printed reading represents the 1520 edition. The medieval Latin translation requires its own edition and apparatus.

| Layer | Content | Evidence |
|---|---|---|
| Diplomatic | Individual copy, original spelling, abbreviations, lineation, and printed folios | Copy ID, physical scan, verified folio label, line geometry, image digest, and recognition or editorial history |
| Normalized 1520 | The printed text with expanded abbreviations, normalized spelling, and continuous paragraphs | Reconciled printed lines, explicit expansions and joins, linked image evidence, and separate treatment of actual differences between copies |
| Critical Latin | Proposed reconstruction of the medieval translation with a variant apparatus | Manuscript evidence, evaluated relationships between witnesses, cited editorial decisions, and comparison with Hebrew and Arabic source traditions |

## I.30 §2

Direct comparison of the four scans shows the abbreviation `vinoꝝ`. The Paris provider OCR read it as `vinofiî`. The normalized print therefore reads *vinorum*. The existing manuscript apparatus records *virorum* in Saint-Omer and *vivorum* in Sorbonne and Graz. It adopts *vivorum* with a citation to Diana Di Segni’s critical reading. The scholarly reference corroborates the local collation and remains separately attributed. [Normalized 1520 TEI sample](benchmarks/dux-1520-i30-print.tei.xml) · [Critical apparatus in CrispFolio](https://crispstrobe.github.io/CrispFolio/#/read/maimonides-dux-i30-reviewed-apparatus) · [Di Segni](https://doi.org/10.4000/yod.4061)

| Copy | CrispFolio line | Printed folio | Scan |
|---|---|---|---|
| Bamberg | 21.45 | XIr | [MDZ 21](https://www.digitale-sammlungen.de/en/view/bsb11396763?page=21) |
| Munich | 23.45 | XIr | [MDZ 23](https://www.digitale-sammlungen.de/en/view/bsb10140241?page=23) |
| Regensburg | 25.45 | XIr | [MDZ 25](https://www.digitale-sammlungen.de/en/view/bsb11059947?page=25) |
| Paris | 27a.45 | XIr | [Gallica 27](https://gallica.bnf.fr/ark:/12148/bpt6k8703449v/f27.image) |

## Pipeline

1. **Register pages and lines.** Use the existing reciprocal textual scan crosswalk, reviewed folio correspondences, and single-use line matches. Test visual registration using scale and rotation correction followed by local glyph alignment. Save region transforms and registration residuals, and fall back to individual layout where a match is uncertain. Real changes in the setting require their own recorded readings. [Scan crosswalk](../tool/dux_1520/align_copies.py)
2. **Generate print candidates.** With `align_copies.py --consensus`, pass `--recognizer COPY=FAMILY` for the base and each additional copy. The output `line-consensus.jsonl` records the base line, matched source lines and boxes, available image or OCR digests, competing NFC glyph readings, and candidate changes. An entire family of related models has one vote. A change requires at least two agreeing families and a majority of the families represented in the line. Conflicting alignments go to review. Use the existing `line-review.jsonl` for missing matches. Candidates leave the source and confirmed readings untouched. [Character proposals](../tool/dux_1520/consensus.py)
3. **Improve layout before expanding recognition.** On Paris scan 222 the Small and Medium models were limited by cropped initials, duplicate lines, and lines crossing into adjacent text. Given a verified matching page, `register_layout.py REFERENCE_JPEG REFERENCE_PAGEXML TARGET_JPEG ROOT/registered/00222.json` proposes target crop geometry using reciprocal image features and records the residuals and source digests. `paris_ocr.py ROOT 222 222 --registered` recognizes the target pixels in those boxes and writes a separate review candidate. Check the boxes before review and compare with Paris-specific gold. Then compare stock Small, stock Medium, a Latin early-print recognizer, and the provider text. Route remaining disagreements to a vision model or an editor with the specific crop. [Paris whole-page diagnostic](benchmarks/dux-1520-print-full-page.json)
4. **Review expansion and structure.** Preserve paired diplomatic and expanded forms with `<choice>`. Use Latin morphology, a scholastic lexicon and contextual ranking to suggest expansions and joins. Valid forms can still disagree with the scan. Use retained folio boundaries, page layout, headings, and existing chapter anchors as evidence for structure. Keep multiple alternatives until a decision is documented.
5. **Collate manuscript evidence separately.** Use `folio collate-multi` and the GUI multi-witness tool on corresponding chapter or passage ranges. Save substantive variants in the existing TEI apparatus, distinguish an omission from unread or unavailable material, and record the reason and source for each critical decision. Arabic and Hebrew comparisons can flag a reading for closer review. [CLI and reader workflow](DUX_WITNESS_PIPELINE.md)

## Evaluation and publication

Reserve complete folios from Books I, II, and III. Stratify by print clarity, script, abbreviations, chapter openings, tables, glosses, and Hebrew passages. Group matching copies of a typeset page together when splitting training and evaluation. Have two readers independently transcribe the target impressions, adjudicate differences, and freeze the gold before comparing models. Track strict diplomatic CER, normalized CER, line detection and reading order, join precision and recall, expansion accuracy, and paragraph boundary F1 separately. Report worst strata, unresolved regions and full denominators alongside overall metrics. A whole-page score below 10% CER on the independent test set is the first gate for a Paris OCR candidate. The proposed 99.8% diplomatic and 99.9% normalized character accuracy targets require larger independent evidence across all three books.

Publish versioned e-texts, change and boundary maps, plus provenance. The normalized reading becomes the default only after validation. The other layers remain selectable under the same work, with each scholarly reading linked back to its source. Use the existing witness packs, passage ranges, and TEI apparatus interfaces. The release includes image links and receipts, with facsimiles remaining at their source institutions.

The existing experimental reading companions can be released independently with `gh workflow run latin-reading-rollout.yml --ref main -f scope=dux-1520`. That workflow checks the four registered input digests and publishes the four reading copies with their versioned boundary maps.
