# Historical e-text release status

Recorded December 30, 2026. A locally reviewed source, a published dataset
variant, and an entry in a shipped reader each have separate evidence.

| Batch | Source review | Publication evidence | Reader status |
|---|---|---|---|
| DBNL early modern | Nine leads, four approved transcriptions, five held. Source XML and exact reuse notices independently rechecked. | Four payloads, catalogue tables, manifest and receipt independently verified at [5ee259aa](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/5ee259aaec1e967de09fd89eee766673860f0621). | Four catalogue entries replayed from the published bytes. 49,512 passages, 1,051,694 tokens, zero importer warnings. |
| Recovered Corpus of Middle English | Twelve upstream XML files match the audited SHA-256 values. They yield 18 approved reading selections. | The [publisher job](https://github.com/CrispStrobe/CrispFolio/actions/runs/52814069511) succeeded on retry. All 18 payloads, catalogue tables, manifest and receipt independently checked at [40a9317d](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/40a9317d5a98d791dd323c249d5140b5022f5d32). | All 18 opened from the immutable bytes, with 57,759 passages, 521,304 tokens and zero importer warnings. |
| Gutenberg biblical commentaries | 116 paths in the local `commentary_works.json` manifest match all local payload bytes and licence metadata. | All 116 paths, lengths, SHA-256 digests and licence values match [the immutable dataset catalogue](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/9c9c944476b280cab265c738b54a1054d088b37f). | Collection entries are in the local acquisition checkout. |
| Gutenberg sermons and addresses | 120 paths in the local `sermon_works.json` manifest match all local payload bytes and licence metadata. | All 120 paths, lengths, SHA-256 digests and licence values match the same immutable dataset catalogue. | Collection entries are in the local acquisition checkout. |

The DBNL workflow published source selections. The checked-in
[pins](../tool/scholarly_etext_dbnl-early-modern_published.json) and
[receipt](../tool/scholarly_etext_dbnl-early-modern_receipt.json) describe
Erasmus's Latin *Christiani matrimonii institutio*, the Middle Dutch
*Vanden slotelen* and Vorsterman Bible, and Soetken Gerijts's Dutch
*Een nieu gheestelijck lietboecxken*. The reader uses each edition's exact
revision, payload digest and source references.

The [recovered Middle English pins](../tool/scholarly_etext_cme-recovered_published.json)
include *The Destruction of Troy*, the Ellis *Hardyng Chronicle*, romances,
and devotional readings. The three historical *Ipomadon* editions retain
separate identities. Both batches together add 22 reader offers, bringing
the scholarly historical e-text collection to 405 entries at this revision.

The [Otzar verse audit](OTZAR_BIBLE_LINKS.md) also adds the Hebrew Warsaw
1876 `Chelkat Mechokek on Job` as a commentary linked to its named verses.
The underlying edition was already downloadable.

## Next transmission witness

Jacob Anatoli's Hebrew translation of Averroes's *Middle Commentary on De
interpretatione* would add a third reading language to the pair already in
CrispFolio. The Arabic and William of Luna Latin editions have 68 verified
ranges. The first runs from Latin `1.1.1` to `1.1.2`, with Arabic
`1.1.head1` to `1.1.2` and cited Arabic pages 57–58. After installing both editions, use the
[Arabic–Latin reader link](https://crispstrobe.github.io/CrispFolio/#/read/alcorpus-aver-mcint.la,alcorpus-aver-mcint.ar/1.1.1?parallel=1.1.head1)
and the [edition-specific ranges](benchmarks/ari06-cited-reader-ranges.json)
as the starting point.

[National Library of Israel, manuscript B 74](https://www.nli.org.il/en/discover/manuscripts/hebrew-manuscripts/itempage?docId=PNX_MANUSCRIPTS990000833830205171&scope=PNX_MANUSCRIPTS&vid=MANUSCRIPTS)
catalogues the 19th-century Hebrew witness and names Anatoli as translator.
[Penn's exhibit](https://exhibits.judaicadhpenn.org/13th-century-entanglements/)
documents the 1232 translation and identifies related Hebrew
supercommentaries. [Penn LJS 229](https://colenda.library.upenn.edu/catalog/81431-p3zk55n01)
is a witness to an anonymous supercommentary and records a different
relationship to the Arabic work. [Mahadurot](https://mahadurot.com/) lists
Farissol's commentary as an in-progress critical edition. These findings
supply bibliographic leads. No redistributable edited Hebrew e-text or
reviewed Hebrew passage coordinates were available in these sources.
