#!/usr/bin/env python3
"""Stage individually reviewed Ambuda Śaṅkara-attributed works as unmodified Devanagari TEI."""
import argparse
import io
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET
import zipfile

from mirror_dcgas_arabic import merge, publish
from mirror_mtp_sarit import BASE, Q, REV, SHA, XML_LANG, fetch, sha

REGISTRY = Path(__file__).with_name("mtp_shankara_a01.json")
PIN = REGISTRY.with_name("mtp_shankara_a01_revision.json")
PREFIX = "mtp-shankara-a01"
DOWNLOADS = "https://ambuda.org/texts/downloads/"
LICENCE = "CC0-1.0"
DEDICATION = "https://creativecommons.org/publicdomain/zero/1.0/"
NOTICE = "Distributed by Ambuda under a Creative Commons CC0 1.0 Universal Licence (public domain)"
PROOF = "This text has been created by direct export from Ambuda's proofing environment."
EDITIONS = {
    volume: (f"The Works of Sri Sankaracharya, Volume {volume} (Miscellaneous Prakaranas, Vol. {volume-14})",
             "Sankaracharya", "Sri Vani Vilas Press",
             f"The Works of Sri Sankaracharya, vol. {volume}, Sri Vani Vilas Press, 1910")
    for volume in (15, 16)
}
ALLOWED = {Q(t) for t in "body div head title subtitle p lg l pb trailer".split()}


def field(el, path):
    nodes = el.findall("/".join(Q(t) for t in path.split("/")))
    if len(nodes) != 1:
        raise ValueError("Missing or repeated TEI field " + path)
    return " ".join("".join(nodes[0].itertext()).split())


SECOND = REGISTRY.with_name("mtp_shankara_a02.json")
SECOND_PREFIX = "mtp-shankara-a02"


def record(r, prefix=PREFIX):
    if prefix not in (PREFIX, SECOND_PREFIX):
        raise ValueError("Unreviewed Ambuda batch")
    editions = editions_for(prefix)
    a, w, s = (r[k] for k in ("author_id", "work_id", "source_id"))
    sid = f"{a}/{w}/{s}"
    path = f"authors/{a}/works/{w}/{s}/sa-tei.xml"
    if (a != "shankara" or r["author"] != "Śaṅkara (attributed)" or not re.fullmatch(r"[a-z0-9][a-z0-9-]*", w)
            or not SHA.fullmatch(r["sha256"]) or s != "ambuda-"+r["sha256"][:12]
            or r["file"] != w+".xml" or r["path"] != path
            or r["source_url"] != f"https://ambuda.org/texts/{w}/"
            or r["language"] != "sa" or r["script"] != "Deva" or r["tier"] != "A"
            or r["licence"] != LICENCE or not 0 < r["bytes"] < 100_000
            or r["print_year"] != "1910" or r["volume"] not in editions or r["edition"] != editions[r["volume"]][3]
            or r["metadata_licence"] != "CC0 1.0" or r["proof_status"] != "p1"):
        raise ValueError("Invalid Ambuda identity, edition or licence")
    credit = f"Ambuda, Arun Prasad ({r['issued']}). {r['edition']}. CC0 1.0. {r['source_url']}"
    shared = dict(licence=LICENCE, tier="A", credit=credit, notes=r["scope"],
                  quality="edited-transcription")
    return dict(
        authors=dict(id=a, name=r["author"], works_path=f"authors/{a}/works"),
        works=dict(id=f"{a}/{w}", author=a, work=w, title=r["title"],
                   directory=f"authors/{a}/works/{w}"),
        sources=dict(id=sid, author=a, work=w, source=s, title=r["title"],
                     edition=r["edition"], publisher="Ambuda", url=r["source_url"],
                     collection=prefix, rights=dict(uri=DEDICATION,
                     evidence="Individual TEI availability and matching Ambuda metadata.json licence"),
                     **shared),
        variants=dict(id=sid+"/sa-tei", author=a, work=w, source=s, variant="sa-tei",
                      path=path, language="sa", script="Deva", format="xml", bytes=r["bytes"],
                      sha256=r["sha256"], source_url=r["source_url"], **shared))


