# Arabic–Latin chapter concordance pilot

The [machine-readable concordance](alcorpus-chapters.json) covers the five chapters of al-Fārābī’s *Enumeration of the Sciences* and the 22 chapters of books I–III of Ibn Sīnā’s *Metaphysics*. It records the original edition IDs, SHA-256 digests and credits from the [pinned release](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/367369bf22532f512d5437ff9c759f08babc27b6). These are optional Tier B sources under CC BY-SA 4.0.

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
| Ibn Sīnā II | 1 | Substance and its divisions | 45–48 | 65–69 | 10 / 7 |
| Ibn Sīnā II | 2 | Corporeal substance and its composition | 48–57 | 69–82 | 30 / 15 |
| Ibn Sīnā II | 3 | Corporeal matter and form | 57–63 | 82–92 | 16 / 9 |
| Ibn Sīnā II | 4 | Priority of form over matter in existence | 63–70 | 92–103 | 23 / 10 |
| Ibn Sīnā III | 1 | The nine categories as accidents | 71–73 | 104–107 | 10 / 6 |
| Ibn Sīnā III | 2 | The one | 74–79 | 107–114 | 20 / 10 |
| Ibn Sīnā III | 3 | Unity, multiplicity and number as an accident | 79–84 | 114–122 | 17 / 5 |
| Ibn Sīnā III | 4 | Magnitudes as accidents | 84–90 | 122–132 | 21 / 8 |
| Ibn Sīnā III | 5 | The nature and kinds of number | 91–95 | 132–139 | 15 / 8 |
| Ibn Sīnā III | 6 | Opposition of one and many | 96–102 | 139–149 | 21 / 8 |
| Ibn Sīnā III | 7 | Qualities as accidents | 102–107 | 149–157 | 13 / 7 |
| Ibn Sīnā III | 8 | Knowledge as an accident | 107–110 | 157–163 | 9 / 4 |
| Ibn Sīnā III | 9 | Qualities in quantities | 111–116 | 163–172 | 21 / 9 |
| Ibn Sīnā III | 10 | Relation | 116–123 | 173–183 | 23 / 10 |

## How to use the evidence

Resolve the edition ID in the JSON file, verify its digest and open the indicated book or tractatus (`division`) in the TEI body. Count chapter divisions from one. The paragraph ranges are local to each chapter. Counts differ in all 27 pairs, so jumping to the same paragraph number would give unreliable results. Keep synchronized navigation at chapter level until finer anchors have been checked.

The [terminology index](alcorpus-terms.md) compares twelve heading phrases with passages from both chapter bodies. Each candidate in the JSON file includes an editorial transliteration and a `body` record with a note and two excerpts. Each excerpt has its own starting page, line and chapter-local paragraph. These examples support contextual review. The [held-out chapter screen](alcorpus-evaluation.md) records ten checks in books II and III. A second reader still needs to assess the proposed senses.
