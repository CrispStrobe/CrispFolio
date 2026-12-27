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

## Inspecting model evidence

Hover over a scored word or hold it on touch. Reader options independently
enable **Color words by model confidence** and **Show word scores inline**.

- **MT** is the geometric mean of the decoder probabilities of the selected
  word pieces. Below 50% uses the error color, 50% to below 80% the tertiary
  color, and higher values the primary color.
- **AL** is the weakest retained automatic link strength for the target word.
  A doubtful link (**AL?**) takes precedence and uses the error color.
  Link thresholds depend on the aligner. Manual corrections supersede automatic links.

Neither score estimates the probability of a correct translation. Text-only
providers and older packs can lack scores. Existing question marks indicate
doubtful links even when the underlying numeric score was never stored.
