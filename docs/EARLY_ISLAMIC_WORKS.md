# Early Islamic Works acquisition

The live listing pages (https://islamicworks.vercel.app/) and embedded Quran coverage data were downloaded on 2026-12-29. The advertised JSONL manifest and files returned HTTP 404. The public listing metadata is CC BY 4.0, with credit and per-record canonical page URLs. No images, third-party translations or third-party Arabic text are copied by the metadata importer. The upstream lists may be updated independently, so each publication records actual counts, source hashes and derived payload hashes.

Local snapshot: 455 authors, 1,219 works, 1,881 Quran manuscripts, 298 other manuscripts and 200 objects (4,053 total). Of 1,732 coverage rows, 1,679 satisfy the counted precision and writing-exercise filter. All 6,236 verses have at least one counted witness. These are catalogue range assertions, not diplomatic readings or proof of the age of a written passage. Source dating fields are preserved separately.

Four cleaned OpenITI Arabic texts were fetched at RELEASE cfc4157a3cf2054c0888f133970a4eaa3e22e58c and byte/hash checked. Licensed CC BY-NC-SA 4.0 with OpenITI attribution, optional Tier B. The al-Aṣl edition Beirut 2012 is marked as checked against print by the source annotator, al-Umm Dār al-Maʿrifa 1393 AH and Ġarīb al-ḥadīṯ Beirut 1396 AH have unverified collation, and the al-Rassī print edition is unconfirmed. Keep the four upstream source pins and page markers. No implicit training or commercial rights.

`python tool/mirror_eiw.py --cache eiw --output eiw/prepared` builds an attributed snapshot; `python tool/eiw_query.py eiw/prepared --verse 4:171 --year 700` and `--coverage` query the data (date bounds, script, material and region). `--search`, `--kind`, `--author`, `--attestation`, `--relationships` expose the catalogue and reviewed candidate relationships. Coverage does not count bound-only, uncertain, disallowed precision or writing exercise records; overlapping intervals count a witness only once.

## Implemented acquisition and reader paths

- Four original OpenITI sources total 25,669,053 bytes and 2,769,836 source-reported tokens. Preserve original structure and page markers. Reader offers remain optional Tier B, and source URLs are pinned to the checked release.
- The complete compressed Tier A catalogue, including the checksum receipt and searchable reader TSV, is committed in `tool/eiw_catalogue_snapshot/`. The importer checks declared listing totals when present, as well as duplicate stable IDs, verse inventory and manuscript IDs. `tool/eiw_openiti_candidates.py` enumerates 799 OpenITI leads for 795 EIW works, representing 524 OpenITI work URIs. The candidate registry in `tool/eiw_openiti_candidates.json.gz` flags 270 links to Ibn al-Nadīm's Fihrist and seven links to Nawādir al-maḫṭūṭāt; these may be bibliographic, quotation or collection attestations, not surviving complete works. No candidate is automatically licensed, matched or ingested.
- The reviewable reconciliation receipt records three reviewed work aliases, 17 candidate work matches and 1,199 unresolved EIW works (unresolved does not imply absent from CrispFolio). Thirty authors have candidate matches.
- The Quran/tafsir reader menu opens an offline witness explorer with sūra/āya, date bounds, script, material and holding region filters, coverage charts and direct source links. Of 1,732 coverage rows, 1,679 are counted; witnesses whose latest date is at most 700 CE cover 5,484 verses from 42 witnesses. The material evidence panel contains 154 candidate verse references to 97 objects, separate from manuscript counts. There is no inference of diplomatic readings from coverage.
- The historical edition supplement contains Muir (1894) abridged Constitution of Medina (14 paragraphs), Lane-Poole (1882) Farewell Sermon selection (7 paragraphs), Redhouse (1881) Bānat Suʿād (58 verses), and the separately licensed Arabic OpenITI poem recension (58 lines). Historical English editions are public domain; Arabic is CC BY-NC-SA 4.0 (Tier B). The alignment pairs 57 verse references with unmatched Arabic extra-3 and English 43 retained. Not an exact bilingual text for the two abridged documents. Keep source dates and attribution in `tool/eiw_translations/receipt.json`.
- Leiden University Libraries Or. 298, attributed CC BY 4.0, was downloaded independently and verified: 434,814,734 bytes, 252 PDF scans, SHA-256 `261244e8032ea3ac824618abbc6684e9207229897ee9e0b4d9622412b18f8af8`. It is a facsimile, not a vetted e-text. The manuscript relationship registry preserves candidate chapter/passage references and unresolved facsimile permissions for other witnesses.

## Reproduction and publication

`python tool/eiw_openiti_candidates.py tool/eiw_catalogue_snapshot/work.jsonl.gz candidates.json` regenerates the source candidate registry. `PYTHONPATH=tool python -m unittest tool/test_eiw.py` checks range counting, source identity ambiguity and (if cached) actual catalogue counts.

The reader and publisher use the same reviewed metadata under
`tool/eiw_catalogue_snapshot/`. Run `PYTHONPATH=tool python -m unittest test_eiw`
before publication. The offline checks verify all eight files against their
receipt, unique IDs, all 6,236 verses and reproducible evidence links. To
review a refresh, generate it separately and compare IDs, ranges and credit
before replacing that directory and the reader assets together.

The [first publication](https://github.com/CrispStrobe/CrispFolio/actions/runs/52414825730)
verified 21 payloads. The four Arabic downloads match their original source
hashes at [revision 4948707a](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/4948707af39b4c7b667b7c354fc3004e37c656d8).
Each reader entry credits the original edition. The catalogue at that revision
came from a fresh crawl and has 4,052 records. Compared with the bundled
4,053-record index it lacks `schoyen-ms-2980-quran` and differs on nine other
Quran manuscript records and one work. The second publication below now provides the complete reviewed snapshot.

Track the [historical translations and Leiden scan](https://github.com/CrispStrobe/CrispFolio/actions/runs/52415934654)
separately. Outstanding checks are in [the plan](../PLAN.md#early-islamic-works).

## Second reviewed Arabic e-text batch

Eleven additional OpenITI primary/cleaned versions were independently downloaded
from the same immutable release. Their headers, source metadata, beginnings and
endings were checked for work identity; both the actual text and upstream version
YAML are SHA-256 pinned. The batch contains 185,564 source-reported tokens in
1,781,453 bytes, with 1,234 page markers. The edition-specific registry
`tool/eiw_reviewed_editions.json` lists each print/source edition, attestation,
licence and review caveats; six rejected/deferred or already-present leads are
recorded separately. No independent print collation is claimed. In particular
the electronic Zaydiyya collections have unresolved print pagination and the
al-Ǧāḥiẓ witness retains source lacunae.

OpenITI's [licence and citation guidance](https://openiti.org/documentation/)
and [copyright policy](https://openiti.org/docs/Copyright_Questions.html)
support reuse of the cleaned historical text under CC BY-NC-SA 4.0, with
source-version identifiers and attribution. All new offers are optional Tier B;
no commercial-training or app-store eligibility. The already-present direct
ALCorpus al-Kindī text keeps its original licence; no duplicate is added.

The original supplemental run failed before uploading the four text variants
because the Wikimedia PDF returned HTTP 403. The new combined publisher defaults
to **e-text only**, with no download or upload of the 435 MB scan. The verified
facsimile source link remains available; later image mirroring should use separate
storage. One publication job now includes the reviewed frozen metadata snapshot,
the eleven new Arabic sources and the four checked historical reading variants.
The publisher verifies the immutable source and metadata hashes before commit,
takes a parent-revision lease, and verifies all public payloads after upload.

## Verified second publication

[Publication run 52462029903](https://github.com/CrispStrobe/CrispFolio/actions/runs/52462029903)
succeeded. Its public immutable
[HF revision 124ccde4](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/124ccde40b3fb6f51571eed526ebfb6fefcdcbf5)
contains 83 verified payloads, including the 4,053-record reviewed catalogue
under `catalog/early-islamic-works/6af21622af23d773/`, 15 original Arabic
OpenITI texts, four historical variants (CSV and original TSV), and the poem
alignment. A separate public-download check reproduced all 48 digests for
the nine frozen metadata files, 22 new Arabic text/version metadata files and
17 supplement files (2,625,099 bytes). The four initial Arabic texts were also
independently verified at their original immutable revision. All 20 reader
offers now use the verified HF revision, including the catalogue index, with
unchanged byte and SHA guards. No PDF was included. Six offline Python tests
passed; the live-source-only test was skipped because no fresh crawl was needed.
Dart catalogue files were formatted, not tested in a complete Flutter build.


## Third reviewed Arabic e-text batch and reader integration

Fifty-five further cleaned primary Arabic witnesses (287,523 source-reported
tokens, 2,973,576 bytes, 1,397 page markers) were checked against the pinned
OpenITI RELEASE: 32 by al-Hādī ilā l-Ḥaqq Yaḥyā, 22 by al-Qāsim al-Rassī,
and one surviving fragment by al-Ǧāḥiẓ. Two leads with ambiguous identities
were withheld. No exact digest or source URI duplication was found against the
previously checked HF catalogue. Electronic collection editions, fragments,
extracts and individual chapters remain explicitly labelled; independent
print collation has not been performed. All are optional CC BY-NC-SA 4.0
Tier B, not app-store vendored. The reviewed registry records the source
edition, text and metadata checksums and extent caveats for every witness.

The catalogue generator (`python tool/generate_eiw_catalogue.py --check`)
checks its reviewed manifest against an immutable HF revision and the verified
prefix hashes; unverified mirrors are never substituted. The 55 new offers initially used checked upstream release URLs; they
now use byte-verified immutable HF URLs.

The Bānat Suʿād reader now recognizes the two explicitly identified source
recensions and navigates the 57 source-paired verse addresses in both
directions. The Arabic extra-3 and English 43 are explicit gaps, not positional
matches. Duplicate addresses, missing addresses or changed source editions
disable the mapping; automatic redivision and sentence refinement are not
used for this pair. Tests import the actual historical TSVs. Full Flutter
device and accessibility checks remain outstanding.

[Third publication run 52464302436](https://github.com/CrispStrobe/CrispFolio/actions/runs/52464302436)
succeeded. The publisher verified all 303 public payloads at
[HF revision b7d72852](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/b7d72852c06d0a4909cdd723cf2bb2a4304a8fba).
A separate unauthenticated download check reproduced all 110 new text and
version-metadata digests (3,034,973 bytes). There are now 70 Arabic OpenITI source editions (3,242,923 source-reported
tokens), four historical reading variants, and one catalogue offer: 75 reader
offers with immutable HF pins. The 66 generated reviewed Arabic offers use
the new immutable revision; other previously verified reader pins remain valid.
No facsimile or paid job was included. Local checks passed: 27 parallel-reader
tests (two optional skips), 50 core alignment and identity tests, seven Python
tests (one live-source skip), catalogue import of all 66 reviewed editions,
and direct app-store-build exclusion of EIW OpenITI witnesses.
