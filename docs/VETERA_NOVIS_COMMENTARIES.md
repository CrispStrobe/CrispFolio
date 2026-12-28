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

## Greek edition delta and publication reconciliation

* All 21 entries have an older Greek witness (nine Vetera Novis mirrors,
  twelve First1K Greek entries). The concurrent [20-pair release](VETERA-COMMENTARIES.md)
  already published 12 new Greek and 20 new English TEIs at HF revision
  `d251dcac5ef948d13eeb98cd08a8b87f946ce2c0`, with eight unchanged Greek
  reuses at their old pins. Independently downloaded all 40 from **these HF
  release pins**, checked each byte count, SHA-256, TEI source, section and
  paragraph metrics. All 4,023 section identifiers in each language match.
* The remaining 21st entry, Michael of Ephesus on *Ethics* V, has a complete
  First1K CC BY-SA 4.0 Greek edition (`tlg4034.tlg006.1st1K-grc1`) in the
  reader, but is absent from the paired release. Its corrected Greek and
  77-section English VN witnesses await an operator-authorized export. No
  automated upstream full-text export was performed in this review after
  access was blocked. Do not circumvent that restriction.
* The independently prepared Hayduck CAG I (1891) First1K partitions (books
  1–5 Alexander; 6–14 Pseudo-Alexander) preserve header, page and line marks.
  They duplicate the scope of the published corrected witnesses; defer their
  publication rather than add redundant Greek payloads. Original combined
  First1K remains available.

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

## Publication and rights gates

The existing immutable 20-pair HF receipt remains unchanged. The Taylor
paired export is source-declared public domain but explicitly credits modern
bracketed supplements; that declaration does not separately establish the
licence of the additions. The reader offer of this single English witness
is held pending clarification (Greek and other 19 English witnesses remain
available). The HF historical receipt still describes the source declaration;
its catalogue rights status needs a follow-up correction before this composite
is offered again. Do not treat it as exclusively historical translation or gold.

`tool/prepare_vn_commentaries.py` prepares three independent TEI files with
pinned input digests. `tool/vn_commentary_editions.json` is the locally
validated receipt. The one independent publication attempt failed at an
upstream HTTP 503; no HF upload was verified. The redundant job is retired
rather than consuming more CI. The independent all-historical Taylor extract
is still a useful future addition. Do not advertise a new reader ID before
immutable HF publication verification.

## Commentary links

The inventory includes 531 source-declared section-to-locus references (19
commentary entries; 11 primary works). Source-local section IDs, canonical
loci and full ranges remain separate. The independent HF verification
receipt `tool/vn_local_link_receipt.json` records that 518 links have an exact
section in both pinned languages; 13 are Michael *Ethics V*, external only.
In the reader, source-declared Bekker/Stephanus column intersections open the
upstream section or download/open the corresponding local witness with the
exact `section-N` ID, respecting store rights. Of the 518 Greek links, 350
also expose an English link; the 168 Proclus links are Greek-only during the
Taylor hold. Reverse navigation uses only the exact pinned local edition and
section ID, not text similarity. Work-level related titles use existing local
editions in both directions. No inferred lemma alignments or guessed ranges
are claimed. A starter [Taylor alignment receipt](../tool/vn_taylor_alignment.json)
records 13 agent-reviewed excerpt correspondences with actual imported
Greek and English references and both source digests, including explicitly
unmatched Greek chapters 5 and 13. It is not a verified translation memory
or a word-level alignment. Independent checking of lemma relations and
sentence/word-level alignment remains open.
