# How reliable are the extra Latin macrons?

The default preview marks a vowel only when all readings agree. Predicted
mode adds marks from the preferred reading and learned evidence. This
evaluation keeps the reader and its models fixed. It counts every added
mark separately, and fails if a shared mark disappears. The [aggregate
report](benchmarks/latin-macrons.json) includes input digests.

## Prose with sentence context

The [Kirtland edition of Ritchie’s *Fabulae Faciles*](https://www.gutenberg.org/cache/epub/8997/pg8997.html)
uses acute accents for long vowels in the electronic transcription.
The prose model learned from a different textbook, D’Ooge’s *Latin for
Beginners*. We excluded nine sentence segments sharing at least eight
consecutive normalized words with any part of D’Ooge. The remaining
668 segments contain 10,929 words and 7,179 marked long vowels.

| Preview | Printed lengths recovered | Share recovered | Agreement among displayed marks |
|---|---:|---:|---:|
| Shared by all readings | 2,982 | 41.5% | 2,982 / 2,996 |
| Predicted offline | 3,955 | 55.1% | 3,955 / 3,993 |
| Predicted with CrispNLP | 4,040 | 56.3% | 4,040 / 4,079 |

With syntax enabled, 1,058 of the 1,083 extra marks agree with the
editor (97.7%). The other 25 are editorial disagreements. An unmarked
vowel does not establish a short vowel. All words aligned by exact text
and UTF-8 byte range. The model sees only the stripped sentence. The
offline ranker receives the same unmarked words with intervening punctuation.

Relative to offline predictions, syntax recovered 127 more printed
lengths and lost 42. It introduced eight disagreements and resolved
seven. The net increase of 85 matching marks conceals these reversals.

The extraction covers sections 1–100, dropping titles, English
introductions, illustrations and indented verse. It splits at sentence
punctuation followed by whitespace, so a closing quote can join two
sentences in one segment. Repeated words count each time. This tests a
new editor and text, with shared vocabulary and no guarantee about prior
exposure in upstream syntax training.

## Verse with isolated word readings

David Chamberlain’s [Hypotactic](https://hypotactic.com/latin/about.html)
annotations are licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
We used book 4 of each poem. Earlier books by these authors were used
for development. These books fall outside the meter training splits.
The extractor deduplicates normalized complete lines across the three
books. It scores explicit long vowels in long syllables and unambiguous
single vowels in nonfinal short syllables, excluding elisions. A heavy
syllable alone cannot certify vowel length.

| Poem | Shared marks agreeing / shown | Extra marks agreeing / shown |
|---|---:|---:|
| Silius Italicus, *Punica* | 1,179 / 1,179 | 350 / 374 |
| Statius, *Thebaid* | 1,186 / 1,193 | 309 / 347 |
| Valerius Flaccus, *Argonautica* | 1,024 / 1,026 | 316 / 339 |
| Total | 3,389 / 3,398 | 975 / 1,060 |

Among the extra marks, 85 conflict with the scansion evidence. Agreement
for these additions is 92.0%. The verse observations are selective and use
dictionary order without sentence context. Keep the two evaluations separate
and leave predicted marks optional.

## Reproduction

From the repository root, set `DOOGE` to the [pinned training edition](LATIN_WORDS.md#checking-the-preview)
and `MODEL` to the distilled Latin v3 GGUF. The evaluator checks the
source, runtime and model digests. Predictions and source text stay local.

```sh
work=$(mktemp -d)
curl -fsSL https://www.gutenberg.org/cache/epub/8997/pg8997.txt -o "$work/pg8997.txt"
for book in silius4 thebaid4 vflaccus4
do
  curl -fsSL "https://hypotactic.com/latin/$book.html" -o "$work/$book.html"
done
python3 tool/web_crispnlp.py "$work/runtime"
python3 tool/latin_macrons.py "$work" "$DOOGE" "$MODEL" > "$work/report.json"
diff -u docs/benchmarks/latin-macrons.json "$work/report.json"
```
