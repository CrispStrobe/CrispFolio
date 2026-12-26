#!/usr/bin/env python3
"""Mirror version-verified Sefaria scholarly and historical JSON e-texts."""
import argparse
import json
import os
from pathlib import Path
import re
import time
from urllib.parse import urlparse
from urllib.request import urlopen, Request
from html import unescape

from mirror_hq_etext import sha, verify, jsonl, load_jsonl, TABLES, REPO

REGISTRY = Path(__file__).with_name("hq_hebrew_works.json")
LICENSES = {"Public Domain", "PD"}


def stats(payload):
    def flatten(node):
        if isinstance(node, str):
            yield node
        elif isinstance(node, dict):
            for item in node.values():
                yield from flatten(item)
        elif isinstance(node, list):
            for item in node:
                yield from flatten(item)
        else:
            raise ValueError("unexpected Sefaria text structure")
    words = marked = 0
    for segment in flatten(payload["text"]):
        text = unescape(re.sub(r"<[^>]*>", "", segment))
        for word in re.findall(r"[\u05d0-\u05ea\u0591-\u05bd\u05bf\u05c1\u05c2\u05c4\u05c5\u05c7]+", text):
            if re.search(r"[\u05d0-\u05ea]", word):
                words += 1
                marked += bool(re.search(r"[\u05b0-\u05bc\u05c7]", word))
    return {"hebrew_script_words": words, "marked_words": marked}


def checked(row, raw, versions):
    verify(raw, row, row["title"])
    j = json.loads(raw)
    expected = {"title":row["title"], "versionTitle":row["source"]["versionTitle"],
                "language":"he", "license":row["source"]["license"]}
    if any(j.get(k) != v for k,v in expected.items()) or not j.get("text"):
        raise ValueError("edition changed")
    if expected["license"] not in LICENSES or row["source"]["rights"]["pass"] is not True:
        raise ValueError("rights not cleared")
    matches = [v for v in versions if v.get("versionTitle")==expected["versionTitle"] and v.get("language")=="he"]
    if len(matches) != 1 or matches[0].get("license") != expected["license"]:
        raise ValueError("live version rights changed")
    if stats(j) != row["pointing"]:
        raise ValueError("text statistics mismatch")


def get(url, hosts):
    p = urlparse(url)
    if p.scheme != "https" or p.hostname not in hosts or p.username or p.password:
        raise ValueError("source URL invalid")
    for attempt in range(3):
        try:
            with urlopen(Request(url, headers={"User-Agent":"CrispFolio historical text mirror/1.0"}),timeout=120) as response:
                final = urlparse(response.url)
                if final.scheme != "https" or final.hostname not in hosts:
                    raise ValueError("unexpected source redirect")
                return response.read()
        except OSError:
            if attempt == 2: raise
            time.sleep(2**attempt)


def records(row):
    a,w,s,v=(row[k] for k in ("author","work","source_id","variant"))
    ident=f"{a}/{w}/{s}/{v}"
    directory=f"authors/{a}/works/{w}"
    if row["path"]!=f"{directory}/{s}/{v}.json" or any(not re.fullmatch(r"[a-z0-9][a-z0-9-]*",k) for k in (a,w,s,v)):
        raise ValueError("unexpected variant path")
    url=row["source"]["url"]
    credit=f"{row['author_name']}, {row['title']}, {row['source']['versionTitle']}; Sefaria and edition contributors; public domain, {url}"
    notes="Version-level rights and exact export JSON checked; not raw OCR. No independent full-vocalization accuracy claim."
    if row["language"]=="arc":
        notes+=" Predominantly Aramaic with Hebrew passages; Sefaria's export language code is he."
    return {
      "authors":{"id":a,"name":row["author_name"],"works_path":f"authors/{a}/works"},
      "works":{"id":f"{a}/{w}","author":a,"work":w,"title":row["title"],"directory":directory},
      "sources":{"id":f"{a}/{w}/{s}","author":a,"work":w,"source":s,"title":row["title"],
                 "original_title":row["heTitle"],"edition":row["source"]["versionTitle"],"publisher":"Sefaria",
                 "licence":"LicenseRef-Public-Domain","credit":credit,"url":url,"notes":notes,
                 "quality":"transcription","collection":"high-quality-hebrew-aramaic-etext",
                 "rights":{"pass":True,"basis":row["source"]["rights"]["basis"],"api":row["rights_api"],"label":row["source"]["license"]}},
      "variants":{"id":ident,"author":a,"work":w,"source":s,"variant":v,"language":row["language"],"format":"json",
                  "path":row["path"],"licence":"LicenseRef-Public-Domain","credit":credit,"bytes":row["bytes"],
                  "sha256":row["sha256"],"quality":"transcription","notes":notes,"source_url":url,"pointing":row["pointing"]}
    }


