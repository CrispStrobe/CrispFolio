"""Import item-reviewed Reichenau prints. Keep ALTO and uncorrected text together."""
import json
import re
import urllib.request
from pathlib import Path
from mirror_medieval_priority import (
    BLB, REGISTRY, PDM, HELD, checked_blb, fetch, materialize, publish, sha, xml, REPO,
)


def validate(meta, plain, alto):
    ident = meta["source"].removeprefix("blb-")
    if (not re.fullmatch(r"\d+", ident) or meta["rights_uri"] != PDM+"/"
            or meta["source_url"] != f"https://{BLB}/blbtra/content/titleinfo/{ident}"
            or "urn:nbn:de:bsz:31-" not in meta["credit"]):
        raise ValueError("unreviewed item")
    if "variants" in meta:
        for v,raw in zip(meta["variants"], (plain,alto), strict=True):
            checked_blb(meta,v,raw)
    else:
        for kind,data in (("plain",plain),("alto",alto)):
            estimate = meta[kind+"_estimate"]
            if abs(len(data)-estimate) > max(6000,estimate*.055):
                raise ValueError(f"{kind} length {len(data)} outside catalogue rounding")
    text = plain.decode("utf-8").lstrip()
    if text.startswith("<") or len(text.split()) < 500 or "\x00" in text:
        raise ValueError("invalid plain text")
    root = xml(alto)
    if root.tag.split("}")[-1] != "alto" or root.findtext(".//{*}fileIdentifier") != ident:
        raise ValueError("wrong ALTO identity")
    pages = root.findall(".//{*}Page")
    tokens = [s.get("CONTENT","") for s in root.iterfind(".//{*}String")]
    if not pages or len(tokens) < 500:
        raise ValueError("empty recognition")
    words = set(text.split())
    sample = [s for s in tokens[::max(1,len(tokens)//1000)] if len(s)>3]
    if not sample or sum(s in words for s in sample) < len(sample)*.65:
        raise ValueError("plain and ALTO disagree")
    return len(pages)


def verify_prior():
    pin = json.loads(Path(__file__).with_name("medieval_priority_published.json").read_text())
    for item in pin["files"]:
        url = f"https://huggingface.co/datasets/{REPO}/resolve/{pin['revision']}/{item['path']}"
        with urllib.request.urlopen(url,timeout=120) as response:
            data=response.read()
        if sha(data)!=item["sha256"] or len(data)!=item["bytes"]:
            raise ValueError("prior mismatch "+item["path"])
    print("Independently verified",len(pin["files"]),"prior TEI files",pin["revision"],flush=True)


def main():
    reg=json.loads(REGISTRY.read_text())
    batch=[reg["blb"], *reg["reichenau"]]
    rows=[]
    for item in batch:
        ident=item["source"].removeprefix("blb-")
        base=f"https://{BLB}/blbtra/download/ftpack"
        try:
            plain=fetch(f"{base}/plain/{ident}",BLB)
            if plain.lstrip().lower().startswith((b"<!doctype", b"<html")):
                raise ValueError(f"HTML instead of OCR ({len(plain)} bytes)")
            alto=fetch(f"{base}/alto/{ident}",BLB)
            pages=validate(item,plain,alto)
        except HELD as exc:
            print("Held",ident,str(exc)[:180],flush=True)
            continue
        variants=[(dict(variant="la-ocr",format="txt",url=f"{base}/plain/{ident}"),plain),
                  (dict(variant="la-alto",format="xml",url=f"{base}/alto/{ident}"),alto)]
        note=f"Uncorrected BLB machine recognition. ALTO contains {pages} page records. Catalogue attribution. Check readings against the scan."
        rows.extend(materialize(item,variants,"raw-ocr","public_domain",note))
    for _,v,_ in rows:
        print("Verified",v["path"],v["bytes"],v["sha256"],flush=True)
    if rows:
        publish(rows)
    else:
        raise ValueError("No matching BLB pairs")


if __name__=="__main__":
    main()
