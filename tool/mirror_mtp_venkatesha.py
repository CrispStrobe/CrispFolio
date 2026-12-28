#!/usr/bin/env python3
"""Stage individually reviewed Ambuda Śrīveṅkaṭeśa hymns as unmodified Devanagari TEI."""
import argparse
import io
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET
import zipfile

from mirror_mtp_ambuda import DEDICATION, DOWNLOADS, LICENCE, NOTICE, PROOF, field
from mirror_dcgas_arabic import merge, publish
from mirror_mtp_sarit import BASE, Q, REV, SHA, XML_LANG, fetch, sha

REGISTRY = Path(__file__).with_name("mtp_venkatesha_a01.json")
PIN = REGISTRY.with_name("mtp_venkatesha_a01_revision.json")
PREFIX = "mtp-venkatesha-a01"
AUTHOR = "prativadhi-bhayankaram-annangaracaryah"
DISPLAY = "Prativādi Bhayaṅkaram Aṇṇaṅgarācārya (attributed)"
ORIGINAL = "प्रातिवाधि भयङ्करम् अन्नङ्गराचार्यः"
EDITIONS = {
    "1943": ("श्रीवेङ्कतेशकाव्यकलापः", "देशिक तिरुमलै ताताचार्यः",
             "तिरुमलैतिरुपतिदेवस्थानमुद्रणालयः",
             "Śrīveṅkaṭeśakāvyakalāpaḥ, ed. Deśika Tirumalai Tātācārya, Tirupati, 1943")
}
# The position of each verse is the TEI lg@n. The printed numeral can differ.
HYMNS = {
    "shrivenkateshasuprabhatam": ("Śrīveṅkaṭeśasuprabhātam", 29, 112, {}),
    "shrivenkateshastotram": ("Śrīveṅkaṭeśastotram", 11, 42, {11: None}),
    "shrivenkateshaprapatti": ("Śrīveṅkaṭeśaprapatti", 16, 64, {1: None}),
    "shrivenkateshamangalashasanam": ("Śrīveṅkaṭeśamaṅgalāśāsanam", 14, 28, {12: 13}),
}
ALLOWED = {Q(t) for t in "body title lg l pb trailer choice sic corr supplied".split()}


def record(r):
    a, w, s = (r[k] for k in ("author_id", "work_id", "source_id"))
    sid = f"{a}/{w}/{s}"
    path = f"authors/{a}/works/{w}/{s}/sa-tei.xml"
    if (a != AUTHOR or r["author"] != DISPLAY or w not in HYMNS or r["title"] != HYMNS[w][0]
            or not SHA.fullmatch(r["sha256"]) or s != "ambuda-"+r["sha256"][:12]
            or r["file"] != w+".xml" or r["path"] != path
            or r["source_url"] != f"https://ambuda.org/texts/{w}/"
            or r["language"] != "sa" or r["script"] != "Deva" or r["tier"] != "A"
            or r["licence"] != LICENCE or not 0 < r["bytes"] < 100_000
            or r["print_year"] not in EDITIONS or r["edition"] != EDITIONS[r["print_year"]][3]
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
                     collection=PREFIX, rights=dict(uri=DEDICATION,
                     evidence="Individual TEI availability and matching Ambuda metadata.json licence"),
                     **shared),
        variants=dict(id=sid+"/sa-tei", author=a, work=w, source=s, variant="sa-tei",
                      path=path, language="sa", script="Deva", format="xml", bytes=r["bytes"],
                      sha256=r["sha256"], source_url=r["source_url"], **shared))


