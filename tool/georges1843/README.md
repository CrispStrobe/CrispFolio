# Georges 1843 · Latin → German

[Import the TEI sample](../../app/assets/georges-1843-sample.xml) with headword language Latin. The 22 entries contain selected excerpts, including vocabulary for Genesis 1 and John 1. The numbering shown in the reader follows the selected excerpts. The print dictionary contains further senses, citations and examples.

Karl Ernst Georges, *Lateinisch-deutsches Handwörterbuch*, Leipzig 1843. ETH-Bibliothek Zürich, Rar 45845, [DOI 10.3931/e-rara-102286](https://doi.org/10.3931/e-rara-102286). [Volume I](https://www.e-rara.ch/zut/content/titleinfo/28179890) and [volume II](https://www.e-rara.ch/zut/content/titleinfo/28180910) carry [Public Domain Mark 1.0](https://creativecommons.org/publicdomain/mark/1.0/).

The selection was transcribed visually from the ETH scans. Search keys remove quantity marks and homograph numbers. For *coelum (caelum)* the variant *caelum* is the lookup key. The source label is retained in `entry/@n`. The two entries for *creo* separate the verb from the personal name. The paired entries for *dido*, *lutum* and *verbero* exercise three more cases. Each XML entry has a column reference, IIIF canvas in `corresp` and an image URL with an approximate pixel region in `facs`. Coordinates refer to the specific downloaded derivative in [images.json](images.json). Most are 1000 pixels wide. Column 989 uses a 1000 × 1900 crop. The OCR helped locate columns only.

## Reproduce the checks

From the repository root, run `python3 tool/georges1843/test_sample.py` for the offline tests. To include the image and manifest checks, download the source files separately into a new local directory.

```sh
export ETH_SOURCES="$(mktemp -d)"
python3 - <<'PY'
import json
import os
from pathlib import Path
import subprocess

folder = Path(os.environ["ETH_SOURCES"])
urls = {k: v["url"] for k, v in json.loads(Path("tool/georges1843/images.json").read_bytes()).items()}
for volume in ("28179890", "28180910"):
    urls[volume + ".html"] = "https://www.e-rara.ch/zut/content/titleinfo/" + volume
    urls[volume + ".json"] = "https://www.e-rara.ch/i3f/v20/" + volume + "/manifest"
for name, url in urls.items():
    subprocess.run(["curl", "-fsSL", "--retry", "2", url, "-o", folder / name], check=True)
PY
python3 tool/georges1843/test_sample.py
```

These checks verify image identity, page mapping and internal consistency. Independent textual collation remains open. Check the original scan before changing a digest if a derivative is regenerated.
