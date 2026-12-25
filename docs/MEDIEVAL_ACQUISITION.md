# Medieval facsimile acquisition — first implementation

See [MEDIEVAL_SOURCES.md](MEDIEVAL_SOURCES.md) for licence audit and task scope.

## Current collection (2026-12-25)

The curated [witness registry](../app/assets/medieval_sources.json) holds 29 records:
12 rights-cleared digital objects (1,620 manifest canvases), 11 pending, and 6
restricted. Counts include covers, fragments and a virtual reconstruction; these
are not 1,620 independent text pages or 12 separate works. No modern edition gap is
asserted without separate research.

The source browser is under Library → Browse → Medieval manuscripts and early
prints. Search by author/title/shelfmark, include unresolved discovery records by
turning off the rights-cleared filter, and open permitted IIIF scans with navigation,
zoom, canvas identifier and attribution. This is a remote facsimile reader, not
yet a local installed text or a complete critical edition. Source links remain
available for pending/restricted records; no image requests from this viewer for
those records. The registry stores the hash and rights of a live manifest snapshot;
the client rechecks rights, identity, canvas count and trusted URLs on opening.

The initial batch includes:

* Marsilius of Inghen (Ansbach Ms. lat. 62, II–III), Peter Lombard (1500), Scotus
  (Clm 8717), an anonymous commentary in Clm 13501 (folio 13), and a Bernard
  miscellany, all explicitly PDM in MDZ's manifest.
* Aldobrandinus de Tuscanella, two Creed sermons in a fragment, F-7nce.
  The current Fragmentarium manifest identifies the text (2026-10-12); compare
  the older unidentified description and do not claim that it is the actual copy
  used by Cusanus. A direct download of all three canvases succeeded.
* Fragmentarium witnesses of Mayronis, anonymous commentary, Bonaventure,
  and a reconstruction. F-boxn is CC BY 4.0; retain attribution. The
  remaining approved fragments specify Public Domain Mark. 
* Leipzig Deutsche Fragmente 86a, Eckhart's Von zweierlei Wegen and another
  unidentified text. Fragmentarium's manifest specifies PDM, and
  [Leipzig's open digitization policy](https://www.ub.uni-leipzig.de/en/research-library/open-digitization-policy)
  permits unrestricted reuse. Its manifest validated, but the live image service
  returned HTTP 503 during the acquisition attempt; do not claim locally acquired scans.

Actual source rights are more restrictive than some metadata: MDZ Peter Auriol and
Angles prints carry NoC-NC image rights; Vatican Palatine manuscripts assert
Vatican image copyright without a permissive licence. The BnF fragment is linked
only pending reconciliation of the holding institution's terms. External image
hosts and multi-sequence or unsupported manifests stay pending until reviewed.
The Basel 1565 Cusanus edition and Cod. Cus. 21 remain discovery targets.

## Acquire offline

Use only reviewed registry entries. Run the following from the repository root:

```sh
python3 tool/medieval_acquire.py                                     # validate
python3 tool/medieval_acquire.py --audit --out medieval-local         # manifests, no images
python3 tool/medieval_acquire.py --id ald-fragment --all-pages --out medieval-local
python3 tool/medieval_acquire.py --id bsb00106067 --start 7 --download 1
```

The downloader refuses unreviewed sources, missing/changed rights, restrictive
nested rights, redirects, untrusted hosts, duplicate/missing canvases, and
unreviewed painting image shapes. It downloads provider-declared originals,
limits response sizes, checks JPEG media type/magic, throttles requests, writes
atomically, and records checksums, source, image licence, credit and exact canvas
IDs. Reruns skip matching images using receipts. Raw manifests and images stay on
the requesting machine; no implicit public mirror. A manifest checksum change is
recorded; identity, licence and canvas count must still agree. The receipt is
a local acquisition record, not a licence for any other asset. Use provider
[MDZ DaFo](https://www.digitale-sammlungen.de/en/download-options) bulk delivery
rather than aggressive sequential image requests for hundreds of full-resolution
pages. Do not copy raw metadata without separate permission.

Run unit tests:

```sh
PYTHONPATH=tool python3 -m unittest discover -s tool -p 'test_medieval_acquire.py' -v
cd app && flutter test test/medieval_sources_test.dart
```

## Task progress

* MED-01: initial image rights registry, validator and blocked-case tests.
  General per-layer catalogue/text/annotation evidence remains open.
* MED-02: MDZ and Fragmentarium live manifests and local acquisitions; SBB/Frankfurt
  adapters still open.
* MED-03: GW/ISTC links and a GW/ISTC cross-reference for Peter Lombard; no
  bulk restrictive catalogue import. Structured export requests still open.
* MED-05/06: first Sentences and Aldobrandinus witnesses; edition/recension
  research and systematic expansion still open.
* MED-07/08: first source relation evidence for Aldobrandinus/Cusanus and
  Leipzig Eckhart witness discovery; no asserted direct quotation or complete
  source graph.
* MED-09: online facsimile viewer pilot, not the full TEI transcription workflow.
* MED-04, MED-10–12 and exhaustive acquisitions: open. Expand authority crosswalk,
  editorial-status research, dashboard, quality benchmarking and distributable
  offline packs only once specific asset rights and storage are settled.

No images are committed to Git. The app streams permitted facsimiles on request;
bulk offline acquisition, transcription, alignment and release are distinct tasks.
