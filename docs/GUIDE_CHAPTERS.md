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
