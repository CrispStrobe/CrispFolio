# Classical and Sanskrit edition audit · 29 December 2026

**MTP-01 and MTP-08, discovery only.** The [source page](https://moderntranslationproject.com/sources/) listed 1,564 distinct edition URLs for 582 work paths in 95 sections. The two Gautama sections have separate slugs. The audit compared 24,438 reader rows in 113 generated files, 4,950 [HF translation rows](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/385334de6b332615478680f612e646b3e42aa78a/catalog/translations.jsonl) and 4,971 [HF variants](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/385334de6b332615478680f612e646b3e42aa78a/catalog/variants.jsonl). Each edition receives exactly one outcome across the three overlapping indices.

| Evidence | Editions | Decision |
|---|---:|---|
| All cited XML edition IDs present in the expected language | 208 | Reuse existing identifiers. Verify complete payload and provenance before publication. |
| Credit surname and year found | 206 | Review imprint, role, volume and completeness. |
| Credit surname only | 157 | Review date or different edition. |
| Explicit XML ID discrepancy | 23 | Compare versions before merging. |
| Same language and work candidate only | 405 | Keep distinct pending edition review. |
| No corresponding language and work found | 479 | Investigate titles, aliases and source coverage. |
| Protected project translations | 86 | External links only. |

[Results and link register](../tool/mtp_discovery.json) include per-section counts, all 23 version conflicts, 86 protected links and selected comparisons. There are **21 Cicero** references to `eng1` with `eng2` alternatives and **two Thucydides** `1st1K` vs `1st1k` discrepancies. A filename match proves identifier overlap only. Holdings, downloads and rights require separate verification.

## Protected register and alternatives

All 86 project translations remain on hold under the [project copyright notice](https://moderntranslationproject.com/copyright/). Link out for reading. Exclude project translations, audio, annotations and editorial content from imports, training and verification. The register contains links only. The table covers every held section. Alternatives have independent provenance and may differ in scope or imprint.

| Section · held | Independent route and remaining review |
|---|---|
| Plato · 43 | [Perseus](https://github.com/PerseusDL/canonical-greekLit/tree/master/data/tlg0059) supplies 36 identified English translations. For the seven attributed works check [Burnet V.2](https://archive.org/details/p2platonisopera05platuoft) and [Burges VI](https://archive.org/details/worksofplatonewl06platiala). First1K already indexes *Definitiones* in Greek as `tlg0059.tlg037.1st1k-grc1` dated 1914. Review the date and keep the six other Greek works open. |
| Lysias · 34 | [Perseus](https://github.com/PerseusDL/canonical-greekLit/tree/master/data/tlg0540) already has 34 Greek and 34 Lamb English candidates from 1930. Compare 18 [Gillies](https://archive.org/details/bim_eighteenth-century_the-orations-of-lysias-a_lysias_1778) leads against the 1778 volume. |
| Plutarch · 1 | [Perrin](https://github.com/PerseusDL/canonical-greekLit/tree/master/data/tlg0007) has split biographies. Alexander alone cannot establish *Lives* coverage. The separate *Moralia* audit finds 109 direct edition links. |
| Herodotus · 1 | [Godley](https://github.com/PerseusDL/canonical-greekLit/tree/master/data/tlg0016) is already indexed. [Macaulay](https://standardebooks.org/ebooks/herodotus/histories/g-c-macaulay) has a separate acquisition workflow. |
| Marcus Aurelius · 1 | Check [Long](https://www.gutenberg.org/ebooks/6920) against `philosophy-translations.pg6920`. Keep Casaubon's edition distinct. |
| Bhartrihari · 3 | [Kennedy, 1913](https://archive.org/details/satakasorwisesay00bharrich) covers three collections. Check verse ordering and omissions. |
| Chanakya · 1 | [Raghunathji](https://archive.org/details/dli.ministry.07088) has conflicting dates, 1800 vs 1890. Check the title page. |
| Principal Upanishads · 1 | [Müller I](https://archive.org/details/upanishads01mluoft) requires passage-level identification of the Isha text under its alternate title. |
| Vidura · 1 | [Ganguli III](https://archive.org/details/mahabharataofkri03royp) requires the relevant passage boundaries in the larger work. |

[Archive review](../tool/mtp_archive_review.json) records seven directly checked Internet Archive metadata responses, their SHA-256 digests, volume labels and provider-reported OCR checksums. No OCR was downloaded or proofread. No licence URL was recorded for those items. Hold all seven for independent rights review in each distribution territory, including the underlying edition, transcription and scan. Neither publication year nor public access grants clearance. SARIT's 1904 Āgāśe candidate for the *Yoga Sūtras* is separately indexed with a CC BY-SA 3.0 label for its edited transcription, including the Bhāṣya. Verify its exclusions when comparing coverage.

## Reproduce

Run from the [reader snapshot](https://github.com/CrispStrobe/CrispFolio/tree/1012961a9bf1939ddaf30205f1ba6fffac346328/packages/folio_import/lib/src/works) with the audit tools present, or supply that snapshot's works directory with `--reader`. Python 3.10+ and the standard library suffice.

```sh
d=$(mktemp -d)
rev=385334de6b332615478680f612e646b3e42aa78a
curl -fsSL https://moderntranslationproject.com/sources/ -o "$d/sources.html"
for f in translations variants; do
  curl -fsSL "https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$rev/catalog/$f.jsonl" -o "$d/$f.jsonl"
done
python3 tool/mtp_discovery.py "$d" > "$d/report.json"
diff -u tool/mtp_discovery.json "$d/report.json"
python3 tool/mtp_discovery.py "$d" --edition plato/eryxias/greek
python3 -m unittest discover -s tool -p test_mtp_discovery.py
```

The live page can change, including injected scripts. Compare input hashes before treating a diff as a coverage change. Keep scratch HTML outside the repository. The audit rejects incomplete or duplicate rows and never fetches individual reading pages. It joins stable work paths through historical CTS links, then uses normalized author and title aliases to find alternate records. Language comes from the edition path, with unmarked historical translator paths presumed English. The surname heuristic can miss co-translators, conflate people or match bibliographic years. Explicit revisers are checked separately. Null fields mean unknown. Licence and quality labels on matching records belong only to those records. Volume-level equivalence, alternate-script recovery, source licences, territory and complete payload comparisons remain open.
