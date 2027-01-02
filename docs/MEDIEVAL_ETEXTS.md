# MED-17–23: scholarly Latin e-text acquisition

2026-12-26. Prefer edited electronic texts to raw OCR. The new
`tool/medieval_etexts.json` is an edition-level, hash-pinned admission
registry. All 279 payload paths and sizes were independently confirmed at HF
revision `e6c5dbef2dc885a0c6ec7813aecfd86548ace6d3`; the four incremental payloads were independently downloaded
and matched against their registry SHA-256 digests. The reader is pinned to
this immutable revision. The initial 275 payloads were hash-verified at
`e5fb8b807f6e71cbb75c7d49a0fa269c519cb131`.
The original TEI has an explicit CC BY 4.0 grant, except W0004,
which refers to the Salamanca project website and has no separate licence
notice; the project explicitly applies CC BY 4.0 in the absence of exceptions.
The publisher's export and exact edition are the evidence. No scans,
modern restricted apparatus or third-party PDF files are copied.

## Salamanca individual editions, 2027-01-01

The [verified publication](https://github.com/CrispStrobe/CrispFolio/actions/runs/53192267130)
added Suárez, [De legibus](https://www.salamanca.school/data/W0012/W0012.xml) (1612),
and Barbosa, [Iuris ecclesiastici universi libri tres](https://www.salamanca.school/data/W0027/W0027.xml)
(1650, two volumes). The individual publisher downloads declare complete,
approved digital editions under CC BY 4.0. They are absent from the bulk ZIP.
The three new reader volumes use [HF revision f71cfd75bf5f66f731f166dbcfc8e7bc6e6dd3bc](https://huggingface.co/datasets/cstr/crispfolio-sources/commit/f71cfd75bf5f66f731f166dbcfc8e7bc6e6dd3bc).
Barbosa’s unsplit original is preserved alongside both volumes. The combined
non-whitespace text of the volumes matches the original. The collection now
has 66 editions and 116 reader volumes. The [facsimile queue](../PLAN.md#school-of-salamanca-facsimiles)
tracks the remaining 30 placeholders.

## First acquisition batch

* **openMGH**: [official rights and access](https://www.mgh.de/en/digital-mgh/openmgh),
  [available volumes](https://www.mgh.de/mgh-digital/openmgh/verfuegbare-baende).
  All 153 advertised edition downloads individually inspected. 150 were
  published in the first batch. Three additional charter corpora are now
  cleared by their explicit collective CC BY 4.0 grants, official MGH
  volume-list entries linking the exact ZIP, MGH/BSB publisher names,
  charter counts and pinned file hashes. Their header title and IDs are
  blank, so the catalogue is the external identity evidence.
  Each admitted edition explicitly licences its TEI annotations CC BY 4.0.
  They include all three *Libelli de lite*, the available *Quellen zur
  Geistesgeschichte* and *Staatsschriften* volumes, and selected patristic
  and historical editions (Salvian, Avitus, Cassiodorus, Aldhelm, Otto of
  Freising and others). These are **volumes**, not 153 distinct primary works.
  Some collections contain other languages; German and known mixed-language
  volumes are labelled accordingly. Charter corpora use document-order
  reader references where source numbering is absent. Refine individual work and language
  boundaries in a subsequent pass.
  In ten volumes the source lost the letters of the note marks but kept their brackets and strokes, `nostriʹ)`.
  The importer (`mgh.dart`) takes them out; the mirrored files stay as they are.
* **School of Salamanca**: [works and authoritative TEI archive](https://www.salamanca.school/works.html).
  64 TEI documents in the actual download; 63 passed explicit CC BY 4.0,
  complete digital edition declaration and approved/revised status checks.
  W0004 (Diego del Castillo, *Tratado de Cuentas*) is now cleared under the
  [project-wide CC BY 4.0 default](https://www.salamanca.school/project.html):
  its complete revised TEI expressly points to the publisher website,
  identifies the exact edition URL and specifies no different terms. Root and
  main-language header disagreements are labelled mixed, not Latin by default.
  Original multivolume TEI preserved; separate reader volumes retain the
  complete original header, texts, notes, choices and page tags, but not
  sibling volumes. Each derivative is separately hashed and labelled.
  These data include Vitoria, Soto, Molina, Suárez, Báñez, Cano, Torquemada,
  Lessius, Vázquez and many other authors. No claim that all 99 planned
  Salamanca titles were published in the archive.
* Both collections wire through the existing generic TEI importer and
  work index; no data assets in Git. For app use one item per printed
  volume, and keep the original document in HF for research and preservation.

The script refuses missing, conflicting or restrictive TEI licences,
unapproved Salamanca editions, DTD/entity declarations, mismatched source
IDs, changed files, unexpected ZIP members and existing payload collisions.
One parent-guarded HF commit adds assets, author/work/source/variant indexes,
manifest and audit. Full remote SHA-256 verification follows publication.
A single publish job uses the existing HF_TOKEN secret; no paid services.
The local snapshot is not a guarantee of upstream data stability: any
change requires review and re-pinning.

## SIEPM and AHDLMA: high-value discovery, not blanket reuse

[SIEPM Virtual Library](https://siepm-digitalresources.bc.edu/books/) is
mostly historical PDF/facsimile editions. The [SIEPM electronic editions directory](https://siepm-digitalresources.bc.edu/web-resources/editions/) offers additional leads, but each transcription requires its own permission check. A historical edition being PD
does not establish the terms of a specific PDF or third-party transcription.
Prioritise locating a high-quality electronic edition rather than importing
PDF OCR as a scholarly e-text. Initial edition targets (bibliographic facts,
not a copied catalogue): Albert's *Logica* (Venice 1494), William of
Auvergne's *Opera omnia* (Venice 1591; Paris 1674), Henry of Ghent's
*Quodlibeta* (Paris 1518), Durandus *In Sententias* (Lyon 1563; Venice 1571),
Peter Auriol *Commentaria in Sententias* (Rome 1596), *Quodlibeta* (Rome 1605).
Check existing SCTA/Vetera Novis variants before duplicating; find cleared
historical scans separately where no e-text exists.

[AHDLMA](https://www.ahdlma.vrin.fr/) / [historical table of contents](https://www.logicmuseum.com/wiki/Archives_d%27histoire_doctrinale_et_litteraire_du_moyen_age)
contains critical editions and previously unedited texts. Initial targets:
Gabriel Théry's Eckhart trial documents (1926, starting p. 269), Vital du Four
quaestiones (1927), Eckhart's Wisdom commentary and Klapwell Sentences
notes (1928), Stephen Langton and Unterlinden material (1930), Boethius of
Dacia (1931). The archive reports holdings at Gallica/JSTOR/Cairn; access
does not confer redistribution rights. Item-by-item contributor death date,
editorial rights, licence, provider terms and independent text witness needed.
Do not declare entire journal volumes PD. No verified HQ electronic text
with sufficient edition-level evidence yet for these SIEPM/AHDLMA targets.

## Remaining lanes

| Task | Next action |
|---|---|
| MED-17 | 153/153 advertised editions published; independently verified incremental revision and pinned reader. Refine individual work and language metadata. |
| MED-18 | 64 bulk and 2 individual TEI editions published, including W0004. Continue large-volume reader coverage. |
| MED-19 | SIEPM edition crosswalk; secure HQ e-texts or rights-cleared witnesses; no raw OCR in HQ collection. |
| MED-20 | AHDLMA per-article rights ledger, primary-text extraction where authorised, contributor/edition checks. |
| MED-21 | Corpus Corporum: import only individually cleared original-source variants; compare SCTA (existing separate NC-SA collection), ALIM (ND examples excluded), DARE, Richard Rufus, Textor, PaLaFra, ITTB, Vetera Novis and Logic Museum. |
| MED-22 | Albert, Thomas, Du Cange: distinguish historical edition, digital transcription and modern editions. Du Cange XML NC; seek permissive copy independently. |
| MED-23 | Bibliotheca Augustana, Boethius and historical series (Baeumker, Quaracchi, Mansi, Academy publications): per-edition acquisition and primary-text quality checks; Migne/Latin Library already present. |

Status should be updated from actual HF commit verification and live
reader tests, not estimated from download counts.

## Second-pass rights audit (2026-12-26)

* **SIEPM**: the [Virtual Library terms](https://siepm-digitalresources.bc.edu/books/)
  explicitly prohibit commercial use of its contents. Historical print dates
  are not sufficient for a permissive mirror of those digital objects. Use
  bibliographic leads and locate independent public-domain/CC BY witnesses.
  The SIEPM e-editions directory points to SISMEL e-codicibus, whose [own
  policy](https://sismelfirenze.it/banche-dati/e-codicibus/e-codicibus) is
  CC BY-NC-ND, so do not import/adapt these unpublished texts.
* **AHDLMA**: the initial issue's Eckhart trial edition begins on p. 269,
  not p. 129 (which begins Longpré's contribution). [Early contents](https://thomistica.net/news/2014/8/22/first-14-volumes-of-archives-dhistoire-doctrinale-et-litteraire-du-moyen-age-available-online).
  Théry died in 1959 ([BnF authority](https://catalogue.bnf.fr/ark:/12148/cb11926363f));
  do not label his editorial contributions worldwide public domain. The
  1928 Cusanus source study by Edmond Vansteenberghe (1881–1943;
  [biographical evidence](https://www.persee.fr/doc/rscir_0035-2217_1969_num_43_3_2568)),
  and Grabmann's 1931 Boethius of Dacia edition (editor died 1949;
  [Deutsche Biographie](https://www.deutsche-biographie.de/sfz21881.html))
  are useful independent witness leads, not yet globally cleared e-texts.
  Other targets: Delorme's Vital du Four questions (1927), Chenu's Klapwell
  Sentences notes (1928), Ancelet-Hustache's Unterlinden Vitae (1930),
  Longpré's Walter of Bruges Sentences questions (1932). Check exact
  contributors, territorial publication rights and digital witness terms.
  [Gallica terms](https://gallica.bnf.fr/accueil/fr/html/conditions-dutilisation-de-gallica)
  impose separate commercial reuse conditions; do not copy Gallica OCR or
  scans to the permissive dataset merely from publication year.
* **BBAW Latin Text Archive**: although the [homepage](https://lta.bbaw.de/)
  states a default CC BY 4.0 subject to exceptions, all 16 actually downloaded
  priority TEI documents say CC BY-NC 4.0 in their own headers. This includes
  Cusanus's *De concordantia catholica* (Kallen 1963/64), Albert's *Politica*
  (Borgnet 1891), Abelard (PL 178), Peter Lombard (PL 191–192) and Bernard
  (PL 182). [Machine-readable edition audit](../tool/medieval_lta_rights_audit.json)
  records each source, explicit licence and raw-byte checksum. The 16 were
  subsequently published as Tier B (see MED-24–27 below), not store-safe.
* **Würzburg Arabic and Latin Corpus** [v0.4.0](https://zenodo.org/records/21065898):
  high-priority scholarly corpus, usually manually corrected OCR, but the
  deposit is CC BY-SA 4.0. No store-safe import without a separate grant.
  The archive endpoint returned 403 during this review.
* **Wroot Bonaventure** [rights](https://bonaventure.wrootpress.com/rights),
  [dataset](https://huggingface.co/datasets/wrootpress/bonaventure-sentences):
  the earlier 2,113-record snapshot labels the underlying Quaracchi Latin PD;
  the normalization, addressing, segmentation, alignment, English, modern
  notes and editorial corrections are CC BY-NC 4.0, eligible for Tier B
  only. The publisher explicitly permits noncommercial redistribution and
  commercial machine-learning use, but commercial reference software needs
  separate permission. Do not infer Tier A for structured Latin. A separately
  verified plain historical Latin extraction may qualify. The translation is
  an LLM-assisted working draft; retain the individual revision and doubt flags.
* **Jan Hus, Proice omnia ista**: [MUNI](https://www.muni.cz/en/research/publications/2556159)
  explicitly identifies the TEI as CC BY 4.0, but the [Zenodo deposit](https://zenodo.org/records/18331542)
  lists copyright plus a separate licence file; the download endpoint
  returned 403. Recheck the file and licence before mirroring.

## Third-pass priority witness audit (2026-12-26)

The [machine-readable audit](../tool/medieval_priority_rights_audit.json)
records repository commits, file-level rights, SHA-256 hashes and decisions
for the peer-reviewed Library of Digital Latin Texts material. It is
metadata only; it is not an ingestion manifest.

* **Peter Gracilis**, book I lectures 1–20 and question 1: the critical texts
  carry CC BY-NC-SA 4.0. The question 1 repository has conflicting CC BY-SA
  in LICENSE.md but its TEI and README are NC-SA. The lectures repository
  also contains London diplomatic transcriptions with mixed file licences:
  six CC BY-SA and exactly one CC BY 4.0 (`lon_pg-b1q2.xml`, lectio 2,
  London Royal 10 A I). The latter is a valuable lead, but its file-level
  grant conflicts with the root NC-SA announcement and the revision status
  is draft despite a peer-reviewed milestone. Hold until the editor confirms
  the separate permissive grant and status. SCTA already indexes the work as
  `graciliscommentary`; avoid duplicate critical edition imports.
* **William of Hedon**, *Tractatus de anima* d3c6: primary TEI CC BY-SA
  versus NC-SA README; the surrounding material is NC-SA and one XML file
  is malformed. Not admitted to the permissive collection.
* **Wroot Sententiae** [colophon](https://sententiae.wrootpress.com/colophon/)
  and [export](https://sententiae.wrootpress.com/export/): pilot I.17, six
  cruxes, 33 witnesses, 59 threads. The publisher grants CC BY 4.0 on its own
  graph and English, labels the historical Latin PD, and excludes third-party
  copyrighted Auriol notes and marked third-party SA material. Several
  supposed author witnesses are reports by Capreolus or Denys rather than
  direct quotations. The graph is not a continuous commentary and includes
  scanner gaps; the bulk download returned HTTP 403. Retain as a candidate
  for a separate, provenance-aware excerpt collection only after actual
  per-witness file review. Preserve reporting author and original edition
  references; never inflate counts of complete commentaries.
* **Eckhart**: [Stanford Global Medieval Sourcebook sermon](https://sourcebook.stanford.edu/text/eckhart_sermon_coming_lord/index.html)
  has a Middle High German text based on Strauch's *Paradisus* and a modern
  English translation. The PD label concerns the illustration, not the
  edition; the page claims copyright. Locate an independent Strauch
  transcription. For the Latin corpus, prioritize Denifle's historical
  publications and independently cleared text witnesses; do not import a
  modern DW/LW text simply because the medieval author is PD.
* **Cusanus**: [Cusanus Portal](https://www.cusanus-portal.de/) offers the
  Heidelberg Academy/Meiner critical edition; no blanket redistribution
  grant established. The 1937 Koch edition of
  [four sermons in Eckhart's spirit](https://digi.hadw-bw.de/view/sbhadwphkl_1936_1937_2/0057)
  is a particularly relevant source lead, not a cleared HQ text.
* **Aldobrandinus de Tuscanella**: distinguish *Sermones de tempore*,
  *Sermones de sanctis* and *Scala fidei*. Concrete witnesses:
  [Innsbruck Cod. 356](https://ulb-exhibition.uibk.ac.at/s/stams/item/3091),
  [Vatican Pal. lat. 449](https://digi.ub.uni-heidelberg.de/de/bpd/beschreibungen/bav_pal_lat_449.html),
  [Pal. lat. 389](https://digi.ub.uni-heidelberg.de/de/bpd/beschreibungen/bav_pal_lat_389.html)
  and the [Bibale Scala fidei authority](https://bibale.irht.cnrs.fr/38915).
  The 1937 Koch study identifies the relationship to the Cusanus material.
  Verify manuscript-level rights and exact folio ranges before enrolling
  in the separate facsimile lane; these are not verified e-texts.
* **Unedited Sentences commentaries**: [AHDLMA](https://www.ahdlma.com/)
  expressly publishes manuscript-based editions. A high-priority modern
  item is Hugh of Saint-Cher, *In Sent.* I d. 28 (AHDLMA 74, 2007,
  starting p. 161); no permissive grant established. Arnoldus de Seehusen,
  BSB Clm 3546, is [a concrete manuscript witness](https://iiif.biblissima.fr/collections/manifest/cc0aa291a222afad5df182359714b232f49f4a43),
  but its digital image grant is CC BY-NC-SA 4.0. Do not copy it. Seek
  explicitly PD/CC BY manuscript witnesses and editor-provided TEI for
  genuinely unedited works, recording each shelfmark, folio range, text
  status and who owns the transcription rights.

## Fourth-pass acquisition (2026-12-26)

* [Bonaventure, In I Sententiarum, BLB D̄ḡ 212](https://digital.blb-karlsruhe.de/blbtra/content/titleinfo/7621173):
  Strasbourg, c.1474–1477 (no later than 1479), digitized in 2023.
  The item-level Public Domain Mark applies to the supplied plain text and ALTO.
  Local download and SHA-256 verified: 2,067,814 bytes plain UTF-8 and
  38,071,775 bytes ALTO XML; 353 physical page records, 330 with recognized
  strings, 40,898 text lines. This is **provider machine recognition**, not an
  edited commentary; preserve abbreviation characters, coordinate mappings and
  empty pages. The [Reichenau project](https://www.blb-karlsruhe.de/blblog/artikel/projekt-reichenauer-inkunabeln)
  used Transkribus; its separate [ground truth deposit](https://zenodo.org/records/11046062)
  is CC BY-SA 4.0, not admitted to the permissive corpus.
* [Hus, Proice omnia ista](https://zenodo.org/records/18331542): the deposit's
  licence section explicitly lists CC BY 4.0; the university record confirms
  the grant applies to the TEI. A preview confirms three manuscripts (X C 3,
  X H 18, VIII E 5), editors and title. Raw file and licence downloads still
  return 403 here. The incremental publisher admits this exact version only
  if both advertised MD5s, the explicit licence text and TEI identity match;
  it leaves Hus out if any check fails. No reconstructed preview.
* Additional independent leads: [Strauch, Paradisus anime intelligentis
  (1919), SLUB](https://katalog.slub-dresden.de/en/id/0-1891156055) marks the
  digital edition PDM; locate the downloadable object and distinguish OCR from
  corrected transcription. [Wellcome Pierre d'Ailly, Quaestiones (c.1485)](https://wellcomecollection.org/works/c2r5gkkc)
  is PDM, seven leaves missing; not a complete witness. The ReM
  [reference corpus](https://zenodo.org/records/13982324) is CC BY-SA;
  retain as a research lead only. [Pal. lat. 156](https://digi.ub.uni-heidelberg.de/de/bpd/beschreibungen/bav_pal_lat_156.html)
  contains Scala fidei excerpts (ff. 1r–11av); its [manifest discovery record](https://iiif.biblissima.fr/collections/manifest/b29bc48580bf9682ae1fc164f573f139c7fe61a3)
  identifies Vatican image copyright, not an unrestricted witness.
* The [Cusanus Stift](https://cusanus.de/handschriften/) identifies Cod. Cus. 21
  as Eckhart in Cusa's personal collection; no blanket image or transcription
  grant established. [Bibliotheca Augustana Cusanus](https://www2.hs-augsburg.de/~harsch/Chronologia/Lspost15/Cusa/cus_intr.html)
  includes modern critical-text witnesses (e.g. the Autobiographia credits
  the Heidelberg Academy); verify each underlying edition rather than
  redistributing the entire compilation.

The separate priority publication job processes only new assets. The
registry is `tool/medieval_priority_acquisition.json`; reader integration
is gated on the actual immutable HF revision and catalogue receipt.

## MED-25 LTA expansion (second batch)

**Release:** 49 exact TEI payloads published in [immutable HF revision `dd6397e09e3e786c2adbfc58b77abeaab9578ba2`](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/dd6397e09e3e786c2adbfc58b77abeaab9578ba2). The publication job passed and a separate direct download of every file independently matched the recorded size and SHA-256; all 49 local LTA reader imports succeeded. Receipt: `audit/medieval_cded067a6226944df960a6e2f5a10ad546ca275ae6d36b1adeb0de4c32cad9ba.json`. Catalogue pins generated from that receipt; no new CI run for the catalogue.


The [live author index](https://lta.bbaw.de/list/by/author) has only one
catalogued Cusanus edition, already in the pilot. A targeted selection of 52
additional records focuses on medieval political philosophy, theology and
mysticism. All 52 source TEIs were downloaded, parsed and SHA-256 hashed.
Every header specifies CC BY-NC 4.0 and LTA export enabled. The
[edition-level audit](../tool/medieval_lta_expansion_audit.json) retains
original titles, authors, edition labels, source links, editorial
declarations, token/annotation-status and page/column counts. It excludes
exact byte duplicates against the HF variant catalogue.

49 editions (194,200,520 bytes, 2,102,987 source word elements, 13 authors)
are approved as Tier B candidates, **not yet reader-pinned**. 41 are
PL-derived analytical main readings, with the LTA's explicit warning about
removed brackets, hyphenation and quotation marks. The other eight use
edition-specific source material; do not claim independent scholarly
proofreading or completeness. The 2,060,047 words with a single-lemma
status and syntactically valid analysis are source annotation counts,
not a measured accuracy score. Preserve the unmodified TEI and label
automatic annotation estimates accordingly.

Three files derived from Corpus Thomisticum (Aquinas's *De regno* and
*Sententia libri Politicorum*, and Peter of Auvergne's continuation) are
held despite their LTA CC BY-NC headers: the [Corpus Thomisticum](https://www.corpusthomisticum.org/)
and [edition pages](https://www.corpusthomisticum.org/cpo.html) /
[continuation](https://www.corpusthomisticum.org/xpo03.html) assert
all rights reserved. Reconcile this with a specific authorization before
redistribution. The Ockham *Dialogus* is specifically the LTA's 2014
annotated Latin export, not the British Academy website or English
translation; its edition-specific credit and source references remain
in the TEI. A copyright notice alone does not negate an explicit licence
on a separate export.

The bounded publisher verifies the pinned SHA-256, header identity,
export flag, licence, language and annotation counts again before uploading
to HF, never overwriting a divergent payload. Reader catalogue entries are
gated on the publication receipt and independent immutable read-back.
After a green publication run, execute
`python tool/integrate_lta_expansion.py --revision REVISION --receipt AUDIT_PATH`
to verify all payloads directly and generate the reader pin manifest.
Then run `python tool/generate_works.py /tmp lta-annotated`.
The generated collection flag is false before a verified manifest exists;
no unverified or empty collection is offered to the reader.
The audit's `divisions` field counts literal TEI `div` elements only,
not numbered `div1`–`div7` elements; it is not a completeness score.

The LTA reader imports source-declared single-lemma links only
(`lta-unique-wf`, `lta-multiple-wfs-unique-lemma`) and does not invent
a preferred lemma for ambiguous or unlinked forms. This also improves the
16 original LTA reader entries, which now check the pinned SHA-256 on
download. The exact original TEI remains authoritative.
Run `dart run packages/folio_import/tool/verify_lta.dart DOWNLOAD_DIRECTORY [IDS...]`
for local reader-pack verification against the reviewed bytes.

## MED-24–27 publication and reader

The [HF receipt](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/e68d8c753a50a6882c79d26522cb3b8cf94a6ed3/audit/medieval_4f98896c4e67ccdeb86e14f584d77528655e6298146889631517ec2b7ce550da.json)
supersedes the fourth-pass Hus hold. All 50 files passed publisher read-back and an independent HTTP checksum check.
The pinned reader uses one Tier A Hus edition and 49 opt-in Tier B texts
(16 LTA files, 20 Gracilis critical texts, 13 London diplomatic texts).
Preserve per-file revision labels. The seven London files with differing rights
remain excluded. The earlier LTA decisions still apply to store builds.

The first 100 records of [Reichenau](https://digital.blb-karlsruhe.de/topic/view/7530707?max=100)
included 98 item records listing PDM, OCR and ALTO. The other two records
(7786123 and 7621167) lacked the paired downloads on inspection.
The registry describes candidates. Only verified HF payloads may enter the reader.
Leipzig's CC0 transcription uses TEI sourceDoc/surface/zone/line/w.
The importer checks shelfmark and surface count while keeping the original XML.

### Verified BLB and Leipzig witnesses

Both publications verified 93 BLB plain OCR and ALTO pairs, including
Bonaventure BLB 7621173. The second publication also independently fetched and
hashed all 148 files in its batch. Six reviewed downloads failed with connection
refusals (7475013, 7476362, 7868865, 7589090, 7621165, 7559114).
Catalogue discovery returned no usable records at offsets 1, 101 or 201, so
coverage beyond the reviewed records is unverified. Two items in the first
catalogue page lacked paired downloads. These records are outside the reader.

The four CC0 Leipzig excerpts are UB Ms 687, 688, 758 and 762. The reader parses
each transcribed line in the original documentary TEI and retains the folio
and canvas reference. Coverage is 5, 26, 15 and 5 surfaces respectively.

- [HF receipt](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/82fa6be7c03ec5cadd94d5034b4cdb7829e852d1/audit/medieval_fba8432db94749a21a90f8b1e6b5c3b5935c4c6215818f96b272abf284d22754.json) at `82fa6be7c03ec5cadd94d5034b4cdb7829e852d1` for 21 reader entries.
- [HF receipt](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/31db3a44cca6cb67ec70dcf44bc4764a37eeac01/audit/medieval_171498db3cf76909a69e4f65907808e59d70e762c7a4eafb3a92dd2c16936f2c.json) at `31db3a44cca6cb67ec70dcf44bc4764a37eeac01` for 76 reader entries.

The reader checks SHA-256 for each new plain OCR or TEI file. ALTO remains
archival, with file sizes and digests recorded in the receipt. Each earlier
reader entry retains its original revision.

## Follow-up review (2026-12-27)

The three Reichenau catalogue pages list 249 distinct item records. The review
register `tool/medieval_followup_acquisition.json` accounts for 93 already
mirrored records, 144 candidates with an item-level Public Domain Mark, URN and
both download links, and 12 records without paired downloads. This is a rights
and catalogue review. Actual payload admission requires validated plain OCR
and ALTO, immutable publication receipts and checksum read-back. The old six
connection refusals and two previously missing pairs are included among the
candidates. Unknown catalogue languages remain `und`.

The same register describes all eight remaining CC0 Berlin manuscript excerpts
from Faithful Transcriptions. Ms. germ. fol. 1413 includes one empty terminal
surface in addition to its 27 transcribed surfaces. It is retained in the
original XML. These complete the twelve manuscript excerpt datasets together
with the four Leipzig witnesses.

MED-28 also reviews ten SCTA works marked for offline reading. Full TEI headers
were examined in the canonical reading-text API responses. The Plaoul Sentences
commentary contains one ND component, while the Reportatio contains 43 ND
components and two CC BY-SA components. The remaining eligible components are
separated by grant, retaining the original paragraph IDs, witness headers and
revision status. The CC BY-SA group is separately licensed. Full mixed-grant
files must not be mirrored. All admitted groups are Tier B. Refer to the
[contributor terms](https://scta.info/community/policy/cla/) and the
[item register](../tool/medieval_followup_acquisition.json).

The new publication job processes reviewed assets in bounded batches. Reader
integration follows verification of every published batch. ALTO remains
archival. Existing reader revisions are retained.

### Independent reader verification (2026-12-27)

The first follow-up publication revision
[`24881770f3070c68bb5068a7c821316988af896d`](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/24881770f3070c68bb5068a7c821316988af896d)
contains all eight Berlin excerpts and eleven SCTA licence groups. A separate
local download of all 19 immutable payloads matched the receipt's SHA-256
and byte counts. The actual Dart TEI and SCTA importers successfully built
and reopened a pack for each file (76,787 passages in total). The targeted
collection, SCTA and documentary-TEI test suite also passed all 49 tests.
Final reader pins depend on the publisher's completed independent read-back
log for each batch; the checks above do not establish complete BLB coverage.

### Completed publisher batches (2026-12-27)

[Publication run 52061157096](https://github.com/CrispStrobe/CrispFolio/actions/runs/52061157096)
reached the 90-minute runner limit after 18 batches completed both publisher
SHA-256 read-back and independent verification. Immutable receipt hashes,
all 261 payload paths, byte counts and payload digests were independently
checked against HF metadata or the actual small Git blobs (5,370,482,053 bytes).
The reader pins add 121 BLB OCR texts and archive their associated ALTO files,
all eight Berlin excerpts, and all eleven SCTA licence groups (2,252 eligible
components, 44 ND components excluded). The BLB collection now has 214 of 249
records; 23 candidates still need completed verification and twelve have no
paired downloads. The final unverified receipt is excluded. No duplicate
publication was launched. The earlier six connection refusals belong to
verified batches.

Remaining BLB candidates (catalogue identifiers): 7694151, 7670878, 7670911, 7670912, 7471750, 7471751, 7534849, 7694152, 7694153, 7645869, 7645712, 7645713, 7670913, 7727776, 7727778, 7670904, 7670905, 7726661, 7670880, 7670881, 7670929, 7670877, 7670930.
The registry lists the twelve records lacking paired downloads and each
individual item-level rights decision. Exact revisions, paths, SHA-256 values
and ALTO receipts for all admitted batches are in
[`tool/medieval_witness_published.json`](../tool/medieval_witness_published.json).

### Wroot Bonaventure coverage and scholarly reader gap (MED-34)

[Wroot Opera Omnia](https://bonaventure.wrootpress.com/) now serves nine
Quaracchi text volumes, including four books of Sentences, theological and
biblical commentaries, spiritual and Franciscan writings, sermons and works
printed as doubtful. It reports 3,048 aligned chunks in its 2026-12-23 bulk
release. Volume X (edition prolegomena/indices) is omitted there; CrispFolio
already has the Quaracchi OCR packs including X, other historical translations
and the SCTA Sentences source. Wroot's corrected Latin, English working-draft
translation, paragraph-level alignment, page-specific apparatus, precise
citations, and indexes of sources are the important new assets. CrispFolio's
generic parallel reader and scholarly importers provide a foundation; the
Bonaventure-specific aligned edition, paragraph citations, links to Biblical
loci and cited authorities, and separate original vs editorial citations
remain to be integrated. Sermon-to-lectionary links are optional scholarly
metadata; reading plans are out of scope.

The published JSONL export returned HTTP 404 (HEAD HTTP 403) during this
review; its README describes an older release. An ordinary public Git checkout
of [the upstream repository at 87d489b1cc3eedff5883055d764dbb82a367a1ca](https://github.com/wilsonpruitt/bonaventure-sentences/tree/87d489b1cc3eedff5883055d764dbb82a367a1ca)
succeeded. Its [LICENSE](https://github.com/wilsonpruitt/bonaventure-sentences/blob/87d489b1cc3eedff5883055d764dbb82a367a1ca/LICENSE) confirms CC BY-NC
4.0 for the structured corpus and translation. The local checkout includes
3,050 top-level Markdown files in volumes I–IX (18 nested legacy files
excluded). YAML/section audit found 3,045 valid bilingual records and one
metadata-only prolegomena entry. Three files (I d32 littera and two selected
sermons in V) need frontmatter repairs before import; one punch-list is not
a text. 65 valid records have explicit attribution qualifiers. The work
register has 57 rows, and the raw citation and authority tables have 69,490
and 22,863 rows respectively; these are TSV rows, not independently validated
unique citations. The website reports 52,671 scriptural citations across 76
books, plus 22,863 references to 402 works by 89 authorities. Validate each
citation against the imported anchors and retain the distinction between
Bonaventure's and the Quaracchi editors' references. Preserve the source commit,
original per-chunk hashes and licence, and do not vendor Wroot's NC site code.


### MED-34/35 continuation (27 December 2026)

The Wroot source converter now admits 3,048 bilingual chunks across 57 works.
Three reviewed bad YAML quotes were recovered by parsing only the original
`transcription_status` value literally; the fourth correction is the filename
alias for I d41 p1 divisio (frontmatter and heading agree). No source reading
was changed by these repairs. The metadata-only prolegomena, punch list and
18 nested legacy files stay outside the corpus. The prepared 114 language-specific
TEI files and one source ZIP use CC BY-NC 4.0 exclusively, retaining original
Markdown bytes and the licence in the archive. 69,490 citation and 22,863
authority index rows are retained; they are not deduplicated or validated links.
Exact source chunk IDs are shared across languages; paragraph-level correspondence
is not inferred. Same-page ties use numeric source-ID ordering, not a claim of
verified plate order. The reader-facing text is a working draft. All 115 published payloads
(160,461,708 bytes) passed independent immutable read-back, size, and SHA-256
checks. The 114 TEI reader pins and the source archive receipt are recorded in
[`tool/wroot_bonaventure_published.json`](../tool/wroot_bonaventure_published.json)
at [HF revision dc2ae49](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/dc2ae49383a88bda77b5db70f6cead340bc9e7cd).
All reader entries use the Tier B licence and are excluded by the store filter.

The previously timed-out BLB upload did commit its last eight payloads at
`2b3bd0b3bd6cbb8c57bfe3ec7ba4685383a8e353`, receipt
`audit/medieval_ef70801a1ba0c427270d47777fce8fe5708f11e0be5c0a195346f6733317db3b.json`.
All eight files (335,810,307 bytes) were independently downloaded and checked
against SHA-256 and exact size, including ALTO. The four newly eligible plain
OCR entries are 7694151, 7670878, 7670911, 7670912; Latin confirmed in their
opening OCR. Those four pairs brought coverage to 218 of 249.

The [follow-up publication](https://github.com/CrispStrobe/CrispFolio/actions/runs/52101940014)
published the remaining 19 eligible BLB OCR/ALTO pairs in eight batches. All
38 payloads (1,159,015,343 bytes) passed immutable metadata, full read-back, size,
and SHA-256 checks. The receipts and per-payload revisions are recorded in
[`tool/medieval_witness_published.json`](../tool/medieval_witness_published.json).
Catalogue entries use titles and attributions checked against the OCR openings
where legible. Reader entries expose raw plain OCR, and their paired ALTO files
remain archival. The 237 pinned records cover all eligible paired downloads in
the reviewed 249-record catalogue. The other 12 catalogue records lack a pair.

Local verification of the prepared Wroot corpus (before HF publication):
all 115 files were checked against generated byte counts and SHA-256; 114
real Dart TEI packs were built and reopened (6,096 nonempty passages, 142,330
annotations, all 57 Latin/English pairs have identical ordered chunk IDs).
This verifies importability and chunk correspondence, not correctness of the
translation, source apparatus assignments or unreviewed citation targets.

### Wroot source index reader (27 December 2026)

The optional Tier B auxiliary index derives locally from the existing verified
43,753,447-byte Wroot archival ZIP at HF revision
`dc2ae49383a88bda77b5db70f6cead340bc9e7cd`; no additional upload. It checks
the archive SHA-256 before parsing. The actual pack reopened with 3,048 chunk
references, 69,490 citation rows and 22,863 authority rows (92,353 total,
1,017,506 tokens; 41,877,180-byte pack). All 11,473 candidate chunk-to-chunk
links and backlinks have exact admitted reading-chunk IDs; they are source
suggestions, not independently verified citations or claims of dependence.
Ambiguous and unresolved source rows remain searchable. The index is separate
from the 114 bilingual reading TEIs, excluded from store builds, and does not
claim paragraph-level alignment or critical-edition status.

The structured evidence search operates on this same offline ledger, with
case/accent-insensitive free text, citation/authority type, structured author
and work filters, and bounded paginated results. Selecting a result opens its
admitted source chunk, not an independently adjudicated destination. No
additional dataset publication or new source grant is needed.

For bilingual reading, the same pinned work and revision have a shared
chunk-address system. The existing parallel navigation and `TextMatcher`
can constrain suggestions to that matching chunk, using the existing
sentence matcher for bounded excerpts where it supplies non-doubtful
evidence. Estimated positions are labelled; a missing chunk is not replaced
with an unrelated one. This is not a paragraph-level gold alignment.

Local evidence on the actual verified archive: 92,353 rows searchable;
69,490 citations, 22,863 authorities, including 3,715 structured Aristotle
author matches and 447 with an Ethica work match. A nine-work, two-direction
sample across the pinned bilingual Wroot editions returned all 18 requested
chunk IDs, 14 with the existing sentence matcher's non-doubtful suggestion
and four with an address-only position estimate. This checks navigation
coverage, not independent sentence-level accuracy. The reader also reuses
the shared `ParallelHistory` for explicitly saved bidirectional passage
links, invalidated when an endpoint's text/revision changes. Opening a parallel
preview now highlights and reveals its proposed target word if the exact
edition and passage tokens still agree. This improves within-chunk navigation,
without inferring exact sentence correspondence or persisting a word-level
share link. Flutter widget verification is pending hosted CI.


### Reichenau completeness audit (2026-12-28)

All twelve previously unpaired BLB catalogue records were revisited on their
individual live bibliographic pages. Each still displays Public Domain Mark
1.0, but none advertises a plain OCR/ALTO pair. Six are multi-volume *parent*
records, not new independent text payloads. Five have all explicitly displayed
child volumes pinned in CrispFolio; Gerson's Opera parent has three of four
displayed children (part 2 is missing). This is coverage of the digitized
children linked by BLB, not a claim that every volume of the original
historical edition survives or is transcribed.

The six individual unpaired prints/volumes are Pseudo-Augustine's Soliloquia
(7483634), Gerson's Opera part 2 (7489867), Augustine's De quantitate animae
(7530607), the Lyra Bible part 4 (7538697), Legenda aurea (7568713), and the
1499 Institutiones with gloss (7727777). Their PDF links and PDM labels do not
establish the availability of OCR or a human transcription. The displayed
text page for Soliloquia explicitly has no transcription. No folio images
were acquired. The parent-to-child mapping and each item URN are captured in
[`tool/reichenau_unpaired_review.json`](../tool/reichenau_unpaired_review.json).

The read-only [coverage audit](../tool/audit_reichenau.py) checks catalogue
partitioning, each OCR/ALTO path and digest declaration, all 237 immutable
reader pins, licence, and parent-child coverage. There are 243 non-parent
catalogue records, of which 237 (97.5%) have paired text/ALTO files; six still
lack downloadable pairs. The 474 paired payloads total 7,658,551,552 bytes.
All 237 eligible pairs are indexed; ALTO is archival only.

An independent HF metadata check on 28 December matched all 547 payload
paths and exact byte counts (7,904,855,616 bytes) and all 30 receipts at their
respective immutable revisions, including the 50 earlier TEI files, four
Leipzig and eight Berlin excerpts and eleven SCTA licence groups. This is a
new metadata and reader-pin consistency check, not a fresh download and
SHA-256 calculation of all 7.9 GB. The completed publisher runs already
performed full SHA-256 read-back. The 50 priority TEI entries resolve via
the reader's fixed revision constant; the subsequent witness entries carry
individual revision and digest fields.

The BLB's separate [training ground truth v1](https://zenodo.org/records/11046062),
credited to the Badische Landesbibliothek, Katharina Ost, Annika Stello and
Gerrit Heim, is now available in [HF revision 3337cd0](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/3337cd0b839c113415574d74e00b3faf8e927a68).
The three versioned ZIP MD5s and CC BY-SA 4.0 were checked during publication.
Only original PAGE XML (with member hashes and metadata) and derived TEI were
published: no image payloads. The [publication run](https://github.com/CrispStrobe/CrispFolio/actions/runs/52241931178)
independently read back all six payloads from the immutable revision.

| Training partition | Page excerpts | Nonempty lines |
| --- | ---: | ---: |
| Latin | 1,609 | 97,047 |
| German | 205 | 9,671 |
| Latin–German | 393 | 18,610 |
| Total | 2,207 | 125,328 |

A separate direct download of all six files matched the SHA-256 receipt and
every PAGE member, page ID, line ID and line reading matched the derivative.
Repeat using `python tool/verify_reichenau_ground_truth.py <download-directory>` and
`dart run packages/folio_import/tool/verify_reichenau.dart <download-directory>`
for a reader-pack comparison (including original token gaps).
The reader's separate `reichenau-ground-truth` collection pins the three TEI
payloads and verifies SHA-256 before import. Page and line passage references
are ordinal within the immutable partitions; original IDs and page filenames
are retained in annotations. The partition languages are not per-line labels.
This is Tier B only, not store-safe; the excerpts are not complete works or
independent evaluation data for models trained on the corpus. PAGE document
order is preserved, not inferred reading order.

## Works in the volumes of the MGH

Many volumes of openMGH hold several works, which their titles do not name. `mghContents` in
`packages/folio_import/lib/src/mgh_contents.dart` is a table of contents for 45 of them: place, author and title, or the id of
another text of the same work. The edition has the names, but short ones (`Agnelli lib. pont. eccl. Rav.`), so the
full titles were written by hand after reading how each work begins. The places are those of the headings in our packs.

`worksWithin` has the works of which we have another text. These were found by their words. We compared
the works in the volumes with 115 likely texts again: a life by Hucbald or Notger can have the title of an
older one in the MGH and be another work, so nothing is linked by its title. Left out are appendices, excerpts and
the volumes of charters. Works by nobody known have the author `Anonymous`, and there the same title must mean the same work.

## 29 December 2026 · Latin theology and scholastic commentaries

The [LTA review](../tool/medieval_lta_doctrina_audit.json) adds 44 original Latin TEI editions to
the annotated reader. Each XML file specifies CC BY-NC 4.0 and enables export. The source preserves
editorial notes as well as running text. The reader counts tokens in the reading text separately
from notes. LTA lemma assignments are automatic. Attribution follows the edition, including the
commentaries under Bruno of Cologne. Four files lack the affirmative export flag. A separate
Boethius edition uses CC BY-NC-SA 3.0 Italy and remains outside this batch.

The [SCTA component review](../tool/medieval_scta_doctrina_audit.json) revisits four works previously
held as whole files. Each column counts TEI documents. Each nonempty licence group is a separate
reader entry with its original component headers and source order. The groups are complementary
parts of the same work. Selecting just one omits the others.

| Work | Public domain | CC BY | CC BY-SA | CC BY-NC-SA | Withheld |
|---|---:|---:|---:|---:|---:|
| [Peter Lombard, Sententiae](https://scta.info/resource/lombardsententia) | 6 | 169 | 424 | 328 | 3 |
| [Peter John Olivi, commentary](https://scta.info/resource/olivicommentary) | 21 | 0 | 0 | 2 | 0 |
| [Robert Holcot, commentary](https://scta.info/resource/holcotcommentary) | 0 | 0 | 0 | 18 | 1 |
| [Robert Holcot, Quodlibeta](https://scta.info/resource/beq3sc) | 0 | 0 | 0 | 7 | 1 |

All included CC grants are version 4.0. For the 424 Lombard components whose generic attribution label
links to ShareAlike, the reader retains ShareAlike. Only the public-domain and CC BY groups qualify
for Tier A. The five CC BY-NC-ND 3.0 components excluded from the mirror and reader are Lombard II,
distinction 16, chapters 1–3, Holcot I, question 1, and Holcot's question 16 in the Balliol 246
transcription. The independent hold on the Summa Halensis remains in place.

Run `packages/folio_import/tool/latin_tei_smoke.dart` from the repository root with a local copy of
the HF directory tree. It checks all 52 URLs, rejects modified bytes, builds the reading packs and
verifies the tier of each one. The Bonaventure collection separately reuses the already pinned SCTA
commentary and adds no new edition.

## 29 December 2026 · Sentences commentaries and theology

The [SCTA review](../tool/medieval_scta_sentences_audit.json) covers 33 previously live
downloads. The reader now uses 32 immutable Tier B selections containing 3,954 TEI
components under CC BY-NC-SA 4.0. The archive's draft and transcription status varies
by component. A complete download here means all components supplied by the API,
which may cover only part of the historical work.

The selections include Hugh of Saint Victor's *De sacramentis*, Albert the Great's
*Summa Theologica*, Thomas Bradwardine's *De causa Dei*, Robert Holcot's commentary
on Wisdom and both redactions of John Mair's fourth book on the Sentences.

* John Hiltalingen of Basel retains 27 of 35 components, in source order. The
  remaining eight have CC BY-NC-ND 3.0 notices. The reader verifies the digest
  of the filtered XML. The source digest identifies the original mixed file.
* All 45 components of Nicolas de Dinkelsbühl's *Lectura Mellicensis* have
  CC BY-NC-ND 3.0 notices. The previous live download is excluded.

The review records excluded titles and source hashes. To recheck the published
files, run `python tool/integrate_sentences.py REVISION RECEIPT` using the revision
and receipt from the [pin manifest](../tool/medieval_scta_sentences_published.json).
It verifies the receipt, downloads each file, checks its digest and component grants,
and collects contributor names from the retained headers.

## 29 December 2026 · remaining SCTA publication

The [component-level review](../tool/medieval_scta_remaining_audit.json) covers all 142
previously unpinned reader records, comprising 11,891 source components. It identifies
134 eligible selections (11,641 components): 13 Tier A and 121 Tier B. The review
records 235 components carrying NoDerivatives notices, 13 with contradictory licence
labels/links and two without a usable grant or text. Eight works are entirely withheld;
three have eligible portions only. The mixed selections include 1/3 components of Gratian
(gd13aa), 45/215 of Peter of Spain’s De anima and 49/99 of Rothwell’s commentary.
The 210 SCTA reader entries use immutable downloads with SHA-256 checks.

The [publication receipt](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/765ef5789e4c38d8638c8d403a0e922d051cee13/audit/medieval_d1aadc5ed4bad08ad3851e5663d28bf2d90cdb5392d8bb6e75d39dfc6db9bce9.json)
at HF revision `765ef5789e4c38d8638c8d403a0e922d051cee13` records the reviewed
selections. The [reader pins](../tool/medieval_scta_remaining_published.json)
preserve each selection’s language, credit, licence, path and digest.

Explicit component grants prevail over the general SCTA contributor policy.
Retained components preserve their original header and sequence, separated by licence
where necessary. Three already-mirrored Scotist witnesses have identical payload
hashes and reuse the existing catalogue records. Two Las Casas works were
incorrectly labelled Latin in the upstream inventory; their reading language is
Spanish. The three Spanish and 131 Latin selections are reading texts, not a guarantee
of complete historical editions or corrected critical transcriptions.

The component titles and original licences recorded in the review are a backlog for
independently licensed witnesses; the disputed or restricted SCTA XML itself is not
eligible for redistribution or normalization into reading packs.

## 29 December 2026 · Independent medieval e-texts: CESURA Textor

[Textor](https://www.cesura.info/textor/en/biblioteca) offers original reading tracks,
apparatus, and translations in TEI. Its [licence policy](https://www.cesura.info/textor/en/licenza)
distinguishes the licence of the individual editions from the non-free software.
The [edition audit](../tool/medieval_textor_audit.json) records 60 downloaded TEI
headers, 54 CC BY-NC-SA 4.0 and six CC BY-SA 4.0. A portal grant does not
automatically clear a separately copyrighted source edition or an incompatible
upstream transcription.

Eleven independently edited Latin reading selections are cleared for Tier B:
Dante's Monarchia, Epistolae (13 letters), Quaestio de aqua et terra; Boto da
Vigevano's Liber florum; Annales Cavenses; Annales breves de Terra Sancta;
Breve chronicon de rebus Siculis; Anonima cronichetta sub specie dictaminis;
Itinerarium Federico II; Panormita's Alfonsi regis dicta (four books and Triumphus);
and Peter of Eboli's De rebus Siculis carmen. The last is the explicitly licensed
revised edition with new markup by the same named scholarly editor, not an ALIM
download. The selections preserve the edition headers, original texts and inline
apparatus; separate translations, commentary, introductory pages and corpus-wide
analyses are not in the reader files. Eleven texts contain 27 original reading
tracks (3,171,981 bytes XML; 835,730 bytes gzip). Modern critical readings and
provisional collations require scholarly checking. The remaining 49 are held for
source-edition/provenance or OCR review, not rejected solely for their site licence.
The live export's generation date changes; publication uses the exact reviewed
compressed files, not a mutable live fallback. All eleven selections are now
published at HF revision `b301fcce3887a985ce3d57c1ee50253cd07c84cd`.
The [publication receipt](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/b301fcce3887a985ce3d57c1ee50253cd07c84cd/audit/medieval_c5582e91f68b7984686b0ba5062809149220fac1567f68b69a90fb73d9e42df9.json)
matches the reviewed catalogue, manifest, compressed and uncompressed bytes, and
edition-specific grants. The [reader pins](../tool/medieval_textor_published.json)
preserve that revision and compressed SHA-256 for each rendition. The medieval
research collection contains 60 entries, including eleven Textor witnesses. No
source XML is stored on the application main branch.

### Follow-up on the 49 withheld Textor witnesses

The [follow-up ledger](../tool/medieval_textor_followup.json) accounts for all
49, retaining the initial decisions and immutable publication receipt. The
60 cached source exports were recovered and all match their original audit
SHA-256 digests. The exact introductions now establish five existing Tier A
openMGH sources as the **same base editions** used by Textor:

| Textor work | Existing openMGH reader ID | Edition |
| --- | --- | --- |
| Alberto de Bezanis, Cronica pontificum et imperatorum | `openmgh.bsb00000757` | 1908 |
| Johannes Codagnellus, Annales Placentini | `openmgh.bsb00000726` | 1901 |
| Otto of Freising, Chronica | `openmgh.bsb00000746` | 1912 |
| Otto of St. Blasien, Chronica | `openmgh.bsb00000702` | 1912 |
| Benzo of Alba, Ad Heinricum IV | `openmgh.bsb00000713` | 1996 |

These are CC BY 4.0, with pinned paths and registry SHA-256 digests recorded
in the ledger. Remote paths and sizes were rechecked. The OCR descriptions
for Benzo and both Ottos concern facsimile mapping rather than transcription.
Textor derivatives may add useful markup, but are not independent base
editions; no new parallel-text alignment or publication is implied.

**Second batch:** Castellano da Bassano's *Poema Venetiane pacis* explicitly
credits Michele Vescovo and uses Monticolo's historical 1900–1901 base.
The [second audit](../tool/medieval_textor_second_audit.json) approves one
Latin reading under CC BY-NC-SA 4.0 (Tier B). Both books (717 + 516 numbered
verses; 35 page markers) passed structural checks; local reader import
produced 1,298 passages and 8,561 tokens. Independent print collation has
not been performed. The [separate publisher](../tool/mirror_textor_second.py)
checks the source hash, complete numbering, grant and manifest/receipt
consistency. Publication succeeded at HF revision `a9875db4059a596cf291aedd8eb2df94b96674ed`. The receipt and compressed/uncompressed SHA-256 digests were independently read back. The pinned reader offer is now active (12 Textor research witnesses).

Five named editions remain withheld because underlying modern-base rights
are unresolved: Dandolo, Cronica Sicilie (editor-authorized digital edition,
but publisher rights not confirmed), Pipino, Annales Siculi and Annales
Genuenses. Seven other witnesses are described by the provider as fully
proofread against print rather than raw OCR; retain their rights/quality
review (including Schmeidler's 1930 edition). Confirm exact upstream source
terms, not simply the Textor header grant. Pontano and Valla have unresolved
ALIM provenance; the other 29 require further OCR/source review. No held
edition is reintroduced merely because an OCR flag is corrected.

### Broader Textor catalogue discovery (beyond the original 60)

The [live home page](https://www.cesura.info/textor/en) reports 8,328 edition
records. This is a provider catalogue count, **not** a count of unique,
cleared or independently edited e-texts. Many records reuse external source
editions. The [catalogue lead ledger](../tool/medieval_textor_catalogue_leads.json)
records six additional HISTORIALE MARE examples whose public edition pages
cite existing openMGH reference volumes: Annales Hildesheimenses, Annales
Fuldenses, Annales regni Francorum, Matthias of Neuenburg, fourteenth-century
Bavarian chronicles and Erchempert. Existing six Tier A HF paths and sizes
were rechecked at their pinned revision. Erchempert is a component of a
collected volume; the Bavarian volume has mixed-language TEI. These leads
are not exact Textor XML acquisitions or new reader offers.

Next catalogue sweep: obtain metadata in bounded, rate-limited batches using
the provider's allowed interface; normalize source/reference edition identifiers
and deduplicate against the existing MGH, ALIM, LTA, SCTA and classical
registries **before** downloading. Prioritize unique original-language
scholastic, mystical and critical e-texts with explicit per-edition rights.
Retain eligible source annotations (e.g. entities and textual divisions)
separately where useful; record AI-assisted analytical layers as such, never
as independently verified reference data. Do not copy the full catalogue on
the strength of the application's licence or an individual edition's grant.

### Comparative reading quality and expanded Textor acquisition

A page-anchored TEI comparison uses the actual pinned openMGH bytes and exact
live Textor exports, preserving editorial reading branches, excluding apparatus
and normalizing line-end hyphenation. Across ten pairs, there are 2,141 compared
pages and 417,903 matching openMGH/Textor reading tokens out of 418,709 openMGH
tokens on those pages. Nine volume comparisons cover the same page set; the
Erchempert comparison covers the corresponding 32-page component in a collected
volume. This agreement does not measure accuracy against the printed edition.
Differences include page-boundary joins, headings, tokenization and potentially
changed readings. At least some probable OCR errors are shared. Textor provides
3,184 paragraph elements across these reading tracks, compared with zero in the
corresponding openMGH TEI (which has other structural elements).
The Tier A openMGH originals remain available and are not superseded.
Textor's richer structure and entity markup justify separately marked Tier B
annotated reading offers, not a claim of systematically corrected critical text.

The [expanded audit](../tool/medieval_textor_expanded_audit.json) contains 47
review records (including one unavailable export and the existing Panormita).
It approves 18 witnesses: ten annotated openMGH derivatives and eight independent
critical readings (Grassis, Patrizi and six Boncompagno works or book-level
editions). Boncompagno's Liber X is explicitly a partial edition, prologue and
tables I–III; Basso/Piavento cover books I and IV separately. Other modern print
reproductions, OCR-derived editions and uncertain upstream rights remain held.
Each grant is based on the exact edition, not the catalogue-wide licence.
Staging creates checksummed compressed TEI with original reading tracks and
referenced entity definitions, excluding translations and separate AI-assisted
analytical claims; inline annotations remain source-supplied. Neither reading
accuracy nor entity labels have been independently collated/validated.
All 18 approved witnesses were published at HF revision `f8b561983712ce52f11e0f7c4c0444aaeae9e581`. Independent read-back verified the receipt and all 18 compressed and uncompressed SHA-256 digests (1,731,629 compressed bytes). The 18 new pinned reader offers bring Textor to 30 research-only witnesses; the Tier A originals remain separate.

The [catalogue inventory](../tool/medieval_textor_catalogue_inventory.json)
captures 8,301 unique source identifiers in 8,304 parsed cards, classified by
the provider's source labels (520 Textor, 186 MGH, and other collections).
The provider reports 8,328 records; discrepancies and duplicate cards are
recorded. Prioritize the 520 Textor candidates and the exact per-edition
rights and textual-quality gates before acquiring external derivatives.

### Independent candidates for previously withheld SCTA works

These are source leads, **not redistribution grants**. No restricted text is
reintroduced. An alternative must have independently confirmed rights and
sufficient electronic text coverage.

| Withheld SCTA work | Separate lead or finding |
| --- | --- |
| Adam Wodeham, Lectura secunda | [SEP bibliography](https://plato.stanford.edu/entries/wodeham/): Gál/Wood, 1990 critical edition, not an open replacement. HF already has the historical abridgement as OCR and other Wodeham works; these are not the same redaction. |
| Albert of Saxony, Quaestiones in libros De anima | [LombardPress](https://reader.lombardpress.org/text/qda) serves the same SCTA work; not independent. Seek an eligible edition or permission. |
| Augustine of Ancona, Sentences | [SIEPM catalogue](https://siepm-digitalresources.bc.edu/books/) gives related print works, not a cleared e-text of the withheld questions. |
| François Turrettin, Institutio | [Edinburgh 1847, vol. 2](https://archive.org/details/institutiotheolo02turr), linked from [Open Library](https://openlibrary.org/books/OL24347460M/Institutio_theologiae_elencticae), offers historical OCR/plain text. Review both volumes and quality separately before any import. |
| Giles of Rome, Quodlibeta | [Basel manuscript](https://www.e-manuscripta.ch/bau/content/titleinfo/5466535), 1646 print and other related HF works are available, but not a cleared high-quality electronic text of this question. |
| Gratian, first recension | [Winroth working edition](https://gratian.org/) has modern editor copyright. The [Friedberg 1879 text](https://geschichte.digitale-sammlungen.de/decretum-gratiani/online/angebot) is the second recension and cannot fill the first-recension gaps. |
| John of Mirecourt, Sentences | [Provisionalia](https://www.colorado.edu/project/provisionalia/index-scholastic-texts) and [THESIS project](https://thesis-project.ro/jeandemirecourt/texts.html) point to the provisional book I edition edited by Massimo Parodi et al.; redistribution grant not confirmed. |
| Peter of Spain, De anima | [Aristotelica Portugalensia](https://www.ifilosofia.up.pt/proj/aristport/pedro_hispano), [critical edition project](https://ifilosofia.up.pt/inv/celia_lopez/psychological_works_text_and_con); published or in-progress edition rights need checking. The current SCTA registry has only 45 eligible of 215 components. |
| Pico della Mirandola, Apologia | [Mirabile](https://www.mirabileweb.it/mdl/1864-apologia) offers a 2010 edition under modern copyright; historical editions are catalogued in [Dougherty's bibliography](https://mvdougherty.com/pico.htm), but no cleared independent high-quality transcription identified. |
| Placidus Aegidius Melander, De anima | No independent cleared reading text identified. |
| William of Rothwell, Sentences | Reported electronic diplomatic edition is the SCTA/LombardPress transcription; no independent cleared edition confirmed. The audited eligible portion is 49/99. |

The exact restricted component titles remain in the SCTA component audit; the
above leads do not replace or alter that record.

### Further Textor review: historical/chronicle batch

The [next edition audit](../tool/medieval_textor_next_audit.json) reviews 27
exact Textor exports, of which 17 name an existing openMGH edition as their
source. Thirteen pass a stricter complete-volume gate: the same unique page
set, at least 99.7% matching normalized reading tokens, exact pinned reference
SHA-256, explicit Textor grant, and additional paragraph structure. Across
these 13 there are 3,179 pages, 703,263 matching reference tokens out of
704,592 (99.81%), and 4,181 Textor paragraphs. The comparison measures
agreement, not textual correctness; these are annotated Tier B derivatives.
No openMGH edition is replaced. Four pairs are withheld because of missing
reference pages or lower token agreement. Ten other exact exports are held
pending edition-specific upstream grants and/or OCR review (including four
Cotta-Schönberg Piccolomini texts and two critical doctoral editions).
All 13 approved witnesses were published at HF revision `404b428d970a667676d0bf4b6fe56fef23f729d7`. Independent read-back verified the receipt and all compressed/uncompressed SHA-256 digests (2,284,499 compressed bytes). The 13 pinned reader offers bring Textor to 43 research-only witnesses.

The [further audit](../tool/medieval_textor_further_audit.json) reviews another
16 exact exports (11 compared with openMGH, five direct OCR polemical texts).
Only two pass: Einhard's complete Vita with its prefaces/verses (but not the
reference volume's appended unrelated texts), and the Prüfening Vita of Otto
of Bamberg. Together, 20,076 of 20,114 reference tokens match across 134
pages (99.81%); Textor adds 99 paragraphs. The two were published at HF revision `9772ace90617b4035abc137215760517485fa674` and independently verified on read-back; pinned reader offers are active. The other nine compared
witnesses remain held, including Gregory of Tours (a missing page anchor),
Eugippius, Ennodius and Gunther (lower agreement and/or direct OCR).
Humbert of Silva Candida, Honorius of Autun, Gerhoch of Reichersberg, Manegold
of Lautenbach and the York tracts are not cleared on the strength of the
Textor licence alone: they explicitly derive from OCR of dMGH print images
with automatically reconstructed critical apparatus.

### Continuous comparison and recovered witnesses

The earlier page-based comparison can underestimate agreement when an edition
moves a broken word across a page marker or omits a page marker while retaining
the text. The new [continuous comparator](../tool/compare_textor_continuous.py)
uses unique five-token anchors in monotone order, bounded exact gap alignment,
and separately counts character-identical split/join variation. It verifies
both directions of reading coverage and each unmatched-marker page group.
Explicit named reference-work divisions may be selected only if unique and in
source order. Missing text and reordering are not treated as formatting.

The [recovered audit](../tool/medieval_textor_recovered_audit.json) re-examines
ten held exports against the exact earlier checksums. Nine pass: Cosmas of
Prague, Wipo, Gregory of Tours, the Kölner Weltchronik, Ruotger, Arnulf of Milan,
Eugippius, Ratpert and the Vita sancti Heinrici. Across these nine,
259,425 of 259,470 reference reading tokens agree exactly or by a verified
split/join (99.9827%). A substantial omission remains in the Gesta Federici in
Lombardia even after explicitly excluding the separately titled expeditione sacra, so it remains
held. The earlier audits remain immutable. These are annotated Tier B
derivatives rather than independent corrected texts. Nine recovered and two previously staged witnesses were published in one free-tier job. The recovered edition receipt and all nine payloads (895,944 compressed bytes) were independently checksum-verified at revision `74c68449a87dbbed515f0a9394afa4a4224fdfea`. Both batches are now active, bringing Textor to 54 research-only witnesses.

The [targeted acquisition queue](../tool/medieval_textor_candidate_queue.json)
lists 81 new catalogue leads in legal history, theology, philosophy, the
Huillard-Bréholles and Winkelmann document series, and medieval chronicles.
Attempts encountered HTTP failures or timeouts; no exact export was
successfully obtained in that sweep. Acquisition paused rather than repeatedly
requesting a failing endpoint. These are not cleared reader offers.
The official openMGH downloadable-volume list matches the 153 registered
openMGH volume IDs exactly, checked 2026-12-29. Existing work-within-volume
entries already expose separately named works in collected volumes.

### Textor 81-candidate acquisition (2026-12-30)

All 81 exact XML exports were obtained. The [edition-level audit](../tool/medieval_textor_queue81_audit.json)
records 49 cleared research-only candidates and 32 holds. Seventeen are exact-scoped
openMGH derivatives (at least 99.7% normalized-token coverage in both directions,
including character-equivalent splits/joins); additional markup is useful, but
there is no finding of improved textual accuracy. Existing CC BY openMGH
witnesses remain available.

Four historical-print readings are provider-reported fully reread; thirteen
are reviewed OCR; three are systematically corrected but provisional OCR; one is
a historical-print transcription; eleven Huillard-Bréholles parts from
[Mezzogiorno medievale](https://mezzogiornomedievale.unina.it/) are explicitly
uncollated OCR. These lower-quality witnesses are labelled visibly and must not
be used as gold training/evaluation texts. Mixed-language diplomatic documents
retain their original provider-labelled Latin tracks including vernacular
passages. The new grants are CC BY-SA or CC BY-NC-SA 4.0, always research-only.
The exact online project grant and Textor attribution for Huillard-Bréholles
are NC-SA; a separate publication catalogue lists SA, which is not used to
relax the online source restriction.

Modern publisher editions, uncertain Latin Library/Wikisource bases, direct
dMGH OCR with insufficient upstream clearance, and the unnecessary Valla
duplicate remain held. The [acquisition script](../tool/acquire_textor_queue81.py)
reacquires only reviewed exact hashes with two workers and stops on a failure.
No reader activation until immutable HF publication and independent read-back.

All 49 cleared payloads are independently verified and active at HF revision `ccb2b3bcd1be9980beeaa55f290e594f3383810c`. The reader now offers 103 Textor and 152 total medieval research TEI entries; 13 permissive medieval TEI entries are unchanged. Niccolò Perotti is specifically held because its exact source grant is CC BY-NC-ND 4.0.

### Textor 137-candidate extension (2026-12-30)

The [exact export audit](../tool/medieval_textor_queue137_audit.json) records
137 retrieved editions: 41 cleared, 96 held. Nineteen Textor derivatives were
checked against the actual digilibLT XML file from its individual public
CLARIN-IT handle (identity, SHA-256, full source-credit and header grant).
The file headers say CC BY-NC-SA 3.0 Italy, stricter than the repository's
CC BY-NC 3.0 metadata. Textor's CC BY-NC-SA 4.0 is compatible with the
[3.0 Italy adaptation terms](https://creativecommons.org/licenses/by-nc-sa/3.0/it/legalcode);
retain precise digilibLT attribution. The source states double complete
proofreading and excludes modern editors' apparatus/introduction/commentary.
This is provider-reported quality, not an independent philological collation.
The [comparison](../tool/compare_textor_digilib.py) preserves raw comparison
counts and measures the full reading again after excluding only explicit
numeric or Stephanus labels in Textor from comparison (labels remain in TEI).
All 19 have at least 99.7% bidirectional normalized-token agreement; no
evidence of improvement over the source edition itself.

The other 22 readings derive from identified historical prints: two provider-
reported fully reread, eight reviewed OCR, eleven corrected provisional OCR,
one transcription of unspecified review quality. Reuchlin, Guarino, Salutati
and other witnesses can have incomplete or merged letter boundaries. No OCR
is a gold benchmark. Reinerus (Pertz 1859) remains held pending exact MDZ
OCR terms or an independently checked openMGH reference: the MDZ digital
object is marked non-commercial, whereas Textor's grant is BY-SA.
Modern print editions, raw OCR, unknown provenance, and a Sicilian text
mislabelled as Latin are not activated in this batch.

#### Next high-quality acquisition reservoir

[375 individual digilibLT records](../tool/medieval_digiliblt_catalogue_leads.json)
discovered through the CLARIN-IT public REST catalogue. Prioritize direct
source-proofread philosophical, Christian, grammatical, legal and medical
texts, including alternate editions, then deduplicate by exact witness
rather than work title. Retrieve the exact public original bitstream for each
handle, require the actual file's permissive or research-compatible header
and retain source credit; don't infer 375 cleared files from the inventory.
No bulk aggregate authentication bypass.

#### Previously held 81-queue replacements

- Valla's *Donation* already has a verified permissive openMGH witness;
  no need to redistribute the modern Setz derivative.
- Latin Library derivatives (Boethius of Dacia, Bonaventure, William of
  Conches, *Moralium dogma*) still lack base-edition rights. Wikisource's
  *De summo bono* and *Moralium dogma* identify Latin Library as their source;
  this does not independently resolve rights. Bonaventure has separate
  historical-edition/Wroot/Vetera Novis lanes.
- The Wikisource Pomponazzi points to Bibliotheca Augustana without an
  established exact edition grant. Jerome's Pearse source has no independently
  confirmed Latin edition grant; a grant on English translations is insufficient.
- Manetti, *De dignitate et excellentia hominis*: independent 1532 print
  [Source Library candidate](https://sourcelibrary.org/la/book/de-dignitate-et-excellentia-hominis-manetti).
  Source Library's [data licensing terms](https://sourcelibrary.org/licensing)
  cover its AI transcriptions under CC BY-NC-SA 4.0; provisional OCR, not
  independently proofread. Its documented full-book API returned HTTP 401
  key_required; await authorized free API key rather than circumvent access.
- All other previous 81-queue holds remain queued for independent historical
  editions or explicit digital-editor permissions. No relaxation of the
  edition-level or no-derivatives exclusion.

All 41 cleared files are independently read-back verified at HF revision `5afcad242b111270e3e2e35490fd12c4bbb246cd`. Reader: **144 Textor, 193 medieval research TEI**; 13 permissive TEI unchanged. Research additions: 33 CC BY-NC-SA 4.0, 8 CC BY-SA 4.0.

### Direct digilibLT originals

The [375-record CLARIN catalogue](../tool/medieval_digiliblt_catalogue_leads.json)
now includes exact repository language metadata. The
[direct publisher](../tool/mirror_digiliblt.py) excludes the 19 source handles
already represented by verified Textor derivatives, checks each public
ORIGINAL XML bitstream's repository MD5 and byte size, verifies title, author,
file-name/header ID and publisher, requires the actual Italian CC BY-NC-SA
2.5 or 3.0 grant and explicit double-proofreading/reading-only declaration,
and records the exact source SHA-256, digital contributors and printed
reference edition. The stored gzip is a lossless transport wrapper; the
entire original XML is preserved byte for byte. Conflicting or unverifiable
items remain held. Some file headers say 2.5 IT, notably Macrobius's
*In somnium Scipionis*, so the application preserves the exact Italian
ported licence rather than converting it to unported 3.0 or 4.0. All new
originals are Tier B only. Provider-reported proofreading does not establish
independent scholarly collation or gold training/evaluation quality.

One bounded publication job combines approved file receipts and the existing
HF catalogue in a single parent-gated commit and verifies every published
byte. Sharded receipts record the dispositions of all catalogue records.
Reader offers are generated only after immutable receipt and payload
verification. Access remains through the registered individual public
endpoints, not the authenticated aggregate.


**Direct-original publication (2026-12-30).** The [single publishing job](https://github.com/CrispStrobe/CrispFolio/actions/runs/52700388718)
published 349 new e-texts at [HF revision f14d37c63e2f708c6c9b3349f694fa6ad03d94a1](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/f14d37c63e2f708c6c9b3349f694fa6ad03d94a1).
The seven [immutable receipts and reader pins](../tool/medieval_digiliblt_round1_published.json)
cover all 375 registered records: 349 approved, 19 exact source handles already
represented by Textor, 7 holds. The approved files contain 5,291,947 counted
word tokens (not a gold linguistic tokenization), 52,374,610 original XML
bytes and 15,927,564 compressed bytes; 348 carry CC BY-NC-SA 3.0 Italy and one
CC BY-NC-SA 2.5 Italy. 349 distinct source IDs and SHA-256 values were checked.
The research collection now contains 542 works (193 existing plus 349 direct
originals), while the permissive store collection remains 13. The larger
generated collection is split into two deferred Dart shards; the catalogue
audit preserves the fallback revision for the old unpinned LDLT witnesses.

The remaining seven are not network failures: the five filename/header ID
mismatches are OPEN-666 (`dlt000154` / `dlt000554`), OPEN-943 (`dlt000570` /
`dlt000024`), OPEN-831 (`dlt000640` / `DLT000426`), OPEN-834 (`dlt000654` /
`DLT000416`), OPEN-902 (`dlt000514` / `dlt000000`). OPEN-755 and OPEN-920
lack the required reading-only and double-proofreading declaration in the
original XML. These require explicit provider correction or separately
corroborated edition evidence, not relaxed gates. Nothing from these seven
is offered as a verified digilibLT original.

Independent read-back of all 349 gzip payloads from the immutable revision
confirmed compressed and uncompressed SHA-256, byte sizes, the repository MD5
and per-file TEI headers, seven receipt hashes, exact variant catalogue rows
and manifest authority references. 320 also matched separately retrieved
original XML byte for byte; the remaining 29 were verified against the
repository checksum, source SHA-256 and exact header evidence. A local Dart
reader smoke test built and reopened a nonempty pack from every one of the
349 exact licensed files (**5,281,494 reader tokens**, 0 failures, 0 missing).
The focused Dart distribution-tier test and 42 targeted Python tests
(digilibLT, licence tiers, Textor, comparisons and catalogue audit) passed.
