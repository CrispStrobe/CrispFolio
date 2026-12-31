# TC follow-up: tractate rights and structural reference checks

The [TC work packages](../PLAN.md) use TorahCloud for discovery; source acquisition is independent. See [PR 182](https://github.com/CrispStrobe/CrispFolio/pull/182) for the batch of 71 independently downloaded and checked editions. The HF publisher must complete before reader links are activated.

## TC-05: live tractate metadata

[Exact reader-version audit](../tool/torahcloud_tractate_rights.json) against the Sefaria versions API, including corrected Pirkei Avot title, confirms all 63 registered Mishnah editions (Romm, Vilna 1913) are labelled Public Domain and all 37 registered Bavli Wikisource versions are labelled CC BY-SA. This is licence metadata, not a byte audit of the base tractates or independent chapter/daf completeness. Preserve the Bavli SA distribution restriction; next run a payload audit and register each exact Mishnah grant where the generated row had no licence. Alternative versions are discovery candidates only, not cleared for publication. Rerun with `python tool/audit_torahcloud_tractates.py`.

## TC-08: alignments

[Reference-path audit](../tool/torahcloud_alignment_audit.json) on the acquired independent source files: 27 cross-language edition pairs; 13 with matching section-name schemas; nine with identical nonempty reference-path sets. Across all pairs 27,004 common path occurrences, not 27,004 distinct or reviewed links. Where section counts or names differ, abstain from automatic exact mapping. Even equal paths do not prove semantic equivalence, especially variants, split volumes, editorial additions and translations with different recension. Use this only to select and inspect alignment candidates. `python tool/audit_sefaria_correspondence.py tool/torahcloud_editions.json PAYLOAD_DIRECTORY`. The latter registry is in PR 182 until merged.

## TC-02/04: remaining independent candidates

The [Wikisource discovery report](../tool/torahcloud_wikisource_candidates.json) records page identifiers, not text or full transcriptions. Prioritize:
- Kuntres HaHitpa'alut: introduction and main text at Hebrew Wikisource, page IDs 346387 / 371002. Verify printed edition, completeness and revision before import.
- Netzach Yisrael: separate numbered chapters, page ID 181171 for the index. Compare against historical print, not modern Hartman annotations.
- Parashat Derakhim: sermon pages; existing project field checklist noted scan errors. Check independently before promotion to high-quality text.
- Derech Mitzvotecha: two discovered mitzvah chapters, not the complete work.
- Chomat Anakh: scattered verse/chapter commentaries; Yalkut Reuveni: very sparse index and Vayikra page. Do not label complete.
- Paaneach Raza: bibliographic entry only; seek actual text. Panim Yafot and Torat Chaim: no exact e-text located in this search.
- Menorat HaMaor, Sha'arei Orah and Aderet Eliyahu: multiple authors/works share titles. Identify the TorahCloud entry's author before claiming parity. Menorat HaMaor of Isaac Aboab already appears in local Hebrew Wikisource registry; Alnakawa is distinct.

No clearance from TorahCloud itself has been assumed. Treat Wikimedia transcription layers as Tier B SA unless independent public-domain evidence establishes a different source. Record old printed edition, revision IDs and source attribution; defer poor OCR.

## TC-05/06 update: exact tractate payloads

The second acquisition pass verified 253 unchanged, independently sourced Sefaria exports (26,985,959 bytes; 100,888 nonempty source segments): 63/63 Romm Mishnah originals (PD), 37/37 Wikisource Bavli originals (SA), 63 Joshua Kulp *Mishnah Yomit* entries (CC BY), 83 CC0 Sefaria Community Translation entries, six English Wikisource Talmud entries (SA), and A. Cohen's 1921 *Tractate Berakot* (PD). English versions include partial translations and commentary/explanation; no comprehensive translation claim. 18 sparse alternatives and a missing Gorfinkle export were rejected. The chapter/daf audit retains original slots and gaps rather than renumbering. The actual Dart importer opens all 253 files, yielding 100,864 reader passages. The Hebrew/Aramaic Bavli is recorded as mixed but indexed as `arc`, with the upstream `he` export code explicitly preserved and checked.

See `tool/prepare_torahcloud_tractates.py` and `tool/torahcloud_tractate_payload_audit.json`. The 63 existing direct Mishnah reader IDs now carry an explicit exact-edition PD label; unmatched future versions are not inferred PD. The separate HF snapshot retains the existing legacy reader IDs/links and supports integrity-checked downloads. The 253 additions plus original 71 form one 324-file registry (129,203,167 bytes, 271 Tier A / 53 Tier B). A dry-run catalogue merge against HF revision `6a0e6c7bdb36030f42cd098a82f91a151082cdf1` found no duplicate hashes or paths, with 324 new variants and 138 new work IDs. This is not a publication receipt.

The new structural candidate report `tool/torahcloud_tractate_alignment_audit.json` distinguishes common paths from equal section schemas, never semantic translation links.

### Kaufmann manuscript: rights discrepancy

The [2017 source edition by Rabbi Dan Be'eri](https://archive.org/details/MishnaCorrectedKaufman00WHOLE) explicitly lists CC BY-SA 3.0 at the source-item level, despite many Sefaria versions being tagged PD. The modern editor also added vocalization, corrections and explanatory material. Do not copy those PD-labelled Sefaria derivatives into Tier A. The original source DOCX was retrieved and checked against Internet Archive's SHA-1 and our SHA-256; see `tool/torahcloud_kaufmann_rights.json`. It is an editable text (not OCR), with 57,841 nonempty XML paragraphs, not 57,841 Mishnah units. Canonical segmentation and attribution are still required before publishing this separate Tier B source. No source DOCX or derivative claimed published here.

### Publication

The single branch-scoped publisher completed successfully without launching a second publication run. Its checkout targets the current branch; publication verifies version API data and source checksums, updates catalogue tables against the current HF parent, verifies remote bytes and tables, then creates the receipt and pins. The publisher now uses bounded six-worker verification to reduce runner time. No receipt is generated for local dry runs.

**Verified and merged:** [workflow 52385030599](https://github.com/CrispStrobe/CrispFolio/actions/runs/52385030599) completed successfully; [HF revision ddcf663e4f587f1bc68b7afded43efefb72e6622](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/ddcf663e4f587f1bc68b7afded43efefb72e6622) includes all 324 editions, with full publisher readback and independent checks of the registry audit, 324 manifest/catalog rows, and 16 sampled payloads. Both generated reader tables match the receipt exactly. The Dart catalogue check confirms 271 store-safe and 53 non-store-safe rows. Seven Python and five targeted Dart tests pass; [PR #182](https://github.com/CrispStrobe/CrispFolio/pull/182) merged as `934e76b3bd7285fa17a8866cab9f1b159c513755`.
