"""Publish reviewed medieval editions and separate raw OCR with per-file checks."""
import argparse
import hashlib
from html.parser import HTMLParser
import json
import os
from pathlib import Path
import re
import urllib.error
import urllib.parse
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
            if "license" in (a.get("rel") or "").lower().split():
                self.rights.append(link)

    def handle_data(self, data):
        self.words.append(data)


def check_blb_record(raw):
    page = Record()
    page.feed(raw.decode("utf-8"))
    text = " ".join(" ".join(page.words).split())
    allowed = {PDM, PDM + "/", PDM + "/deed.de", PDM + "/deed.en"}
    links = {urllib.parse.urljoin("https://"+BLB+"/", link) for link in page.links}
    checks = {
        "rights": bool(page.rights) and set(page.rights) <= allowed,
        "URN": "urn:nbn:de:bsz:31-311669" in text,
        "title": "Commentarius in primum librum Sententiarum Petri Lombardi" in text,
        "author": "Bonaventura" in text,
        **{kind: f"https://{BLB}/blbtra/download/ftpack/{kind}/7621173" in links
           for kind in ("plain", "alto")},
    }
    missing = [k for k,ok in checks.items() if not ok]
    if missing:
        raise ValueError(f"BLB record failed {missing}, response bytes={len(raw)}, links={len(links)}")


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


NC = "https://creativecommons.org/licenses/by-nc/4.0"
NCSA = "https://creativecommons.org/licenses/by-nc-sa/4.0"
ZERO = "https://creativecommons.org/publicdomain/zero/1.0"
GRANTS = {NC: "CC-BY-NC-4.0", NCSA: "CC-BY-NC-SA-4.0", ZERO: "CC0-1.0"}
HELD = (OSError, ValueError, ET.ParseError, urllib.error.URLError)


def checked_tei(raw, grant, pin=None, *, allow_terminal_placeholder=False):
    if pin and (len(raw) != pin["bytes"] or sha(raw) != pin["sha256"]):
        raise ValueError("reviewed TEI changed")
    root = xml(raw)
    if root.tag not in (NS+"TEI", NS+"teiCorpus"):
        raise ValueError("not a TEI edition")
    headers = root.findall(".//"+NS+"teiHeader")
    if grant == ZERO:
        surfaces = root.findall(".//"+NS+"sourceDoc/"+NS+"surface")
        if (allow_terminal_placeholder and surfaces and not surfaces[-1].attrib
                and not len(surfaces[-1]) and not (surfaces[-1].text or "").strip()):
            surfaces = surfaces[:-1]
        if not surfaces or not all(any("".join(w.itertext()).strip()
                for line in page.iter(NS+"line") for w in line.iter(NS+"w")) for page in surfaces):
            raise ValueError("missing sourceDoc page or empty transcription")
    if not headers or (grant != ZERO and not any("".join(b.itertext()).strip() for b in root.iter(NS+"body"))):
        raise ValueError("missing header or text")
    for h in headers:
        notice = ET.tostring(h, encoding="unicode")
        urls = set(re.findall(r'https?://creativecommons\.org/((?:licenses|publicdomain)/[a-z-]+/[0-9.]+)', notice))
        if (grant == ZERO and "creativecommons.org/publicdomain/zero/1.0/" not in notice):
            raise ValueError("CC0 declaration absent")
        if urls != {grant.split(".org/")[1]} or re.search(
                r"research.only|no.derivatives|all rights reserved|by[- ](?:nc[- ])?nd\b", notice, re.I):
            raise ValueError("missing or conflicting TEI grant")
    return root


def editions():
    lta = json.loads(REGISTRY.with_name("medieval_lta_rights_audit.json").read_text())
    authors = {"Albertus": ("albert-the-great", "Albertus Magnus"),
               "Petrus Aba": ("peter-abelard", "Petrus Abaelardus"),
               "Bernardus": ("bernard-of-clairvaux", "Bernardus Claraevallensis"),
               "Petrus Lom": ("peter-lombard", "Petrus Lombardus"),
               "Nicolaus": ("nicholas-of-cusa", "Nicolaus Cusanus")}
    for e in lta["editions"]:
        a,name = next(v for k,v in authors.items() if e["author"].startswith(k))
        if e["licences"] != [NC+"/"] or e["source_url"] != "https://lta.bbaw.de/text/xml/"+e["id"]:
            raise ValueError("unexpected LTA audit")
        work = re.sub("[^a-z0-9]+", "-", e["title"].lower()).strip("-")
        yield (dict(author_id=a, author=name, work=work, title=e["title"],
                    source="lta-"+e["id"].replace("_","-"), edition=e["edition"],
                    year="", credit=f'{name}, {e["edition"]}, Latin Text Archive, BBAW, CC BY-NC 4.0',
                    source_url=e["source_url"], rights_uri=NC+"/"),
               e["source_url"], "lta.bbaw.de", NC, e, "edition-tei", "la")
    audit = json.loads(REGISTRY.with_name("medieval_priority_rights_audit.json").read_text())
    repo = next(r for r in audit["repositories"] if r["repository"].endswith("/MAA-gracilis-1-1-20"))
    for e in repo["files"]:
        m = re.fullmatch(r"(lon_)?pg-b1q([1-9]|1[0-9]|20)\.xml", e["path"])
        if not m or [u.replace("http:", "https:").rstrip("/") for u in e["tei_rights"]] != [NCSA]:
            continue
        n = m[2]
        kind = "diplomatic" if m[1] else "critical"
        url = repo["repository"].replace("https://github.com/", "https://raw.githubusercontent.com/") + "/" + repo["commit"] + "/" + e["path"]
        yield (dict(author_id="peter-gracilis", author="Petrus Gracilis",
                    work="sentences-i-lectio-"+n, title="In I Sententiarum, lectio "+n,
                    source="ldlt-"+kind, edition="LDLT, "+("London Royal 10 A I" if m[1] else "critical text"),
                    year="", credit="Jeffrey C. Witt and John T. Slotemaker, Digital Latin Library, MAA, CC BY-NC-SA 4.0",
                    source_url=e["url"], rights_uri=NCSA+"/"),
               url, "raw.githubusercontent.com", NCSA, e, kind+"-tei", "la")
    for ms,title,language in [(687,"Predigtsammlungen","gmh"),(688,"Sermones de tempore","gmh"),
                              (758,"Theologische Sammelhandschrift","mul"),(762,"Predigten, Summa confessionis","mul")]:
        url = f"https://labcontent.sbb.berlin/transkribathon-ergebnisse/UBL_Ms{ms}/UBL_Ms{ms}_all_transcriptions.xml"
        yield (dict(author_id="anonymous", author="Anonymous", work=f"leipzig-ms-{ms}-excerpts",
                    title=title+" (excerpts)", source="faithful-transcriptions", edition=f"Leipzig UB Ms {ms}",
                    year="2021", credit="Faithful Transcriptions, SBB Berlin and UB Leipzig, CC0 1.0",
                    source_url="https://lab.sbb.berlin/datensets-transkribathon/", rights_uri=ZERO+"/"),
               url, "labcontent.sbb.berlin", ZERO, None, "partial-transcription", language)