def merge(tables,manifest,rows):
    for row in rows:
        rec=records(row)
        for t,r in rec.items():
            previous=tables[t].get(r["id"])
            if previous is not None and t in ("sources","variants") and previous!=r:
                raise ValueError("catalog collision: "+r["id"])
            tables[t].setdefault(r["id"],r)
        key=rec["variants"]["id"]
        nested=dict(id=key,author=tables["authors"][rec["authors"]["id"]],work=tables["works"][rec["works"]["id"]],
                    source=tables["sources"][rec["sources"]["id"]],variant={k:v for k,v in rec["variants"].items() if k not in ("author","work","source")})
        if key in manifest and manifest[key]!=nested:
            raise ValueError("manifest collision: "+key)
        manifest[key]=nested


def publish(rows, output):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError
    token=os.environ.get("HF_TOKEN")
    if not token: raise RuntimeError("HF_TOKEN missing")
    api=HfApi(token=token)
    audit=REGISTRY.read_bytes()
    audit_path="audit/hq_hebrew_etext_"+sha(audit)+".json"
    def remote(path,rev):
        return Path(hf_hub_download(REPO,path,repo_type="dataset",revision=rev,token=token)).read_bytes()
    for attempt in range(3):
        rev=api.repo_info(REPO,repo_type="dataset",revision="main").sha
        files=set(api.list_repo_files(REPO,repo_type="dataset",revision=rev))
        tables={t:load_jsonl(remote(f"catalog/{t}.jsonl",rev)) for t in TABLES}
        manifest=load_jsonl(remote("manifest.jsonl",rev))
        merge(tables,manifest,rows)
        catalogs={f"catalog/{t}.jsonl":tables[t] for t in TABLES}
        catalogs["manifest.jsonl"]=manifest
        ops=[]
        def add(path,data,mutable=False):
            if path in files:
                if remote(path,rev)==data:return
                if not mutable:raise ValueError("refusing to overwrite "+path)
            ops.append(CommitOperationAdd(path_in_repo=path,path_or_fileobj=data))
        for row in rows:add(row["path"],(output/row["path"]).read_bytes())
        add(audit_path,audit)
        for path,table in catalogs.items():add(path,jsonl(table),mutable=True)
        try:
            if ops:
                rev=api.create_commit(repo_id=REPO,repo_type="dataset",revision="main",parent_commit=rev,
                                      operations=ops,commit_message="HQ Hebrew/Aramaic: version-verified Sefaria e-texts").oid
            break
        except HfHubHTTPError as err:
            if attempt==2 or err.response.status_code not in (409,412):raise
            time.sleep(2**attempt)
    for row in rows:verify(remote(row["path"],rev),row,row["path"])
    for path,table in catalogs.items():
        if load_jsonl(remote(path,rev))!=table:raise ValueError("remote catalog mismatch")
    if remote(audit_path,rev)!=audit:raise ValueError("remote audit mismatch")
    print("Verified HF revision:",rev)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cache",type=Path)
    parser.add_argument("--output",type=Path,required=True)
    parser.add_argument("--publish",action="store_true")
    args=parser.parse_args()
    rows=json.loads(REGISTRY.read_text())["works"]
    if len({r["path"] for r in rows})!=len(rows):raise ValueError("duplicate paths")
    for row in rows:
        records(row)
        if args.cache:
            raw=(args.cache/(row["id"]+".json")).read_bytes()
            api=(args.cache/(row["id"]+".versions.json")).read_bytes()
        else:
            raw=get(row["source"]["url"],{"storage.googleapis.com"})
            api=get(row["rights_api"],{"www.sefaria.org","sefaria.org"})
        checked(row,raw,json.loads(api))
        out=args.output/row["path"];out.parent.mkdir(parents=True,exist_ok=True);out.write_bytes(raw)
        print("Verified",row["path"],len(raw),flush=True)
    if args.publish:publish(rows,args.output)


if __name__=="__main__":main()
