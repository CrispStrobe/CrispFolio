# Preparing a critical edition

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Can a reader reconstruct the decision at each locus?** Work on a copy. Choose one variation unit, record the supporting and dissenting witnesses and separate the transmitted wording from conjecture. After export, check sigla, reading order, notes and right-to-left passages in the intended renderer. Archive the editable apparatus as well as the publication.

For this task the main CLI command is `folio publish` and the corresponding MCP tool is `publish_critical_edition`. Check [prerequisites and example IDs](README.md) before running the examples.

## Authoring & publishing 4-stream critical editions (`folio annotate-apparatus`, `folio publish`, `folio export`)
Combine four synchronized streams — *apparatus criticus*, *apparatus fontium*, *apparatus testimoniorum*, and *commentary* — via `folio annotate-apparatus` or the **Add apparatus entry** dialog in the reader study pane, then publish to:
- **Standalone HTML5 Web Edition** (`--format=web-edition`): interactive zero-dependency reader with toggleable apparatus streams, diplomatic/normalized view, **Witness Reconstruction switcher** (displaying each manuscript’s full reconstructed text per passage), optional side-by-side translation, live search across witness text and apparatus, and an embedded midpoint-rooted vector **SVG stemma** with PAUP* `CI`/`RI` diagnostics.
- **Typst** (`--format=typst`): print-ready source with line numbers, RTL support, Conspectus Siglorum, and multi-stream footnotes.
- **LaTeX `reledmac`** (`--format=reledmac`): compilable XeLaTeX/LuaLaTeX source with `\Afootnote`–`\Dfootnote`.

```sh
folio annotate-apparatus my-ed --stream=criticus --passage=1.1 --token=2 --body="fecit" --witnesses="B C"
folio publish my-ed --translation=my-trans --format=web-edition > edition.html
folio export my-ed --format=typst --out=edition.typ
folio export my-ed --format=reledmac --out=edition.tex
```
