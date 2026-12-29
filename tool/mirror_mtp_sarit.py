#!/usr/bin/env python3
"""Acquire independently cleared Indic TEI witnesses, preserving original bytes."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import urllib.request
import xml.etree.ElementTree as ET

from mirror_dcgas_arabic import merge, publish

REGISTRY = Path(__file__).with_name("mtp_sarit_b01.json")
PREFIX = "mtp-sarit-b01"
Q = lambda tag: "{http://www.tei-c.org/ns/1.0}" + tag
XML_LANG = "{http://www.w3.org/XML/1998/namespace}lang"
REV = re.compile(r"[a-f0-9]{40}\Z")
SHA = re.compile(r"[a-f0-9]{64}\Z")
BASE = "https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/"
PIN = REGISTRY.with_name("mtp_sarit_b01_revision.json")


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def record(r):
    a, w, s = (r[k] for k in ("author_id", "work_id", "source_id"))
    if not all(re.fullmatch(r"[a-z0-9][a-z0-9-]*", v) for v in (a, w, s)):
        raise ValueError("Invalid catalogue identity")
    sid = f"{a}/{w}/{s}"
    path = f"authors/{a}/works/{w}/{s}/sa-tei.xml"
    if (r["path"] != path or r["language"] != "sa" or r["tier"] != "B"
            or r["licence"] != "CC-BY-SA-3.0"
            or not REV.fullmatch(r["source_ref"]) or not REV.fullmatch(r["git_blob"])
            or not SHA.fullmatch(r["sha256"]) or r["bytes"] <= 0):
        raise ValueError("Invalid or unreviewed SARIT entry")
    expected = f"https://github.com/sarit/SARIT-corpus/blob/{r['source_ref']}/{r['file']}"
    if r["source_url"] != expected or not re.fullmatch(r"[a-z0-9-]+\.xml", r["file"]):
        raise ValueError("Unpinned source")
    credit = f"{r['credit']}; {r['edition']}; CC BY-SA 3.0; {r['source_url']}"
    shared = dict(licence=r["licence"], tier="B", credit=credit, notes=r["scope"],
                  quality=r["quality"])
    return dict(
        authors=dict(id=a, name=r["author"], works_path=f"authors/{a}/works"),
        works=dict(id=f"{a}/{w}", author=a, work=w, title=r["title"],
                   directory=f"authors/{a}/works/{w}"),
        sources=dict(id=sid, author=a, work=w, source=s, title=r["title"],
                     edition=r["edition"], publisher="SARIT", url=r["source_url"],
                     collection=PREFIX, rights=dict(uri="https://creativecommons.org/licenses/by-sa/3.0/",
                     evidence="Per-file TEI availability, original source description"), **shared),
        variants=dict(id=sid+"/sa-tei", author=a, work=w, source=s, variant="sa-tei",
                      path=path, language="sa", script="Latn", format="xml", bytes=r["bytes"],
                      sha256=r["sha256"], source_url=r["source_url"], **shared))


def validate(r, raw):
    record(r)
    blob = hashlib.sha1(f"blob {len(raw)}\0".encode()+raw).hexdigest()
    if (len(raw), sha(raw), blob) != (r["bytes"], r["sha256"], r["git_blob"]):
        raise ValueError("Pinned source bytes changed")
    if b"<!DOCTYPE" in raw or b"<!ENTITY" in raw:
        raise ValueError("Unexpected XML declarations")
    root = ET.fromstring(raw)
    if root.tag != Q("TEI"):
        raise ValueError("Not TEI")
    header, text = root.find(Q("teiHeader")), root.find(Q("text"))
    if header is None or text is None:
        raise ValueError("Missing header or text")
    availability = header.find(".//"+Q("availability"))
    if availability is None or not any(
        el.get("target", "").rstrip("/") in (
            "http://creativecommons.org/licenses/by-sa/3.0",
            "https://creativecommons.org/licenses/by-sa/3.0")
        for el in availability.iter()):
        raise ValueError("Edition licence absent")
    body = text.find(Q("body"))
    if body is None or any(el.tag.startswith("{http://www.w3.org/2001/XInclude}") for el in body.iter()):
        raise ValueError("Missing body or external includes")
    if sum(1 for _ in body.iter(Q("p"))) != r["paragraphs"]:
        raise ValueError("Body extent changed")
    if not any(el.get(XML_LANG) == "sa-Latn" for el in root.iter()):
        raise ValueError("Expected Sanskrit IAST language")
    return root


def fetch(url, limit):
    req = urllib.request.Request(url, headers={"User-Agent": "CrispFolio historical text mirror/1.0"})
    with urllib.request.urlopen(req, timeout=90) as response:
        raw = response.read(limit+1)
    if len(raw) > limit:
        raise ValueError("Source exceeds expected length")
    return raw


def prepare(registry, output, cache=None):
    rows = []
    for r in registry["works"]:
        raw = ((cache/r["file"]).read_bytes() if cache else fetch(
            f"https://raw.githubusercontent.com/sarit/SARIT-corpus/{r['source_ref']}/{r['file']}", r["bytes"]))
        validate(r, raw)
        row = record(r)
        p = output/row["variants"]["path"]
        p.parent.mkdir(parents=True, exist_ok=True)
        if p.exists() and p.read_bytes() != raw:
            raise ValueError("Immutable local collision")
        p.write_bytes(raw)
        rows.append(row)
    if len({r["variants"]["id"] for r in rows}) != len(rows):
        raise ValueError("Duplicate witness")
    return rows


def restore(output, tables, registry=REGISTRY):
    raw = registry.read_bytes()
    entries = json.loads(raw)["works"]
    rows = [record(r) for r in entries]
    paths = [output/r["variants"]["path"] for r in rows]
    audits = list((output/"audit").glob(PREFIX+"-*.json"))
    ids = {r["variants"]["id"] for r in rows}
    previous = output/"catalog"/"variants.jsonl"
    indexed = previous.exists() and any(json.loads(line)["id"] in ids
        for line in previous.read_text().splitlines() if line.strip())
    if not audits and not any(p.exists() for p in paths) and not indexed:
        return 0
    expected = output/"audit"/(PREFIX+"-"+sha(raw)+".json")
    if audits != [expected] or expected.read_bytes() != raw:
        raise ValueError("Missing or altered batch audit")
    for r, path in zip(entries, paths):
        validate(r, path.read_bytes())
    merge(tables, {}, rows)
    return len(rows)


def verify(registry, read):
    raw = registry.read_bytes()
    entries = json.loads(raw)["works"]
    if read("audit/"+PREFIX+"-"+sha(raw)+".json") != raw:
        raise ValueError("Registry mismatch")
    tables = {}
    for table in ("authors","works","sources","variants","manifest"):
        path = "manifest.jsonl" if table == "manifest" else f"catalog/{table}.jsonl"
        items = [json.loads(x) for x in read(path).splitlines() if x.strip()]
        index = {x["id"]: x for x in items}
        if len(index) != len(items):
            raise ValueError("Duplicate catalogue row")
        tables[table] = index
    for r in entries:
        row = record(r)
        v = row["variants"]
        s = row["sources"]
        a = tables["authors"][row["authors"]["id"]]
        w = tables["works"][row["works"]["id"]]
        nested = dict(id=v["id"], author=a, work=w, source=s,
                      variant={k:x for k,x in v.items() if k not in ("author","work","source")})
        if (w["author"] != a["id"] or tables["sources"][s["id"]] != s
                or tables["variants"][v["id"]] != v or tables["manifest"][v["id"]] != nested):
            raise ValueError("Catalogue mismatch")
        validate(r, read(v["path"]))
    return len(entries)


def rows(root=REGISTRY.parent):
    raw = (root/REGISTRY.name).read_bytes()
    pin = root/PIN.name
    if not pin.exists():
        return
    receipt = json.loads(pin.read_bytes())
    rev = receipt.get("hf_revision", "")
    if receipt.get("registry_sha256") != sha(raw) or not REV.fullmatch(rev):
        raise ValueError("Missing immutable SARIT receipt")
    for r in json.loads(raw)["works"]:
        v = record(r)["variants"]
        cells = ["mtp-sanskrit-b."+r["author_id"]+"."+r["work_id"], "sa",
                 max(1, round(r["bytes"]/1000)), r["author"], r["title"], r["edition"],
                 "|".join((v["path"],rev,v["sha256"])), v["licence"], v["credit"],
                 "plain","","","",r["scope"],r["source_url"]]
        yield [re.sub(r"\s+", " ", str(c)).strip() for c in cells]


def verify_remote(rev, registry=REGISTRY):
    if not REV.fullmatch(rev):
        raise ValueError("Immutable HF revision required")
    count = verify(registry, lambda path: fetch(BASE+rev+"/"+path, 100_000_000))
    receipt = dict(hf_revision=rev, registry_sha256=sha(registry.read_bytes()),
                   witnesses=count, verification="Complete raw, audit, catalogue and manifest readback")
    print(json.dumps(receipt), flush=True)
    return receipt


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--output", type=Path)
    p.add_argument("--cache", type=Path)
    p.add_argument("--publish", action="store_true")
    p.add_argument("--verify-revision")
    a = p.parse_args()
    if a.verify_revision:
        verify_remote(a.verify_revision)
        return
    if not a.output:
        p.error("--output required")
    raw = REGISTRY.read_bytes()
    records = prepare(json.loads(raw), a.output, a.cache)
    print("Validated", len(records), "Sanskrit TEI witnesses", flush=True)
    if a.publish:
        publish(a.output, records, raw, audit_prefix=PREFIX,
                message="SARIT Sanskrit philosophy, verified Tier B")


if __name__ == "__main__":
    main()
