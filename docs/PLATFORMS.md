# Choosing an interface

The reader, command line and Model Context Protocol (MCP) server share a set of operations. Their libraries, input methods and native dependencies differ. For a first visit use the [web exercises](TRY_IT.md). For a batch analysis use [the CLI](GETTING_STARTED.md). For programmatic access see the [shared registry](COMMAND_INDEX.md).

| Task | Web / PWA | Desktop reader | Android / iOS | CLI | MCP |
|---|---|---|---|---|---|
| Read, compare and search installed texts | Reader | Reader | Reader | `read`, `search` | `read_passage`, `search_text` |
| Inspect an edition's lemmas and morphology | Study pane | Study pane | Study pane | `word` | `analyse_word` |
| Predict a passage with CrispNLP | Selected Greek, Latin and Arabic models | Desktop helper | Check the build before planning a class | `nlp` with helper | No direct `nlp` tool |
| Transcribe scans | Tesseract.js for print | Native models if installed | Native support depends on bundle and memory | `transcribe` | No direct `transcribe` tool |
| Repeat a JSON study | Statistics, where available | Statistics | Check availability on device | `research` | `corpus_research` |
| Run a local executable on a treebank | Use exported files | Use the CLI | Use exported files | `tag-external` | No direct equivalent |
| Install a downloadable resource | Texts or model controls | Texts or model controls | Catalogue varies by distribution | `get` | Install separately in the server library |

## Before moving a project

- A web installation uses site storage in one browser profile. A saved link identifies a passage. It does not transfer downloads or private annotations.
- The CLI and local MCP server use the same library when started with the same user and `FOLIO_HOME`. Run `folio texts` and compare with `list_texts`. Export private work before moving or clearing a library.
- Check [licence tiers](CORPUS_LICENCE_TIERS.md) separately from device support. A model's presence in a catalogue does not guarantee that a device has enough memory.
- For a reproducible study, compare edition revisions, overlays and model IDs before comparing counts. See [model requirements](MODELS.md), [native OCR](LOCAL_OCR.md) and [privacy](PRIVACY.md).

The device-dependent entries are planning guidance. Consult the [device checklists](PLAN.md) before relying on a particular mobile build.
