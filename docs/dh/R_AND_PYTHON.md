# R and Python exchange

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Can the external analysis recover the original counts?** First export a CSV table with stable row IDs. In R or Python check the number of rows, missing values and one total before plotting. The optional local bridge is useful for repeated queries. Use a temporary token and exclude it from notebooks and archives.

For this task the main CLI command is `folio appendix` and the corresponding MCP tool is `methods_appendix`. Check [prerequisites and example IDs](README.md) before running the examples.

## Check a static table first

After [importing the sample](../RESEARCH.md#try-a-complete-study), run the export from the repository root.

```sh
folio research --recipe=@docs/research/study.json --table=pos > pos.csv
```

```python
import csv

with open("pos.csv", encoding="utf-8", newline="") as stream:
    rows = list(csv.DictReader(stream))
assert [int(r["count"]) for r in rows if r["ref"] == "A.1" and r["value"] == "NOUN"] == [3]
```

```r
pos <- read.csv("pos.csv", fileEncoding = "UTF-8")
stopifnot(identical(as.integer(subset(pos, ref == "A.1" & value == "NOUN")$count), 3L))
```

The three nouns are *matre*, *puer* and *historias*. The table alone suffices for this check.

## Live loopback data bridge (`folio serve-data`)
Set the same temporary `FOLIO_DATA_TOKEN` in the server and client environments if using authentication. Keep its value out of saved scripts. Start a local (`127.0.0.1`), read-only HTTP server so R or Python notebooks can query your installed library directly without exporting intermediate CSV files:

```sh
folio serve-data --port=7420
```

| Option / Endpoint | Details |
|---|---|
| `--port` *(default `7420`)* | Local TCP port (`127.0.0.1` loopback only — never binds to external network interfaces) |
| `--token` *(or `FOLIO_DATA_TOKEN`)* | Optional bearer token checked via `Authorization: Bearer <token>` or `?token=...` |
| `/health`, `/texts` | Server health check and installed corpus inventory |
| `/dfm`, `/keyness`, `/concordance`, `/reuse`, `/sketch`, `/appendix` | Read-only JSON/CSV endpoints mirroring the corresponding `folio` commands |
| `/client.R`, `/client.py` | Ready-to-source helper clients (`folio_quanteda_dfm()`, `folio_keyness()`, `folio_reuse()` in R; `FolioClient.dfm_dataframe()`, `FolioClient.keyness()` in Python) |

The server accepts read-only requests on the local interface. Generate the clients in a working directory using the same build as the server. Review the files before loading them.

```sh
folio appendix lab-target --format=r-client > crispfolio.R
folio appendix lab-target --format=python-client > crispfolio.py
```

```r
source("crispfolio.R")
dfm <- folio_dfm(text = "lab-target", unit = "lemma", weighting = "raw")
```

```python
from crispfolio import FolioClient

client = FolioClient()
print(client.dfm_csv(text="lab-target", unit="lemma", weighting="raw"))
```

For the two demonstration passages together, the raw lemma matrix contains two occurrences of *puer*. The Python CSV client uses the standard library. For a pandas table use `dfm_dataframe` with the same arguments. Stop the server after the session.

## Zenodo-ready Methods Appendix (`folio appendix`)
Generate a self-contained publication bundle recording every pack’s exact SHA-256 digest, licence/tier, attribution, provisional OCR notices, and `.folio` pipeline script:

| Parameter (`folio appendix`) | Default | Description |
|---|---|---|
| `text` *(required)* | — | Text ID(s), `all`, or `scope:<name>` |
| `--title` | `CrispFolio Reproducible Methods Appendix` | Heading for the generated appendix |
| `--script` | *(none)* | Optional `.folio` pipeline script to embed verbatim (`@file` supported) |
| `--format` | `markdown` | `markdown`, `zenodo` (Zenodo metadata JSON), `json`, `r-client`, or `python-client` |
| `--base_url` | `http://127.0.0.1:7420` | Base loopback URL embedded when generating `r-client` or `python-client` |

```sh
folio appendix vul,aug,thom --title="Patristic Reuse Study" --script=@study.folio --format=markdown > METHODS.md
folio appendix vul,aug,thom --format=zenodo > zenodo.json
folio appendix vul,aug,thom --format=r-client > crispfolio.R
folio appendix vul,aug,thom --format=python-client > crispfolio.py
```

In the Reader App, tap the **Methods Appendix** button in **Workbench Console** (`</>`) to copy the full Markdown appendix in one tap.

## Cross-linked visual brushing & OCR uncertainty warnings
- **Cross-linked brushing:** In **Statistics**, tapping any term in **Correspondence Analysis (2D)**, **Keywords ($G^2$)**, or **Word cloud** opens the **Brushed** term bar linking directly to inline **GDEX KWIC** (tap any line to jump straight into the **Reader**), **Word Sketch**, **Trends**, and **Full search**.
- **OCR uncertainty warnings:** Whenever an analyzed subcorpus includes provisional or flagged OCR packs, `folio textometry`, `folio keyness`, `folio matrix`, and `folio reuse` emit an `ocr_warning` summary, and **Statistics** and **Text reuse** display an inline caution banner.
