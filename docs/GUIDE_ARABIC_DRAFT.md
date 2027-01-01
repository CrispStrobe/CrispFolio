# دلالة الحائرين in Arabic script

The independent Munk reading draft contains **1,454 passages** across all **178 numbered chapters** (76, 48, 54), the letter, preface and three introductions. It follows Munk’s Judeo-Arabic text, with Ibn Tibbon’s translation used to identify meaning and resolve ambiguities. Hebrew and Aramaic quotations can remain in their source script. The generated text carries its own edition identity. Atay’s editorial text, OpenITI OCR, Najaf e-text and scan images are absent. [Source and rights review](GUIDE_ARABIC_RIGHTS.md)

The public dataset copy was read back from immutable revision `ca3d37d6bef660e5c3e49982a50fd56335052c82`. It includes the full TEI, plain text, provenance and coverage receipt. [Download TEI](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/ca3d37d6bef660e5c3e49982a50fd56335052c82/authors/moses-maimonides/works/guide-for-the-perplexed/munk-arabic-script-draft-20270101/ar-tei.xml) · [Download plain text](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/ca3d37d6bef660e5c3e49982a50fd56335052c82/authors/moses-maimonides/works/guide-for-the-perplexed/munk-arabic-script-draft-20270101/ar.txt) · [Publication and readback](https://github.com/CrispStrobe/CrispFolio/actions/runs/53147599221)

DeepSeek V4.1 Flash via OpenCode Go supplied the contextual draft. The first generation returned 1,451 passages. Sixteen targeted retries addressed missing results, truncated text and likely Arabic words left in Hebrew script. Nine passages were independently revised against Munk, including cases of changed Hebrew quotations and a stray Latin transliteration. Four Hebrew epigraphs are preserved verbatim. The output was checked for all source references in order, all verified quotation spans and nonempty text. [Reviewed passages](../tool/guide_arabic_reviewed_paragraphs.json)

Nine distributed spot checks measured 10 letter edits over 706 reference letters (1.42%). The character mapping used for search had 62 edits on the same passages. The metric uses Unicode NFC and letters only, retaining the distinction between Hebrew and Arabic script. These nine short passages establish neither a book-wide error rate nor a critical text. [Spot-reference passages](../tool/guide_arabic_spot_reference.json)

## Import and cite

CrispFolio imports the Arabic TEI as one work with stable references, including `I.32.1`, `I.33.1`, `II.13.1`, `III.24.6` and `III.54.1`. The GUI can import the same TEI or the resulting `.folio` pack. The full import contains 143,045 reader words. Arabic-script text drafted from Munk remains linked to Munk’s own passage numbering when compared with another edition.

```sh
folio import tei ar-tei.xml --language ar --id guide-arabic-munk-draft
folio read guide-arabic-munk-draft I.33.1
```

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
