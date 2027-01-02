# Proposing Arabic–Latin links

Choose two editions of the same text, including a translation of only part of it. The offline tool verifies both XML files against the pinned Tier B registry and prints JSON for review. It does not change installed packs. The page and label methods preserve gaps and ties. Each result identifies the source, target, method and revision.

## Which evidence to use

1. **Shared printed pages.** Resolve each TEI page reference through the document’s bibliography. Match the normalized citation and page number together. A local identifier such as `#source_2` may mean something else in another document. For every source chapter, retain all target chapters tied for the most shared page breaks. Several chapters can map to one. A single winner still needs checking, especially when only one page overlaps.
2. **Editorial numbers.** Collect paragraph numbers or milestone labels, keeping their one-based positions in document order. A match requires exactly one occurrence on each side. The output records missing and repeated labels. Compare page spans and text before using the numbers. A milestone inside a paragraph is not a paragraph reference.
3. **Division lengths.** For texts without common references, compare sequences of at least three sibling divisions numbered consecutively from one. The tool ranks groups of the same length by half the sum of absolute differences in the proportions of words per division. Zero means identical proportions. Parent paths count TEI div children from one. A small distance suggests similar structure, even when one language uses more words. It cannot prove identity or detect arbitrary rearrangement.

Use the strongest available evidence. Check openings, endings and shifts of topic in both languages. Test every accepted range against actual reader references. Keep alternative translations separate. Leave gaps unlinked until there is evidence.

## Results on the pinned corpus

| Pair | Evidence | Result |
| --- | --- | --- |
| Ibn Sīnā, *Metaphysics* | Shared Cairo editions | 60 unique chapter matches agree with 61 reviewed Arabic chapters. V.5 ties between Latin V.4 and V.6. The reviewed link retains V.4 ¶11–12. |
| al-Ġazālī, *Maqāṣid*, Logic | Division lengths | The five Arabic arts against the five Latin parts rank first among ten group pairs, distance 0.013877. The two later Arabic parts against those same Latin divisions score 0.401280 and 0.232899. |
| Ibn Rušd, Middle Commentary on *De interpretatione* | Shared Cairo references and paragraph numbers | All 69 page breaks support eight Arabic chapter ranges against five Latin chapters. Paragraph labels 1–96 occur once per edition. Three extra Latin paragraphs have no number. |
| Ibn Rušd, Middle Commentary on *Prior Analytics* | Milestones | 319 unique paragraph labels and nine exceptions. Latin label 116 occurs twice. Of 138 distinct chunk labels, 122 pair uniquely. These remain proposals. |

The *Metaphysics* comparison collapses the manual ranges to distinct chapter pairs. It tests recovery of the chapter, not the exact paragraph boundary. The algorithm never reads the manual links during proposal generation. The tests use them only for scoring.

## Reader coverage

