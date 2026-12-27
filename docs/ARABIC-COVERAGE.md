# Arabic editions and word scores

In the library or collection browser, open **Marked Arabic words**. The two
endpoints are inclusive. **Unvocalized** selects exactly zero. **Not measured**
finds Arabic editions without counts. Reset to include other languages again.

Each row in [the index](../tool/arabic_coverage.jsonl) identifies the edition,
source path and SHA-256. A word counts once if it carries any U+064B–U+0652
mark, including shadda or sukūn. Even 100% can include incompletely pointed
words. Filtering uses the original counts before rounding. Run
`python tool/arabic_coverage.py` with Dart on PATH after adding measurements.
Archived HF catalog snapshots describe their publication batch. The app index
also includes subsequent measurements of already published texts.

The three [Thaqalayn editions](../tool/thaqalayn_mixed.json) use the supplied
Arabic as written. In al-Kāfī, the listing for 5.3.112 suggests two reports,
but the chapter returned none and the individual reports were unavailable.
The reader includes only retrieved reports. Coverage has no effect on licence tier.

Select a metric before setting the range. Letter coverage counts a base
once even with stacked marks. Final marks include šadda and sukūn.
They do not identify grammatical case. The strictest test requires a
vowel, tanwīn or sukūn on every base, including long-vowel letters.
It undercounts conventionally fully vocalized prose. Unmeasured metrics
stay unknown. Filter by Tier A and optionally exclude known raw OCR.
The source method and origin of pointing are recorded separately.

For the mirrored readings run
`python tool/measure_arabic_index.py REVISION output.jsonl` with an immutable
HF revision. The separate [OpenITI index](../tool/openiti_coverage.jsonl)
records upstream SHA-256 values and counts from reopened packs. To reproduce,
place the originals under their exact upstream filenames in INPUTS, then run
`dart packages/folio_import/tool/openiti_coverage.dart INPUTS OUTPUTS` and
`python tool/arabic_coverage.py --verify-openiti OUTPUTS`. Never commit
those source or output directories.

## Inspecting model evidence

Hover over a scored word or hold it on touch. Reader options independently
enable **Color words by model confidence** and **Show word scores inline**.

- **MT** is the geometric mean of the decoder probabilities of the selected
  word pieces. A competing Marian beam is shown only when the rest of the
  sentence agrees and the replacement maps to one reader word.
- **AL** is the weakest retained automatic link strength for the target word.
  A doubtful link (**AL?**) takes precedence and uses the error color.
  Link thresholds depend on the aligner. Manual corrections supersede automatic links.

Neither score estimates the probability of a correct translation. Text-only
providers and older packs can lack scores. Existing question marks indicate
doubtful links even when the underlying numeric score was never stored.

**Word review thresholds** sets the midpoint of each continuous colour
scale independently. The weaker relative score controls the word colour.
**Next passage to review** wraps through the edition and its displayed
parallels. It skips missing scores and includes every doubtful link.

## Reusing alignments

The local library retains up to 128 fingerprints of completed alignment
jobs. Reuse requires matching source, target, helper packs, engine version,
pinned model digests, matching method and output bytes. The link layers
remain in installed packs. Unpinned models bypass the cache.

Use the copy and paste buttons in **Saved passage links** to exchange
explicit links for just the selected pair. Only edition IDs, references
and passage hashes travel. Import checks both editions before adding any
links and accepts reversed pairs. A changed or ambiguous reference rejects
the entire batch. Clipboard contents are read only on a paste action.

For new Arabic model readings, select a word and use the information button
beside the vowel source to inspect scores for newly marked letters. A letter with several signs has a joint
score. The original source, hidden final signs, incomplete mappings,
unscored suggestions and reader choices carry no generated letter score.
