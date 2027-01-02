#!/usr/bin/env python3
"""Check that the five oversized Salamanca TEI parents are fully represented by mapped volumes.

No new editions are manufactured. Verify each pinned manifest digest and compare
the exact non-whitespace Unicode stream of the complete TEI text (not just titles).
Body-only parity is reported but is not sufficient to clear a full-text hold.
"""
import argparse
import hashlib
import json
import re
from pathlib import Path
from lxml import etree
from build_dataset_index import DATASET, HF, dataset_rows, fetch, reader_rows, additional_reader_rows, reader_path_set

PARENTS = {
    ("antonio-de-escobar-y-mendoza", "salamanca-w0043"): 10,
    ("diego-de-avendano", "salamanca-w0001"): 6,
    ("gabriel-vazquez", "salamanca-w0105"): 2,
    ("juan-de-castillo-sotomayor", "salamanca-w0037"): 8,
    ("luis-de-molina", "salamanca-w0008"): 7,
}
NS = {"t": "http://www.tei-c.org/ns/1.0"}
SPACE = re.compile(r"\s+")


def signature(data, states):
    # Some provider originals contain repeated xml:id values. Do not repair or
    # resolve them here; text-stream comparison does not rely on IDs. Report
    # the duplicate count separately and preserve exact source bytes.
    parser = etree.XMLParser(resolve_entities=False, no_network=True, load_dtd=False,
                             huge_tree=True, collect_ids=False)
    root = etree.fromstring(data, parser)
    if root.getroottree().docinfo.doctype:
        raise ValueError("unexpected doctype")
    for kind in ("text", "body"):
        nodes = root.xpath(f".//t:{kind}[not(ancestor::t:{kind})]", namespaces=NS)
        if not nodes:
            raise ValueError(f"no TEI {kind}")
        digest, count = states[kind]
        for node in nodes:
            for fragment in node.itertext():
                chars = SPACE.sub("", fragment)
                digest.update(chars.encode("utf-8"))
                count += len(chars)
        states[kind] = digest, count
    ids = set()
    duplicates = 0
    for node in root.iter():
        value = node.get("{http://www.w3.org/XML/1998/namespace}id")
        if value is not None:
            duplicates += value in ids
            ids.add(value)
    return duplicates


def new_states():
    return {k: (hashlib.sha256(), 0) for k in ("text", "body")}


def receipt(states):
    return {k: {"digest": v[0].hexdigest(), "characters": v[1]} for k, v in states.items()}


def checked_bytes(v, revision):
    data = fetch(f"{HF}/datasets/{DATASET}/resolve/{revision}/{v['path']}")
    if len(data) != v["bytes"] or hashlib.sha256(data).hexdigest() != v["sha256"]:
        raise ValueError(f"manifest integrity failure: {v['path']}")
    return data


def verify(revision):
    authors, works, sources, variants = (dataset_rows(revision, table) for table in
                                         ("authors", "works", "sources", "variants"))
    reader = reader_rows(Path(__file__).resolve().parents[1] / "packages/folio_import/lib/src/works")
    reader.extend(additional_reader_rows(authors, works, sources, variants, reader, revision))
    mapped = reader_path_set(reader)
    by_path = {v["path"]: v for v in variants}
    results = []
    for (author, work), expected in PARENTS.items():
        prefix = f"authors/{author}/works/{work}/salamanca/"
        try:
            parent = by_path[prefix + "source-tei.xml"]
            parts = [by_path[prefix + f"la-tei-v{i:02}.xml"] for i in range(1, expected + 1)]
            actual = {p for p in by_path if p.startswith(prefix) and re.fullmatch(r"la-tei-v\d+\.xml", p[len(prefix):])}
            if actual != {p["path"] for p in parts} or not actual <= mapped:
                raise ValueError(f"volume set incomplete or unmapped: {prefix}")
            if any(p.get("licence") != parent.get("licence") or p.get("language") != parent.get("language") for p in parts):
                raise ValueError(f"rights/language mismatch: {prefix}")
            a, b = new_states(), new_states()
            parent_duplicates = signature(checked_bytes(parent, revision), a)
            part_duplicates = [signature(checked_bytes(part, revision), b) for part in parts]
            sa, sb = receipt(a), receipt(b)
            row = dict(parent=parent["path"], parent_sha256=parent["sha256"],
                       parts=[{"path": p["path"], "sha256": p["sha256"]} for p in parts],
                       source=sa, volumes=sb, parent_duplicate_xml_ids=parent_duplicates,
                       parts_duplicate_xml_ids=part_duplicates, full_text_equal=sa["text"] == sb["text"],
                       body_equal=sa["body"] == sb["body"])
        except (OSError, ValueError, KeyError, etree.XMLSyntaxError) as err:
            row = dict(parent=prefix + "source-tei.xml", full_text_equal=False,
                       body_equal=False, hold=str(err)[:500])
        results.append(row)
        print(json.dumps(row, ensure_ascii=False), flush=True)
    return dict(revision=revision, results=results)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--revision", required=True)
    cli.add_argument("--report", type=Path, default=Path("salamanca-volume-receipt.json"))
    args = cli.parse_args()
    if not re.fullmatch(r"[a-f0-9]{40}", args.revision):
        cli.error("full immutable revision required")
    report = verify(args.revision)
    args.report.write_text(json.dumps(report, indent=2) + "\n")
    print("FULL TEI PARITY", sum(r["full_text_equal"] for r in report["results"]), "/", len(PARENTS))
