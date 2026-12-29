# Vetera Novis full library — VN-05–11

## Policy and provenance (2026-12-28)

- [About](https://veteranovis.org/about): site-owned contributions are released under CC0 or CC BY 4.0, with individual terms per text.
- [General terms](https://veteranovis.org/terms): ordinary contributors dedicate contributions under CC0, with fallback unrestricted reuse rights; their source policy does not allow copying protected modern editorial material without compatible terms or permission.
- [Scholar terms](https://veteranovis.org/scholars/terms): invited scholars retain copyright unless an individual work is expressly licensed. Personal download and reading do not constitute permission to redistribute.
- [AI policy](https://veteranovis.org/ai): working translations are provisional. Treat them as reading aids, not independently reviewed scholarly translations or model/evaluation gold.

Use the official public catalogue and downloadable language-specific TEI; respect denied requests, never use a different endpoint to obtain a denied edition. The catalogue's work-wide status is not a grant. For every language require source bibliography and licence, a named source/attribution, referenced sections, safe TEI and positive clearance. Preserve the exact bytes (only export-generated date normalized on a later download). Keep CC BY-SA and CC BY-NC under Tier B, never store-vendored. Exclude ND, research-only, unverified permission and mixed components until individually resolved. Do not copy modern critical apparatus into a public-domain edition merely because the ancient author's words are public domain.

## Live inventory and first release candidate

The 360-work live catalogue contained 694 work/language entries. Reconciled with the 321-edition original register and 40-witness Greek commentary register, it yielded 309 earlier original entries, 40 paired entries, 24 incomplete entries, and 321 complete additional work/language candidates before rights triage. Six flagged recent-author or scholar cases require review. The inventory includes per-language status and records blocked/error/hold candidates separately. A listed translation is a candidate, not an assurance of a downloadable or cleared edition.

`tool/vetera_library_inventory.json` records that snapshot; `tool/vetera_library_release.json` records the first **18 individually reviewed licence candidates**, with 11,602,921 bytes, 1,027 source sections. 17 are Tier A (2 PD, 9 CC0, 6 CC BY); 1 is Tier B (CC BY-SA). 4 Latin originals, 13 English texts, 1 Spanish translation. 11 provisional translations, 3 historical translation candidates and 4 original digital editions; none are training/benchmark gold. The source credit in the receipt is retained, including digital source provenance. The local validation passed on the actual 18 TEI files. No claim is made that the text was independently proofread against print.

The first release includes Cajetan's Latin logic commentaries (three works, 1579 Giunta edition), Molina's Latin *Concordia* (1876), Bonaventure's *Breviloquium* (English and Spanish), *De reductione*, *Compendiosum principium*, *Lignum vitae*, historical Anselm translations, translations of Báñez, Soto, Billuart III and *Cursus theologicus* I. For older translations, the licence is the VN source-level declaration, not a new claim of rights over the historical translation.

### Holds and rejected candidates

- Suárez, *Disputationes metaphysicae* Latin: the TEI bibliography declares the base historical edition public domain but expressly states the modern Renemann transcription was published with the transcriber's written permission. The apparatus is modern. Exclude pending explicit downstream permission or independently sourced public-domain text. English export denied (403).
- Lennerz and Molina English: export denied (403); do not retry these witnesses. Recent author/edition rights need separate review.
- Salmanticenses II and Bonaventure's *Itinerarium*: missing component credits even where CC0 is declared; ask VN for full source/credit or find an independent edition.
- Billuart I/II: mixed component declarations with missing scope/credit; hold.
- Reiser/John of St Thomas: preserve existing rights, hold new English editions based on recent editorial sources until the base text/editorial rights are established separately from VN's corrections.
- Five inspected export candidates have missing/unresolved `source` references on sections; not safe to import as aligned witnesses.
- Existing Proclus/Taylor *Cratylus* English TEI includes modern supplements and reports mixed contributions. The 1804 translation alone is public domain; do not treat modern additions as PD. The current main reader index already holds the composite English witness out of reader offers; preserve the original audit, seek an explicit grant covering additions or separately sourced historical Taylor. PR #178 prepared independent Taylor excerpts, not a complete replacement.

## Running and reviewing

```sh
python tool/vetera_catalogue.py --output build/vn --acquire --limit 20
python -m unittest discover -s tool -p test_vetera_catalogue.py -v
python tool/publish_vetera_library.py --output build/vn-release --cache build/vn/exports
```

Discovery has no write access; local staging is not publication. A reviewer must inspect bibliography and record a reason for inclusion. The publication script verifies exact SHA-256, structural/source evidence and normalized date before any write, preserves the dataset's existing manifest using parent-checked atomic commit, and reads all new bytes back from the returned immutable revision. The dedicated workflow uses the existing HF token and a single free job. Register reader links only after that succeeds; never link candidate files from the default revision. The structural comparator reports exact shared section IDs, missing IDs and order; it does not assert sentence or lexical alignment. Independent transcription/translation and reference validation remain VN-09–11 follow-up, along with remaining catalogue candidates.

### Structural alignment evidence (VN-10)

`tool/vetera_library_alignment.json` records 14 pairs: all 838 section IDs in the new translation exports match their ordered counterpart IDs in the older source witnesses. The latter were downloaded from HF revision `e438e02337a12158049d72d64e626a657f250efc` and checked against the original registry's full SHA-256 and length before comparison. No mismatches or missing section IDs in this batch. Reproduce with `python tool/verify_vetera_library_alignment.py --cache OLD_CACHE --old-revision e438e02337a12158049d72d64e626a657f250efc --output alignment.json`; use `<slug>.xml` in the cache from each recorded path. This is coverage evidence, not independent linguistic accuracy or verified word alignment.

### Independent Greek sources (VN-09)

The Greek Library's Sources and legal status (https://thegreeklibrary.pages.lisn.upsaclay.fr/fr/sources-and-rights/) explicitly retains upstream CC BY-SA for First1K Greek; its site-wide rights policy is not a new permissive grant for those texts. CLLG Freed is derived from the TLG E CD-ROM via Diogenes (https://cllg-project.github.io/), so it is not an independently established transcription merely by CC BY labelling. CLLG Nova contains editions extracted from printed text layers, including modern series; individual historical-edition clearance and independent source verification are still required. None of these sources was silently promoted from Tier B to A. Continue seeking independent historical-page witnesses; do not strip an upstream SA licence.

## Expanded first release (before any HF publication)

The initial publication run `52383042753` was cancelled before starting; no raw or catalogue files were published. The connected HF credential also denied direct writes. Consolidated the next eleven reviewed translations into the same, still-unpublished receipt rather than starting a parallel release. Total: **29 witnesses, 31,231,461 bytes, 3,187 section bodies**; 28 Tier A, one Tier B. 22 English, three Spanish, four Latin. 15 CC0, 11 CC BY, two PD and one CC BY-SA. 22 provisional translations, three historical translations and four independently attributed original-language digital editions. 50 extra language entries inspected: 29 reviewed, 12 holds, five malformed/unresolved exports, four denied. 266 candidates remain, in addition to five rights-review entries beyond the denied recent author case and 24 incomplete catalogue entries.

The additions include Cusanus *De docta ignorantia* and *De visione Dei* (two translations of the latter), Salmanticenses I–II, and Kajetan translations. The original source attribution is also captured for every reviewed translation, separately from its own grant; preserve parallel original CC BY credits. Two translations are explicitly **partial**, despite the catalogue's work-wide complete flag: Cajetan *Commentaria in Primam Partem* Spanish has 281/586 original sections, and *Quaestiones de Sacramentis* English only 1/31. Preserve the partial scope and never silently fill the omitted material. The updated alignment receipt has 25 pairs, 2,998 exact shared IDs in order, 335 original-only sections, no translation-only IDs. 23 pairs have all original section IDs. See the immutable earlier-HF pin recorded for each alignment.

The publication workflow now has a VN-specific concurrency group so queued unrelated medieval data jobs cannot replace this single pending job. Its parent-commit checked HF publication still serializes writes safely against concurrent dataset changes. No app reader pin is generated until publication is verified. The older `#178` three independent witnesses also require successful publication/readback.

### Independent edition-agreement pilot (VN-11)

For Deane's 1903 *Proslogium*, Catecharium describes an independently scan-adjudicated transcription using the Toronto scan and OCR consensus across four 1903 copies: https://lectiostudies.com/archive/works/proslogion-proemium-pl-st-anselm-of-canterbury . Compared preface and chapters 2, 15, 26 with VN's pinned English TEI. After NFKC, case folding and punctuation removal: 1 token edit / 1,356 reference tokens (0.074% disagreement), with three samples exact. This is cross-witness edition agreement, not human-verified WER, Greek/Latin transcription accuracy or translation quality. `tool/vetera_deane_sample.json` records per-chapter measurements and exact hashes; `tool/verify_vetera_deane_sample.py` reproduces them from the cached public reader HTML. No comparator text was copied into the dataset. More independent Greek/Latin witnesses and reviewed translation samples remain required.

## Publication and second multilingual batch

First reviewed release: job [52385054410](https://github.com/CrispStrobe/CrispFolio/actions/runs/52385054410) succeeded, including SHA-256 readback of all 29 files, catalogues, manifest and release audit at [HF revision 52eae6068369245d9cabd7db4c1f30bf5e4bfa2b](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/52eae6068369245d9cabd7db4c1f30bf5e4bfa2b). Separate HF repository object checks matched the Git blob IDs and sizes of all 29 TEI payloads and their audit, plus 23 original-language witnesses at their previous immutable revision. The evidence is in `tool/vetera_library_readback_b01.json`, and the reader pin in `tool/vetera_library_revision.json`. These are complementary checks (publisher SHA-256 byte readback; independent object-identity readback). A separate full remote byte verifier also succeeded for 29 witnesses, including catalogue/manifest/audit and older original section references at their immutable revisions. The reader generates 52 entries, 48 Tier A and four Tier B: 29 new witnesses and 23 section views of previously published originals, not duplicate HF payloads. The section view preserves the actual original licence (including SA even when a translation is CC0), and explicitly distinguishes edition, historical translation or provisional working translation.

Separate second receipt `tool/vetera_library_releases/20261228-b02.json`: seven individually reviewed Tier A TEI witnesses, 9,279,834 bytes, 682 source sections. CC BY: William de la Mare, *Correctorium fratris Thomae*, medieval text extracted from Glorieux 1927 (no modern apparatus/introduction/conjectures), and Proclus, *Institutio physica* (Ritzenfeld 1912, direct scan transcription, no modern apparatus/preface/translation/commentary; [Perseus catalogue](https://catalog.perseus.tufts.edu/catalog/urn:cts:greekLit:tlg4036.tlg006.opp-grc1)). CC0: Ferrariensis *Commentaria in Summam contra Gentiles* I–IV in Spanish and Bernard of Clairvaux *De consideratione* in Portuguese. The translation basis and credits are recorded; all remain working translations, not independent gold. In the five new pairs, 510 source sections match in order with none missing, compared against digest-verified older Latin TEI. Current publication job [52387525697](https://github.com/CrispStrobe/CrispFolio/actions/runs/52387525697) must finish and be verified before the seven offers or their five parallel original views are enabled.

Additional holds: Frassen *Scotus Academicus* Spanish source bibliography repeats English titles against Spanish attribution (do not publish until clarified); Portuguese *Athenaeum minoriticum* and *Summa totius logicae* lack explicit attribution and licence URL. Cajetan *In Categorias* English export returned 403; stopped the bounded acquisition pass without retry. 255 untouched candidates remain.

### Reproducible reader and publication gates

`tool/vetera_library_index.py --registry REGISTRY --revision HF_COMMIT` independently checks an immutable remote release, exact audit, source/variant/manifest records and TEI SHA-256 bytes, verifies original section views, and writes a release-specific pin. The generator skips any release without a valid matching pin. `tool/publish_vetera_library.py` restores each independently published receipt on catalogue rebuild, refuses partial or unknown audits, and never requires a queued subsequent batch to already exist.

After readback, synchronize the inventory, refresh the withholding register and build the reader catalogue. The offline check rejects unpinned publication claims and conflicting source credits, byte counts, section counts, licences or revisions. Holds and unrelated candidates keep their existing status.

```sh
python tool/vetera_library_index.py --sync-inventory
python tool/vetera_library_index.py --check-inventory
python tool/generate_vn_withheld.py
python -I tool/generate_works.py SOURCES vetera-library-a vetera-library-b
```

`tool/test_vetera_library_index.py` tests the missing-pin gate, duplicate releases, damage and exact tier preservation. `packages/folio_import/tool/vn_library_pack_smoke.dart` receives a JSON list of actual local witness paths, languages, kinds, licences and expected source section IDs. The 64-witness run (36 reviewed new witnesses plus 28 original section-view witnesses, not all published) imported every source section in exact order: 7,612 passages and 10,188,544 tokens. Unit tests: 19 focused Python and three Dart. Structural alignment is not lexical alignment; no translation is treated as scholarly gold.

## Second release confirmed; withheld-edition register (VN-12)

Job 52387525697 succeeded, and a separate run of the remote verifier independently checked all seven new witnesses and their catalogue/manifest/audit and older original section references at [HF a0661b23e0a4e301b41e8e18dff07d590e34b2db](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/a0661b23e0a4e301b41e8e18dff07d590e34b2db). Both releases are now pinned; 36 new witnesses (35 Tier A, one B) plus 28 distinct original section views yield 64 reader offers (60 A, four B).

The [edition-level withholding register](VN-WITHHELD-EDITIONS.md) and its machine-readable companion `tool/vn_withheld_editions.json` preserve each exclusion, evidence and next action, not merely a work title. The earlier Michael of Ephesus commentary export block is reconciled for both languages. Existing independently licensed alternatives are distinguished from historical print/permission leads, and incomplete coverage from actual rights holds. The prior Dodds Greek payload has 211 propositions but source credit names only 1–65, so the complete raw reader offer is withheld pending a separate verified scope-limited witness; the Taylor composite remains excluded. The quarantine below preserves the historical receipts.

## Published multilingual editions and independent Spanish witnesses

[Batch three](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/22b86619d938f76a9a00659d67c31ba400098999) added 18 verified witnesses. [Batch four](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/a8bc601cc0a0d6154d0a2e401e31c196aeeb5bd4) added nine English working translations of Alan of Lille, Albertus Magnus and Aquinas. Independent verification covered the audit, each file, four catalogues, manifest, and all 387 section identifiers against the older Latin originals. Through B04 there are 63 new TEI files and 52 original-language section views, yielding 105 Tier A and ten Tier B reader offers. The nine [Azcárate dialogues](VN-SPANISH-WIKISOURCE.md) are separate Tier B witnesses.

[Run 52407236291](https://github.com/CrispStrobe/CrispFolio/actions/runs/52407236291) also removed the two held Proclus files from the active dataset. [The quarantine receipt](../tool/vn_legacy_exposure.json) records the verified before and after counts and immutable audit. The Dodds attribution problem and the supplements to Taylor remain unresolved. Historical revisions retain their original bytes. Run `python tool/verify_vn_quarantine.py --online --cache CACHE` to compare repository metadata, catalogues and the audit without downloading held texts.

## Historical and scholastic English editions

[One publication run](https://github.com/CrispStrobe/CrispFolio/actions/runs/52410527497) published all 50 approved English editions. Independent readback checked all 61,473,560 bytes, both release audits, four catalogue tables and the manifest at each revision. All 4,173 section IDs matched the older originals in order. Both registries preserve source credits, licence review and digests for each export.

| Registry | Inspected | Tier A | Tier B | TEI bytes | Corresponding section IDs |
| --- | ---: | ---: | ---: | ---: | ---: |
| [B05](../tool/vetera_library_releases/20261229-b05.json) | 24 | 11 | 7 | 5,028,139 | 589 |
| [B06](../tool/vetera_library_releases/20261229-b06.json) | 43 | 32 | 0 | 56,445,421 | 3,584 |

B05 includes historical translations of Augustine, Bernard, Boethius, Albinus, Alcinous and Aristotle, plus a provisional *Liber de causis*. The seven Perseus-derived English witnesses retain share-alike terms from their own TEI headers, including Rackham's *Ethics* and six Plato dialogues. Five whole-dialogue matches establish only a common work boundary. Six other exports need clearer evidence of component rights or attribution.

B06 includes ten volumes of Frassen, the four Ferrariensis commentaries, both Boethius commentaries on the *Isagoge*, Franzelin, Aquinas, Cajetan, Torquemada, Álvarez and Peter Damian. Keep component credits in mixed CC0 and CC BY works. These 20 CC0 and 12 CC BY translations remain provisional. Nine other editions are on hold, one export was malformed and access to one was denied. Preserve unresolved base-edition holds separately.

### Pinned revisions on 29 December 2026

- [B05 on Hugging Face](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/813e514de9a15d12e426a5393eaf49ff55d06f38) adds 17 historical translations and one provisional working translation.
- [B06 on Hugging Face](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/852b196847489b62be2bd0b724766186271a9d91) adds 32 provisional working translations. The Latin originals for the four Ferrariensis volumes were already available alongside their Spanish translations.
- Both releases preserve the [original files](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/e438e02337a12158049d72d64e626a657f250efc) and their licences. The 50 translations require 44 additional original-language views. The other six reuse existing views.

| Multilingual catalogue through B06 | Tier A | Tier B | Total |
| --- | ---: | ---: | ---: |
| Published TEI files | 104 | 9 | 113 |
| Section views of earlier originals | 75 | 21 | 96 |
| Reader offers | 179 | 30 | 209 |

The [section audit](../tool/review_vn_sections.py) checked 8,531 shared IDs across 107 translation and original pairs. It flagged four Latin sections and the Frassen heading discussed below. The nine independent Spanish Plato dialogues and the separate paired Greek commentary collection are outside this table.

### Parallel reading

The reader requires an exact immutable source identity and a unique section identifier shared by both editions. A heading can be opened even when the translation has no body text, as in Frassen V, section 7127. Such a heading supplies no evidence for inferred sentence or word matches. Navigation opens the beginning of a section. No interpolation across missing sections is allowed.

To reproduce the catalogue smoke test, place each original HF path below its revision in a local mirror. Run `dart run packages/folio_tools/tool/vn_parallel_smoke.dart MIRROR`.

The B06 check opened all 209 multilingual offers and 39 paired commentary packs across 121 works. These 248 imports produced 24,898 passages and 30,728,331 tokens. The test exercised 282 directed edition pairs, including 24 translation-to-translation directions. It found 26,494 exact section correspondences and correctly left 384 gaps unmatched. Each direction counts separately. These results measure navigation and establish no translation accuracy.

### When a shared section contains different material

Run `python tool/review_vn_sections.py MIRROR` on the same revision-indexed files. It checks both digests, omits tagged notes, and compares each section with typical lengths for that particular pair. The report flags empty bodies, repeated text, extreme length ratios and possible later citations. These are review prompts. A quotation can be legitimate, and two texts of similar length can still disagree.

Review of 4,358 shared sections in 57 pairs through B04 identified four exceptions in [the B03 revision](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/22b86619d938f76a9a00659d67c31ba400098999). The reader retains the complete files and exact section navigation. Both new and existing installations exclude these Latin sections from automatic sentence and word matching in either direction.

| Latin edition | Section | Evidence |
| --- | --- | --- |
| Aristotle, *Meteorologica* | 72296 | The 47 Latin characters render the closing sentence of a 1,296-character Greek section. The beginning is absent. |
| Dionysius, *De divinis nominibus* | 11055 | After the prayer ending *ab ore meo*, the paragraph continues with damaged commentary citing Aquinas. |
| Dionysius, *De divinis nominibus* | 11107 | The paragraph ends in a truncated scholastic reference to the *Prima pars*. |
| Dionysius, *De divinis nominibus* | 11159 | The discussion of peace continues with commentary citing *Summa theologiae* II–II, q. 29. The export places it in the same paragraph as the translation. |

Compare the boundaries against the Leonine edition and PG 3 before proposing a separate corrected text. No automatic trimming has been applied.

## Aristotle and Plato in English, B07

[Publication](https://github.com/CrispStrobe/CrispFolio/actions/runs/52462319412) and independent [HF readback](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/863265942babe78c8636c51d2df6b6098ab12dbf) verified [39 English TEIs](../tool/vetera_library_releases/20261229-b07.json), 10,355,757 bytes, 24 Tier A and 15 Tier B. All 2,377 section IDs match in order. Fourteen are whole-work pairs. Through B07 there are 152 multilingual TEIs and 132 original views, giving 206 Tier A and 78 Tier B offers. Importing all editions of these 39 works exercised 81 packs, 4,807 passages and 2,233,727 tokens. Navigation found 4,966 exact matches and left 98 gaps open in 90 directions.

Keep the eight CC BY opening fragments of the Athenian Constitution separately credited from Kenyon's 299 historical sections. At 67.4 (section-3547), Kenyon's English breaks off with an ellipsis where the Greek has fragmentary readings. Preserve the lacuna. The separate Aristotle fragment collection remains a provisional AI translation. All 15 Perseus derivatives retain CC BY-SA 4.0 with upstream blob identifiers.

The [comparison](../tool/review_vn_english.json) counts distinct contiguous sequences of five ASCII letter words after lowercasing and excluding TEI notes. Eighteen Aristotle texts share at least 96% in both directions with existing reader witnesses. Avoid treating them as independent evaluation samples. Prior Analytics, Sophistical Refutations, Politics, Rhetoric, Eudemian Ethics and Poetics have different translator credits and share under 8% in each direction.

Six Jowett exports lack adequate source attribution. The cited Gutenberg volume 76464 covers 96.6% and 97.9% of VN phrases for Alcibiades I and II, 86.6% for Gorgias and 81.8% for Meno. Ion and Laches score around 2% there but 100% in standalone books 1635 and 1584 respectively. These one-way counts include all Gutenberg paratext and cannot establish edition identity, completeness or accuracy. Retain the holds. Reproduce with `python tool/review_vn_english.py MIRROR CACHE` using the [offline verifier](../tool/review_vn_english.py).

## Scholastic, patristic and Plutarch editions, B08

[Publication](https://github.com/CrispStrobe/CrispFolio/actions/runs/52463008594) and [independent readback](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/800ba93f083d80331f5d9401a5564868d6851867) verified [seven English texts](../tool/vetera_library_releases/20261229-b08.json), 10,512,446 bytes and 909 matching section IDs. Five are Tier A. Keep Barbieri, Merkelbach, Pesch and Knapwell provisional. Allies translated the three Dormition sermons in 1898. The two Plutarch translations retain the Perseus headers' CC BY-SA 4.0 grants in Tier B. Reader navigation checked all 14 packs, 2,729,566 tokens and 1,818 directed matches without gaps. Across B01–B08, 159 TEIs and 139 original views yield 216 Tier A and 82 Tier B offers.

[B09](https://github.com/CrispStrobe/CrispFolio/actions/runs/52465722788) passed [independent readback](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/9a51227c2523aa2badb73407b2eac7071bc4c461). There are now 160 published multilingual TEIs and 139 original views. The English Proclus *Elements of Physics* matches all 54 sections of the B02 Ritzenfeld Greek edition. Reuse that reader directly. Both local packs imported successfully. This work is separate from the quarantined Dodds *Elements of Theology*. Other holds concern the Staats base of the *Great Letter*, the Simpson permission and missing Marín-Sola attribution. All 73 [biblical exports](VN-SCRIPTURE-COVERAGE.md) remain comparison material.

## Independent alternatives, B09

At [the pre-B09 snapshot](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/b7d72852c06d0a4909cdd723cf2bb2a4304a8fba) all 159 earlier multilingual payloads and nine Spanish Plato replacements matched their catalogue sizes and SHA-256 digests. Both held Proclus paths and their source, variant and manifest records were absent.

The [register](VN-WITHHELD-EDITIONS.md) links 15 independently retrieved English alternatives with their digests. They cover six Plato dialogues, four Augustine texts, three parts of the Summa, Aristotle’s Physics and Taylor’s Elements of Theology. The four Augustine TEIs declare public domain in their headers. The Plato Reader digital editions remain Tier B. Do not copy alignments between editions without collation. Bibliographic leads confer no permission.
