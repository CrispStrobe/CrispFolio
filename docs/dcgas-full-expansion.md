# Complete DCGAS acquisition review (2026-12-30)

Source: [A Digital Corpus for Graeco-Arabic Studies](https://www.graeco-arabic-studies.org/texts). Baseline HF revision `2b064abb0c55dd8a24050381d8820dae0f63b276` includes 22 previously published DCGAS witnesses. Review every one of the 333 official XML download URLs from `tool/dcgas_header_candidates.json`:

- 22 already mirrored; 308 additional independent reader editions locally cleared (216 Greek, 92 Arabic; 307 CC BY-SA 4.0 Tier B, 1 CC BY 4.0 Tier A).
- 2 explicitly CC BY files, the split 2017 Manchester *In Hippocratis Aphorismos* books 1–5 and 6–7, are exact whitespace-normalized reading-body subdivisions of the full 2017 witness, not independent full-text additions. Their source and body digests remain in the audit.
- 1 (Ibn Rushd's abridged *Poetics*) has no individual TEI publication statement or licence. Withhold; identify independently licensed edition separately.
- Individual Manchester grants (2017/2025) were reviewed separately, rather than rejected due to a different provider. CC BY 4.0 full Galen is Tier A; two Manchester ShareAlike works are Tier B. Explicit CC BY-SA 4.0 in the Apollonius *Conica* file is retained; the malformed namespace URI in the upstream XML is disclosed, with unchanged source bytes for the local-name XML reader. The *Tabula Cebetis* Arabic witness's missing contributor name in respStmt is not invented: its explicitly named project principals and edition editor are credited.
- In `anon_gal_detemp-summ_jumal-ar1.xml` one missing closing div1 after the heading is inserted, with no change to reading text. The original source SHA-256 `a87c5d90db09460dcef0378f430728d0898f05bb18b998da42dc3479266f96fd` and source bytes are separately preserved in the publication audit; the reader derivative records the change and its own hash. No general malformed-XML repair is allowed.
- 56,439,448 bytes of readable source/derivative TEI. Exact app-compatible NFC Arabic measurements: 864,436 words, 106,710 with source-supplied marks, 12 every-letter-vowelled words. Some original transcriptions explicitly remove tashkīl, so this is not gold or an estimate of classical full vocalization. The detailed exact-source coverage is staged until publication.
- 254 distinct new work groups. 33 Greek/Arabic source families (85 member witnesses including existing editions) have exact DCGAS filename-family identity; this supports candidate translation selection only, not automatic paragraph or passage equivalence. See `tool/dcgas_full_work_families.json`; staged members are not published URLs.

## Reproduction and publication

`tool/dcgas_full_pins.json` is the frozen local review (308 payload and source hashes, header and record digests; full audit SHA `92fa71301614abd1183a7a6ce95d6aab67257a9ee42a35fcf51cbc44586cfdbd`). `tool/dcgas_full.py` verifies entire XML, individual licence, bibliographic identity, body script and structure; it computes a three-part identity (author/work/source) and exact NFC mark evidence. The 308 staged payloads and preserved original repair evidence were independently checked against all hashes and byte counts. Unit tests for strict grants, work-family grouping, repair, and exact reader catalogue validation passed locally.

Use a single free GitHub Actions runner with `tool/publish_dcgas_full.py`; it refetches only official sources and pinned baseline tables, checks the reviewed registry and full audit, then commits up to 70 witnesses at a time with bounded 409/412 backoff, exact-parent guards, atomic catalogue and batch receipts, and verifies all objects and the immutable final receipt. Its distinct GitHub concurrency group avoids superseding the already queued Hallberg/SCTA retry; HF exact-parent guards and bounded conflict retries serialize concurrent dataset commits. Keep other CI inactive for data-only changes. Publication was independently verified; see the readback below.

After independently verifying the final immutable HF revision and receipt, run `python tool/dcgas_full_reader.py RECEIPT REVISION VARIANTS_JSONL COVERAGE_JSONL`, `python tool/generate_works.py . dcgas`, and regenerate `tool/arabic_coverage.py`. Preserve other concurrent catalogue edits; update the DCGAS reader tests and collection count only after successful readback. The reader registry now exposes only independently verified URLs. Existing 22 reader pins remain unchanged.

## Independent readback and reader activation (2026-12-30)

All 308 new edition payloads (56,439,448 bytes) were downloaded from immutable
HF revision `c6459f543b665bd194b032e5097f57e5444a57a6` and independently
checked against their SHA-256 and exact length. Final receipt
`audit/dcgas-full-publication-33f690f3d32938cea5a7ac70b23e92ca08ae7c5fe7f9ee4da0216b54457de1a2.json`
SHA-256 `1f279e2ada68cac993d12cb34d7b733a3ff0363958faed3b17cb022356558258`.
All five batch receipts match their digests and concatenate to the exact
final record list; the full audit hash matches the frozen GitHub pin. All
308 exact variants match the immutable remote catalogue, all 25 authors, 254 works, 308 sources and the 308 normalized nested manifest records; the coverage file
hash matches its path and all 92 Arabic rows match their edition digests.
No extra publication job was triggered.

330 reader offers (220 Greek, 110 Arabic), including the 22 preserved prior
pins. Of the 308 additions, 307 are optional Tier B and one (Galen,
Arabic translation of the Hippocratic Aphorisms commentary, Manchester 2017)
is CC BY 4.0 Tier A. Do not infer the tier from collection membership.
The source mark audit now distinguishes explicitly tagged strata across all
163 Arabic ALCorpus and DCGAS editions; see [the separate receipt and caveats](alcorpus-extended-audit.md#reciprocal-coordinates-and-marks).
The [immutable family register](benchmarks/dcgas-family-pins.json) resolves
85 witnesses in all 33 bilingual filename families, giving 56 Greek–Arabic
work-pair candidates. It is reproducible with `python tool/dcgas_family_pins.py`.
These remain work-level candidates, not verified passage links.

The full reader replay caught four Ibn Zurʿa aphorism editions with content
inside nonstandard TEI column-break containers. Previously those containers
were read as empty milestones, losing most text and apparatus anchors. The
importer now traverses children of content-bearing break elements while
retaining their page/column marks, with unchanged source bytes, and the same
rule applies to the word-break pass. A structural census found such wrappers
in only those four of the 308 witnesses (52 column containers). An exact
source replay recovered 253 → 4,771 tokens and 24 → 487 passages across
the four; all four warnings are resolved. Regression tests exercise both
container and ordinary empty break elements.

Final [reader replay](benchmarks/dcgas-full-reader-replay.json): 308/308
packs open, 32,771 passages and 4,149,164 tokens, zero importer warnings.
All 304 unaffected edition counts and warning results are identical to the
initial replay; the four affected editions have recovered text and zero
warnings. Reproduce using
`dart run tool/verify_dcgas_full_packs.dart VERIFIED_HF_SNAPSHOT`.
