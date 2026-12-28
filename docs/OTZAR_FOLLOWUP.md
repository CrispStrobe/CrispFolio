# Otzar independent acquisition — follow-up (2026-12-28)

[First batch](OTZAR_ACQUISITION.md) is already merged and published at the verified
immutable HF revision `0e4e12ef426368615ae9f7b24fa078d303dd197d`. This follow-up
preserves that batch's registry, receipt and source pins. It adds a separate
receipt-gated index, not a bulk copy of SeferFit or of Dicta.

## Edition and rights audit

The second batch reviewed 73 exact Sefaria versions across 57 titles and 20
individually named old Dicta prints. Exact existing remote/local paths were
excluded; per-version Sefaria API licence, author topics and export metadata
were compared. Rights mapping remains pinned to Sefaria's published 3.0/4.0
mapping. Dicta's 20 paired historical OCR editions use its explicit CC BY-SA
4.0 download grant. No facsimile images are included. Dicta pairs are held if
any source page or Hebrew-letter sequence differs; identity does not establish
OCR or niqqud correctness.

| Source | Tier A | Tier B | Total |
|---|---:|---:|---:|
| Sefaria exact editions | 48 | 3 | 51 |
| Dicta OCR, plain and generated-pointing pairs | 0 | 40 | 40 |
| Total | 48 | 43 | 91 |

138,240,430 bytes, 85,958 actual reader passages; 3,655 Dicta source pages per
layer (all Hebrew-letter sequences match). Of the Sefaria variants, 28 arise from
exact direct SeferFit links; 23 are related independent edition expansions.
The catalogue slice at the first published snapshot contains 6,915 candidate
edition paths: 358 exact remote, one pending only, 6,556 still unreconciled by
URL. URL evidence alone cannot prove text completeness, absence or rights.

Priority acquisitions include Maimonides' *Eight Chapters* (Hebrew, English,
French), *Iggerot HaRambam* (1859), Elijah Levita's *Sefer HaBachur*, Ibn Ezra's
*Sefat Yeter* and historical commentary editions, Isaiah Berlin's *Hafla'ah
ShebaArakhin*, Sherira Gaon's epistle, David Kimhi's Psalms commentaries, Rashba
responsa, Shalom Buzaglo and Moses Cordovero-related works, and historical
bibliographical/reference works. Dicta supplies Jacob Anatoli's *Malmad
ha-Talmidim*, Isaac ben Abba Mari's *Sefer ha-Ittur* (two volumes), Jonah of
Gerona's *Iggeret ha-Teshuvah*, David Conforte's *Kore ha-Dorot*, Hayyim Vital's
*Mavo Shearim* and *Shaar ha-Hakdamot*, Meir ibn Gabbai's *Tolaat Yaakov* and
other identified historical prints.

**Important identity correction:** The title `On Resurrection of the Dead` in
Sefaria is Menasseh ben Israel (the independently licenced 2021 English and
Spanish translations are Tier B), not Maimonides. Maimonides' own treatise is a
separate source node `Maamar Tekhiyat HaMetim` in *Iggerot HaRambam*; the reader
verification additionally asserts all twelve passages retain that node's
references. The reader title mentions the treatise so the collection is easier
to find. `Sefer Yesodei HaTorah` is by Samuel David Luzzatto, not Ibn Ezra.

The 23 held records include six already registered, six unknown licence labels,
seven missing/ambiguous exact versions, and four explicit partial-edition holds (see machine-readable audit; counts are per edition path,
not work). Missing rights or ambiguous API evidence never imply public domain.
Four particularly small or partial editions are withheld until their scope is
identified rather than presented as complete books. A source may be licensed
without us independently establishing completeness or proofreading.

## Multilingual follow-up

Seven different-language pairs have 4,086 common reference paths across pair
comparisons: *Eight Chapters*, Ibn Ezra's Isaiah, Radak's Psalms and Menasseh's
*On Resurrection of the Dead*. These include a trilingual 68-passage structure.
The audit does not establish semantic matching or ship automatic alignment links;
partial translation coverage and distinct source editions remain visible.

## Artifacts and reproduction

- `tool/otzar_followup_targets.json`, `tool/otzar_followup_dicta_targets.json`:
  exact named version and print targets (not a copy of the external catalogue).
- `tool/otzar_followup_review.json`: independently checked author-topic IDs,
  explicit scope holds and identity corrections.
- `tool/otzar_followup_editions.json`, `tool/otzar_followup_coverage.json`:
  source, edition, licence, rights evidence, exact hashes, source page and mark counts.
- `tool/otzar_followup_alignment_audit.json`: independently derived structural
  reference audit (not human-reviewed semantics).
- `python tool/otzar_acquire.py --batch followup --inputs INPUTS --output STAGING`:
  stage against the first batch's immutable catalogues and official manifests.
- `python tool/otzar_alignment.py tool/otzar_followup_editions.json STAGING tool/otzar_followup_alignment_audit.json`
- `python -m unittest discover -s tool -p test_otzar_acquisition.py`
- `dart run tool/verify_otzar_packs.dart tool/otzar_followup_editions.json STAGING`
- `python tool/otzar_publish.py --registry tool/otzar_followup_editions.json --cached --output STAGING --commit-dir COMMIT_DIR --remote-dir PINNED_HF_CATALOGUES`

A single branch-specific job rechecks author topics and edition licences,
downloads pinned bytes, tests actual reader import, performs an additive
parent-leased HF commit and reads back the new payloads, catalogue tables and
registry audit. Only then is `otzar_followup_revision.json` written and the
combined index regenerated. The initial 42 reader pins remain immutable.

## Publication checkpoint

The [single publication run](https://github.com/CrispStrobe/CrispFolio/actions/runs/52400621446)
succeeded and returned a 97-file readback-verified receipt for immutable HF
revision `5b80c02da41c3074e8b9d6c62952dbba4d87b460`. The registry SHA-256 and
all 91 remote source/variant catalogue rows were independently checked against
that receipt. A second full local payload download was interrupted by an HTTP
403; full byte verification is therefore based on the successful publisher
readback, not a second local download. The 42 earlier reader pins are unchanged.
The 75 current collection tests passed; the follow-up unit suite passed (7/7).
Exact source-path reconciliation now matches 386 of 6,915 candidate version paths
at the pinned HF revision; 6,525 remain unreconciled, not necessarily absent.
