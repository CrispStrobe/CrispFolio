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