def editions_for(prefix):
    if prefix == SECOND_PREFIX:
        from mirror_mtp_hymns import EDITIONS as hymns
        return EDITIONS | hymns
    return EDITIONS


def validate(r, raw, prefix=PREFIX):
    record(r, prefix)
    if len(raw) != r["bytes"] or sha(raw) != r["sha256"]:
        raise ValueError("Pinned Ambuda witness changed: "+r["file"])
    if b"<!DOCTYPE" in raw.upper() or b"<!ENTITY" in raw.upper():
        raise ValueError("Unexpected XML declarations")
    root = ET.fromstring(raw)
    desc = root.find(Q("teiHeader")+"/"+Q("fileDesc"))
    text = root.find(Q("text"))
    if (root.tag != Q("TEI") or desc is None or text is None
            or text.get(XML_LANG) != "sa" or text.get("{http://www.w3.org/XML/1998/namespace}id") != r["work_id"]):
        raise ValueError("Invalid Sanskrit TEI identity")
    edition = editions_for(prefix)[r["volume"]]
    expected = {
        "publicationStmt/availability": NOTICE, "publicationStmt/authority": "Ambuda (https://ambuda.org)",
        "publicationStmt/date": r["issued"], "notesStmt/note": PROOF,
        "titleStmt/author": "आदिशङ्कराचार्यः", "titleStmt/principal": "Arun Prasad",
        "titleStmt/respStmt/persName": "Arun Prasad", "sourceDesc/bibl/title": edition[0],
        "sourceDesc/bibl/author": edition[1], "sourceDesc/bibl/publisher": edition[2],
        "sourceDesc/bibl/date": r["print_year"],
    }
    for key, value in expected.items():
        if field(desc, key) != value:
            raise ValueError("Changed Ambuda header: "+key)
    if desc.findtext(Q("titleStmt")+"/"+Q("title")+"[@type='main']") != r["original_title"]:
        raise ValueError("Title mismatch")
    body = text.find(Q("body"))
    allowed = ALLOWED
    if prefix == SECOND_PREFIX:
        allowed = ALLOWED | {Q(t) for t in ("supplied", "choice", "sic", "corr", "quote")}
        for choice in text.iter(Q("choice")):
            if sorted(e.tag for e in choice) != sorted([Q("sic"), Q("corr")]):
                raise ValueError("Unreviewed editorial choice")
        for tag in ("sic", "corr"):
            if len(list(text.iter(Q(tag)))) != len(list(text.iter(Q("choice")))):
                raise ValueError("Orphaned correction")
    if body is None or any(el.tag not in allowed for el in body.iter()):
        raise ValueError("Unreviewed editorial material or missing body")
    if prefix == SECOND_PREFIX:
        counts = {tag: len(list(body.iter(Q(tag)))) for tag in ("supplied", "choice", "quote")}
        if counts != r["editorial"]:
            raise ValueError("Editorial extent changed")
        for name, stem in (("p", "p"), ("lg", "")):
            nodes = list(body.iter(Q(name)))
            if nodes != body.findall(Q(name)) or any(
                    node.get("n") != f"{stem}{i}" for i, node in enumerate(nodes, 1)):
                raise ValueError("Unexpected Ambuda passage addresses")
        for node in body.iter(Q("supplied")):
            if len(node) or not re.fullmatch(r"[।॥०-९\s]+", node.text or ""):
                raise ValueError("Unreviewed supplied reading")
    words = "".join(body.itertext())
    counts = {tag:len(list(body.iter(Q(tag)))) for tag in ("p","lg","trailer")}
    if (counts != r["structure"] or counts["p"]+counts["lg"] < 1 or not counts["trailer"]
            or re.search(r"[A-Za-z?\[\]]", words)
            or not re.search("समाप्ता|संपूर्ण", "".join(list(body.iter(Q("trailer")))[-1].itertext()))):
        raise ValueError("Unexpected script, structure or ending")
    return root


