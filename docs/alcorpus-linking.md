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
