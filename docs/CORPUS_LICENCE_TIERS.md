# Corpus Licence Tiers & Rights

CrispFolio separates downloadable texts, dictionaries, and models into strict licence tiers so you always know what terms apply before downloading or exporting a resource.

---

## 1. The Three Tiers

| Tier | Covered Licences | Availability | Notes |
|---|---|---|---|
| **Tier A (Store-Safe)** | Public Domain, CC0, permissive attribution licences (`CC BY`, `MIT`, `BSD`, `Apache-2.0`, `MPL-2.0`), or separately cleared equivalents | Available in **all** builds, including App Store builds | Requires preserving attribution and source notices |
| **Tier B (Optional Open)** | Open share-alike, copyleft, or noncommercial licences (`CC BY-SA`, `CC BY-NC`, `CC BY-NC-SA`, `GPL`, `LGPL`, `AGPL`, `ODbL`) | Available in **full open builds** (web, desktop, CLI) only; never bundled in App Store builds | Never a blanket commercial or model-training grant; each edition keeps its own licence and notices |
| **Excluded** | No-Derivatives (`ND`), research-only, commercial-only, or unresolved rights | Not redistributed in CrispFolio’s catalogue | You may still import your own local files privately with `folio import` |

---

## 2. How CrispFolio Enforces Licences

- **Download & Store Gates:** The app catalogue exposes Tier A and Tier B filters explicitly. Store builds (`--dart-define=FOLIO_STORE_BUILD=true`) restrict both the catalogue and `.folio-layer` overlay imports strictly to Tier A resources.
- **Stand-Off Overlay Isolation:** When you attach a `.folio-layer` annotation overlay (for example, a `CC-BY-SA-4.0` syntax module over a Public Domain base text), CrispFolio keeps the overlay in a separate file with its own licence and attribution and displays both licences on every query result.
- **Private Local Imports:** Texts you import yourself (`folio import my_file.txt`) stay private on your device and are never uploaded or added to the public catalogue. Specify `--licence=<SPDX>` and `--attribution="..."` if you plan to export or share them.
- **Checking an Edition’s Rights:**
  - In the Reader App: open any book’s **Edition information** sheet.
  - On the CLI: run `folio texts` (lists every installed edition’s SPDX licence), `folio usage <text>`, or `folio dossier --text=<text>`.

For per-edition provenance, original source URLs, and rights audits, see [SOURCES.md](SOURCES.md), [LEXICON_SOURCES.md](LEXICON_SOURCES.md), and [HISTORY.md](HISTORY.md).