Install both editions and choose **Find a parallel passage**. The following two new pairs supplement the [chapter concordance](alcorpus-chapters.md). Both are optional CC BY-SA 4.0 sources from the [Arabic and Latin Corpus](https://doi.org/10.5281/zenodo.21065898). The source registry retains edition and translator credits.

- **al-Ġazālī** uses `alcorpus-gazali-maqasid.ar` with `alcorpus-gazali-maqasid-log.la`. The reviewed five topics are signification, universals, propositions, syllogisms and the consequences of demonstration. Their Arabic passage counts are 6, 3, 3, 47 and 25. Latin counts are 19, 29, 42, 103 and 26. The second Latin division contains an empty TEI paragraph. The reader skips it. The prologues and the rest of the Arabic work are outside these links. Suggestions use relative position within each division.
- **Ibn Rušd** uses `alcorpus-aver-mcint.ar` with `alcorpus-aver-mcint.la`. The first four Arabic chapters correspond to the first Latin chapter and its nested sections. Numbered paragraphs map directly. Extra Latin material following labels 42 and 70 is excluded from independent jumps. This is a translation of the commentary. A claim that a particular passage comments on a passage of Aristotle requires separate evidence such as a lemma or an explicit citation.

## Reproduce

Run at repository root with an absolute path to the [pinned snapshot](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/367369bf22532f512d5437ff9c759f08babc27b6). Each command reads only the two specified editions.

```sh
export ALCORPUS_LINK_SNAPSHOT=/path/to/snapshot
s="$ALCORPUS_LINK_SNAPSHOT"
python3 tool/alcorpus_propose.py "$s" alcorpus-avic-met.ar alcorpus-avic-met.la pages
python3 tool/alcorpus_propose.py "$s" alcorpus-gazali-maqasid.ar alcorpus-gazali-maqasid-log.la profile
python3 tool/alcorpus_propose.py "$s" alcorpus-aver-mcint.ar alcorpus-aver-mcint.la pages
python3 tool/alcorpus_propose.py "$s" alcorpus-aver-mcint.ar alcorpus-aver-mcint.la p
python3 tool/alcorpus_propose.py "$s" alcorpus-aver-mcanprio.ar alcorpus-aver-mcanprio.la par
python3 tool/alcorpus_propose.py "$s" alcorpus-aver-mcanprio.ar alcorpus-aver-mcanprio.la chunk
export ALCORPUS_SNAPSHOT="$s"
PYTHONPATH=tool python3 -m unittest discover -s tool -p 'test_alcorpus*.py'
dart test packages/folio_import/test/alcorpus_links_test.dart
```

The tests also need both al-Fārābī editions from the earlier concordance. Without the environment variables the source-dependent checks are skipped.

## Align two texts in any language pair

Use the offline [passage aligner](../packages/folio_tools/tool/align_passages.dart) with two translations or editions of the same work. It accepts language codes without a pair list. Each input can be UTF-8 plain text (blank lines separate paragraphs), TEI XML (`.xml` or `.tei`), or a binary CrispFolio pack (`.pack` or `.folio`, with matching language metadata). The tool writes JSON to stdout and leaves the inputs and reader untouched.

```sh
dart run packages/folio_tools/tool/align_passages.dart de original.txt fr translation.txt > proposals.json
dart run packages/folio_tools/tool/align_passages.dart ar arabic.xml la latin.xml \
  --within 1.1.1.7 1.1.1.12 1.1.p1 1.1.5.6 > logic-first-art.json
```

The second command uses al-Ġazālī’s first art. Supply the first and last **inclusive passage refs** in each edition. Run once per known pair of sections for partial translations or reordered chapters. For example, isolate a displaced chapter and match the material before and after it separately. The selected text uses surface words and punctuation. Whole packs can additionally supply lemmas. Each run learns its own vocabulary, so short sections have less evidence.

- Check both input SHA-256 digests before reusing a result. The source and target reference arrays retain the original order. Each span is `[startToken, endExclusive, firstPassageIndex, lastPassageIndex]` with zero-based indices and inclusive passage indices. Windows use half-open token offsets into the full inputs. Material outside the windows was never evaluated.
- Rows give paired sentence spans or a one-sided gap. A doubtful row marks local disagreement. Check whole-run trust even for candidate rows. The proof score measures how often vocabulary predicts a match over nearby alternatives. Piece coverage counts matched sentence pieces. Neither measures translation accuracy.
- The underlying TextMatcher assumes mostly consistent order. It uses lengths, similar names and recurring vocabulary without a model download. It may return only gaps for short texts or scripts where tokenization leaves very few words. Presegment such inputs before matching. Unrelated texts, free paraphrases and commentary-to-base-text links require independent evidence.

### Follow a passage across differently ordered editions

When both files contain comparable divisions, add `--structure` at the end. For example, prepare one chapter per blank-line-separated block in each file. A TEI file uses the passages produced by the importer, which can include headings. The benchmark extracts chapter text explicitly.

```sh
dart run packages/folio_tools/tool/align_passages.dart ar chapters.txt la translation.txt --structure > pairs.json
python3 tool/parallel_lookup.py pairs.json 120
python3 tool/parallel_lookup.py pairs.json 100 --reverse
```

Lookups take a zero-based token offset in the original input. The output gives the other file’s digest, reference range, estimated token, proportional estimate and surrounding points in query/answer order. A gap has no suggested token. The lookup also accepts ordinary sentence results.

1. Compare token counts as shares of each text. Require at least four divisions, variation in lengths and close agreement both overall and per division. Prefer printed order. For up to 100 divisions, also try moving one division or joining one adjacent pair on the longer side. Reject close competing repairs. Flat or poorly matching profiles fall back to the sentence matcher.
2. Within each proposed pair, collect recurring folded forms within 24 target tokens of proportional position. Require at least three separated source occurrences and a unique best association in both directions. Keep an increasing sequence of these token pairs as landmarks. The lexical pass skips inputs above 150,000 tokens per side or a table reaching 500,000 word pairs. With no landmarks, lookup uses proportional position.
3. Review the text around the estimate. The structural output gives whole division spans, with `trust` set to `unverified`. Similar chapter lengths can occur by chance. The distance is total variation of the length profiles. It does not measure meaning. Run the default matcher with `--within` for sentence proposals inside a reviewed pair.

### Evaluation on the pinned Arabic–Latin corpus

The table counts source divisions whose top target agrees with the reference. For sentence results, vote by source tokens, dropping gaps and rows that cross divisions. A tie or no votes counts as an abstention. For structural results, score the proposed division directly. Expected links are used only for scoring. Only the commentary uses complete TEI. The other cases use one plain-text block per sampled division.

| Sample | Sentence baseline | With structure | Selected method |
| --- | ---: | ---: | --- |
| Averroes, Middle Commentary on *De interpretatione* | 94/96 | 94/96 | Sentences, two abstentions |
| Avicenna, *Metaphysics* I | 8/8 | 8/8 | Ordered |
| Avicenna, *Generation and Corruption* I–V | 5/5 | 5/5 | Sentences, doubtful |
| Avicenna, *On Cardiac Drugs* I–VII | 5/7 | 7/7 | Ordered |
| Avicenna, *De anima*, five books | — | 30/30 | Ordered |
| Avicenna, *Isagoge*, printed order excluding Arabic I.1 | 5/17 | 17/17 | Relocated Latin I.12 |
| Same sample with I.12 manually restored | 4/17 | 17/17 | Ordered |
| al-Ġazālī, *Logic*, five arts | 1/5 | 5/5 | Ordered |

The former cardiac sample started at Latin II and Arabic I. Its earlier 6/8 score was invalid. Both methods were rerun on I–VII, stopping before the Latin discussion that spans Arabic VIII–IX. Chapter order is a provisional reference for the medical and natural philosophy samples. No sentence baseline was measured for the new *De anima* sample. The complete *Prior Analytics* commentary remains doubtful in sentence mode (proof 0.559). Prefer its editorial milestones.

### Position inside a chapter

The matcher never receives the editorial coordinates. After matching, the benchmark compares interpolated Latin positions against unique shared references within paired chapters. It excludes missing, duplicate and cross-chapter coordinates. Distances are absolute errors in Latin tokens before rounding.

| Withheld references | Median linear → lexical | Within 10 tokens | Worst linear → lexical |
| --- | ---: | ---: | ---: |
| *Isagoge*, 135 Madkour page and line marks | 16.49 → 6.80 | 48 → 77 | 78.24 → 92.04 |
| *De anima*, 253 shared page breaks | 13.85 → 7.00 | 104 → 170 | 100.74 → 103.02 |

The median improved on both samples, but some estimates became less accurate. No automatic results were installed.

To reproduce the table with the pinned Tier B snapshot above, run from the project root with Python 3.10+ and Dart dependencies installed.

```sh
dart compile exe packages/folio_tools/tool/align_passages.dart -o /tmp/align-passages
python3 tool/alcorpus_alignment_eval.py "$ALCORPUS_LINK_SNAPSHOT" /tmp/align-passages
dart test packages/folio_tools/test/align_passages_test.dart
```

## Automatic suggestions in the reader

Open a text and choose **Compare with an installed text** from the reader menu. Search by title, language code or identifier. Select a translation or another edition of the same work. This action is separate from **Find a parallel passage**, which uses reviewed correspondences.

The reader compares passage lengths, then tries groups at the deepest numbered heading level in each imported pack. It can skip one introductory chapter when the remaining length profiles agree closely. If the opening falls outside that match, it gives no suggestion there. When no plan fits, the reader compares the pattern of nearby passage lengths before falling back to relative position in the whole text. Two Bible packs use their verse numbering maps directly. A missing verse yields no positional guess. Preview numbers count words from one in the target passage. Tapping a preview opens that passage and reveals the proposed word if the edition and exact passage tokens still match. Otherwise the reader stays at passage level. The highlight is temporary and the share link remains passage-level. Opening a preview leaves both stored texts unchanged.

With an installed multilingual meaning model, **Rank previews by meaning** compares the current passage excerpt with up to five nearby excerpts. **Restore original order** returns to the initial ranking. No model is downloaded by this action. The model can reorder only the displayed alternatives, so it cannot correct a missing chapter. Semantic ordering is optional and has no measured accuracy advantage yet.

For the optional reader checks, set `ALCORPUS_LINK_SNAPSHOT` to the verified corpus snapshot and `FOLIO_E5_SMALL` to the local multilingual E5 small Q8_0 GGUF listed in the model registry. The tests verify the file digests. Run `dart test packages/folio_tools/test/parallel_navigation_test.dart` from the repository root. The Flutter interaction test is `app/test/parallel_navigation_test.dart`.

### Reuse an edition pair or passage link

Successful comparisons put the two editions at the top of each other’s chooser. Use the history button to remove a recent comparison. Use **Save passage link** on a preview to keep the corresponding passage in both directions. Saved passages appear first. Tap the filled bookmark to remove the link. Several links can share a passage. Different previews of one long passage share a single bookmark.

These preferences live in the device’s shelf settings. They store edition IDs, references and fingerprints. They contain no passage text or model vectors. A reference can move within an edition. The reader suppresses a link if it no longer resolves or if the passage text, language, numbering, reference scheme or revision changed. Removing an edition removes its comparisons and links. Clearing a recent comparison leaves explicit links intact. For general comparisons of up to 4,096 source passages, the reader saves a local map for each direction on first use. Each row records a method, predicted token and target passage range, or a gap. This reuses positions learned from recurring words without storing the words themselves. The reader verifies both complete packs and the map with SHA-256 before reuse. An edit, a format change or damaged data causes a rebuild. Forgetting the comparison clears both directions.

Larger sources use on-demand matching to bound startup time. Editions with shared addresses or verse numbering keep their direct lookup. Saved links always appear first, and optional semantic ranking runs on request. The CLI JSON remains a separate portable result.

### Test across languages

The [reader benchmark](../packages/folio_tools/tool/benchmark_parallel_navigation.dart) hides reference labels and retains passage boundaries. For Genesis and Exodus, it scores the reader’s first suggestion against the existing numbering maps, excluding empty source passages and cases without exactly one nonempty target. English is KJV except for the Greek Septuagint, which uses Brenton. No embeddings were used.

| Source → English | Genesis | Exodus | Exodus by ordinal alone |
| --- | ---: | ---: | ---: |
| Clementine Vulgate | 1516/1528 | 1130/1210 | 1187/1210 |
| Smith and Van Dyck Arabic | 1533/1533 | 1213/1213 | 1213/1213 |
| Brenton Greek | 1532/1532 | 1166/1166 | 1166/1166 |
| Luther 1912 | 1533/1533 | 1207/1213 | 1213/1213 |
| Segond 1910 | 1533/1533 | 1181/1209 | 1181/1209 |

Matching by ordinal already solves many pairs with identical segmentation. For Latin Genesis it finds only 137/1528. For Latin Exodus it beats the length method. In ordinary Bible reading, known numbering takes priority. The numbered check in the benchmark tests integration with those maps, not independent validation of their contents.

For similarly divided texts, the fallback tests correlations of log token counts across 25 and then 51 passages. It requires variation, sufficient overlap and a margin over the next offset. Strong windows on both sides can bridge a weak window if they agree. The tests below use the original chapter or card identifiers only for scoring. The gap test drops every 37th English division. Scores exclude divisions without a counterpart and do not assess detection of an omission itself.

| Perseus pair | Intact first choice | With gaps, first choice | With gaps, in up to five previews | With gaps, ordinal alone |
| --- | ---: | ---: | ---: | ---: |
| Caesar, Gallic War, Latin → English | 404/404 | 340/394 | 394/394 | 36/394 |
| English → Latin | 404/404 | 340/394 | 394/394 | 36/394 |
| Homer, Iliad, Greek → English | 423/423 | 351/412 | 412/412 | 36/412 |
| English → Greek | 423/423 | 346/412 | 412/412 | 36/412 |

These are section matches. They do not measure sentence or word translation accuracy. The intact classical samples also match by ordinal. Two card labels in each intact Homer edition have no counterpart.

To reproduce, use a local directory with the following fixtures. The benchmark verifies SHA-256 digests before import and prints both directions.

- From [eBible](https://ebible.org/Scriptures/) extract the Genesis and Exodus USFM files from each `ID_usfm.zip` as `ID.usfm` and `ID.EXO.usfm`. Use `eng-kjv`, `eng-Brenton`, `latVUC`, `arb-vd`, `grcbrent`, `deu1912` and `fraLSG`.
- From the Perseus Digital Library [Caesar](https://github.com/PerseusDL/canonical-latinLit/tree/master/data/phi0448/phi001) and [Homer](https://github.com/PerseusDL/canonical-greekLit/tree/master/data/tlg0012/tlg001) directories, keep the original filenames for the Latin `lat2` and English `eng2` Caesar XML and the Greek `grc2` and English `eng3` Homer XML.

```sh
dart run packages/folio_tools/tool/benchmark_parallel_navigation.dart /path/to/fixtures
dart test packages/folio_tools/test/parallel_history_test.dart
```

### Using saved links as bounds

When the only suggestion is based on whole-text position, two saved links can narrow the search. The reader estimates the corresponding token by relative length inside the nearest surrounding links. It excludes both endpoints and never extrapolates. A crossing or ambiguous link disables interpolation wherever it conflicts with either boundary. Reordering entirely before or after both bounds in both editions leaves the interval usable. Changed endpoints are ignored. These estimates remain unverified and are recalculated after cache lookup, so removing a link takes effect on the next comparison.

### Moved groups of chapters

For 6–40 corresponding leaf headings the reader also checks whether a contiguous group of chapters moved past another group. It compares normalized chapter token totals, so the two editions can divide the prose into different numbers of paragraphs. Printed order retains priority. A group move must have total variation distance at most 0.025 and beat competing accepted moves by at least 0.005. This is a structural suggestion only.

### A missing chapter

If the usual division and split checks fail and one edition has exactly one more leaf heading, the reader tries leaving out each chapter in turn for up to 101 headings. Interior and final omissions require the remaining chapters to stay in order. Only an introductory omission can also include a move. The best accepted fit must have distance at most 0.03 and lead its nearest alternative by at least 0.005. The omitted chapter has no automatic match, and reverse previews exclude its passages. Larger works retain the introductory check only.
