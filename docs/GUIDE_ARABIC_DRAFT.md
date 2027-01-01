# دلالة الحائرين in Arabic script

The independent Munk reading draft contains **1,454 passages** across all **178 numbered chapters** (76, 48, 54), the letter, preface and three introductions. It follows Munk’s Judeo-Arabic text, with Ibn Tibbon’s translation used to identify meaning and resolve ambiguities. Hebrew and Aramaic quotations can remain in their source script. The generated text carries its own edition identity. Atay’s editorial text, OpenITI OCR, Najaf e-text and scan images are absent. [Source and rights review](GUIDE_ARABIC_RIGHTS.md)

The public dataset copy was read back from immutable revision `0110e21ccd2f31695e50a358b945701eff09c0d2`. It includes the full TEI, plain text, reader pack, paragraph alignment, provenance and coverage receipt. [Download TEI](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/0110e21ccd2f31695e50a358b945701eff09c0d2/authors/moses-maimonides/works/guide-for-the-perplexed/munk-arabic-script-draft-20270101/ar-tei.xml) · [Download plain text](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/0110e21ccd2f31695e50a358b945701eff09c0d2/authors/moses-maimonides/works/guide-for-the-perplexed/munk-arabic-script-draft-20270101/ar.txt) · [Download reader pack](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/0110e21ccd2f31695e50a358b945701eff09c0d2/authors/moses-maimonides/works/guide-for-the-perplexed/munk-arabic-script-draft-20270101/guide-arabic-munk-draft.folio) · [Download alignment](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/0110e21ccd2f31695e50a358b945701eff09c0d2/alignments/guide-munk-script.align.json.gz) · [Publication and readback](https://github.com/CrispStrobe/CrispFolio/actions/runs/53162292703)

DeepSeek V4.1 Flash via OpenCode Go supplied the contextual draft. The first generation returned 1,451 passages. Sixteen targeted retries addressed missing results, truncated text and likely Arabic words left in Hebrew script. Nine passages were independently revised against Munk, including cases of changed Hebrew quotations and a stray Latin transliteration. Four Hebrew epigraphs are preserved verbatim. The output was checked for all source references in order, all verified quotation spans and nonempty text. [Reviewed passages](../tool/guide_arabic_reviewed_paragraphs.json)

Nine distributed spot checks measured 10 letter edits over 706 reference letters (1.42%). The character mapping used for search had 62 edits on the same passages. The metric uses Unicode NFC and letters only, retaining the distinction between Hebrew and Arabic script. These nine short passages establish neither a book-wide error rate nor a critical text. [Spot-reference passages](../tool/guide_arabic_spot_reference.json)

## Import and cite

CrispFolio imports the Arabic TEI as one work with stable references, including `I.32.1`, `I.33.1`, `II.13.1`, `III.24.6` and `III.54.1`. The full import contains 143,045 reader words. The reader pack preserves the edition ID and the TEI digest in its revision.

```sh
folio get otzar-etext-a.guide-munk-1856-jrb
folio import guide-arabic-munk-draft.folio
folio standoff-align --action=fetch --pair=guide-munk-script --revision=0110e21ccd2f31695e50a358b945701eff09c0d2
folio read guide-arabic-munk-draft I.32.1 --with=otzar-etext-a.guide-munk-1856-jrb --view=columns
```

For offline use, import the downloaded alignment with `folio standoff-align --action=import --alignment=@guide-munk-script.align.json.gz`. In the GUI, install Munk’s Judeo-Arabic edition from **Independent Judaica e-texts**, add the supplied `.folio` through **Library → Open files**, and open the paired reader link. The parallel reader can fetch the published pair or load the file through **Import stand-off alignment**. All 1,454 links were checked against both packs’ native references and resolved in both directions. For example, Munk’s `Part 1.32.1` opens beside the draft’s `I.32.1`. [Paired reader](https://crispstrobe.github.io/CrispFolio/#/read/guide-arabic-munk-draft,otzar-etext-a.guide-munk-1856-jrb/I.32.1)

## Reuse the alignment workflow

Save a stable source anchor at segmentation time and carry it through transcription, script conversion, or orthographic revision. Export one `anchor<TAB>ref` table per edition. The ref is the address in that edition’s CrispFolio pack. Include each edition’s ID, language, revision and source SHA-256 in the manifest, with a description of their relationship. The generic exporter joins the anchors, retains omissions or additions as explicit gaps, and rejects duplicate addresses or anchors. Use `--require-complete` for releases that must cover the whole input.

```sh
python3 tool/export_lineage_alignment.py editions.json source.tsv target.tsv pair.align.json.gz
python3 tool/guide_arabic_review.py lineage tool/guide_arabic_lineage.json \
  munk-jrb.json ar-tei.xml guide-munk-script.align.json.gz
```

Independent witnesses and translations need correspondences established by collation or alignment. Evaluate sentence and word matches within the verified passage pairs before publishing them. Use a [commentary map](COMMENTARY_MAPS.md) for cross-work chapter or section relationships, including candidates and gaps that need review. The Guide’s inherited IDs establish paragraph correspondence. The Arabic wording has its own editorial review status.

## Reproduce

Use the pinned two source files and chapter candidates from the [review workflow](GUIDE_ARABIC_RIGHTS.md#reproducible-review-workflow). The hosted runner reads only the two public-domain witness fields in the review records. It appends checkpointed requests and preserves model identity per passage. Run it on a filtered review JSONL for targeted repairs. The draft assembler checks completeness before TEI export and retains the review decisions in its receipt.

```sh
python3 tool/guide_arabic_go_batch.py review.jsonl go-proposals.jsonl
python3 tool/guide_arabic_go_batch.py repair-records.jsonl go-repair.jsonl --single
python3 tool/guide_arabic_finalize.py --reviewed tool/guide_arabic_reviewed_paragraphs.json \
  --plain-text ar.txt --require-complete review.jsonl complete-proposals.jsonl coverage.json \
  go-proposals.jsonl go-repair.jsonl
python3 tool/guide_arabic_review.py tei ar-tei.xml complete-proposals.jsonl
```

The optional remote vLLM worker accepts the same pinned Munk and Ibn Tibbon inputs and emits one record per paragraph. Its chunks can be used as alternate candidates by the draft assembler. Colab declined both GPU assignments for this run, so the complete published draft uses the hosted DeepSeek results. [Remote worker](../tool/guide_arabic_batch.py)
