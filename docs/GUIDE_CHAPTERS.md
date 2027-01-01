# Maimonides and the five commentaries

The [chapter index](guide-chapters.json) records 178 chapter positions and 726 candidate links. It uses the Hebrew translation by Samuel ibn Tibbon. Each source record includes the reader ID, exact Hugging Face revision, path and SHA-256. These six payloads were checked at the revisions used by the reader.

| Edition | Part I | Part II | Part III | Total populated positions |
| --- | ---: | ---: | ---: | ---: |
| [Guide](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/f6bef505cf1e977965a31dbbe545a1c726bb13e1/authors/moses-maimonides/works/guide-for-the-perplexed/sefaria-ibn-tibbon/he-json.json) | 76 | 48 | 54 | 178 |
| [Efodi](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/76acb123673ed714576ae4ca84b9eb70591af9f9/authors/isaac-ben-moses-halevi/works/commentary-on-guide-for-the-perplexed/sefaria-hq-006db4a869/he-json.json) | 76 | 48 | 54 | 178 |
| [Asher Crescas](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/76acb123673ed714576ae4ca84b9eb70591af9f9/authors/asher-crescas/works/commentary-on-guide-for-the-perplexed/sefaria-hq-006db4a869/he-json.json) | 58 | 40 | 40 | 138 |
| [Isaac Abarbanel](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/76acb123673ed714576ae4ca84b9eb70591af9f9/authors/isaac-abarbanel/works/commentary-on-guide-for-the-perplexed/sefaria-hq-006db4a869/he-json.json) | 54 | 10 | 1 | 65 |
| [Shem Tov](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/76acb123673ed714576ae4ca84b9eb70591af9f9/authors/shem-tov-ibn-shem-tov/works/commentary-on-guide-for-the-perplexed/sefaria-hq-006db4a869/he-json.json) | 76 | 48 | 52 | 176 |
| [Moses Narboni](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/76acb123673ed714576ae4ca84b9eb70591af9f9/authors/moses-narboni/works/commentary-on-guide-for-the-perplexed/sefaria-hq-639a97c862/he-json.json) | 70 | 45 | 54 | 169 |

## How to read the index

Find a row by the `guide` reference. For example, `Part 2.1.1` has four candidate commentaries. Abarbanel first appears in Part II at chapter 19. His supplementary treatises have separate titles and fall outside these counts. Gaps describe this particular export and say nothing about the survival of a commentary elsewhere.

To regenerate, verify each source hash before parsing. For each of the three keys `Part 1`, `Part 2` and `Part 3`, use the array itself or the array at the empty string key inside the part. Skip the named introductions. Retain all array indices, including empty slots. For each chapter, find the first string with a Hebrew letter after removing superscripts, Sefaria footnotes, short Hebrew labels in small tags and other markup. Form the plain reader reference from the part key, one-based chapter and one-based segment. Omit a commentary key when no such segment exists. Compare the chapter number across editions without inferring sentence alignment.

Before using these candidates for quotation detection, inspect incipits, chapter boundaries and individual lemmata. A positional match alone provides no evidence of direct quotation.

## Using the bidirectional index in CrispFolio

CrispFolio bundles all 178 chapter positions, 726 candidate links, 164 explicit export gaps, and pinned SHA-256 digests in one shared offline index across the CLI, MCP server, and Flutter Reader:

```bash
# Forward: Guide -> 5 commentaries (explicitly discloses Abarbanel gap at Part II ch. 1)
folio guide-links --ref="Part 2.1.1"

# Reverse: Commentary -> Guide + 4 sibling commentaries (e.g. Abarbanel's first Part II chapter)
folio guide-links --from=abarbanel --ref="II.19"

# Part coverage and export-gap summary (TSV or Markdown)
folio guide-links --part=2 --gaps_only=yes --format=tsv

# Layer human review records over positional candidates without mutating the pinned index
folio guide-links --ref="Part 1.1.1" --reviews=@guide_reviews.tsv --format=markdown
```

- **MCP tool:** `guide_commentary_links` accepts the same parameters (`ref`, `from`, `part`, `gaps_only`, `reviews`, `attest`, `format`).
- **Live pack attestation (`--attest=yes`):** When the *Guide* or commentary packs are installed locally, CrispFolio extracts Hebrew incipits and heuristic lexical overlap tokens as an inspectable corroboration aid, while strictly keeping unreviewed candidates labelled `Unreviewed positional candidate`.
- **Flutter Reader:** Open Maimonides’ *Guide for the Perplexed* or any of the five commentaries in **Work details** and select **Guide & 5 Commentaries (178 chapters)** to switch directions, inspect gaps, record in-session human reviews, and export TSV, Markdown, or JSON.
