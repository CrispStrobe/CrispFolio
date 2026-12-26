"""Incremental, separate BLB historical OCR and optional Hus critical TEI acquisition."""
import argparse
import hashlib
from html.parser import HTMLParser
import json
import os
from pathlib import Path
import re
import urllib.error
from xml.etree import ElementTree as ET

from mirror_medieval_texts import REPO, TABLES, fetch, jsonl, load_jsonl, snapshot

REGISTRY = Path(__file__).with_name("medieval_priority_acquisition.json")
BLB = "digital.blb-karlsruhe.de"
PDM = "https://creativecommons.org/publicdomain/mark/1.0"
BY = "https://creativecommons.org/licenses/by/4.0"
HUS = "https://zenodo.org/records/18331542/files/"
NS = "{http://www.tei-c.org/ns/1.0}"
ALTO = "{http://www.loc.gov/standards/alto/ns-v3#}"


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


class Record(HTMLParser):
    def __init__(self):
        super().__init__()
        self.rights, self.links, self.words = [], [], []

    def handle_starttag(self, tag, attrs):
        if tag == "a":
            a = dict(attrs)
            link = a.get("href", "")
            self.links.append(link)
            if a.get("rel") == "license":
                self.rights.append(link)

    def handle_data(self, data):
        self.words.append(data)


def check_blb_record(raw):
    page = Record()
    page.feed(raw.decode("utf-8"))
    text = " ".join(page.words)
    # BLB localizes the Creative Commons deed link (e.g. deed.de or deed.en).
    # All accepted URLs identify the same Public Domain Mark, not a licence
    # with different conditions. Keep the single-rights-link requirement.
    allowed_rights = {PDM, PDM + "/", PDM + "/deed.de", PDM + "/deed.en"}
    if (len(page.rights) != 1 or page.rights[0] not in allowed_rights
            or "urn:nbn:de:bsz:31-311669" not in text
            or "Commentarius in primum librum Sententiarum Petri Lombardi" not in text
            or "Bonaventura" not in text
            or any(f"/blbtra/download/ftpack/{kind}/7621173" not in page.links
                   for kind in ("plain", "alto"))):
        raise ValueError("BLB record identity or rights changed")


def xml(raw):
    if re.search(rb"<!\s*(?:DOCTYPE|ENTITY)\b", raw, re.I):
        raise ValueError("unsafe XML declaration")
    return ET.fromstring(raw)


def checked_blb(meta, v, raw):
    if len(raw) != v["bytes"] or sha(raw) != v["sha256"]:
        raise ValueError("BLB payload changed")
    if v["variant"] == "la-ocr":
        if len(raw.decode("utf-8")) < 1_000_000:
            raise ValueError("BLB text truncated")
    elif v["variant"] == "la-alto":
        root = xml(raw)
        pages = root.findall(".//" + ALTO + "Page")
        if (root.tag != ALTO + "alto"
                or root.findtext(".//" + ALTO + "fileIdentifier") != "7621173"
                or len(pages) != 353
                or [p.get("PHYSICAL_IMG_NR") for p in pages] != [str(i) for i in range(1,354)]
                or sum(p.find(".//" + ALTO + "String") is not None for p in pages) != 330):
            raise ValueError("BLB ALTO identity or coverage changed")
    else:
        raise ValueError("unknown BLB variant")
    return raw


def check_hus(meta, licence, raw):
    if (hashlib.md5(licence).hexdigest() != meta["licence_md5"]
            or hashlib.md5(raw).hexdigest() != meta["xml_md5"]):
        raise ValueError("Zenodo version changed")
    text = licence.decode("utf-8").lower()
    if not (BY in text or "cc by 4.0" in text
            or "creative commons attribution 4.0" in text):
        raise ValueError("Hus licence not confirmed")
    if re.search(r"by[- ](?:nc|sa|nd)\b|noncommercial|non-commercial|no derivatives|sharealike", text):
        raise ValueError("conflicting licence")
    root = xml(raw)
    if (root.tag != NS + "TEI"
            or root.findtext(".//" + NS + "titleStmt/" + NS + "title") != "Proice omnia ista"
            or not root.findall(".//" + NS + "body")
            or {w.get("{http://www.w3.org/XML/1998/namespace}id")
                for w in root.findall(".//" + NS + "listWit/" + NS + "witness")} != {"A", "B", "C", "BC"}):
        raise ValueError("Hus edition identity or witness list changed")
    for grant in root.findall(".//" + NS + "licence"):
        if (grant.get("target") or "").rstrip("/") != BY:
            raise ValueError("conflicting TEI licence")
    return raw