def check_leipzig(root, ms):
    expected = {"687":5, "688":26, "758":15, "762":5}
    ids = [" ".join(n.itertext()).strip() for n in root.findall(".//"+NS+"msIdentifier/"+NS+"idno")]
    if not any(re.search(r"(?<!\d)"+ms+r"(?!\d)", v) for v in ids):
        raise ValueError("Leipzig shelfmark mismatch")
    pages = root.findall(".//"+NS+"sourceDoc/"+NS+"surface")
    if len(pages) != expected[ms]:
        raise ValueError(f"Leipzig {ms}: expected {expected[ms]} surfaces, got {len(pages)}")


def collect_editions(only_leipzig=False):
    for meta,url,host,grant,pin,quality,language in editions():
        if only_leipzig and grant != ZERO:
            continue
        try:
            raw = fetch(url,host)
            root = checked_tei(raw,grant,pin)
            if grant == ZERO:
                ms = meta["edition"].split()[-1]
                check_leipzig(root, ms)
            revision = root.find(".//"+NS+"revisionDesc")
            status = revision.get("status") if revision is not None else None
            note = "Unmodified source XML. "+("Partial manuscript transcription. " if grant == ZERO else "")
            note += "TEI revision status: "+(status or "unspecified")+". See original header for full credits and scope."
            spec = dict(variant=language+"-tei",format="xml",url=url)
            common,v,data = materialize(meta,[(spec,raw)],quality,GRANTS[grant],note)[0]
            v.update(language=language,tier="A" if grant == ZERO else "B")
            yield common,v,data
        except HELD as exc:
            print("Held",url,str(exc)[:240],flush=True)


def acquire(output, cached=None, include_hus=False, include_editions=False):
    reg=json.loads(REGISTRY.read_text())
    b=reg["blb"]
    def get(url, host, cached_name):
        return (cached/cached_name).read_bytes() if cached else fetch(url,host)
    rows = []
    try:
        check_blb_record(get(b["source_url"],BLB,"record.html"))
        variants = [(v,checked_blb(b,v,get(v["url"],BLB,("plain.zip" if v["format"]=="txt" else "alto.zip"))))
                    for v in b["variants"]]
        rows = materialize(b,variants,"raw-ocr","public_domain",
                           "Provider HTR; uncorrected; 353 physical page records, 330 with recognized text. No CER established for this book. ALTO retains coordinates and abbreviations.")
    except HELD as exc:
        if not include_editions:
            raise
        print("BLB held:", exc, flush=True)
    if include_hus:
        h=reg["hus"]
        try:
            lic=get(HUS+"LICENSE.txt?download=1","zenodo.org","LICENSE.txt")
            raw=get(HUS+"Proice_omnia_edition.xml?download=1","zenodo.org","Proice_omnia_edition.xml")
            check_hus(h,lic,raw)
        except HELD as error:
            print("Hus held (not published):",error,flush=True)
        else:
            rows += materialize(h,[({"variant":"la-tei","format":"xml","url":HUS+"Proice_omnia_edition.xml?download=1"},raw)],
                                "critical-edition-tei","CC-BY-4.0","Original TEI, three manuscript witnesses; attribution to Jan Hus; separate publisher CC BY 4.0 grant.")
            print("Hus cleared and verified:",sha(raw),flush=True)
    if include_editions:
        rows.extend(collect_editions())
    if not rows:
        raise ValueError("No verified editions to publish")
    for _,v,raw in rows:
        out=output/v["path"]; out.parent.mkdir(parents=True,exist_ok=True); out.write_bytes(raw)
        print("Verified",v["path"],v["bytes"],v["sha256"],flush=True)
    return rows


def publish(rows, registry=REGISTRY):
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
    receipt=json.dumps({"registry":json.loads(registry.read_text()),"published":[v for _,v,_ in rows]},
                       indent=2,ensure_ascii=False).encode()
    print("Receipt:", "audit/"+snapshot(receipt), flush=True)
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
    return rev


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--cached",type=Path)
    p.add_argument("--include-hus",action="store_true")
    p.add_argument("--include-editions",action="store_true")
    p.add_argument("--publish",action="store_true")
    args=p.parse_args()
    rows=acquire(args.output,args.cached,args.include_hus,args.include_editions)
    if args.publish:
        publish(rows)


if __name__=="__main__":
    main()
