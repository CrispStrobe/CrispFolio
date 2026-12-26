"""Item-pinned historical Arabic and Judaica corpus. Preserve raw OCR and PDFs."""
import hashlib
import json
from pathlib import Path
import re
from urllib.parse import quote, urlencode
from urllib.error import URLError
from concurrent.futures import ThreadPoolExecutor

from mirror_medieval_texts import fetch, storage_copy

HISTORICAL = Path(__file__).with_name("historical_islamic_works.json")
PDM = "https://creativecommons.org/publicdomain/mark/1.0"


def rows(reg):
    return reg["texts"] + reg["documents"]


def verify(row, data):
    if (len(data) != row["bytes"] or hashlib.sha256(data).hexdigest() != row["sha256"]
            or hashlib.sha1(data).hexdigest() != row["sha1"]):
        raise ValueError("historical payload changed: " + row["path"])
    if row["path"].endswith(".pdf"):
        if not data.startswith(b"%PDF-") or b"%%EOF" not in data[-4096:]:
            raise ValueError("invalid PDF")
    elif not row["path"].endswith(".txt") or len(data.decode("utf-8").strip()) < 1000:
        raise ValueError("invalid OCR")


def get(row):
    ident = row["identifier"]
    if not re.fullmatch(r"[a-zA-Z0-9_.-]+", ident) or ".." in ident:
        raise ValueError("bad IA ID")
    for field in ("author", "work", "source", "language"):
        if not re.fullmatch(r"[a-z0-9][a-z0-9_-]*", row[field]):
            raise ValueError("bad catalog field")
    suffix = "facsimile.pdf" if row["path"].endswith(".pdf") else "ocr.txt"
    path = f'authors/{row["author"]}/works/{row["work"]}/{row["source"]}/{row["language"]}-{suffix}'
    if path != row["path"] or row["rights_uri"] != PDM:
        raise ValueError("invalid path or rights")
    md = json.loads(fetch("https://archive.org/metadata/" + ident, "archive.org"))
    meta = md["metadata"]
    if str(meta.get("access-restricted-item", "false")).lower() not in ("false","0","none",""):
        raise ValueError("restricted IA item")
    if ident == "kitabalfihrist00ibna" or row.get("commons_title"):
        # The same exact scan is marked PDM on Commons; IA has no rights field.
        title = row.get("commons_title","File:Kitâb al-Fihrist (IA kitabalfihrist00ibna).pdf")
        url = "https://commons.wikimedia.org/w/api.php?" + urlencode(dict(
            action="query",titles=title,prop="imageinfo",iiprop="url|sha1|size|extmetadata",format="json"))
        d = json.loads(fetch(url,"wikimedia.org"))
        info = next(iter(d["query"]["pages"].values()))["imageinfo"][0]
        if (info["sha1"]!=row["sha1"] or info["size"]!=row["bytes"] or
            info["extmetadata"]["LicenseShortName"]["value"].lower()!="public domain"):
            raise ValueError("Commons rights or file changed")
    elif meta.get("licenseurl","").replace("http:","https:",1).rstrip("/") != PDM:
        raise ValueError("IA rights changed")
    files = [f for f in md["files"] if f.get("format") == row.get("ia_format","DjVuTXT")
             and not f.get("private") and f.get("sha1")==row["sha1"] and int(f["size"])==row["bytes"]]
    if len(files)!=1 or row["download_url"] != "https://archive.org/download/" + ident + "/" + quote(files[0]["name"]):
        raise ValueError("IA file metadata changed")
    try:
        return fetch(row["download_url"],"archive.org")
    except URLError:
        return storage_copy(md,ident,files[0]["name"])


def acquire(reg,output,local=False):
    entries=rows(reg)
    if len({r["path"] for r in entries}) != len(entries):
        raise ValueError("duplicate paths")
    def acquire_one(row):
        path=output/row["path"]
        if local:
            raw=path.read_bytes()
        else:
            raw=get(row)
        verify(row,raw)
        if path.exists() and path.read_bytes()!=raw:
            raise ValueError("local collision")
        path.parent.mkdir(parents=True,exist_ok=True)
        path.write_bytes(raw)
        print("Verified historical",row["path"],row["bytes"],flush=True)
    with ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(acquire_one,entries))


def add_historical(c,reg):
    for w in rows(reg):
        a,b,s=(w[k] for k in ("author","work","source"))
        pdf=w["path"].endswith(".pdf")
        v=w["language"]+("-facsimile" if pdf else "-ocr")
        quality="facsimile" if pdf else "raw-ocr"
        data=(Path(c.out)/w["path"]).read_bytes()
        verify(w,data)
        c.add_author(a,w["author_name"])
        c.add_work(a,b,w["work_title"])
        c.add_source(a,b,s,dict(title=w["source_title"],publisher=w["publisher"],year=w["year"],
                     licence="public_domain",credit=w["credit"],url=w["source_url"],notes=w["notes"],
                     quality=quality,rights=dict(uri=w["rights_uri"],evidence=w["rights_evidence"]),
                     collection="historical-arabic-judaica"))
        c.add_variant(a,b,s,v,dict(path=w["path"],language=w["language"],format="pdf" if pdf else "txt",
                      licence="public_domain",credit=w["credit"],bytes=w["bytes"],sha256=w["sha256"],
                      quality=quality,notes=w["notes"],source_url=w["download_url"]))


if __name__=="__main__":
    import argparse
    from build_hf_catalog import Catalog
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--local",action="store_true")
    a=p.parse_args()
    reg=json.loads(HISTORICAL.read_bytes())
    acquire(reg,a.output,a.local)
    c=Catalog(str(a.output))
    add_historical(c,reg)
    print("Verified",len(c.variants),"historical variants")
