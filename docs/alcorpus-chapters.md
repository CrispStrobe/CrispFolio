# Arabic–Latin chapter concordance pilot

The [machine-readable concordance](alcorpus-chapters.json) covers the five chapters of al-Fārābī’s *Enumeration of the Sciences* and the eight chapters of book I of Ibn Sīnā’s *Metaphysics*. It records the original edition IDs, SHA-256 digests and credits from the [pinned release](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/367369bf22532f512d5437ff9c759f08babc27b6). These are optional Tier B sources under CC BY-SA 4.0.

Each al-Fārābī chapter heading in Gerard of Cremona’s translation carries an explicit Arabic page and line milestone. For Ibn Sīnā, the evidence is the chapter order and subject of each heading in both editions. The numbers below refer to printed pages, following the primary TEI page breaks. The last column counts TEI paragraphs in each chapter, Arabic first.

| Work | Chapter | Topic | Arabic pages | Latin pages | Paragraph counts |
| --- | ---: | --- | --- | --- | ---: |
| al-Fārābī | 1 | Language | 57–66 | 6–20 | 22 / 11 |
| al-Fārābī | 2 | Logic | 67–91 | 22–62 | 58 / 24 |
| al-Fārābī | 3 | Mathematical sciences | 93–110 | 64–88 | 73 / 14 |
| al-Fārābī | 4 | Natural and divine science | 111–123 | 90–110 | 39 / 3 |
| al-Fārābī | 5 | Political science, law and theology | 124–138 | 112–134 | 39 / 10 |
| Ibn Sīnā I | 1 | Subject of first philosophy | 1–6 | 1–9 | 18 / 11 |
| Ibn Sīnā I | 2 | Establishing the subject of the science | 7–13 | 9–18 | 21 / 9 |
| Ibn Sīnā I | 3 | Utility, rank and name of the science | 13–19 | 18–27 | 20 / 9 |
| Ibn Sīnā I | 4 | Scope of the science | 19–22 | 27–31 | 9 / 7 |
| Ibn Sīnā I | 5 | Being and thing | 22–29 | 31–42 | 27 / 10 |
| Ibn Sīnā I | 6 | Necessary and possible existence | 29–34 | 43–48 | 13 / 6 |
| Ibn Sīnā I | 7 | Unity of necessary existence | 34–38 | 49–55 | 14 / 8 |
| Ibn Sīnā I | 8 | Truth and first principles | 38–44 | 55–64 | 16 / 6 |

## How to use the evidence

Resolve the edition ID in the JSON file, verify its digest and open the first book or tractatus in the TEI body. Count chapter divisions from one. The paragraph ranges are local to each chapter. Counts differ in all thirteen pairs, so jumping to the same paragraph number would give unreliable results. Keep synchronized navigation at chapter level until finer anchors have been checked.

Twelve headings include short candidate terminology pairs. For example, the Latin expression *possibile esse* occurs in the heading corresponding to الممكن الوجود. The strings retain the wording of that heading, with lowercase Latin for searching. A reviewer still needs to check usage in the chapter body before promoting a candidate to a lexical sense. No accuracy estimate is implied by these examples.
