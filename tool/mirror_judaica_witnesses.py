#!/usr/bin/env python3
"""Acquire and publish independent Judaica witnesses, without touching existing pins."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import os
from pathlib import Path
import re
import time
from urllib.parse import quote,urlparse
from urllib.request import Request,urlopen

from kaufmann_mishnah import (build as build_kaufmann,digest,dump,ITEM,DOCX,SOURCE,SOURCE_PAGE,
    SOURCE_SHA,SOURCE_SHA1,SOURCE_BYTES,ATTACHMENT,LICENCE as KLICENCE)
from judaica_wikisource import build as build_wiki,LICENSE_URL as WIKI_LICENCE_URL
from mirror_hq_etext import TABLES,REPO,jsonl,load_jsonl,verify
from mirror_hq_hebrew import get,stats
from mirror_torahcloud_discovery import checked,segments,records as sefaria_records,validate_row
from residual_sefaria import build as build_residual

ROOT=Path(__file__).resolve().parent
REGISTRY=ROOT/"judaica_witnesses.json"
BASE=ROOT/"torahcloud_editions.json"
LICENSE_PD="LicenseRef-Public-Domain"
ADDITIONAL=[
    dict(title="Aderet Eliyahu",display_title="Aderet Eliyahu (Vilna Gaon)",version="Aderet Eliyahu, Halberstadt, 1860",
         author="vilna-gaon",author_name="Elijah of Vilna",work="aderet-eliyahu",file="aderet-ga.json",
         url="https://storage.googleapis.com/sefaria-export/json/Tanakh/Acharonim%20on%20Tanakh/Aderet%20Eliyahu/Aderet%20Eliyahu/Hebrew/Aderet%20Eliyahu%2C%20Halberstadt%2C%201860.json"),
    dict(title="Aderet Eliyahu (Rabbi Yosef Chaim)",display_title="Aderet Eliyahu (Yosef Hayyim)",version="Aderet Eliyahu, Livorno 1864",
         author="yosef-hayyim",author_name="Yosef Hayyim",work="aderet-eliyahu",file="aderet-yc.json",
         url="https://storage.googleapis.com/sefaria-export/json/Tanakh/Acharonim%20on%20Tanakh/Aderet%20Eliyahu%20%28Rabbi%20Yosef%20Chaim%29/Hebrew/Aderet%20Eliyahu%2C%20Livorno%201864.json"),
]

def get_archive(url):
    p=urlparse(url)
    if p.scheme!="https" or p.hostname!="archive.org":raise ValueError("invalid archive URL")
    with urlopen(Request(url,headers={"User-Agent":"CrispFolio historical text mirror/1.0"}),timeout=120) as r:
        q=urlparse(r.url)
        if q.scheme!="https" or not(q.hostname=="archive.org" or q.hostname.endswith(".archive.org")):
            raise ValueError("unexpected archive redirect")
        return r.read()

def verify_archive_metadata():
    j=json.loads(get_archive("https://archive.org/metadata/"+ITEM))
    m=j["metadata"]; f=[x for x in j["files"] if x["name"]==DOCX]
    if (m.get("licenseurl","").rstrip("/") not in ("http://creativecommons.org/licenses/by-sa/3.0","https://creativecommons.org/licenses/by-sa/3.0")
        or m.get("creator")!="Rabbi Dan Be'eri" or m.get("date")!="2017-02-20" or len(f)!=1
        or f[0].get("sha1")!=SOURCE_SHA1 or int(f[0].get("size",0))!=SOURCE_BYTES):
        raise ValueError("Kaufmann source metadata/rights drift")

def sefaria_rows(out,cache=None):
    rows=[]
    for spec in ADDITIONAL:
        url=spec["url"]
        api="https://www.sefaria.org/api/texts/versions/"+quote(spec["title"].replace(" ","_"),safe="")
        authors_api="https://www.sefaria.org/api/v2/raw/index/"+quote(spec["title"].replace(" ","_"),safe="")
        versions=json.loads(get(api,{"www.sefaria.org","sefaria.org"}))
        index=json.loads(get(authors_api,{"www.sefaria.org","sefaria.org"}))
        if index.get("authors")!=[spec["author"]] or index.get("title")!=spec["title"]:
            raise ValueError("homonymous work identity drift")
        matches=[v for v in versions if v.get("versionTitle")==spec["version"] and v.get("language")=="he"]
        if len(matches)!=1 or matches[0].get("license")!="Public Domain":
            raise ValueError("historical version grant missing")
        v=matches[0]
        raw=(Path(cache)/spec["file"]).read_bytes() if cache else get(url,{"storage.googleapis.com"})
        j=json.loads(raw)
        ss=list(segments(j["text"]))
        n=sum(bool(re.sub(r"<[^>]*>","",s).strip()) for s in ss)
        source="sefaria-tc-"+digest((spec["title"]+"|"+spec["version"]+"|he").encode())[:12]
        path=f"authors/{spec['author']}/works/{spec['work']}/{source}/he-json.json"
        credit=f"{spec['author_name']}, {spec['title']}; {spec['version']}; Sefaria; {LICENSE_PD}; {v.get('versionSource')}; {url}; source JSON unchanged."
        scope="Exact historical-edition export, independently verified author identity. Distinct from other works called Aderet Eliyahu; no assumed TorahCloud match or independent proofreading."
        row=dict(id=source+"-he",kind="sefaria-exact",title=spec["title"],display_title=spec["display_title"],
                 author=spec["author"],author_name=spec["author_name"],work=spec["work"],source_id=source,variant="he-json",
                 language="he",export_language="he",licence=LICENSE_PD,tier="A",path=path,sha256=digest(raw),bytes=len(raw),
                 credit=credit,source_url=url,version=spec["version"],api=api,source_license="Public Domain",
                 version_source=v.get("versionSource"),version_notes=v.get("versionNotes",""),heTitle=j["heTitle"],
                 categories=j["categories"],pointing=stats(j),nonempty_segments=n,empty_segments=len(ss)-n,scope=scope,
                 authors_api=authors_api)
        checked(row,raw,versions)
        dest=out/path;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(raw)
        rows.append(row)
    return rows

def attachments(rows,out):
    info={ATTACHMENT:dict(path=ATTACHMENT,sha256=SOURCE_SHA,bytes=SOURCE_BYTES,licence=KLICENCE,source_url=SOURCE,
                         credit="Rabbi Dan Be'eri, original editable DOCX, 2017, "+SOURCE_PAGE)}
    for r in rows:
        for p in r.get("source_pages",[])+r.get("index_pages",[]):
            record=dict(path=p["path"],sha256=p["sha256"],bytes=p["bytes"],licence="CC-BY-SA-4.0",
                        source_url=p["permalink"],credit="Hebrew Wikisource contributors; "+p["permalink"]+"; "+p["history"])
            if record["path"] in info and info[record["path"]]!=record:raise ValueError("source attachment collision")
            info[record["path"]]=record
    for a in info.values():verify((out/a["path"]).read_bytes(),a,a["path"])
    return sorted(info.values(),key=lambda x:x["path"])

def build(out,source_cache=None,wiki_cache=None):
    verify_archive_metadata()
    raw=(Path(source_cache)/DOCX).read_bytes() if source_cache else get_archive(SOURCE)
    rows,ka=build_kaufmann(raw,json.loads(BASE.read_text())["works"],out)
    wiki,wa=build_wiki(out,wiki_cache)
    rows+=wiki+sefaria_rows(out,source_cache)+build_residual(out)
    registry=dict(schema=1,scope="Independent archive/Wikisource/historical Sefaria witnesses; never TorahCloud assets",works=rows,
                  attachments=attachments(rows,out))
    assert len({r["path"] for r in rows})==len(rows)==len({r["sha256"] for r in rows})
    return registry,dict(kaufmann=ka,wikisource=wa)

def validate(r):
    keys=("author","work","source_id","variant")
    if any(not re.fullmatch(r"[a-z0-9][a-z0-9-]*",r[k]) for k in keys):
        raise ValueError("unsafe ID")
    a,w,s,v=(r[k] for k in keys)
    if r["path"]!=f"authors/{a}/works/{w}/{s}/{v}.json":
        raise ValueError("invalid path")
    allowed={"kaufmann-docx":(KLICENCE,"B"),"wikisource-he":("CC-BY-SA-4.0","B")}
    if not r["credit"] or not r["scope"]:
        raise ValueError("missing provenance")
    if r["kind"]=="sefaria-exact":
        validate_row(r)
        if (r["language"],r["source_license"]) not in {("he","Public Domain"),("he","CC-BY-NC"),("en","CC0")}:
            raise ValueError("unapproved residual edition grant")
        if r["language"]=="en" and (r["version"]!="Sefaria Community Translation" or r.get("quality")!="unreviewed-community-translation"):
            raise ValueError("translation quality/provenance mismatch")
    elif allowed.get(r["kind"])!=(r["licence"],r["tier"]):
        raise ValueError("rights mismatch")
    if r["kind"]=="kaufmann-docx" and (r["source_sha256"]!=SOURCE_SHA or r["source_document"]!=ATTACHMENT):
        raise ValueError("Kaufmann provenance mismatch")

def records(r):
    validate(r)
    if r["kind"]=="sefaria-exact":
        rec=sefaria_records(r)
        rec["sources"]["collection"]="independent-judaica-witnesses"
        if r.get("quality"):
            for t in ("sources","variants"):
                rec[t]["quality"]=r["quality"]
            rec["variants"]["word_count"]=r["word_count"]
            rec["sources"]["rights"]["authors_api"]=r["authors_api"]
            if r["language"]=="en":
                rec["sources"]["translation_review"]="unreviewed; method and translator identities not established"
                rec["variants"]["translation_review"]="unreviewed"
        return rec
    a,w,s,v=(r[k] for k in ("author","work","source_id","variant"))
    directory=f"authors/{a}/works/{w}"
    ident=f"{a}/{w}/{s}/{v}"
    source=dict(id=f"{a}/{w}/{s}",author=a,work=w,source=s,title=r["title"],original_title=r["heTitle"],edition=r["version"],
                publisher="Internet Archive / Dan Be'eri" if r["kind"]=="kaufmann-docx" else "Hebrew Wikisource",
                licence=r["licence"],credit=r["credit"],url=r["source_url"],notes=r["scope"],
                quality="transcription",collection="independent-judaica-witnesses",
                rights=dict(pass_=True,license_url=r["source_licence_url"],tier="B"))
    source["rights"]["pass"]=source["rights"].pop("pass_")
    for k in ("source_document","source_sha256","source_pages","index_pages"):
        if k in r: source[k]=r[k]
    return {"authors":dict(id=a,name=r["author_name"],works_path=f"authors/{a}/works"),
            "works":dict(id=f"{a}/{w}",author=a,work=w,title=r["title"],directory=directory),
            "sources":source,
            "variants":dict(id=ident,author=a,work=w,source=s,variant=v,language=r["language"],format="json",path=r["path"],
                            licence=r["licence"],credit=r["credit"],bytes=r["bytes"],sha256=r["sha256"],quality="transcription",
                            notes=r["scope"],source_url=r["source_url"],pointing=r["pointing"],tier=r["tier"],
                            nonempty_segments=r["nonempty_segments"],empty_segments=r["empty_segments"])}

def merge(tables,manifest,rows,*,record_builder=records):
    by_sha={v.get("sha256"):k for k,v in tables["variants"].items()}
    by_path={v.get("path"):k for k,v in tables["variants"].items()}
    for row in rows:
        rec=record_builder(row);key=rec["variants"]["id"]
        for found in (by_sha.get(row["sha256"]),by_path.get(row["path"])):
            if found is not None and found!=key:
                raise ValueError("duplicate exact source payload already exists: "+found)
        for t,r in rec.items():
            previous=tables[t].get(r["id"])
            if previous is not None and t in ("sources","variants") and previous!=r:raise ValueError("catalog collision "+r["id"])
            tables[t].setdefault(r["id"],r)
        nested=dict(id=key,author=tables["authors"][rec["authors"]["id"]],work=tables["works"][rec["works"]["id"]],
                    source=tables["sources"][rec["sources"]["id"]],
                    variant={k:v for k,v in rec["variants"].items() if k not in ("author","work","source")})
        if key in manifest and manifest[key]!=nested:raise ValueError("manifest collision "+key)
        manifest[key]=nested;by_sha[row["sha256"]]=key;by_path[row["path"]]=key

def publish(registry,out,*,registry_path=REGISTRY,merge_rows=merge):
    from huggingface_hub import HfApi,CommitOperationAdd,hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError
    token=os.environ.get("HF_TOKEN")
    if not token:raise RuntimeError("HF_TOKEN missing")
    api=HfApi(token=token)
    audit=registry_path.read_bytes()
    audit_path="audit/judaica_witnesses_"+digest(audit)+".json"
    assets=registry["works"]+registry["attachments"]
    def remote(path,rev):
        return Path(hf_hub_download(REPO,path,repo_type="dataset",revision=rev,token=token)).read_bytes()
    for attempt in range(3):
        rev=api.repo_info(REPO,repo_type="dataset",revision="main").sha
        files=set(api.list_repo_files(REPO,repo_type="dataset",revision=rev))
        tables={t:load_jsonl(remote(f"catalog/{t}.jsonl",rev)) for t in TABLES}
        manifest=load_jsonl(remote("manifest.jsonl",rev))
        merge_rows(tables,manifest,registry["works"])
        catalogs={f"catalog/{t}.jsonl":tables[t] for t in TABLES}
        catalogs["manifest.jsonl"]=manifest
        ops=[]
        def add(path,data,mutable=False):
            if path in files:
                if remote(path,rev)==data:return
                if not mutable:raise ValueError("immutable path collision "+path)
            ops.append(CommitOperationAdd(path_in_repo=path,path_or_fileobj=data))
        for r in assets:
            data=(out/r["path"]).read_bytes();verify(data,r,r["path"]);add(r["path"],data)
        add(audit_path,audit)
        for path,table in catalogs.items():add(path,jsonl(table),mutable=True)
        try:
            if ops:rev=api.create_commit(repo_id=REPO,repo_type="dataset",revision="main",parent_commit=rev,
                                         operations=ops,commit_message="Independent Judaica witnesses: "+registry_path.stem).oid
            break
        except HfHubHTTPError as err:
            if attempt==2 or err.response.status_code not in (409,412):raise
            time.sleep(2**attempt)
    def check_remote(r):verify(remote(r["path"],rev),r,r["path"])
    with ThreadPoolExecutor(max_workers=6) as pool:list(pool.map(check_remote,assets))
    for path,table in catalogs.items():
        if load_jsonl(remote(path,rev))!=table:raise ValueError("remote catalog mismatch")
    if remote(audit_path,rev)!=audit:raise ValueError("remote registry mismatch")
    return rev

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output",type=Path,required=True)
    parser.add_argument("--prepare",action="store_true",help="write locally reviewed registry")
    parser.add_argument("--source-cache",type=Path)
    parser.add_argument("--wiki-cache",type=Path)
    parser.add_argument("--publish",action="store_true")
    args=parser.parse_args()
    if args.publish and (args.prepare or args.source_cache or args.wiki_cache):
        raise ValueError("publisher must regenerate from authoritative sources")
    registry,audit=build(args.output,args.source_cache,args.wiki_cache)
    if args.prepare:
        REGISTRY.write_bytes(dump(registry));(ROOT/"judaica_witnesses_audit.json").write_bytes(dump(audit))
    elif registry!=json.loads(REGISTRY.read_text()):
        raise ValueError("independent source/derived payload drift; re-review required")
    for r in registry["works"]:
        validate(r);verify((args.output/r["path"]).read_bytes(),r,r["path"])
    print("verified",len(registry["works"]),"reader editions,",len(registry["attachments"]),"source attachments",flush=True)
    if args.publish:
        rev=publish(registry,args.output)
        (args.output/"receipt.json").write_bytes(dump(dict(revision=rev,registry_sha256=digest(REGISTRY.read_bytes()))))
        print("Verified HF revision:",rev,flush=True)
if __name__=="__main__":main()
