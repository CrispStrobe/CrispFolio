# Radak on Nach: exact live Sefaria witnesses (2026-12-29)

The 21 stale bulk exports identified in [OTZAR_NEXT](OTZAR_NEXT.md)
all carry an unknown licence. **Do not redistribute the bulk-export bytes.**
Instead, each full work was requested from the documented Sefaria v3 API
using the exact Hebrew version `Radak on Nach`, with missing-segment fill
disabled. Each version record and response explicitly grant public domain,
identify the exact version, and supply the source link; the source index has
the expected Radak author topic and chapter/verse/paragraph schema. No
fallback warnings, alternate versions or partial references are allowed.

All 21 live text arrays matched the corresponding stale export's complete
nested arrays exactly. These comparisons are provenance/deduplication
evidence, not a basis for relicensing the stale files. Each payload is
constructed exclusively from the live response text. The stale export digest,
live text digest, exact source URL and source schema are recorded in the
registry and the acquisition audit. The historical source has not been
independently proofread or certified complete.

- 21 Tier A Hebrew witnesses (nine historical/major-prophetic book volumes and twelve
  Minor Prophets, counting Samuel and Kings as two volumes each).
- 4,879,696 normalized payload bytes and 494,756 Hebrew-script words.
- 14,650 passages verified against the actual reader builder without shifted
  references or dropped text-bearing source cells.
- Source index supplies an explicit many-to-one chapter/verse address mapping;
  no semantic alignment or cross-edition verse correspondence is asserted.

The strict whole-work API mode is separate from the existing named-subtree
mode. It rejects partial responses, ambiguous versions, warning/fallback,
licence/identity drift and altered source array digests. Both modes are tested.

The [publication registry](../tool/otzar_radak_editions.json) and
[acquisition audit](../tool/otzar_radak_audit.json) are staged for a single
free-tier publication job **after** the previous OTZ batch's publication
receipt, to avoid interrupting its queued run. Activate reader offers only
after the new immutable HF receipt and readback. The original Radak bulk
exports remain withheld.
