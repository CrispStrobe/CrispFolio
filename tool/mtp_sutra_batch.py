#!/usr/bin/env python3
"""Build a local Tier B verification batch from the pinned SARIT Yoga TEI."""
import argparse
import json
from pathlib import Path
import re

from mtp_verify import check, validate

Q = "{http://www.tei-c.org/ns/1.0}"
XML_ID = "{http://www.w3.org/XML/1998/namespace}id"


def passages(root):
    body = root.find(Q+"text/"+Q+"body")
    seen = set()
    for quote in body.iter(Q+"quote"):
        anchor = quote.get(XML_ID, "")
        match = re.fullmatch(r"pātañjalayogaśāstra\.sū\.(\d+\.\d+)\.?", anchor.strip())
        if not match:
            continue
        check(match[1] not in seen, "Duplicate canonical reference " + match[1])
        seen.add(match[1])
        p = quote.find(Q+"p")
        check(p is not None and len(quote) == 1 and len(p) == 1 and p[0].tag == Q+"label"
              and not (p[0].tail or "").strip(), "Unexpected TEI structure at " + anchor)
        check(" ".join((p[0].text or "").split()) == "[YS " + match[1] + "]",
              "Mismatched TEI reference at " + anchor)
        yield dict(anchor=anchor, text=" ".join((p.text or "").split()))


def build(path, target):
    from mirror_mtp_sarit import REGISTRY, record, validate as validate_tei
    entry, = [e for e in json.loads(REGISTRY.read_bytes())["works"]
              if e["file"] == "patanjalayogasastra.xml"]
    root = validate_tei(entry, path.read_bytes())
    variant = record(entry)["variants"]
    meta = {k: variant[k] for k in ("id", "work", "language", "script", "source_url",
                                    "tier", "licence", "credit", "sha256")}
    meta.update(kind="original", cleared=True, rights_url="https://creativecommons.org/licenses/by-sa/3.0/",
                changes="Selected base-text quotations, removed reference labels and normalized spaces")
    batch = dict(schema=1, source=meta, target=target, sentences=list(passages(root)))
    validate(batch)
    return batch


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("tei", type=Path)
    cli.add_argument("--target", default="en")
    args = cli.parse_args()
    print(json.dumps(build(args.tei, args.target), ensure_ascii=False, indent=2))
