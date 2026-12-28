"""Pin and filter Tatoeba's 2026-12-26 exports. Python 3.10+, standard library.

python3 tool/arabic_tatoeba.py EXPORT_CACHE STAGE
dart run tool/arabic_tatoeba.dart STAGE

Tatoeba rotates the same URLs weekly. Only these eight byte streams are
accepted. Preserve STAGE/sources alongside the finished packs so the second
command also works offline, even after the upstream URLs change.
"""

import argparse
import bz2
from collections import Counter
import gzip
from hashlib import sha256
import json
from pathlib import Path
import re
from urllib.request import urlopen


BASE = "https://downloads.tatoeba.org/exports/per_language/"
PIN = {
    "ara-deu_links": "36e7c5487d4f5266b0afaa80d12fec91fbfd5988e57d9c291ff3278e193de959",
    "ara-eng_links": "096f80a3fa280c33dcf998022c4252667f6a26c2d63dd77dfe9875678d1ce2f4",
    "ara_sentences_CC0": "8537d5cce4e878b588d9124f9bf26582c98002681accbcaf69c3927ed43c8364",
    "ara_sentences_detailed": "2c0211c0e56bfa29f25de470bc23583b295948fcc0410b3988ae9f6c9aa9cef2",
    "deu_sentences_CC0": "df8c16713e5715a0e1343bc1195004463e7facee08863d3cd709cbf123a74587",
    "deu_sentences_detailed": "57e5e7353e4844aaf79472662fa58ac6854fa14a1d7d9f274ae54b7ecb4f5d1b",
    "eng_sentences_CC0": "5f618742ccf2485934b2f56573d6b4f61bc7a6ccc6e87e0c12ddb6a47f554cfa",
    "eng_sentences_detailed": "5f86db739866d0b2950a3fe91bf8d1070843f5c1f9eaf8378eeb84c8877782f4",
}
BY = "CC-BY-2.0-FR"
CC0 = "CC0-1.0"
ARABIC = re.compile(r"[\u0621-\u063a\u0641-\u064a\u0671]")
LATIN = re.compile(r"[A-Za-zÄÖÜäöüß]")


def verify(cache):
    cache.mkdir(parents=True, exist_ok=True)
    records = []
    for stem, digest in PIN.items():
        path = cache / f"{stem}.tsv.bz2"
        url = f"{BASE}{stem[:3]}/{path.name}"
        if path.exists():
            data = path.read_bytes()
        else:
            with urlopen(url, timeout=180) as response:
                data = response.read()
        if sha256(data).hexdigest() != digest:
            raise SystemExit(f"{path.name} changed. Use the pinned cache or staged pair files.")
        if not path.exists():
            path.write_bytes(data)
        records.append({"url": url, "sha256": digest})
    return records


def rows(cache, stem):
    with bz2.open(cache / f"{stem}.tsv.bz2", "rt", encoding="utf-8") as stream:
        for line in stream:
            yield line.rstrip("\n").split("\t")


def sentences(cache, language, needed):
    cc0 = {int(row[0]): row[2] for row in rows(cache, f"{language}_sentences_CC0")
           if row[1] == language and int(row[0]) in needed}
    selected = {}
    letters = ARABIC if language == "ara" else LATIN
    for row in rows(cache, f"{language}_sentences_detailed"):
        sid = int(row[0])
        if sid not in needed or len(row) != 6 or row[1] != language:
            continue
        text, author = row[2:4]
        if (len(text) > 240 or not 2 <= len(text.split()) <= 35
                or not letters.search(text) or author.strip() in ("", r"\N")):
            continue
        # Apply the CC0 designation only to the same sentence text.
        licence = CC0 if cc0.get(sid) == text else BY
        selected[sid] = [*row, licence]
    return selected


def make_pairs(cache, out, language, code):
    links = sorted({(int(a), int(b)) for a, b in rows(cache, f"ara-{language}_links")})
    needed = {sid for pair in links for sid in pair}
    arabic = sentences(cache, "ara", needed)
    other = sentences(cache, language, needed)
    # Take one direct translation per Arabic sentence, ordered by numeric IDs.
    oriented = sorted((a, b) if a in arabic else (b, a) for a, b in links)
    pairs = {}
    for a, b in oriented:
        if a in arabic and b in other:
            pairs.setdefault(a, b)
            if len(pairs) == 20000:
                break
    if not pairs:
        raise ValueError(f"No usable Arabic-{code} pairs")
    data = "".join("\t".join(arabic[a] + other[b]) + "\n"
                   for a, b in pairs.items()).encode("utf-8")
    target = out / f"tatoeba-ar-{code}.tsv.gz"
    with gzip.GzipFile(target, "wb", mtime=0) as stream:
        stream.write(data)
    return {
        "file": target.name, "pairs": len(pairs), "input_links": len(links),
        "arabic": Counter(arabic[a][6] for a in pairs),
        "translation": Counter(other[b][6] for b in pairs.values()),
        "sha256_tsv": sha256(data).hexdigest(),
        "sha256_gz": sha256(target.read_bytes()).hexdigest(),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", type=Path)
    parser.add_argument("stage", type=Path)
    args = parser.parse_args()
    out = args.stage / "sources" / "tatoeba-2026-12-26"
    out.mkdir(parents=True, exist_ok=True)
    manifest = {
        "source": "https://tatoeba.org/en/downloads", "export": "2026-12-26",
        "attribution": "Tatoeba contributors. Credit each sentence to its named contributor.",
        "sentence_url": "https://tatoeba.org/en/sentences/show/{id}",
        "terms": {BY: "https://creativecommons.org/licenses/by/2.0/fr/",
                  CC0: "https://creativecommons.org/publicdomain/zero/1.0/"},
        "changes": "Selected direct links with authors on both sides. Text unchanged. No audio.",
        "format": "UTF-8 TSV, no header. Arabic, then linked sentence, seven fields each.",
        "fields_per_sentence": ["id", "language", "text", "username", "created", "modified", "licence"],
        "inputs": verify(args.cache),
        "outputs": [make_pairs(args.cache, out, lang, code)
                    for lang, code in (("deu", "de"), ("eng", "en"))],
    }
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(manifest["outputs"], indent=2))


if __name__ == "__main__":
    main()
