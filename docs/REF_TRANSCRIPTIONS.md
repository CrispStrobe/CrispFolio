# MED-43/44 — ReF text-only diplomatic excerpts (2026-12-28)

The [Referenzkorpus Frühneuhochdeutsch access and licence page](https://linguistics.rub.de/ref/access/index.html) explicitly grants CC BY-SA 4.0; the [source edition descriptions](https://linguistics.rub.de/ref/corpus/details.html) provide author, holdings, manuscript/print, dialect, corpus extent and official diplomatic reading-text PDF links. Cite Klaus-Peter Wegera, Hans-Joachim Solms, Ulrike Demske, Stefanie Dipper (2021), Referenzkorpus Frühneuhochdeutsch (1350–1650), ISLRN 918-968-828-554-7. Export version 1.0.1. All entries Tier B, never store-safe.

The Zenodo XML archive returned 403 during direct acquisition; do not retry an access-denied endpoint. The separately published official PDF reading-text exports are **born-digital scholarly transcriptions**, not reconstructed OCR or scans. Only their text is converted and published, using pinned BSD-licensed pypdf 6.21.4. No PDF or folio images uploaded. A Poppler comparison found the same 7,587 source reference blocks, first/last references and duplicate counts across all 17 documents, but glyph spacing differs; preserve PDF source SHA-256, extracted TEI SHA-256 and source metadata. Five private-use characters are retained as source glyphs, not guessed replacements. Document scope is the actual export, generally shorter than the corpus extent in metadata (e.g. Seuse through 090v,27, not 132r,25; Tauler through 014vb,13, not the catalogue's later extent). Reader labels explicitly say excerpt. No gold normalization or linguistic annotation is implied. Every reference block retains its original source label; repeated labels (41) are disambiguated by occurrence suffix without dropping any content. These are source reference blocks, not necessarily single manuscript lines.

| Ref | Attributed author | Work | Actual first – last | Blocks |
| --- | --- | --- | --- | ---: |
| [F004](https://linguistics.rub.de/ref/corpus/details.html#F004) | Johann von Neumarkt | Gebetbuch Johannes von Neumarkt | F004-042v,02 – F004-046v,18 | 170 |
| [F005](https://linguistics.rub.de/ref/corpus/details.html#F005) | Eberhard Mardach | Sendbrief von wahrer Andacht | F005-099va,19 – F005-100ra,40 | 87 |
| [F014](https://linguistics.rub.de/ref/corpus/details.html#F014) | Heinrich Vigilis von Weißenburg | Traktat von geistlicher Einkehr | F014-151r,01 – F014-155v,14 | 221 |
| [F032](https://linguistics.rub.de/ref/corpus/details.html#F032) | Stephan Fridolin | Der geistliche Mai | F032-001r,01 – F032-161r,03 | 986 |
| [F061](https://linguistics.rub.de/ref/corpus/details.html#F061) | Matthias Faber | Probstein Oder Censur deß Lutherischen Tractätls | F061-001r,01 – F061-018v,03 | 720 |
| [F064](https://linguistics.rub.de/ref/corpus/details.html#F064) | Rulman Merswin | Gottesfreund vom Oberland | F064-001r,01 – F064-027r,02 | 908 |
| [F065](https://linguistics.rub.de/ref/corpus/details.html#F065) | Heinrich Seuse | Büchlein der ewigen Weisheit | F065-082v,01 – F065-090v,27 | 297 |
| [F071](https://linguistics.rub.de/ref/corpus/details.html#F071) | Johannes Pauli | Predigten | F071-001r,01 – F071-007r,11 | 316 |
| [F079](https://linguistics.rub.de/ref/corpus/details.html#F079) | Thomas Murner | Von Doctor Martin Luters leere und predigen | F079-001,01 – F079-013,25 | 334 |
| [F080](https://linguistics.rub.de/ref/corpus/details.html#F080) | Martin Bucer | Martin Butzers Predig | F080-001r,01 – F080-011v,27 | 668 |
| [F089](https://linguistics.rub.de/ref/corpus/details.html#F089) | Nikolaus Schulmeister | Passionstraktet | F089-002r,01 – F089-009v,02 | 310 |
| [F091](https://linguistics.rub.de/ref/corpus/details.html#F091) | Hans Immer | Evangelienbuch | F091-001r,01 – F091-008v,21 | 430 |
| [F145](https://linguistics.rub.de/ref/corpus/details.html#F145) | Eitelhans Langenmantel | Ain Kurtzer anzeyg, wie Do. Martin Luther [...] | F145-001r,01 – F145-002v,12 | 90 |
| [F259](https://linguistics.rub.de/ref/corpus/details.html#F259) | Anonymous | Altdeutsche Predigten | F259-001ra,01 – F259-004va,26 | 598 |
| [F268](https://linguistics.rub.de/ref/corpus/details.html#F268) | Johannes Tauler | Sermon und Historia | F268-008ra,01 – F268-014vb,13 | 977 |
| [F271](https://linguistics.rub.de/ref/corpus/details.html#F271) | Martin Luther | Predigt | F271-002r,01 – F271-007v,11 | 279 |
| [F274](https://linguistics.rub.de/ref/corpus/details.html#F274) | Paul Bachmann | Martinus luther Wy es eyn man sey [...] | F274-002,01 – F274-008,10 | 196 |


Remaining important holds: ReM M340 Tauler W2 (Vienna Cod. 2744; the official linked diplomatic reading PDF did not return valid PDF; ReM TEI archive at [Zenodo 13982324](https://zenodo.org/records/13982324) also returned 403 in this environment). ReF corpus XML/linguistic annotation remains desirable, but not acquired. For Zwingli, the [Online Library of Liberty](https://oll.libertyfund.org/titles/zwingli-selected-works-of-huldrich-zwingli) official EPUB download succeeded even though live HTML was unavailable locally. See [Zwingli edition audit](Zwingli_OLL.md). German Böckel 1847 edition is a separate candidate; verify transcription rights before acquisition. UZH edition redistribution remains to be cleared. Scotus/Scotists, Ockham/nominalists and Henry of Ghent remain priority lanes from the author expansion.

Publication: 17 audited PDFs, 17 text-only TEI variants, 7,587 reference blocks; no raw PDF or images mirrored. One shared publication job (with the five Zwingli selections), leased commits and independent immutable read-back, reader disabled until the receipt is complete. Tests exercise source identity, rights, metadata spanning PDF pages, duplicate reference handling and actual reader import. Keep CI minimal; no separate data-only test job.

Verified publication: [run 52401187399](https://github.com/CrispStrobe/CrispFolio/actions/runs/52401187399), [immutable HF revision 094226faa55a86aa9bd9499e5a6a690be80343a8](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/094226faa55a86aa9bd9499e5a6a690be80343a8), receipt `audit/medieval_d701d4d464add7fc557d7d3f7d34988d843a3683dfe5c439450959bd41a8d6b0.json`. All 17 payloads verified against the audited source and converted TEI checksums in the successful publication run.
