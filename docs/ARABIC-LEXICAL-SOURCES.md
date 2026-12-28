# Compact Arabic lexical sources — AR-LEX-17/19

The separately downloadable sources are distributed under their own reviewed licences, not the application licence. The immutable [Hugging Face release](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/0b2ad5b01ab5dd178c84e247390c7f6e3467f865/lexical/v2) preserves the original notices and per-file SHA-256 manifests. The existing ordinary `arabic-chainbank` and CC BY-SA `arabic-wordnet` (OMW v2) article packs remain separate; this is not a relicensing of them.

| Compact source | Actual source terms | Snapshot | Pack size | Pack SHA-256 |
|---|---|---|---:|---|
| Arabic ChainBank 1.3 | [CC BY 4.0 data, MIT scripts](https://github.com/CAMeL-Lab/ArabicChainBank/blob/d41ab8a7bbb7b9573c3000c7aee7ecc177c6a5a5/README.md#license); data credited to Marzouk, Krouna and Habash, derived from Camel Morph MSA | `d41ab8a7bbb7b9573c3000c7aee7ecc177c6a5a5` | 11,431,578 | `081ac156a6a75f924384b8ab18acfe0ab773bb4cfcd5b331fe3e0904071a7018` |
| Arabic WordNet 4.1 | [CC BY 4.0](https://github.com/Salah-Sal/arabic-wordnet-v4/blob/3d244b30a0e4a8807bc7509cac32342ad5a4e86d/LICENSE); [NOTICE](https://github.com/Salah-Sal/arabic-wordnet-v4/blob/3d244b30a0e4a8807bc7509cac32342ad5a4e86d/NOTICE) plus complete OEWN and Princeton WordNet notices | `3d244b30a0e4a8807bc7509cac32342ad5a4e86d` | 85,847,961 | `aa980ebb005636c19c03fc5d4a814744e925ee1c90383381acc688f8ad8e11f1` |

Both are Tier A external downloads, not app-store-DRM bundles. ChainBank's 38,883 entries and 63,026 directed edges represent derivation, not an assertion that all roots/derivatives share a sense. WordNet's 184,238 senses and 120,630 synsets retain source IDs/ILI, and its AI-assisted definitions are unreviewed. 35,483 synthetic or translated examples were deliberately withheld from the attested example field.

## Desktop use

```sh
folio get arabic-chainbank-v1.3 arabic-wordnet-v4.1
folio compact-define غفر arabic-chainbank-v1.3 --field root --limit 20 --json
folio compact-define عقل arabic-wordnet-v4.1 --field lemma --limit 20 --json
```

Files are installed under `$FOLIO_HOME/lexical/v2/` (default `~/.crispfolio`). The installer stages and validates every file, including the source metadata and complete companion notices, before making the folder available. Lookup never downloads: it verifies the installed content, opens the file-backed compact reader, and returns source-scoped exact/folded matches. Root is a distinct field. WordNet does not supply root evidence.

## Verified receipts

- [One publication workflow](https://github.com/CrispStrobe/CrispFolio/actions/runs/52401911961) rebuilt the two packs and verified the downloaded remote bytes at the pinned dataset commit. 666 native C++ query comparisons and 192 additional Dart/native query comparisons (including seven-record paginated reassembly) passed.
- Both actual desktop `folio get` installations from HF succeeded; all 13 files were byte-identical to the independently reproduced local stage. Offline query of the installed ChainBank `استغفر` returned `ٱِسْتَغْفَر` and WordNet `عقل` returned seven senses.
- Normal local Dart suite: 476 core tests, seven lexical-asset/installer tests and six existing command/dictionary regression tests, all passed. No new runtime dependency or extra CI job.
- CrispNLP's [explicit maṣdar candidate lane](https://github.com/CrispStrobe/CrispNLP/commit/93c520b111c3b2fa18a267b4ab3527dc0f887796) checks exact vocalized parents, roots and actual class edges. It does not claim independent correctness or canonical maṣdars for every class-labelled noun.

## Open work

Reuse the existing lookup and word-details UI with paginated, source-scoped compact records. Implement streaming native/browser storage and download/remove controls, expose generated principal forms and maṣdar candidates from ABI 4 where supported, test on mobile and web; do not make a second competing dictionary page or require a network connection after install. Add independently licensed source-anchored example sentences, verify classical Arabic coverage and review definitions/maṣdar labels independently. Full Flutter/device validation is still required.
