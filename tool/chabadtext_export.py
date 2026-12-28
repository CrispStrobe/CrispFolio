"""Prepare titles and validate an authorized MediaWiki export offline.

python tool/chabadtext_export.py titles
python tool/chabadtext_export.py verify export.xml --work torat-chaim

Only digests and revision pointers leave the validator. Declared identity and
revision checks do not prove authenticity or give permission to redistribute.
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
from urllib.parse import urlsplit
import xml.etree.ElementTree as ET

REQUEST = Path(__file__).with_name("chabadtext_request.json")
MAX_BYTES = 64 * 1024 * 1024


def select(manifest, work=None):
    rows = [manifest["policy"]]
    groups = [g for g in manifest["groups"] if work is None or g["id"] == work]
    if not groups:
        raise ValueError("unregistered work")
    for group in groups:
        if any(not p["title"].startswith(group["title"] + "/") for p in group["pages"]):
            raise ValueError("unexpected work prefix")
        rows.extend([group, *group["indexes"], *group["pages"]])
    selected = {}
    seen = set()
    for row in rows:
        title, rid = row["title"], row["oldid"]
        if not title.strip() or title.splitlines() != [title] or title in selected:
            raise ValueError("invalid or duplicate title")
        if type(rid) is not int or rid <= 0 or rid in seen:
            raise ValueError("invalid or duplicate revision")
        selected[title] = rid
        seen.add(rid)
    return selected


def verify(raw, required):
    if len(raw) > MAX_BYTES or b"\x00" in raw or re.search(br"<!\s*(DOCTYPE|ENTITY)", raw, re.I):
        raise ValueError("unsupported XML")
    root = ET.fromstring(raw.decode("utf-8-sig"))
    if not re.fullmatch(r"\{https?://www.mediawiki.org/xml/export-0\.\d+/\}mediawiki", root.tag):
        raise ValueError("expected a MediaWiki export")
    ns = root.tag.split("}")[0] + "}"
    base = urlsplit(root.findtext(f"{ns}siteinfo/{ns}base", ""))
    if base.scheme != "https" or base.netloc != "text.chabadpedia.com":
        raise ValueError("wrong site")
    pages = {}
    for page in root.findall(ns+"page"):
        name = page.findtext(ns+"title")
        if name not in required or name in pages or page.find(ns+"redirect") is not None:
            raise ValueError("unknown, duplicate or redirected title")
        revisions = page.findall(ns+"revision")
        matches = [r for r in revisions if r.findtext(ns+"id") == str(required[name])]
        if len(matches) != 1:
            raise ValueError("missing or repeated revision")
        text = matches[0].find(ns+"text")
        if text is None or text.get("deleted") is not None or not (text.text or "").strip():
            raise ValueError("unavailable revision text")
        pages[name] = dict(oldid=required[name], sha256=sha256(text.text.encode()).hexdigest())
    if pages.keys() != required.keys():
        raise ValueError("incomplete export")
    return dict(status="requires-rights-and-source-review", pages=pages)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["titles", "verify"])
    parser.add_argument("file", type=Path, nargs="?")
    parser.add_argument("--work")
    args = parser.parse_args()
    titles = select(json.loads(REQUEST.read_bytes()), args.work)
    if args.action == "titles":
        print("\n".join(titles))
    elif not args.file:
        parser.error("verify needs a local export")
    else:
        with args.file.open("rb") as stream:
            print(json.dumps(verify(stream.read(MAX_BYTES + 1), titles), ensure_ascii=False, indent=2))
