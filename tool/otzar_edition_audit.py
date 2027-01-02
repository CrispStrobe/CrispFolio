"""Reconcile Otzar discovery targets against exact original-language editions.

Archive only targeted official Sefaria metadata and the acquisition decision;
the discovery-site HTML/catalogue is not copied into the repository.
"""
from __future__ import annotations
import argparse, html, json, re, time
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.parse import quote, unquote, urlsplit
from otzar_acquire import canonical, dump, get, LICENSES, registered_source_paths, source_paths

CATEGORIES={"Jewish Thought","Kabbalah","Musar","Reference"}
ROOT=Path(__file__).resolve().parent

def title_links(page):
    return {unquote(urlsplit(html.unescape(u)).path[1:]).replace("_"," ")
            for u in re.findall(r'href="(https://www.sefaria.org/[^"]+)"',page)}

def exact_version(book, versions):
    lang={"Hebrew":"he","English":"en"}.get(book["language"])
    if lang is None:return []
    return [v for v in versions if v.get("versionTitle")==book["versionTitle"] and v.get("language")==lang]

def review_status(v, export, remote, local, pending):
    path=canonical(export)
    if path in remote:return "existing exact HF edition"
    if path in pending:return "reserved in pending TC registry"
    if path in local:return "reserved in pending/published OTZ registry"
    if v.get("unreleased"):return "held: unreleased"
    lic=LICENSES.get(v.get("license"))
    if not lic:return "held: unknown or unapproved rights"
    if v.get("actualLanguage") not in {None,"he","arc","jrb","ar"}:
        return "held: language outside original-language selection"
    url=v.get("versionSource") or ""
    if lic=="LicenseRef-Public-Domain" and ("wikisource.org" in url or "wikipedia.org" in url):
        return "held: source share-alike conflicts with PD label"
    return "candidate: edition-specific "+("Tier B" if "-SA" in lic or "-NC" in lic else "Tier A")

def live(url):
    for attempt in range(3):
        try:return json.loads(get(url,"www.sefaria.org"))
        except Exception:
            if attempt==2:raise
            time.sleep(attempt+1)

def run(inputs, output, root=ROOT, checked=None):
    books=json.loads((inputs/"sefaria-books.json").read_text())["books"]
    links=title_links((inputs/"otzar.html").read_text())
    titles=sorted({b["title"] for b in books if b["title"] in links and b["categories"][0] in CATEGORIES})
    remote=source_paths([inputs/"sources.jsonl",inputs/"variants.jsonl"])
    local=registered_source_paths(p for p in root.glob("otzar*editions.json") if p.name!="otzar_thought_editions.json")
    pending=registered_source_paths([inputs/"tc.json"])
    bytitle={title:[] for title in titles}
    for b in books:
        if b["title"] in bytitle and b["language"]=="Hebrew" and b["versionTitle"]!="merged":
            bytitle[b["title"]].append(b)
    def inspect(title):
        key=quote(title.replace(" ","_"),safe="")
        api="https://www.sefaria.org/api/texts/versions/"+key
        index="https://www.sefaria.org/api/v2/raw/index/"+key
        try:
            vv, idx=live(api),live(index)
            if not isinstance(vv,list) or idx.get("error"):raise ValueError("invalid API response")
        except Exception as e:
            return dict(title=title,status="held: API review failed",reason=str(e)[:160],api=api,index=index,editions=[])
        editions=[]
        for v in vv:
            if v.get("language")!="he":continue
            exports=[b for b in bytitle[title] if exact_version(b,vv)==[v]]
            url=exports[0]["json_url"] if len(exports)==1 else None
            status=review_status(v,url,remote,local,pending) if url else "held: no unambiguous exact export"
            editions.append(dict(version=v.get("versionTitle"),source=v.get("versionSource"),source_licence=v.get("license"),actual_language=v.get("actualLanguage") or v["language"],
                version_notes=v.get("versionNotes",""),export=url,status=status))
        # An export missing from the live version list is never eligible.
        for b in bytitle[title]:
            if len(exact_version(b,vv))!=1:
                editions.append(dict(version=b["versionTitle"],export=b["json_url"],status="held: no unique live version"))
        return dict(title=title,authors=idx.get("authors",[]),categories=idx.get("categories",[]),api=api,index=index,editions=editions)
    with ThreadPoolExecutor(max_workers=5) as pool:
        out=list(pool.map(inspect,titles))
    counts=Counter(e["status"] for row in out for e in row["editions"])
    audit=dict(checked=checked,hf_parent_reviewed=(inputs/"hf-rev").read_text().strip(),
        scope=sorted(CATEGORIES),titles=len(out),counts=dict(counts),rows=out)
    output.write_bytes(dump(audit))
    print(json.dumps({k:v for k,v in audit.items() if k!="rows"},ensure_ascii=False,indent=2),flush=True)

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--inputs",required=True,type=Path)
    p.add_argument("--output",required=True,type=Path)
    p.add_argument("--repo",type=Path,default=ROOT)
    p.add_argument("--checked",required=True,help="Date of the metadata audit (YYYY-MM-DD)")
    a=p.parse_args()
    run(a.inputs,a.output,a.repo,a.checked)