def validate(r, raw):
    record(r)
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
    edition = EDITIONS[r["print_year"]]
    expected = {
        "publicationStmt/availability": NOTICE, "publicationStmt/authority": "Ambuda (https://ambuda.org)",
        "publicationStmt/date": r["issued"], "notesStmt/note": PROOF,
        "titleStmt/author": ORIGINAL, "titleStmt/principal": "Arun Prasad",
        "titleStmt/respStmt/persName": "Arun Prasad", "sourceDesc/bibl/title": edition[0],
        "sourceDesc/bibl/editor": edition[1], "sourceDesc/bibl/publisher": edition[2],
        "sourceDesc/bibl/date": r["print_year"],
    }
    for key, value in expected.items():
        if field(desc, key) != value:
            raise ValueError("Changed Ambuda header: "+key)
    if desc.findtext(Q("titleStmt")+"/"+Q("title")+"[@type='main']") != r["original_title"]:
        raise ValueError("Title mismatch")
    body = text.find(Q("body"))
    if body is None or any(el.tag not in ALLOWED for el in body.iter()):
        raise ValueError("Unreviewed editorial material or missing body")
    words = "".join(body.itertext())
    stamps = ("lg","l","trailer","choice","supplied")
    counts = {tag:len(list(body.iter(Q(tag)))) for tag in stamps}
    _, groups, lines, exceptions = HYMNS[r["work_id"]]
    if (counts != r["structure"] or counts["lg"] != groups or counts["l"] != lines
            or r["original_title"] not in field(body, "trailer")
            or re.search(r"[A-Za-z?\[\]]", words)):
        raise ValueError("Unexpected script, structure or ending")
    corrections = [(field(c, "sic"), field(c, "corr")) for c in body.iter(Q("choice"))]
    reviewed = {"shrivenkateshasuprabhatam":[("", "")], "shrivenkateshaprapatti":[("पा", "पे")]}
    if (corrections != reviewed.get(r["work_id"], [])
            or any("".join(el.itertext()).strip() for el in body.iter(Q("supplied")))):
        raise ValueError("Unreviewed editorial intervention")
    for pos, group in enumerate(body.iter(Q("lg")), 1):
        content = "".join(group.itertext()).strip()
        match = re.search(r"॥\s*([०-९]+)\s*॥$", content)
        number = int(match[1]) if match else None
        if (group.get("n") != str(pos) or number != exceptions.get(pos,pos)
                or not re.search("[अ-ह]", content)):
            raise ValueError("Verse numbering or text changed")
    return root


def prepare(registry, output, cache=None):
    """Check current publisher metadata and pinned XML members without extracting the archive."""
    def read(name, limit):
        return (cache/name).read_bytes() if cache else fetch(DOWNLOADS+name, limit)

    items = json.loads(read("metadata.json", 10_000_000))["texts"]
    metadata = {i["slug"]: i for i in items}
    if len(metadata) != len(items) or registry["batch"] != PREFIX or not registry["works"]:
        raise ValueError("Invalid Ambuda batch or duplicate publisher ID")
    payloads = {}
    records = []
    with zipfile.ZipFile(io.BytesIO(read("ambuda-xml.zip", 100_000_000))) as archive:
        members = archive.namelist()
        for r in registry["works"]:
            row = record(r)
            m = metadata[r["work_id"]]
            source = m.get("source") or {}
            if (m.get("author") != {"name": ORIGINAL, "slug": AUTHOR}
                    or m.get("license") != r["metadata_licence"] or m.get("language") != "sa"
                    or m.get("title") != r["original_title"] or m.get("status") != r["proof_status"]
                    or source.get("publication_year") != r["print_year"]
                    or source.get("publisher") != EDITIONS[r["print_year"]][2]):
                raise ValueError("Independent Ambuda metadata mismatch: "+r["file"])
            name = r["file"]
            if members.count(name) != 1 or archive.getinfo(name).file_size != r["bytes"]:
                raise ValueError("Missing, duplicated or changed ZIP member: "+name)
            raw = archive.read(name)
            validate(r, raw)
            dest = output/r["path"]
            if dest in payloads or (dest.exists() and dest.read_bytes() != raw):
                raise ValueError("Duplicate or immutable local collision")
            payloads[dest] = raw
            records.append(row)
    for dest, raw in payloads.items():
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(raw)
    return records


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
    if (receipt.get("registry_sha256") != sha(raw) or not REV.fullmatch(rev)
            or receipt.get("witnesses") != len(json.loads(raw)["works"])):
        raise ValueError("Missing immutable Ambuda receipt")
    for r in json.loads(raw)["works"]:
        v = record(r)["variants"]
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
                message="Ambuda Sanskrit hymns, verified CC0 Tier A")


if __name__ == "__main__":
    main()
