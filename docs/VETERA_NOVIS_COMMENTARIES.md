# Vetera Novis Greek commentary review (VN-01–04)

Reviewed 2026-12-28 against the [public library](https://veteranovis.org/library)
and the per-work source/rights declarations. The 21 entry set includes
Porphyry's *Isagoge* and Alexander's *De anima cum Mantissa*, which are not
strict lemma commentaries. Nineteen entries have an explicit outgoing
commentary relationship. The inventory is
[`tool/vn_commentary_inventory.json`](../tool/vn_commentary_inventory.json):
it records the edition, language-specific licence, attribution, local edition
IDs (including three proposed IDs), completeness, source-declared section
coverage, and publication status.

## Greek edition delta

* All 21 entries have an existing Greek witness in CrispFolio (nine corrected
  Vetera Novis mirrors, the other twelve in First1K Greek; the two halves of
  Hayduck's Metaphysics are currently one First1K volume). Work coverage is not
  the same as parity with a newly corrected transcription.
* Verified all nine mirrored Greek payloads at HF revision
  `ddcb4899a1c22bb6ebe4d3b75502f6021de8b0d2` against their checked-in
  byte counts and SHA-256 digests. Eight are CC BY-SA 4.0 (Tier B) and the
  Pasquali Proclus is CC BY 4.0 (Tier A).
* The twelve newer Greek variants cite First1K Greek CC BY-SA 4.0 corrected
  against the print. The new full-text automated export was blocked under
  the site access policy. Do **not** harvest page content to work around that
  restriction. Seek an operator-authorized export; continue to keep the
  public work links available in the reader.
* As an independent, licensed edition improvement, prepared two exact
  partitions of First1K's combined Hayduck CAG I (1891) TEI at
  `7d1ceb0a8849a07f79705836bd573917432bd173`. Books 1–5 are Alexander of
  Aphrodisias; 6–14 are Pseudo-Alexander (traditionally Michael of Ephesus).
  The XML licence is CC BY-SA 4.0. No correction to the Greek is claimed.
  The source chapter elements, page/line marks and bibliographic header
  are unchanged; a revision note records the selection. The original
  combined edition remains available.

## English

The site declares its own new translations CC BY 4.0 independently of the
Greek source's CC BY-SA. These declarations alone do not authorize an automated
export contrary to the access restriction. Do not copy the copyrighted modern
Ancient Commentators on Aristotle translations. Porphyry's Owen (1853)
translation is already in CrispFolio.

For Proclus, the VN declaration credits Thomas Taylor (1804) **and**
bracketed supplements by Vetera Novis. Do not treat the combined VN product
as unambiguously public domain. Instead use the independently newly typed
Taylor historical text of *Works of Plato* V (1804), pp. 641–720, from
[Plato Scroll](https://plato-scroll.com/s/taylor-plato-notes-2/).
The publisher [identifies the newly typed historical edition](https://plato-scroll.com/about)
and offers a plain text download. Taylor died in 1835; the selection
contains no modern supplements or other dialogues and retains the 121
referenced historical notes. It is an extract witness, not a complete
translation of Pasquali's Greek (1908).

## Publication gate

`tool/prepare_vn_commentaries.py` prepares three TEI files with pinned input
digests. `tool/vn_commentary_editions.json` is the locally validated receipt.
`tool/publish_vn_commentaries.py` publishes them and the two audit records
atomically, checks the immutable commit bytes, and never overwrites divergent
or partially present files. The one narrow publication job is
[available here](https://github.com/CrispStrobe/CrispFolio/actions/workflows/vn-commentary-publish.yml).
The three proposed local IDs must not be advertised as HF reader entries before
the immutable HF revision is verified. The [paired commentary release](VETERA-COMMENTARIES.md) has its own source register and verified files.

## Commentary links

The inventory includes 531 source-declared section-to-locus references (19
commentary entries; 11 primary works). Source-local section IDs, canonical
loci and full ranges remain separate. `tool/generate_vn_links.py` validates
and generates the in-app index. The current reader finds intersecting
Bekker/Stephanus **columns**, not token-level matches, on the explicit Greek
primary edition IDs. The source link opens the original section. When
installed, the paired witnesses also open locally after an exact section
check. Of 531 references, 518 match section IDs in both language exports.
The 13 references to Michael on *Ethics* V remain source links.
Work-level related titles use existing local editions, in both directions;
they are not translations or replacements for the primary text. There are
no guessed ranges for sections with no explicit source relation. The
references are source-declared, not independently verified against the
lemmas, and links cannot imply that First1K or an earlier snapshot has the
same paragraph boundaries. A starter [Taylor alignment receipt](../tool/vn_taylor_alignment.json)
records 13 agent-reviewed excerpt correspondences with actual imported
Greek and English references and both source digests, including explicitly
unmatched Greek chapters 5 and 13. It is not a verified translation memory
or a word-level alignment. Full bilingual alignment of the new English
editions and independent checking of the source reference metadata remain open.
