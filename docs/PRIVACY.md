# Working with private or restricted sources

Read the [web application's privacy notice](../app/web/privacy.html) and the [licence guidance](CORPUS_LICENCE_TIERS.md). The following notes describe research workflows. A decision to process material locally is separate from permission to publish it.

| Operation | Data flow |
|---|---|
| Import, local search and installed on-device models | The library and results remain in the relevant browser profile or device storage during local processing. |
| Load the web app, download packs or fetch IIIF pages | The host receives requests for those assets and normal network metadata. A remote image URL can identify a manuscript. |
| Browser OCR on an image file | The worker fetches its own runtime and language files. The local recognition path processes the image in the tab. |
| External dictionary or translation | A Wörterbuchnetz lookup sends the query to Trier. A translation provider receives the selected text and may receive surrounding context. |
| Remote two-pass OCR | This is a separate opt-in workflow. Consider image rights before transmitting a page. |
| Local MCP server | Tool calls run against the server library. Returned passages and metadata reach the client, which may forward them to a remote model. Some tools can write changes. |
| Export, publish or submit feedback | Inspect excerpts, notes, identifiers, alignments, file paths and embedded images before sharing. |

## A practical check

For restricted material, start with a short public substitute. Identify which edition, model and service each step uses. Run `folio usage EDITION_ID` with your own ID for the recorded usage information. Check any separate licence agreement. For a local-only study use local dictionaries and models and avoid remote services and connected assistants.

Keep backups of original files and personal annotations outside browser site storage. Clearing a browser profile can remove its library. Removing a local copy does not withdraw material previously sent elsewhere. See [MCP configuration](MCP_SERVER.md) and [reporting problems](TESTING.md).
