# MED-17–23: scholarly Latin e-text acquisition

2026-12-26. Prefer edited electronic texts to raw OCR. The new
`tool/medieval_etexts.json` is an edition-level, hash-pinned admission
registry, **not an announcement that uploads have already completed**.
Each edition's original TEI has a CC BY 4.0 notice in its header; the
publisher's export and that exact edition are the evidence. No scans,
modern restricted apparatus or third-party PDF files are copied.

## First acquisition batch

* **openMGH**: [official rights and access](https://www.mgh.de/en/digital-mgh/openmgh),
  [available volumes](https://www.mgh.de/mgh-digital/openmgh/verfuegbare-baende).
  All 153 advertised edition downloads individually inspected. 150 passed
  the licence and identity checks, including ten charter corpora. Three
  corpus headers lack matching bibliographic identifiers and remain blocked.
  Each admitted edition explicitly licences its TEI annotations CC BY 4.0.
  They include all three *Libelli de lite*, the available *Quellen zur
  Geistesgeschichte* and *Staatsschriften* volumes, and selected patristic
  and historical editions (Salvian, Avitus, Cassiodorus, Aldhelm, Otto of
  Freising and others). These are **volumes**, not 150 distinct primary works.
  Some collections contain other languages; German and known mixed-language
  volumes are labelled accordingly. Charter corpora use document-order
  reader references where source numbering is absent. Refine individual work and language
  boundaries in a subsequent pass.
* **School of Salamanca**: [works and authoritative TEI archive](https://www.salamanca.school/works.html).
  64 TEI documents in the actual download; 63 passed explicit CC BY 4.0,
  complete digital edition declaration and approved/revised status checks.
  W0004 (Diego del Castillo, *Tratado de Cuentas*) has no explicit CC BY
  target in its edition header; excluded pending clarification. Root and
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
Gabriel Théry's Eckhart trial documents (1926, 129–268), Vital du Four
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
| MED-17 | Finish and verify openMGH publication; resolve three incomplete edition identifiers; refine individual work and language metadata. |
| MED-18 | Complete Salamanca publication, validate app reading of real large volumes and resolve W0004. |
| MED-19 | SIEPM edition crosswalk; secure HQ e-texts or rights-cleared witnesses; no raw OCR in HQ collection. |
| MED-20 | AHDLMA per-article rights ledger, primary-text extraction where authorised, contributor/edition checks. |
| MED-21 | Corpus Corporum: import only individually cleared original-source variants; compare SCTA (existing separate NC-SA collection), ALIM (ND examples excluded), DARE, Richard Rufus, Textor, PaLaFra, ITTB, Vetera Novis and Logic Museum. |
| MED-22 | Albert, Thomas, Du Cange: distinguish historical edition, digital transcription and modern editions. Du Cange XML NC; seek permissive copy independently. |
| MED-23 | Bibliotheca Augustana, Boethius and historical series (Baeumker, Quaracchi, Mansi, Academy publications): per-edition acquisition and primary-text quality checks; Migne/Latin Library already present. |

Status should be updated from actual HF commit verification and live
reader tests, not estimated from download counts.
