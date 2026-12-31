"""Reproduce the reviewed noncommercial reading witnesses without credentials."""
import argparse
import hashlib
import html
import json
from pathlib import Path
import re
import urllib.request


def git_id(raw):
    return hashlib.sha1(f"blob {len(raw)}\0".encode() + raw).hexdigest()


def extract(meta, raw):
    if (meta["tier"], meta["licence"]) != ("B", "CC-BY-NC-4.0"):
        raise ValueError("Unexpected digital licence")
    if git_id(raw) != meta["source_blob"]:
        raise ValueError("Unreviewed source blob")
    page = raw.decode("utf8")
    if "<dd>CC BY-NC 4.0</dd>" not in page or meta["scan_reference"] not in page:
        raise ValueError("Changed rights or scan reference")
    sections = re.findall(r'<section class="blk" id="s(\d+)">(.*?)</section>', page, re.S)
    local = meta.get("numbering", "global") == "section-local"
    last, rows, heads = 0, [], []
    seen = set()
    for section, block in sections:
        if int(section) != len(heads) + 1:
            raise ValueError(f"Unexpected section {section}")
        titles = re.findall(r'<(?:h2|p class="sub")>(.*?)</(?:h2|p)>', block, re.S)
        heading = html.unescape(" · ".join(titles))
        if "<" in heading:
            raise ValueError("Unexpected markup in heading")
        heads.append({"section": section, "heading": heading})
        for n, value in re.findall(
            r'<div class="ln(?: hyph)?" id="l(\d+(?:\.\d+)?)"><a class="num(?: ghost)?" href="#l\1">\1</a>'
            r'<span class="t">(.*?)</span></div>', block, re.S
        ):
            text = html.unescape(value.replace('<span class="hy">-</span>', '-'))
            # Line labels are strings. For example, 62.10 must not become 62.1.
            identity = (section, n)
            if identity in seen or (not local and (not n.isdecimal() or int(n) <= last)):
                raise ValueError(f"Bad reference {identity}")
            seen.add(identity)
            if not text.strip() or any(c in text for c in "<\t\r\n"):
                raise ValueError(f"Invalid source line {n}: {text[:50]}")
            if not local:
                last = int(n)
            rows.append(f"{section}.{n}\t{text}\n")
    if len(rows) != meta["lines"] or len(rows) != page.count('<span class="t">'):
        raise ValueError("Incomplete witness")
    return "".join(rows).encode(), heads


def encoded(data):
    return (json.dumps(data, ensure_ascii=False, indent=2) + "\n").encode()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("--cache", type=Path, help="Local HTML files named <id>.html")
    args = parser.parse_args()
    registry = Path(__file__).with_name("learning_readers.json")
    for meta in json.loads(registry.read_text(encoding="utf8")):
        if args.cache:
            raw = (args.cache / (meta["id"] + ".html")).read_bytes()
        else:
            url = meta["source"].replace("github.com/", "raw.githubusercontent.com/").replace("/blob/", "/")
            with urllib.request.urlopen(url, timeout=60) as response:
                raw = response.read(1_000_001)
        payload, heads = extract(meta, raw)
        if (len(payload), hashlib.sha256(payload).hexdigest(), len(heads)) != (
            meta["tsv_bytes"], meta["tsv_sha256"], meta["sections"]
        ) or hashlib.sha256(encoded(heads)).hexdigest() != meta["headings_sha256"]:
            raise ValueError("Extraction differs from reviewed data")
        folder = args.out / meta["id"]
        folder.mkdir(parents=True, exist_ok=True)
        for name, data in [("readings.tsv", payload), ("headings.json", encoded(heads)),
                           ("source.json", encoded(meta))]:
            (folder / name).write_bytes(data)
        print(meta["id"], meta["lines"], len(heads), len(payload))


if __name__ == "__main__":
    main()
