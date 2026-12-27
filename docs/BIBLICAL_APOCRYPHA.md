# Biblical apocrypha and pseudepigrapha — BIB-06/07 pilot

## Source and licence audit

Online Critical Pseudepigrapha, Ian W. Scott and Ken M. Penner (eds.),
[repository revision 95da2588](https://github.com/OnlineCriticalPseudepigrapha/Online-Critical-Pseudepigrapha/tree/95da2588e0bf9caaf3dce924ecd55d187c139f49).
The [licence statement](https://github.com/OnlineCriticalPseudepigrapha/Online-Critical-Pseudepigrapha/blob/95da2588e0bf9caaf3dce924ecd55d187c139f49/README.md#-license) gives its digital text editions CC BY 4.0, separately from GPL software. We do not vendor or use that software.

The pinned source tree has **70 top-level XML files**, not the README's older
count of 39. There are 68 OCP legacy book-format documents (387 versions,
519 declared witness/edition entries) and two TEI documents. Some files
duplicate material, and some versions have mixed-language witnesses. These
are counts of files, versions and declarations, not unique ancient works or
manuscripts. All downloaded files were checked against the Git tree blob IDs
before the inventory was made. The inventory includes SHA-256, full witness
bibliographies, version indexes, languages, and explicit allow/hold decisions.

- `tool/ocp_inventory.json`: metadata audit, **not** a release of all texts.
- `tool/ocp_editions.json`: 21 approved historical witness selections whose
  underlying print editions are historical public-domain editions, with the
  OCP digital encoding credited under CC BY 4.0. Named editors and printed
  edition references are preserved. No automated year-only clearance.
- `tool/ocp_receipt.json`: byte counts, pack SHA-256, token and passage counts
  and warnings from the offline replay.

Do not infer redistribution rights for a modern third-party source from OCP's
repository-wide statement. Unclear rights, source-less editions, unreviewed
drafts, newly generated/unattributed OCP translations, and unproofread OCR are
held. In particular:

- `ApDan_TEI.xml` separately declares CC BY-NC 4.0 (possible Tier B), but
  identifies a commercial Logos resource. Confirm the upstream grant first.
- `DeathJos.xml` expressly labels the transcription an unreviewed draft.
- 5/6 Ezra Bensly versions identify unproofread OCR; not in this high-quality batch.
- 1 Enoch, Jubilees, 2–3 Baruch, 4 Ezra and other recensions may contain modern
  critical editions or mixed rights. Review each witness before expanding.
- Do not upload complete mixed-rights source XML to our mirror. Only the
  selected witness packs and evidence metadata are distributable in this batch.

## Reader and search

The ordinary catalogue now offers 21 `ocp.*` downloads using the same builder
as the CLI/reader. They are Tier A **downloadable** packs. The catalogue
checks the pinned original bytes before parsing, then selects the exact
version and witness siglum rather than assuming option 0 is the critical text.
A same-language reviewed alternative may be represented as a reading
annotation; its words are not injected into the base concordance. Unattested
units and explicit empty readings are distinguished.

References are the OCP source division path plus unit identifier, e.g.
`1.2:u3`. These are **plain**, not artificially mapped Bible verses. Keep
different recensions and translations separate, including the two Abraham
recensions and the Syriac/English Mingana versions. The English James
Lament of Seila is a parallel from *Biblical Antiquities*, not an exact
translation of the selected manuscript excerpt. No automatic universal-canon
classification, morphology, critical reconstruction, or cross-edition
verse alignment is claimed. The approved batch has no reviewed additional
same-language variant witnesses; variant logic is tested with a small
synthetic multi-witness case. Future BIB-06/07 work includes verified actual
apparatus data, tradition-specific canon classification and a dedicated
apocrypha collection view; BIB-09 covers cross-corpus concordances.

## Reproducible offline pack verification

Use the repository's ordinary Dart toolchain and dependency cache:

```sh
python tool/fetch_ocp.py /tmp/ocp-source
dart run packages/folio_tools/tool/ocp_packs.dart \
  tool/ocp_editions.json /tmp/ocp-source /tmp/ocp-packs
cmp tool/ocp_receipt.json /tmp/ocp-packs/receipt.json
python tool/publish_ocp.py /tmp/ocp-packs
dart test packages/folio_import/test/ocp_test.dart
PYTHONPATH=tool python -B -m unittest discover -s tool -p test_ocp.py
```

The fetch is explicit and verifies SHA-256; once the files are available,
pack building is offline. All 21 packs were built twice, including
through the actual catalogue with an offline fetch callback. Reopened
pack digests and receipts matched: **77,084 tokens, 6,470 passages,
6,470 source annotations, 1,208,638 compressed bytes**, no importer warnings.

To mirror the batch, run `python tool/publish_ocp.py /tmp/ocp-packs --upload`
with a write-authorized Hugging Face account/token and the project's existing
`huggingface_hub` dependency. The tool verifies the receipt, bytes and pack
headers, uses one parent-guarded commit in the new `packs/ocp/v1/` folder,
refuses partial collisions, and verifies all downloads at the resulting
revision. It does not change shared manifests, other corpora or older reader
pins. A successful mirror can be pinned after verification; the on-demand
catalogue needs no mirror to work. No new GitHub workflow is required.

Initial direct HF publication attempts were rejected by the connector
(payload size, then write authorization); no remote upload was verified.
