# OTZ-04/07: Recursive independent digital witnesses

Status: staged and locally reader-verified; no HF receipt or public reader pin.
Do not activate these rows until an atomic publication is read back. Keep the
earlier 66-edition publication separate; avoid a competing HF write.

Four direct Hebrew Wikisource CC BY-SA 4.0 alternatives address the held digital
versions rather than silently treating a historical author's underlying work
as a public-domain digital transcription.

| Work | Text-bearing pages | Hebrew-script words | Reader passages |
| --- | ---: | ---: | ---: |
| Ben Ish Hai | 99 | 275761 | 4995 |
| Shev Shmateta | 152 | 148391 | 1808 |
| Par Echad on Pirkei DeRabbi Eliezer | 54 | 16290 | 349 |
| Torat HaOlah | 159 | 249036 | 1804 |
| Total | 464 | 689478 | 8956 |

The [review inventory](../tool/otzar_recursive_review.json) records the source
index and subindex revisions, ordered leaf pages, individually reviewed
revisions, counts and one resolved redirect. The
[edition registry](../tool/otzar_recursive_editions.json) contains exact
normalized payload digests, byte counts, individual page links, credit and
scope. Root/index navigation, linked alternative views and missing pages
were not treated as text. No OCR generation or independent scholarly collation.
The Torat HaOlah appendices and the Par Echad title-page matter are explicitly
excluded. Ben Ish Hai's two-year source index is followed as supplied, not
reconstructed where portions are absent.

Validation: 4 exact payload hashes, 4 distinct catalog variants in a local
preflight, actual Dart reader/pack builder with Tier B store-safety and all
Hebrew-bearing paragraphs and section IDs checked. Ben Ish Hai has one
punctuation-only source segment omitted by the reader. Source and pack
counts remain separately recorded. Future refetch must use exact page
revisions and reject normalized drift, then verify every HF file and pin
the reader against the immutable receipt.

The existing held Sefaria Ben Ish Hai and Torat HaOlah variants are not
relicensed or overwritten. Ben Ish Hai Jerusalem 1898 remains a distinct
historical witness. Beur HaGra (external Grimoar import) remains held;
Biur Halacha requires a separately reviewed chapter inventory.