def prepare(registry, output, cache=None):
    """Check current publisher metadata and pinned XML members without extracting the archive."""
    def read(name, limit):
        return (cache/name).read_bytes() if cache else fetch(DOWNLOADS+name, limit)

    items = json.loads(read("metadata.json", 10_000_000))["texts"]
    metadata = {i["slug"]: i for i in items}
    prefix = registry["batch"]
    if len(metadata) != len(items) or prefix not in (PREFIX, SECOND_PREFIX) or not registry["works"]:
        raise ValueError("Invalid Ambuda batch or duplicate publisher ID")
    payloads = {}
    records = []
    with zipfile.ZipFile(io.BytesIO(read("ambuda-xml.zip", 100_000_000))) as archive:
        members = archive.namelist()
        for r in registry["works"]:
            row = record(r, prefix)
            m = metadata[r["work_id"]]
            source = m.get("source") or {}
            if ((m.get("author") or {}).get("slug") != "adishankaracarya"
                    or m.get("license") != r["metadata_licence"] or m.get("language") != "sa"
                    or m.get("title") != r["original_title"] or m.get("status") != r["proof_status"]
                    or source.get("publication_year") != r["print_year"]
                    or source.get("publisher") != editions_for(prefix)[r["volume"]][2]):
                raise ValueError("Independent Ambuda metadata mismatch: "+r["file"])
            name = r["file"]
            if members.count(name) != 1 or archive.getinfo(name).file_size != r["bytes"]:
                raise ValueError("Missing, duplicated or changed ZIP member: "+name)
            raw = archive.read(name)
            validate(r, raw, prefix)
            dest = output/r["path"]
            if dest in payloads or (dest.exists() and dest.read_bytes() != raw):
                raise ValueError("Duplicate or immutable local collision")
            payloads[dest] = raw
            records.append(row)
    for dest, raw in payloads.items():
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(raw)
    return records


def restore(output, tables, registry=None):
    if registry is None:
        return sum(restore(output, tables, batch) for batch in (REGISTRY, SECOND))
    raw = registry.read_bytes()
    entries = json.loads(raw)["works"]
    prefix = json.loads(raw)["batch"]
    rows = [record(r, prefix) for r in entries]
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
        validate(r, path.read_bytes(), prefix)
    merge(tables, {}, rows)
    return len(rows)


def verify(registry, read):
    raw = registry.read_bytes()
    entries = json.loads(raw)["works"]
    prefix = json.loads(raw)["batch"]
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
        row = record(r, prefix)
        v = row["variants"]
        s = row["sources"]
        a = tables["authors"][row["authors"]["id"]]
        w = tables["works"][row["works"]["id"]]
        nested = dict(id=v["id"], author=a, work=w, source=s,
                      variant={k:x for k,x in v.items() if k not in ("author","work","source")})
        if (w["author"] != a["id"] or tables["sources"][s["id"]] != s
                or tables["variants"][v["id"]] != v or tables["manifest"][v["id"]] != nested):
            raise ValueError("Catalogue mismatch")
        validate(r, read(v["path"]), prefix)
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
    if (receipt.get("registry_sha256") != sha(raw) or not REV.fullmatch(rev)
            or receipt.get("witnesses") != len(json.loads(raw)["works"])):
        raise ValueError("Missing immutable Ambuda receipt")
    data = json.loads(raw)
    for r in data["works"]:
        v = record(r, data["batch"])["variants"]
        cells = ["mtp-sanskrit-a."+r["author_id"]+"."+r["work_id"], "sa",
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
    p.add_argument("--batch", choices=("a01", "a02"), default="a01")
    a = p.parse_args()
    registry = REGISTRY if a.batch == "a01" else SECOND
    if a.verify_revision:
        verify_remote(a.verify_revision, registry)
        return
    if not a.output:
        p.error("--output required")
    raw = registry.read_bytes()
    records = prepare(json.loads(raw), a.output, a.cache)
    print("Validated", len(records), "Sanskrit TEI witnesses", flush=True)
    if a.publish:
        publish(a.output, records, raw, audit_prefix=json.loads(raw)["batch"],
                message="Ambuda Sanskrit Shankara-attributed works, verified CC0 Tier A")


if __name__ == "__main__":
    main()
