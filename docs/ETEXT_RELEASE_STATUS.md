# Historical e-text release status

Recorded December 30, 2026. A locally reviewed source, a published dataset
variant, and an entry in a shipped reader each have separate evidence.

| Batch | Source review | Publication evidence | Reader status |
|---|---|---|---|
| DBNL early modern | Nine leads, four approved transcriptions, five held. Source XML and exact reuse notices independently rechecked. | Four payloads, catalogue tables, manifest and receipt independently verified at [5ee259aa](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/5ee259aaec1e967de09fd89eee766673860f0621). | Four catalogue entries replayed from the published bytes. 49,512 passages, 1,051,694 tokens, zero importer warnings. |
| Recovered Corpus of Middle English | Twelve upstream XML files match the audited SHA-256 values. They yield 18 approved reading selections. | The [publisher job](https://github.com/CrispStrobe/CrispFolio/actions/runs/52814069511) initially timed out fetching from the publisher. | Awaiting the immutable publication receipt and reader replay. |
| Gutenberg biblical commentaries | 116 paths in the local `commentary_works.json` manifest match all local payload bytes and licence metadata. | All 116 paths, lengths, SHA-256 digests and licence values match [the immutable dataset catalogue](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/9c9c944476b280cab265c738b54a1054d088b37f). | Collection entries are in the local acquisition checkout. |
| Gutenberg sermons and addresses | 120 paths in the local `sermon_works.json` manifest match all local payload bytes and licence metadata. | All 120 paths, lengths, SHA-256 digests and licence values match the same immutable dataset catalogue. | Collection entries are in the local acquisition checkout. |

The DBNL workflow published source selections. The checked-in
[pins](../tool/scholarly_etext_dbnl-early-modern_published.json) and
[receipt](../tool/scholarly_etext_dbnl-early-modern_receipt.json) describe
Erasmus's Latin *Christiani matrimonii institutio*, the Middle Dutch
*Vanden slotelen* and Vorsterman Bible, and Soetken Gerijts's Dutch
*Een nieu gheestelijck lietboecxken*. The reader uses each edition's exact
revision, payload digest and source references.

## Next transmission witness

Jacob Anatoli's Hebrew translation of Averroes's *Middle Commentary on De
interpretatione* would add a third reading language to the pair already in
CrispFolio. The Arabic and William of Luna Latin editions have 68 verified
ranges. The first runs from Latin `1.1.1` to `1.1.2`, with Arabic
`1.1.head1` to `1.1.2` and cited Arabic pages 57–58. Use the existing
[Arabic–Latin reader link](https://crispstrobe.github.io/CrispFolio/#/read/alcorpus-aver-mcint.la,alcorpus-aver-mcint.ar/1.1.1?parallel=1.1.head1)
and the [edition-specific ranges](benchmarks/ari06-cited-reader-ranges.json)
as the starting point.

[National Library of Israel, manuscript B 74](https://www.nli.org.il/en/discover/manuscripts/hebrew-manuscripts/itempage?docId=PNX_MANUSCRIPTS990000833830205171&scope=PNX_MANUSCRIPTS&vid=MANUSCRIPTS)
catalogues the 19th-century Hebrew witness and names Anatoli as translator.
[Harvard and Penn's exhibit](https://exhibits.judaicadhpenn.org/13th-century-entanglements/)
documents the 1232 translation and identifies related Hebrew
supercommentaries. [Penn LJS 229](https://colenda.library.upenn.edu/catalog/81431-p3zk55n01)
is a witness to an anonymous supercommentary and records a different
relationship to the Arabic work. [Mahadurot](https://mahadurot.com/) lists
Farissol's commentary as an in-progress critical edition. These findings
supply bibliographic leads. No redistributable edited Hebrew e-text or
reviewed Hebrew passage coordinates were available in these sources.