def materialize(meta, variants, quality, licence, notes):
    a,w,s = [meta[k] for k in ("author_id","work","source")]
    wid, sid = f"{a}/{w}", f"{a}/{w}/{s}"
    base = f"authors/{a}/works/{w}"
    records = [
        dict(id=a,name=meta["author"],works_path=f"authors/{a}/works"),
        dict(id=wid,author=a,work=w,title=meta["title"],directory=base),
        dict(id=sid,author=a,work=w,source=s,title=meta["edition"],year=meta["year"],
             publisher=meta["credit"],licence=licence,credit=meta["credit"],url=meta["source_url"],
             collection="medieval-priority",quality=quality,notes=notes,
             rights=dict(uri=meta["rights_uri"],evidence=meta.get("rights_evidence",meta["source_url"]))),
    ]
    rows = []
    for v,raw in variants:
        vid = v["variant"]
        path = f"{base}/{s}/{vid}.{v['format']}"
        vr = dict(id=f"{sid}/{vid}",author=a,work=w,source=s,variant=vid,path=path,
                  language="la",format=v["format"],licence=licence,credit=meta["credit"],
                  bytes=len(raw),sha256=sha(raw),quality=quality,notes=notes,source_url=v["url"])
        rows.append((records,vr,raw))
    return rows


def merge(tables, manifest, rows):
    for common,variant,_ in rows:
        for t,r in zip(TABLES, [*common,variant]):
            old = tables[t].setdefault(r["id"],r)
            if t in ("sources","variants") and old != r:
                raise ValueError("catalog collision: " + r["id"])
        key = variant["id"]
        nested = dict(id=key,author=tables["authors"][common[0]["id"]],
                      work=tables["works"][common[1]["id"]],source=common[2],
                      variant={k:v for k,v in variant.items() if k not in ("author","work","source")})
        if manifest.setdefault(key,nested) != nested:
            raise ValueError("manifest collision: " + key)


def acquire(output, cached=None, include_hus=False):
    reg=json.loads(REGISTRY.read_text())
    b=reg["blb"]
    def get(url, host, cached_name):
        return (cached/cached_name).read_bytes() if cached else fetch(url,host)
    check_blb_record(get(b["source_url"],BLB,"record.html"))
    variants = [(v,checked_blb(b,v,get(v["url"],BLB,("plain.zip" if v["format"]=="txt" else "alto.zip"))))
                for v in b["variants"]]
    rows = materialize(b,variants,"raw-ocr","public_domain",
                       "Provider HTR; uncorrected; 353 physical page records, 330 with recognized text. No CER established for this book. ALTO retains coordinates and abbreviations.")
    if include_hus:
        h=reg["hus"]
        try:
            lic=get(HUS+"LICENSE.txt?download=1","zenodo.org","LICENSE.txt")
            raw=get(HUS+"Proice_omnia_edition.xml?download=1","zenodo.org","Proice_omnia_edition.xml")
            check_hus(h,lic,raw)
        except (urllib.error.URLError, TimeoutError, ValueError, ET.ParseError) as error:
            print("Hus held (not published):",error,flush=True)
        else:
            rows += materialize(h,[({"variant":"la-tei","format":"xml","url":HUS+"Proice_omnia_edition.xml?download=1"},raw)],
                                "critical-edition-tei","CC-BY-4.0","Original TEI, three manuscript witnesses; attribution to Jan Hus; separate publisher CC BY 4.0 grant.")
            print("Hus cleared and verified:",sha(raw),flush=True)
    for _,v,raw in rows:
        out=output/v["path"]; out.parent.mkdir(parents=True,exist_ok=True); out.write_bytes(raw)
        print("Verified",v["path"],v["bytes"],v["sha256"],flush=True)
    return rows


def publish(rows):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    api=HfApi(token=os.environ["HF_TOKEN"])
    rev=api.repo_info(REPO,repo_type="dataset").sha
    existing=set(api.list_repo_files(REPO,repo_type="dataset",revision=rev))
    def remote(path,revision=rev):
        return Path(hf_hub_download(REPO,path,repo_type="dataset",revision=revision,token=api.token)).read_bytes()
    tables={t:load_jsonl(remote(f"catalog/{t}.jsonl")) for t in TABLES}
    manifest=load_jsonl(remote("manifest.jsonl"))
    merge(tables,manifest,rows)
    files={v["path"]:raw for _,v,raw in rows}
    receipt=json.dumps({"registry":json.loads(REGISTRY.read_text()),"published":[v for _,v,_ in rows]},
                       indent=2,ensure_ascii=False).encode()
    files["audit/"+snapshot(receipt)]=receipt
    files.update({f"catalog/{t}.jsonl":jsonl(tables[t]) for t in TABLES})
    files["manifest.jsonl"]=jsonl(manifest)
    ops=[]
    for path,raw in files.items():
        if path in existing:
            if remote(path)==raw:
                continue
            if not (path.startswith("catalog/") or path=="manifest.jsonl"):
                raise ValueError("refusing overwrite: "+path)
        ops.append(CommitOperationAdd(path_in_repo=path,path_or_fileobj=raw))
    if ops:
        rev=api.create_commit(repo_id=REPO,repo_type="dataset",revision="main",parent_commit=rev,
                              operations=ops,commit_message="MED: priority historical and critical edition witnesses").oid
    for path,raw in files.items():
        if sha(remote(path,rev))!=sha(raw):
            raise ValueError("HF read-back mismatch: "+path)
    print("Verified HF revision:",rev,flush=True)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--cached",type=Path)
    p.add_argument("--include-hus",action="store_true")
    p.add_argument("--publish",action="store_true")
    args=p.parse_args()
    rows=acquire(args.output,args.cached,args.include_hus)
    if args.publish:
        publish(rows)


if __name__=="__main__":
    main()
