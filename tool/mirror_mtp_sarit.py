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
SECOND = REGISTRY.with_name("mtp_sarit_b02.json")
SECOND_PREFIX = "mtp-sarit-b02"


def batch(r):
    return SECOND_PREFIX if r["file"] == "asvaghosa-buddhacarita.xml" else PREFIX


def version(r):
    return "4.0" if batch(r) == SECOND_PREFIX else "3.0"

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
            or r["licence"] != "CC-BY-SA-"+version(r)
            or not REV.fullmatch(r["source_ref"]) or not REV.fullmatch(r["git_blob"])
            or not SHA.fullmatch(r["sha256"]) or r["bytes"] <= 0):
        raise ValueError("Invalid or unreviewed SARIT entry")
    expected = f"https://github.com/sarit/SARIT-corpus/blob/{r['source_ref']}/{r['file']}"
    if r["source_url"] != expected or not re.fullmatch(r"[a-z0-9-]+\.xml", r["file"]):
        raise ValueError("Unpinned source")
    credit = f"{r['credit']}; {r['edition']}; CC BY-SA {version(r)}; {r['source_url']}"
    shared = dict(licence=r["licence"], tier="B", credit=credit, notes=r["scope"],
                  quality=r["quality"])
    return dict(
        authors=dict(id=a, name=r["author"], works_path=f"authors/{a}/works"),
        works=dict(id=f"{a}/{w}", author=a, work=w, title=r["title"],
                   directory=f"authors/{a}/works/{w}"),
        sources=dict(id=sid, author=a, work=w, source=s, title=r["title"],
                     edition=r["edition"], publisher="SARIT", url=r["source_url"],
                     collection=batch(r), rights=dict(uri=f"https://creativecommons.org/licenses/by-sa/{version(r)}/",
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
            f"http://creativecommons.org/licenses/by-sa/{version(r)}",
            f"https://creativecommons.org/licenses/by-sa/{version(r)}")
        for el in availability.iter()):
        raise ValueError("Edition licence absent")
    body = text.find(Q("body"))
    if body is None or any(el.tag.startswith("{http://www.w3.org/2001/XInclude}") for el in body.iter()):
        raise ValueError("Missing body or external includes")
    if sum(1 for _ in body.iter(Q("p"))) != r["paragraphs"]:
        raise ValueError("Body extent changed")
    if not any(el.get(XML_LANG) == "sa-Latn" for el in root.iter()):
        raise ValueError("Expected Sanskrit IAST language")
    if batch(r) == SECOND_PREFIX:
        if (header.findtext(".//"+Q("author")) != "Aśvaghoṣa"
                or header.findtext(".//"+Q("persName")) != "Peter Schreiner"
                or header.findtext(".//"+Q("editor")) != "E. H. Johnston"
                or "Copyright 2017-2018 SARIT and Peter Schreiner" not in "".join(availability.itertext())):
            raise ValueError("Unexpected Buddhacarita credits")
        check_verses(body)
    return root


def check_verses(body):
    """Check printed double-bar addresses separately from Cowell-only material."""
    ends = [89, 56, 65, 103, 87, 68, 58, 87, 82, 41, 73, 121, 72, 31]
    divisions = body.findall(Q("div"))
    if len(divisions) != 14 or len(list(body.iter(Q("note")))) != 13:
        raise ValueError("Unexpected canto or note count")
    for n, (div, end) in enumerate(zip(divisions, ends), 1):
        printed = []
        supplements = []
        for group in div.findall(Q("lg")):
            text = "".join(group.itertext()).strip()
            hit = re.search(r"\|\|(\d+\.\d+)\|$", text)
            if hit:
                printed.append(hit[1])
            else:
                cowell = re.search(r"\|(1\.\d+)\| C\)$", text)
                if cowell:
                    supplements.append(cowell[1])
                elif n == 13 and text.endswith("| C)"):
                    supplements.append("variant")
                elif n == 14 and text.startswith("[[xxxxxx]]"):
                    supplements.append("end")
                else:
                    raise ValueError("Unrecognised verse boundary")
        expected = [f"{n}.{i}" for i in range(1, end + 1)
                    if n != 1 or 8 <= i <= 24 or i >= 40]
        other = {1: ["1.1","1.2","1.3","1.4","1.26","1.27","1.28"],
                 13: ["variant"], 14: ["end"]}.get(n, [])
        if div.get("n") != str(n) or printed != expected or supplements != other:
            raise ValueError("Unexpected verse sequence")


def fetch(url, limit):
    req = urllib.request.Request(url, headers={"User-Agent": "CrispFolio historical text mirror/1.0"})
    with urllib.request.urlopen(req, timeout=90) as response:
        raw = response.read(limit+1)
    if len(raw) > limit:
        raise ValueError("Source exceeds expected length")
    return raw


def checked_batch(registry):
    works = registry["works"]
    prefixes = {batch(r) for r in works}
    if len(prefixes) != 1 or registry.get("batch", batch(works[0])) not in prefixes:
        raise ValueError("Empty, mixed or mislabelled SARIT batch")
    return prefixes.pop()


def prepare(registry, output, cache=None):
    checked_batch(registry)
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


def restore(output, tables, registry=None):
    if registry is None:
        return sum(restore(output, tables, item) for item in (REGISTRY, SECOND))
    raw = registry.read_bytes()
    entries = json.loads(raw)["works"]
    prefix = checked_batch(json.loads(raw))
    rows = [record(r) for r in entries]
    paths = [output/r["variants"]["path"] for r in rows]
    audits = list((output/"audit").glob(prefix+"-*.json"))
    ids = {r["variants"]["id"] for r in rows}
    previous = output/"catalog"/"variants.jsonl"
    indexed = previous.exists() and any(json.loads(line)["id"] in ids
        for line in previous.read_text().splitlines() if line.strip())
    if not audits and not any(p.exists() for p in paths) and not indexed:
        return 0
    expected = output/"audit"/(prefix+"-"+sha(raw)+".json")
    if audits != [expected] or expected.read_bytes() != raw:
        raise ValueError("Missing or altered batch audit")
    for r, path in zip(entries, paths):
        validate(r, path.read_bytes())
    merge(tables, {}, rows)
    return len(rows)


def verify(registry, read):
    prefix = checked_batch(json.loads(registry.read_bytes()))
    return verify_records(registry, read, prefix, record, validate)


def verify_records(registry, read, prefix, record, validate):
    raw = registry.read_bytes()
    entries = json.loads(raw)["works"]
    if read("audit/"+prefix+"-"+sha(raw)+".json") != raw:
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
    for registry in (REGISTRY, SECOND):
        if (root/registry.name).exists():
            yield from batch_rows(root/registry.name)


def batch_rows(registry):
    raw = registry.read_bytes()
    pin = registry.with_name(registry.stem + "_revision.json")
    if not pin.exists():
        return
    receipt = json.loads(pin.read_bytes())
    rev = receipt.get("hf_revision", "")
    if receipt.get("registry_sha256") != sha(raw) or not REV.fullmatch(rev):
        raise ValueError("Missing immutable SARIT receipt")
    data = json.loads(raw)
    checked_batch(data)
    if receipt.get("witnesses", len(data["works"])) != len(data["works"]):
        raise ValueError("Incorrect witness count")
    for r in data["works"]:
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
    p.add_argument("--batch", choices=("b01","b02"), default="b01")
    a = p.parse_args()
    registry = REGISTRY if a.batch == "b01" else SECOND
    if a.verify_revision:
        verify_remote(a.verify_revision, registry)
        return
    if not a.output:
        p.error("--output required")
    raw = registry.read_bytes()
    records = prepare(json.loads(raw), a.output, a.cache)
    print("Validated", len(records), "Sanskrit TEI witnesses", flush=True)
    if a.publish:
        publish(a.output, records, raw, audit_prefix=checked_batch(json.loads(raw)),
                message="SARIT Sanskrit texts, verified Tier B")


if __name__ == "__main__":
    main()
