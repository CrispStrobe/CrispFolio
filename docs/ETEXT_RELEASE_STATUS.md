# Historical e-text release status

Recorded December 30, 2026. A locally reviewed source, a published dataset
variant, and an entry in a shipped reader each have separate evidence.

| Batch | Source review | Publication evidence | Reader status |
|---|---|---|---|
| DBNL early modern | Nine leads, four approved transcriptions, five held. Source XML and exact reuse notices independently rechecked. | Four payloads, catalogue tables, manifest and receipt independently verified at [5ee259aa](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/5ee259aaec1e967de09fd89eee766673860f0621). | Four catalogue entries replayed from the published bytes. 49,512 passages, 1,051,694 tokens, zero importer warnings. |
| Recovered Corpus of Middle English | Twelve upstream XML files match the audited SHA-256 values. They yield 18 approved reading selections. | The [publisher job](https://github.com/CrispStrobe/CrispFolio/actions/runs/52814069511) succeeded on retry. All 18 payloads, catalogue tables, manifest and receipt independently checked at [40a9317d](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/40a9317d5a98d791dd323c249d5140b5022f5d32). | All 18 opened from the immutable bytes, with 57,759 passages, 521,304 tokens and zero importer warnings. |
| Gutenberg biblical commentaries | 116 historical English editions, with source and edition credits. | All paths, raw bytes and digests checked at [dcc42264](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/dcc42264c4e02194642c1c3162161c4ce583a427). | Available in the Biblical commentaries and expositions collection. |
| Gutenberg sermons and addresses | 150 historical English editions, including the 30 added after the earlier reconciliation. | All paths, raw bytes and digests checked at the same immutable dataset revision. | Available in the Christian sermons and addresses collection. |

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

The [Gutenberg reader registry](../tool/christian_gutenberg_works.json) ties each
edition to its provider catalogue record, published path, byte count and hash.
Credit and the provider notice appear in edition details, with a link to the
complete plain-text file and its attached licence. Reader references follow
the edition's headings and paragraphs. Chapter labels from an exposition
are not asserted as Bible verse correspondences. All 266 editions reopened
using the normal importer. The commentator collections yielded 149,951
passages and the sermon collection 77,358, with unique references and zero
import warnings.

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


### Hebrew folio and edition review

- [Vatican Library, Urb. ebr. 37](https://digi.vatlib.it/view/MSS_Urb.ebr.37)
  is a securely identified mid-fourteenth-century witness. The
  [Vatican Hebrew manuscript catalogue, p. 622](https://www.nli.org.il/media/26037/vaticanhebmss.pdf#page=650)
  assigns Anatoli's *De interpretatione* to ff. 1r–40v and the *Prior
  Analytics* from f. 41r. The digital viewer requires permission for
  image publication. The provider viewer is an external reading reference.
- [Yehuda Halper's manuscript citation](https://learningroads.cfs.unipi.it/wp-content/uploads/2020/01/SGA_9_2019_HALPER_243-260.pdf#page=15)
  identifies Munich, BSB Cod. hebr. 106, ff. 32v–33r for the passage
  corresponding to Aristotle 16a3–8. This is a philological control
  for a future independent transcription. No Hebrew coordinates were
  added to the reader.
- [Asher Ravitzky's bibliography](https://jewish-faculty.biu.ac.il/sites/jewish-faculty/files/shared/ravitsky.pdf#page=17)
  identifies Yitzhak Grinshpan's 1977 Hebrew University master's thesis
  as a critical edition with introduction and notes. A [published review](https://isamveri.org/pdfdkm/23/DKM230098.pdf#page=23)
  reports scholarly circulation of a preliminary edition edited by
  Shalom Rosenberg. Neither lead supplied an edition-level redistribution
  grant or a retrievable approved e-text.
