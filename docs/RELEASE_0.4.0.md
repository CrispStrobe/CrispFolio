# CrispFolio 0.4.0

[Open the reader](https://crispstrobe.github.io/CrispFolio/) · [Compare the Vulgate and Luther at Genesis 1:1](https://crispstrobe.github.io/CrispFolio/#/read/vulgata,luther/GEN.1.1)

## Web performance & offline PWA

- **Smaller initial web bundles:** `main.dart.js` reduced from `30.26 MiB` to **`11.68 MiB`** (`−61.4%`), `main.dart.wasm` from `22.39 MiB` to **`11.98 MiB`** (`−46.5%`), and `worker.js` from `4.61 MiB` to **`2.59 MiB`** (`−43.9%`) by deferring optional workbench pages, CLI/DH commands, Latin morphology tables, philosophical terminology, Judaica commentary indexes, Chabad note tables, ALCorpus cited ranges, and patristic citation tables on web.
- **Selective runtime PWA precaching:** Service-worker installation detects WasmGC support and precaches only the active browser runtime (`−73%` to `−77%` executable precache download and storage quota).
- **Smoother reading & browsing:** Virtualized grouped collections, phrase lists, and side-by-side reader rendering paths; persistent reading sessions, favorites, and managed download queue across targets.

## Study, alignment & sources

- **Related passages v3 & Semitic alignment:** Cross-language related passages in reader, CLI, and MCP with the verified MIT `meaning-semitic` GGUF aligner, cross-script dialogue turn alignment, and 8 publisher-verified private Quran translation imports.
- **Arabic & Latin morphology:** Released worker Arabic ranking separating lexical class from neural POS, improved Arabic word study with vocalized root grouping and native reading caching, deferred Latin morphology/dependency analysis, and coordinated-object ranking.
- **OCR quality & historical editions:** Lazy OCR quality score triage and filtering in Collections, 70 reviewed EIW readings, 191 pinned Tier B TEI editions, and the layout-repaired Munich 1520 *Dux neutrorum* review edition.

## Installation

The browser reader can reopen installed texts offline after the initial download. Use the archive for your platform for a native installation, or the CLI archive for the `folio` command-line reader and MCP server. Verify downloads against the published SHA-256 checksums.

Both macOS app archives include universal Intel and Apple Silicon binaries; CLI archives are architecture-specific. Android packages use a development signing key (back up your library before switching signing keys). The iOS archive requires signing before installation, and macOS builds are not notarized. Store variants restrict the catalogue to store-eligible licences.
