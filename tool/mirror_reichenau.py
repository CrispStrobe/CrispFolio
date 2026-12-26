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



def catalog_items():
    from mirror_medieval_priority import Record
    from urllib.parse import urljoin, urlsplit
    seen = set()
    for offset in (1,101,201):
        suffix = "?max=100" + (f"&offset={offset}" if offset>1 else "")
        for action in ("view","titles"):
            url = f"https://{BLB}/topic/{action}/7530707{suffix}"
            page = Record()
            try:
                page.feed(fetch(url, BLB).decode())
            except HELD as exc:
                print("Catalogue held",url,exc,flush=True)
                continue
            if "Provenienz Reichenau" not in " ".join(page.words):
                continue
            found = set()
            for href in page.links:
                u = urlsplit(urljoin(url,href))
                match = re.fullmatch(r"/blbtra/content/titleinfo/(\d+)/?",u.path)
                if match and u.hostname == BLB:
                    found.add(match[1])
            if found - seen:
                yield from sorted(found - seen)
                seen.update(found)
                break
        else:
            print("Catalogue page incomplete at offset",offset,flush=True)
    print("Distinct BLB transcription links discovered",len(seen),flush=True)


def inspect_item(ident):
    from mirror_medieval_priority import Record
    from urllib.parse import urljoin
    url = f"https://{BLB}/blbtra/content/titleinfo/{ident}"
    raw = fetch(url, BLB).decode()
    page = Record()
    page.feed(raw)
    links = {urljoin(url,h) for h in page.links}
    if not page.rights or any(r.rstrip("/") not in {PDM,PDM+"/deed.de",PDM+"/deed.en"} for r in page.rights):
        raise ValueError("missing or conflicting PDM")
    if not all(f"https://{BLB}/blbtra/download/ftpack/{fmt}/{ident}" in links for fmt in ("plain","alto")):
        raise ValueError("missing plain/ALTO link")
    text = " ".join(" ".join(page.words).split())
    urn = re.search(r"urn:nbn:de:bsz:31-\d+",text)
    title = re.search(r"<title[^>]*>(.*?)</title>",raw,re.S|re.I)
    if not urn or not title:
        raise ValueError("missing record identity")
    from html import unescape
    label = " ".join(unescape(title[1]).split()).split(" / ",1)[-1]
    if not label or len(label)>1500:
        raise ValueError("no title")
    def estimate(fmt):
        size = re.search(fmt+r"\s*\[\s*(\d+(?:[.,]\d+)?)\s*(kb|mb)", text, re.I)
        if not size:
            raise ValueError("missing download size")
        return round(float(size[1].replace(",","."))*(1024 if size[2].lower()=="kb" else 1048576))
    return dict(author_id="blb-reichenau", author="Reichenau (collection)",work="print-"+ident,
                source="blb-"+ident, title=label, edition="BLB "+urn[0],year="",
                credit="Badische Landesbibliothek Karlsruhe, "+urn[0],source_url=url,
                rights_uri=PDM+"/", plain_estimate=estimate("OCR-Text"),alto_estimate=estimate("Alto-XML"),
                language="und")


def candidates(reg):
    import time
    from huggingface_hub import HfApi
    existing = {m[1] for path in HfApi().list_repo_files(REPO,repo_type="dataset")
                if (m:=re.search(r"/blb-(\d+)/[^/]+-ocr\.txt$",path))}
    seen = set(existing)
    for meta in [reg["blb"], *reg["reichenau"]]:
        ident = meta["source"][4:]
        if ident not in seen:
            seen.add(ident)
            yield meta
    for ident in catalog_items():
        if ident in seen:
            continue
        time.sleep(.4)
        try:
            yield inspect_item(ident)
        except HELD as error:
            print("Record held",ident,error,flush=True)


def main():
    reg=json.loads(REGISTRY.read_text())
    from mirror_medieval_priority import collect_editions
    rows=list(collect_editions(only_leipzig=True))
    batch=candidates(reg)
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
        lang=item.get("language","la")
        variants=[(dict(variant=lang+"-ocr",format="txt",url=f"{base}/plain/{ident}"),plain),
                  (dict(variant=lang+"-alto",format="xml",url=f"{base}/alto/{ident}"),alto)]
        note=f"Uncorrected BLB machine recognition. ALTO contains {pages} page records. Catalogue attribution. Check readings against the scan."
        for common,v,data in materialize(item,variants,"raw-ocr","public_domain",note):
            v.update(language=lang,tier="A")
            rows.append((common,v,data))
    for _,v,_ in rows:
        print("Verified",v["path"],v["bytes"],v["sha256"],flush=True)
    if rows:
        rev = publish(rows)
        for _,v,_ in rows:
            url = f"https://huggingface.co/datasets/{REPO}/resolve/{rev}/{v['path']}"
            with urllib.request.urlopen(url,timeout=120) as response:
                data = response.read()
            if len(data)!=v["bytes"] or sha(data)!=v["sha256"]:
                raise ValueError("independent read-back mismatch "+v["path"])
        print("Independent verification passed",len(rows),rev,flush=True)
    else:
        raise ValueError("No new verified witnesses")


if __name__=="__main__":
    main()
