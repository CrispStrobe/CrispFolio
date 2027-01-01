#!/usr/bin/env python3
"""Audit exact draft-path TEI metadata and body coverage without admitting it.

A nonempty body does not establish a correct author, edition, completeness or
a public-domain transcription. Retain all holds until source-specific review.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import re
from urllib.parse import quote
from lxml import etree
from build_dataset_index import (HF, DATASET, dataset_rows, fetch, reader_rows,
                                 additional_reader_rows, reader_gap_ledger)

NS = {"t": "http://www.tei-c.org/ns/1.0"}


def labels(root, xpath):
    nodes = root.xpath(xpath, namespaces=NS)
    return [{"text": " ".join(" ".join(n.itertext()).split()), "type": n.get("type"),
             "role": n.get("role"), "ref": n.get("ref")} for n in nodes]


def describe(data):
    parser = etree.XMLParser(resolve_entities=False, no_network=True, load_dtd=False, recover=False)
    root = etree.fromstring(data, parser)
    if root.getroottree().docinfo.doctype:
        raise ValueError("unexpected doctype")
    body = root.xpath(".//t:body", namespaces=NS)
    return {
        "titles": labels(root, ".//t:titleStmt/t:title"),
        "authors": labels(root, ".//t:titleStmt/t:author"),
        "editors": labels(root, ".//t:titleStmt/t:editor"),
        "responsibilities": labels(root, ".//t:titleStmt/t:respStmt"),
        "source_titles": labels(root, ".//t:sourceDesc//t:title"),
        "source_authors": labels(root, ".//t:sourceDesc//t:author"),
        "source_editors": labels(root, ".//t:sourceDesc//t:editor"),
        "source_dates": labels(root, ".//t:sourceDesc//t:date"),
        "body_nonspace_characters": sum(len(re.sub(r"\s+", "", frag))
                                       for b in body for frag in b.itertext()),
        "body_divisions": sum(len(b.xpath(".//t:div", namespaces=NS)) for b in body),
        "body_pages": sum(len(b.xpath(".//t:pb", namespaces=NS)) for b in body),
        "revision_status": root.xpath("string(.//t:revisionDesc/@status)", namespaces=NS),
    }


def audit(revision, v):
    result = {"path": v["path"], "author": v["author"], "work": v["work"],
              "source": v["source"], "sha256": v["sha256"]}
    try:
        data = fetch(f"{HF}/datasets/{DATASET}/resolve/{revision}/{quote(v['path'], safe='/')}")
        if len(data) != v["bytes"] or hashlib.sha256(data).hexdigest() != v["sha256"]:
            raise ValueError("manifest integrity failure")
        result.update(describe(data), integrity_verified=True)
    except (OSError, ValueError, etree.XMLSyntaxError) as err:
        result.update(hold=str(err)[:300], integrity_verified=False)
    return result


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--revision", required=True)
    cli.add_argument("--out", type=Path, default=Path("unedited-tei-audit.json"))
    args = cli.parse_args()
    if not re.fullmatch(r"[a-f0-9]{40}", args.revision):
        cli.error("full immutable revision required")
    authors, works, sources, variants = (dataset_rows(args.revision, table) for table in
                                         ("authors", "works", "sources", "variants"))
    reader = reader_rows(Path(__file__).resolve().parents[1] / "packages/folio_import/lib/src/works")
    reader.extend(additional_reader_rows(authors, works, sources, variants, reader, args.revision))
    ledger = reader_gap_ledger(authors, works, sources, variants, reader)
    held = {r["path"] for r in ledger if r["status"] == "unedited-metadata-review"}
    by_path = {v["path"]: v for v in variants}
    with ThreadPoolExecutor(max_workers=4) as executor:
        rows = list(executor.map(lambda path: audit(args.revision, by_path[path]), sorted(held)))
    for row in rows:
        print(json.dumps(row, ensure_ascii=False), flush=True)
    args.out.write_text(json.dumps({"revision": args.revision, "results": rows}, ensure_ascii=False, indent=2) + "\n")
    print("AUDIT", len(rows), "integrity verified", sum(r["integrity_verified"] for r in rows),
          "nonempty TEI bodies", sum(r.get("body_nonspace_characters", 0) > 0 for r in rows),
          "with author", sum(bool(r.get("authors")) for r in rows),
          "all remain held")


if __name__ == "__main__":
    main()
