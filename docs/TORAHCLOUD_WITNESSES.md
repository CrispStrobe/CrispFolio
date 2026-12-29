# Independent Kaufmann and Judaica witnesses (TC-04/05/06/08)

This follows the 324 published independent Sefaria editions from PR #182. Existing torahcloud_revision.json and all existing reader paths remain immutable. A **separate** judaica_witnesses_revision.json gates this new batch. All sources are independent; no TorahCloud text, alignment, catalogue bundle or AI translation was copied.

## Exact source and conversion

- **Kaufmann Mishnah**: author-issued editable DOCX (2017), Rabbi Dan Be'eri, [source item](https://archive.org/details/MishnaCorrectedKaufman00WHOLE), CC BY-SA 3.0. The independent source explicitly gives this licence even where Sefaria's derivatives are tagged PD. Retain the original DOCX, its SHA-1 and SHA-256, source paragraph ranges, exact source heading text, repeated/qualified labels and all nonempty paragraphs; font/colour/layout omitted in the reader, original attachment preserved. 63 tractates, 4,069 labelled units, 57,841 nonempty paragraphs, 21 repeated occurrences and ten qualified headings. No canonical renumbering or original-manuscript accuracy claim. The edited text includes Be'eri's vocalization, corrections and explanations; not gold training/alignment data. Only Tier B.
- **Kuntres HaHitpa'alut** by Dovber Schneuri: both text pages listed at the [source index revision](https://he.wikisource.org/w/index.php?oldid=2836291), typed Zolkiew 1831 supplemented from Warsaw 1871, expanded abbreviations. No independent collation.
- **Netzach Yisrael** by Judah Loew: [full-text revision](https://he.wikisource.org/w/index.php?oldid=2769082), introduction and 63 primary chapter headings. Wikisource community glosses, translations and footnotes included; print source unspecified. Not a claim of the modern Hartman edition or a collated original.
- **Derech Mitzvotecha** by Tzemach Tzedek: [index revision](https://he.wikisource.org/w/index.php?oldid=2850732), three listed chapters, partial.
- **Sha'arei Orah (Chabad)**, Dovber Schneuri, [index revision](https://he.wikisource.org/w/index.php?oldid=912298): introduction and ten of forty linked Hanukkah chapter slots. Partial; the Gikatilla homonym already exists in HF. Do not infer identity with the TorahCloud shelf.
- **Aderet Eliyahu** of Elijah of Vilna (Halberstadt 1860) and **Aderet Eliyahu** of Yosef Hayyim (Livorno 1864): distinct works, independently verified author IDs against Sefaria index APIs, exact unchanged exports and per-version PD grants. Both Tier A. Do not conflate their identity or claim which is the TorahCloud edition.

Hebrew Wikisource siteinfo explicitly identifies [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/); source pages and exact revisions, history/attribution, raw wikitext and checksums are retained. The renderer extracts text, including notes, headings and list material; no images or CSS, navigation excluded. Community editions are separately attributed, not proofread by CrispFolio and not automatically identified as public domain. Publisher regenerates from the exact source revisions and fails closed on any derived digest drift. The first-pass registry listed 17 textual page revisions and five source index revision attachments, plus original DOCX; the second pass adds 12 text and three index revisions.

## Remaining shelf audit and rights

See tool/torahcloud_residual_audit.json: all nine unresolved and four homonym entries reviewed and assigned updated statuses. The following first-pass findings are superseded where relevant by the second pass below. Siftei Kohen (Warsaw 1883) has verified live PD metadata and exact export; the source explicitly states transformer **OCR** by Dicta, so hold for OTZ-03 OCR provenance workflow rather than mislabel HQ text or duplicate other ongoing ingestion. Parashat Derakhim Wikisource index explicitly marks OCR conversion (26 sermon pages discovered); defer independent proofreading and rights/source-quality checks. Chomat Anakh 16 scattered redirect/chapter/verse titles require coverage/dedup review; Yalkut Reuveni explicitly incomplete and too sparse. Paaneach Raza and Panim Yafot no suitable exact e-text yet; Torat Chaim and Menorat HaMaor remain identity/edition review. Existing Isaac Aboab direct reader does not establish Alnakawa or a TorahCloud match.

## Reference audit

The audit_kaufmann_romm_correspondence.py script compares the original Hebrew DOCX source-native units to the already pinned Romm e-text after stripping Hebrew marks for comparison only. Repeated/qualified references are abstentions; same-chapter candidates are scored by ordered token coverage and best/runner-up margin. 1,764 high-threshold same-reference lexical candidates, 2,259 weak/tied, 45 ambiguous and one short/missing. No semantic alignment, canonical equivalence or gold labels claimed. Summary: tool/kaufmann_romm_audit.json. This is same-language evidence, not semantic validation of cross-language pairs.

## Second pass: additional residual sources

- **Menorat HaMaor (Alnakawa)**: exact Hebrew Sefaria edition, Enelow 1929–1934, version metadata explicitly Public Domain; independent author identifier `yisrael-ben-yosef-alnaqua` and category path checked. 3,663 source segments, 381,915 whitespace-delimited words. Not Isaac Aboab's homonymous work. The upstream grant, not an independent renewal/collation search, is the rights basis.
- **Parashat Derakhim**: exact Jerusalem 2005 Hebrew edition, explicit CC BY-NC, Tier B only. 1,018 source segments, 145,362 words; digitization method unspecified; separate from OCR-labelled Wikisource. Includes modern editor's introduction and source editorial matter under the version grant.
- **Chomat Anakh**: a separate CC BY-SA 4.0 Wikisource witness from 12 exact verse pages (seven from I Samuel 21, four from Song of Songs 5, one from Song of Songs 6); 16 textual/notes blocks. Three source index revisions retained, transcluded chapter pages excluded from the text. No attempt to claim full coverage. Sefaria's 35 independently checked Hebrew versions are explicitly unknown (Jerusalem 1965); not downloaded or published.
- **Nine CC0 community English witnesses**: Menorat HaMaor (14 segments, 3,732 words); Parashat Derakhim (3, 964); Paaneach Raza (1, 113); Chomat Anakh on Torah (10, 1,459), Joshua (1, 128), II Samuel (1, 300), Isaiah (1, 27), Esther (1, 174) and Daniel (11, 969). All partial, not gold, not a verified human/AI classification. Source-native references intact. The Alnakawa and Parashat pairs have 14 and 3 common nonempty reference paths respectively but lack matching nonempty section-name metadata, therefore schema review required, no semantic alignment. See `tool/judaica_residual_alignment_audit.json`.
- **ChabadText**: [site copyright policy](https://text.chabadpedia.com/index.php?title=חב%22דטקסט:זכויות_יוצרים) identifies CC BY-NC-SA 4.0 and requires book-specific source/rights notices. [Torat Chaim](https://text.chabadpedia.com/index.php?title=תורת_חיים), [Derech Mitzvotecha](https://text.chabadpedia.com/index.php?title=דרך_מצותיך), [Sha'arei Orah](https://text.chabadpedia.com/index.php?title=שערי_אורה) have independent candidate inventories, but direct public page/API access returned HTTP 403 challenge. Obtain authorized export before ingestion; site grant not assumed to clear all modern editorial additions.
- **Paaneach Raza** Hebrew Warsaw 1932 exact Sefaria version unknown; Or Breslev offers editable files but no verified redistribution grant. Withhold. **Panim Yafot** NLI has historical scans with depositor restrictions, not a cleared transcription. **Yalkut Reuveni** remains sparse; **Siftei Kohen** retained for separate OCR lane, not duplicated in HQ batch.

Machine-readable second-pass rights inventory and exact candidate receipts: `tool/torahcloud_residual_sources_v2.json`. All 69 earlier acquired records and 23 attachments remained byte/digest-equivalent; only new records/attachments appended to the unpublished registry.

## Verification and publication gate

The mirror_judaica_witnesses.py script regenerates the sources and derivative assets, validates rights, digests and source attachment paths, merges using an optimistic HF parent lease, rejects duplicates, verifies all remote bytes and catalogue tables, then generates a separate reader receipt. Existing 324 pinned rows are untouched.

Local verification expanded to **81 reader editions (12 A, 69 B)**, 16,960,295 reader bytes and 3,230,902 original-source attachment bytes; 38 attachments. All 81 import through actual Dart pack importer (14,939 readable passages); seven focused Python tests passed and sources were acquired directly. A catalogue dry run against HF b9db52725ebdcfbdcf326e04d8820ea8a55b251b added 81 variants and no duplicates. Prior 324 reader pins are preserved by receipt gating; no new publication job requested. Do not activate unverified reader rows.

## Published and independently verified

The single publisher succeeded and checked all 81 reader payloads, all 38 original-source attachments, the registry and five catalogue/manifest tables. Immutable [HF revision `e0f17ffb30d3973de8d2925b1138ec380753521b`](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/e0f17ffb30d3973de8d2925b1138ec380753521b); registry SHA-256 `a46ae70dcb9407a927242e984bc142e39662b4b376209d956558298686fc5545`. Independently re-read all 81 source and variant records plus manifest entries, the full registry audit and 30 payload samples (size and SHA-256). Re-generated reader tables match the bot commit byte-for-byte; all previous 324 pinned rows preserved, actual Dart catalogue gate passes 283 Tier A (store-safe) and 122 Tier B (not store-safe). Code PR #196 and receipt/activation PR #193 merged to main. No additional CI job was requested.

## Reader update of 29 December 2026

### Verified editions

[HF revision bdd41bee](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/bdd41bee91d99e293513756e0c30d2c066986d3b) contains 11 independent Sefaria editions and 12 separate OCR variants. Readback verified 36,553,824 bytes across the 23 payloads, all three audit records, all four catalogues and the manifest. Three of the earlier 405 edition pins remain [withheld](../tool/judaica_rights_holds.json) because of disputed digital rights. The other 402 remain unchanged. The 11 newly verified editions bring this to 413 active e-texts before the supplement, 285 Tier A and 128 Tier B. The reader and the current HF catalogue now use [Sefaria’s mapping for generic CC BY and CC BY-SA labels](https://github.com/Sefaria/Sefaria-Project/blob/124cfe7f4e6993153ef2a16f745253d7abbff5c4/static/js/sefaria/sefaria.js#L1331-L1338) to version 3.0 in 135 historical entries. The old registry and its original receipt remain reproducible.

- The 11 editions add 43,251 readable passages across Derekh Mitzvotekha, Likkutei Torah, Torah Ohr, two reference works, English Tanya editions and The Gate of Unity. Some English texts are excerpts. Five editions qualify for Tier A and six for Tier B. These are Sefaria exports. No ChabadText material is in this batch.
- The [six Dicta volumes](TORAHCLOUD_DICTA_OCR.md) have 996 source pages in each of two variants. Panim Yafot covers Genesis only. Siftei Kohen covers the Pentateuch. Both unpointed OCR and machine-pointed OCR are optional Tier B downloads in Otzar. They stay outside the e-text counts.

### Supplement

The [supplement registry](../tool/tc_supplement.json) has 31 editions, 25 Tier A and six Tier B, plus two source attachments. It yielded 20,093 passages through the Dart reader. The Hebrew editions include Ba’al Shem Tov, Degel Machaneh Ephraim, Kedushat Levi, Sefat Emet and Shivchei HaBesht. The translations include August Wünsche’s German Bereshit Rabbah and Vayikra Rabbah. Treat partial community translations as reading aids. [HF revision 52cc4c4c](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/52cc4c4c212eced2d56160d4ec998df4f8bd17cd) passed readback of all 39 files, including the registry and five catalogue and manifest tables. The combined reader now has **444 active e-text editions (310 Tier A, 134 Tier B)**. The separate Otzar OCR entries are excluded from that count.

[Hebrew Wikisource](https://he.wikisource.org/w/index.php?oldid=3086109) contributes four short Yalkut Reuveni extracts on Leviticus 1:1, with the editorial note distinguished. The [Warsaw review](../tool/yalkut_reuveni_warsaw_review.json) contains six further draft transcriptions from the [1889 print](https://archive.org/details/yalkutreubeni02unse/page/n6/mode/1up). This review remains separate from the reader and dataset. Check blocks 5–10 against a second witness, especially the sigla in 6, 9 and 10. Block 11 is cut off.

### ChabadText export and rights

The [official offline download](https://text.chabadpedia.com/index.php?title=חב%22דטקסט:אופליין&oldid=27352) supplied the 7 March 2026 Kiwix archive. The [archive audit](../tool/chabadtext_zim_review.json) covers eight Torat Chaim, seven Sha’arei Orah and 64 Derekh pages. All 79 HTML footers specify GFDL 1.3 or later. The [live policy](https://text.chabadpedia.com/index.php?title=חב%22דטקסט:זכויות_יוצרים) names CC BY-NC-SA 4.0 for contributions and keeps original terms on imported material. Archive and requested revision IDs agree on 71 pages. Seven Torat Chaim pages and one Derekh page differ. The ZIM lacks full contributor histories. Withhold all 79 until page rights and attribution have been reconciled. The archive is an independent check on the page inventory. It does not substitute for an attributed live XML export.

The official XML export returned HTTP 403. The [pinned request](../tool/chabadtext_request.json) lists 79 body titles plus five indexes and one policy page. Use the offline verifier with an authorized MediaWiki export. It checks origin and revision coverage and emits no contributor history or text. The archive auditor uses libzim 4.1.0 separately from the app.

```sh
python tool/audit_chabadtext_zim.py /path/to/chabadtext.zim
python tool/chabadtext_export.py titles
python tool/chabadtext_export.py verify /path/to/export.xml
```

### Evidence for reader navigation

The [generated rules](../tool/generate_judaica_navigation.py) describe 266 eligible pairs. Each result depends on the registered pair, version, language, nonempty content and unique exact source addresses. Duplicate labels, missing targets and unsupported passages in these works cannot fall through to proportional scrolling, cached position matches or a wider sentence search. Saved user links remain separate. The reader distinguishes structural, lexical and selectively reviewed candidates. None establishes word alignment or semantic equivalence.

| Evidence | Reader behaviour |
| --- | --- |
| [Supplement](../tool/tc_supplement_paths.json) | 9,213 literal addresses in 24 pairs after 51 exclusions. After both rights hold lists, 6,550 eligible addresses remain across 20 pairs. Only four audited pairs have identical populated address sets. A German division at Bereshit Rabbah 48.20 is excluded in both comparisons. |
| [Alnakawa and Rosanes](../tool/judaica_passage_review.json) | Six candidates among 17 overlaps. The remaining 11 receive no automatic link. |
| [Chabad](../tool/chabad_passage_review.json) | Four exact-schema pairs allow 1,672 source references. Torah Ohr allows 46 of 192 English sections. Derekh matches 29 Kehot passages to 101 Wikisource paragraphs, including 11 one-to-one groups. Only intact ordered groups can open. Group links stay out of automatic sentence refinement. |
| Kaufmann and Romm | Only 1,764 explicitly listed same-reference lexical candidates. No interpolation between them. |
| Dicta | 996 reversible page links. Numbering gaps remain gaps. |
| Bible study | Fifteen edition-specific commentary mappings preserve the source’s own passage labels. The single English Paaneach Raza lemma points to Exodus 1:15. No broader parashah-to-verse rule is inferred. |

Reproduce the checks with directories containing the registry-relative paths. The Dart check reads only local bytes and validates the real collection URLs against the immutable receipts. It reports an absent supplement separately and rejects any active edition missing its receipt.

```sh
python tool/tc_supplement_paths.py SUPPLEMENT EARLIER
python tool/audit_judaica_passages.py EARLIER
python tool/audit_chabad_passages.py EARLIER CHABAD
python tool/generate_judaica_navigation.py --check --chabad-payloads EARLIER CHABAD
dart run tool/verify_judaica_navigation.dart EARLIER CHABAD DICTA SUPPLEMENT
```

### Kehot Hebrew commentary links

Open the Hebrew base text and select the corresponding *Sources and References* volume in the parallel reader, or start from a note. The reader offers multiple matching notes in edition order. These links rely on the four independent Sefaria editions at [bdd41bee](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/bdd41bee91d99e293513756e0c30d2c066986d3b). No ChabadText archive material enters the index.

| Hebrew text | Notes linked | Distinct paragraphs | Notes left unlinked |
| --- | ---: | ---: | ---: |
| Likkutei Torah | 10,144 | 3,141 | 12,325 |
| Torah Ohr | 3,732 | 1,607 | 3,907 |

The base text groups paragraphs by discourse, while the reference volumes group notes by page. Matching numbers can point to unrelated material. The [auditor](../tool/audit_chabad_notes.py) instead looks for a note’s full bold opening quotation within the named section. It requires at least three words and ten Hebrew letters after normalization. The first pass requires a unique paragraph. A different nearby quotation on the same source page must support the order. The auditor rejects conflicting nearby matches. Two explicitly listed heading variants cover Shemini Atzeret and Megillat Esther.

The [report](../tool/chabad_notes_review.json) counts abstentions by reason. The index contains address pairs only. A second pass checks runs of one to three consecutive notes between independently accepted anchors on the same page. It considers complete repeated quotations and two-word quotations of at least ten Hebrew letters. The anchors must point to a single paragraph or adjacent numbered paragraphs within the same discourse. Every quotation including both anchors must occur exactly once in this window, in order without overlap. Recovered links cannot support further matches. This adds 579 candidates beyond the previous single-note rule and preserves all 13,297 earlier links.

The reader requires the registered Hebrew editions and unambiguous populated addresses. Reversibility verifies the lookup mechanics. Scholarly validation of these candidate links is pending. Sentence refinement and automatic scrolling remain disabled for commentary links.

Run from the repository root with the four files under their original dataset paths.

```sh
python tool/audit_chabad_notes.py PAYLOAD_ROOT
# Optional independent HTML check with lxml 6.1.1
python tool/check_chabad_quotes.py PAYLOAD_ROOT
dart run tool/verify_judaica_navigation.dart --commentary-only PAYLOAD_ROOT
```

### Private ChabadText import

Use the [March 2026 archive](https://text.chabadpedia.com/index.php?title=חב%22דטקסט:אופליין&oldid=27352) with the pinned SHA-256 in [the archive review](../tool/chabadtext_zim_review.json). Run from the repository root with Dart and an isolated Python environment. Choose a new private destination outside the repository.

```sh
dart pub get
python -m pip install libzim==4.1.0 lxml==6.1.1
python tool/chabadtext_local.py /path/to/text.zim ~/ChabadText-private
```

Open the three resulting `.folio` files through local import. The importer checks all 79 archived revisions, including the eight that differ from the live inventory. It records source and history URLs in each pack. Torat Chaim covers eight articles, Sha’arei Orah seven and Derech Mitzvotecha 64. These are selected articles. Plain text extraction omits tables, superscripts and layout. References use the article title and local paragraph number.

Keep these files private. The archived GFDL footer differs from the live contribution terms, and imported material can carry separate conditions. The importer assigns unknown distribution rights, adds no catalogue entries and sends no text to HF.

### Bible links

Select an installed Bible and an installed commentary in Compare, in either
order. The reader keeps the original commentary address and converts Bible
numbering for the selected edition. The same relation supplies both directions.

| Evidence | What the link means |
| --- | --- |
| Commentary address | A native commentary verse or range, or one of the fifteen edition-specific mappings above. |
| Explicit citation | The passage names the book and gives chapter and verse in Hebrew numerals. This also feeds inline citations. |
| Via a note | A note quotes this paragraph and cites the verse. This is provisional. The reader can use the generated addresses offline without installing the notes. |

Against the 23,213 passages in the WLC import, the two Hebrew Kehot reference
volumes yield 9,933 distinct note–verse pairs covering 2,519 verses. Joining
only notes with a unique quotation match yields the following deduplicated
paragraph–verse pairs, covering 1,803 distinct verses in total.

| Work | Note–verse pairs | Paragraph–verse pairs | Linked paragraphs |
| --- | ---: | ---: | ---: |
| Likkutei Torah | 7,338 | 3,018 | 1,721 |
| Torah Ohr | 2,595 | 1,287 | 854 |

The three Hebrew base texts yielded no direct matches under this syntax.
Derekh Mitzvotecha has no matching note volume here. No position-based
suggestions fill these gaps. The parser does not resolve implicit books,
שם, unmarked quotations or the full extent of Hebrew ranges. The counts
measure address resolution and round trips, not the accuracy of interpreting
a citation as the subject of a commentary.

Use the local payloads at the paths in the Chabad witness registry and
[MACULA Hebrew WLC](https://media.githubusercontent.com/media/Clear-Bible/macula-hebrew/main/WLC/tsv/macula-hebrew.tsv).
The verifier checks both the TSV digest and pinned source digests.
Run from the repository root. Append `--write-citations` to regenerate the
address table, then run again without that flag to check every projected edge.

```sh
dart tool/verify_judaica_navigation.dart --commentary-only /path/to/payloads /path/to/macula-hebrew.tsv
```
