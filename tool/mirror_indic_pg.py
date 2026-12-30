#!/usr/bin/env python3
"""Mirror eight pinned historical English Indic/Buddhist editions; no SuttaCentral."""
import argparse
import base64
import hashlib
import json
from pathlib import Path
import re
import urllib.request

from mirror_dcgas_arabic import merge, publish

REGISTRY = Path(__file__).with_name("indic_pg_b01.json")
PREFIX = "indic-pg-b01"

def git_blob(data):
    return hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest()

def sha(data):
    return hashlib.sha256(data).hexdigest()

def get_source(row):
    # The public GitHub blob endpoint addresses the reviewed original by content hash.
    url = f"https://api.github.com/repos/{row['source_repository']}/git/blobs/{row['source_git_blob']}"
    req = urllib.request.Request(url, headers={"Accept": "application/vnd.github+json", "User-Agent": "CrispFolio historical text importer"})
    with urllib.request.urlopen(req, timeout=90) as response:
        blob = json.load(response)
    if blob.get("encoding") != "base64" or blob.get("sha") != row["source_git_blob"]:
        raise ValueError("Unexpected upstream blob representation")
    raw = base64.b64decode(blob["content"])
    if len(raw) != row["source_bytes"] or git_blob(raw) != row["source_git_blob"]:
        raise ValueError("Original source mismatch: " + row["id"])
    return raw

def clean(raw, row):
    lines = raw.decode("utf-8").replace("\r\n", "\n").split("\n")
    start = next(i for i, line in enumerate(lines) if re.match(r"^\s*\*{3}\s*START OF (THE|THIS) PROJECT GUTENBERG", line, re.I))
    end = next(i for i, line in enumerate(lines) if i > start and re.match(r"^\s*(\*{3}\s*END OF (THE|THIS) PROJECT GUTENBERG|End of the Project Gutenberg EBook)", line, re.I))
    data = ("\n".join(lines[start+1:end]).strip() + "\n").encode("utf-8")
    if len(data) != row["bytes"] or git_blob(data) != row["git_blob_sha1"]:
        raise ValueError("Cleaned text mismatch: " + row["id"])
    return data

def record(row, data):
    match = re.fullmatch(r"authors/([a-z0-9-]+)/works/([a-z0-9-]+)/(project-gutenberg-[0-9]+)/en-txt\.txt", row["path"])
    if not match or match[3] != "project-gutenberg-" + row["id"]:
        raise ValueError("Invalid source identity")
    a,w,s = match.groups()
    sid = f"{a}/{w}/{s}"
    credit = row["translator"] + "; Project Gutenberg ebook " + row["id"] + "; " + row["source_url"]
    shared = dict(licence="Public Domain", tier="B", credit=credit, notes=row["scope"], quality="historical-etext")
    author_names = {"anonymous":"Anonymous", "vyasa":"Vyāsa", "valmiki":"Vālmīki", "various":"Various authors", "epiphanius-wilson":"Epiphanius Wilson (editor)"}
    work_names = {"dhammapada":"Dhammapada", "bhagavadgita":"Bhagavad Gītā", "jataka":"Jātaka Tales", "ramayana":"Rāmāyaṇa", "mahabharata":"Mahābhārata", "sacred-books-of-the-east-anthology":"Sacred Books of the East (anthology)", "hindu-literature":"Hindu Literature"}
    return dict(
      authors=dict(id=a, name=author_names[a], works_path=f"authors/{a}/works"),
      works=dict(id=f"{a}/{w}", author=a, work=w, title=work_names[w], directory=f"authors/{a}/works/{w}"),
      sources=dict(id=sid, author=a, work=w, source=s, title=row["title"], publisher="Project Gutenberg", url=row["source_url"], collection=PREFIX, rights=dict(uri=row["source_url"], evidence=row["rights"]), **shared),
      variants=dict(id=sid+"/en-txt", author=a, work=w, source=s, variant="en-txt", path=row["path"], language="en", script="Latn", format="txt", bytes=len(data), sha256=sha(data), source_url=row["source_url"], **shared))

def acquire(output):
    registry = json.loads(REGISTRY.read_bytes())
    rows = []
    for row in registry["entries"]:
        data = clean(get_source(row), row)
        rec = record(row, data)
        dest = output / row["path"]
        dest.parent.mkdir(parents=True, exist_ok=True)
        if dest.exists() and dest.read_bytes() != data:
            raise ValueError("Refusing to overwrite local text")
        dest.write_bytes(data)
        rows.append(rec)
    return rows

def restore(output, tables):
    audit = REGISTRY.read_bytes()
    registry = json.loads(audit)
    paths = [output / row["path"] for row in registry["entries"]]
    audits = list((output / "audit").glob(PREFIX + "-*.json"))
    if not audits and not any(p.exists() for p in paths):
        return 0
    if len(audits) != 1 or audits[0].name != PREFIX + "-" + sha(audit) + ".json" or audits[0].read_bytes() != audit:
        raise ValueError("Missing or changed Indic PG audit")
    rows = []
    for row, path in zip(registry["entries"], paths):
        data = path.read_bytes()
        if len(data) != row["bytes"] or git_blob(data) != row["git_blob_sha1"]:
            raise ValueError("Corrupt staged etext: " + str(path))
        rows.append(record(row, data))
    merge(tables, {}, rows)
    return len(rows)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    rows = acquire(args.output)
    print("Verified", len(rows), "historical editions;", sum(r["variants"]["bytes"] for r in rows), "bytes", flush=True)
    if args.publish:
        publish(args.output, rows, REGISTRY.read_bytes(), audit_prefix=PREFIX, message="Add eight historical Indic Buddhist English e-text editions (PG)")

if __name__ == "__main__":
    main()
