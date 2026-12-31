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
interpretatione* is the source of the [Hebrew manuscript pilot](witnesses/anatoli-munich-32v.xml).
The Arabic and William of Luna Latin editions in CrispFolio have 68 verified
ranges. The first runs from Latin `1.1.1` to `1.1.2`, with Arabic
`1.1.head1` to `1.1.2` and cited Arabic pages 57–58. After installing both editions, use the
[Arabic–Latin reader link](https://crispstrobe.github.io/CrispFolio/#/read/alcorpus-aver-mcint.la,alcorpus-aver-mcint.ar/1.1.1?parallel=1.1.head1)
and the [edition-specific ranges](benchmarks/ari06-cited-reader-ranges.json)
as the starting point.

[National Library of Israel, manuscript B 74](https://www.nli.org.il/en/discover/manuscripts/hebrew-manuscripts/itempage?docId=PNX_MANUSCRIPTS990000833830205171&scope=PNX_MANUSCRIPTS&vid=MANUSCRIPTS)
catalogues the 19th-century Hebrew witness at ff. 120r–140r and names
Anatoli as translator. Ktiv lists the item as readable in the library.
[Penn's exhibit](https://exhibits.judaicadhpenn.org/13th-century-entanglements/)
documents the 1232 translation and identifies related Hebrew
supercommentaries. [Penn LJS 229](https://colenda.library.upenn.edu/catalog/81431-p3zk55n01)
is a witness to an anonymous supercommentary and records a different
relationship to the Arabic work. [Mahadurot](https://mahadurot.com/) lists
Farissol's commentary as an in-progress critical edition. These findings
supply bibliographic leads for finding further Hebrew witnesses.

### Hebrew folio and edition review

- [Munich, Bayerische Staatsbibliothek, Cod. hebr. 106](https://opacplus.bsb-muenchen.de/title/BV040215341)
  names Anatoli as translator. The [IIIF manifest](https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00095513/manifest)
  credits München, Bayerische Staatsbibliothek and marks the scans with
  [Public Domain Mark 1.0](https://creativecommons.org/publicdomain/mark/1.0/).
  [Canvas 70](https://www.digitale-sammlungen.de/en/view/bsb00095513?page=70)
  is f. 32v. The pilot starts at `ונאמר שהתיבות` in the right column and
  ends at `בטבע לכל` near the top of the left column. The TEI records
  that column transition and the physical line breaks.
- [Munich, Bayerische Staatsbibliothek, Cod. hebr. 64, f. 129r](https://www.digitale-sammlungen.de/en/view/bsb00095509?page=263)
  contains the same passage from `ונאמר` through `בטבע לכל` in lines 4–13
  of the main text.
  The [manuscript description](https://cja.huji.ac.il/browser.php?id=21343&mode=set)
  identifies Anatoli's translation in the miscellany. The
  [IIIF manifest](https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00095509/manifest)
  marks the scans with Public Domain Mark 1.0. The comparison used
  [canvas 263](https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00095509/canvas/263),
  image SHA-256 `6c0d56f5cb09e7947cc0b00bae03e5b767356ef9c3a11a8c8ca278767cbca2d4`.
  Cod. hebr. 64 places `תחלה` before `מורות` at the start and repeats
  `הם אחדים בעצמם` after `אשר בנפש` in the clause about existing things.
  The pilot retains Cod. hebr. 106's wording.
- [Vatican Library, Urb. ebr. 37](https://digi.vatlib.it/view/MSS_Urb.ebr.37)
  is a securely identified mid-fourteenth-century witness. The
  [Vatican Hebrew manuscript catalogue, p. 622](https://www.nli.org.il/media/26037/vaticanhebmss.pdf#page=650)
  assigns Anatoli's *De interpretatione* to ff. 1r–40v and the *Prior
  Analytics* from f. 41r. The digital viewer requires permission for
  image publication. The provider viewer is an external reading reference.
- [Yehuda Halper's manuscript citation, p. 253 n. 40](https://learningroads.cfs.unipi.it/wp-content/uploads/2020/01/SGA_9_2019_HALPER_243-260.pdf#page=15)
  identifies Munich, BSB Cod. hebr. 106, ff. 32v–33r, and Paris, BnF
  Hébreu 929, ff. 9r–9v, for Aristotle 16a3–8. The Paris record links
  to the [Gallica scan](https://gallica.bnf.fr/view3if/ga/ark:/12148/btv1b10545863v).
  Gallica specifies separate terms for AI use of its digital content.
  [Paris manuscript record](https://www.hebrewpalaeography.com/data/items/467/) ·
  [Gallica terms](https://gallica.bnf.fr/accueil/fr/html/conditions-dutilisation-de-gallica).
- [Asher Ravitzky's bibliography](https://jewish-faculty.biu.ac.il/sites/jewish-faculty/files/shared/ravitsky.pdf#page=17)
  identifies Yitzhak Grinshpan's 1977 Hebrew University master's thesis
  as a critical edition with introduction and notes. A [published review](https://isamveri.org/pdfdkm/23/DKM230098.pdf#page=23)
  reports scholarly circulation of a preliminary edition edited by
  Shalom Rosenberg. Neither lead supplied an edition-level redistribution
  grant or a retrievable approved e-text.

### Historical printed excerpt and reader anchor

Fausto Lasinio printed an excerpt of the opening of the *De interpretatione*
commentary in *Studii sopra Averroe*, *Annuario della Società Italiana per
gli Studi Orientali*, vol. II (1874), pp. 234–267.
[Steinschneider, p. 61 n. 116](https://archive.org/details/diehebraeischenu01stei)
locates the excerpt on pp. 5–9 of the separately paginated continuation.
The [Lasinio bibliography](https://www.treccani.it/enciclopedia/fausto-lasinio_%28Dizionario-Biografico%29/)
confirms that these studies include Arabic and Hebrew excerpts. The
[ZDB holdings record](https://zdb-katalog.de/title.xhtml?idn=015346757)
lists the second volume at Heidelberg UB (E 36), Göttingen SUB
(8 H AS I, 229) and Leipzig UB (Orient.Lit.899-em). Heidelberg handles
scan inquiries through its [digitisation department](https://www.ub.uni-heidelberg.de/en/ueber-uns/funktionsbereiche/digitalisierung?overlay=contact).
The exact printed Hebrew lines still need to be located. The print is a
candidate for checking the Munich transcription.

The pilot's Arabic and Latin anchor is
[passage `1.1.2` in both editions](https://crispstrobe.github.io/CrispFolio/#/read/alcorpus-aver-mcint.la,alcorpus-aver-mcint.ar/1.1.2?parallel=1.1.2).
The Hebrew selection corresponds to Cairo p. 57, lines 7–13, ending at
`بالطبع للجميع`, and Hissette pp. 1–2, lines 6–15, ending at `naturam omnibus`.
In both editions the enclosing paragraph continues with the discussion
of what belongs to *De anima*. The Cairo p. 58 boundary falls inside that
discussion and ends the first closed Arabic–Latin range. The pinned corpus
replay verified the byte count, SHA-256 and embedded licence of all 209
TEI sources (80,540,322 bytes) and reproduced the 68 Averroes page-label
pairs. The TEI opens through the reader's local import as `32v.1`.
